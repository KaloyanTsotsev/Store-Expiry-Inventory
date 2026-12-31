import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:crypto/crypto.dart';
import 'package:image/image.dart' as img;
import 'package:pocketbase/pocketbase.dart';
import 'package:expiry_tracker/services/ocr_pipeline.dart';
import 'package:expiry_tracker/services/ocr_image_preprocessor.dart';
import 'package:expiry_tracker/services/pocketbase_service.dart';
import 'package:expiry_tracker/services/product_catalog_service.dart';

Map<String, dynamic> realResponse() => jsonDecode(
  File('test/fixtures/paddle/http-test-v2.json').readAsStringSync(),
) as Map<String, dynamic>;
void main() {
  group('Authenticated Flutter OCR transport', () {
    late HttpServer server;
    late Directory temp;
    late File image;
    late String oldUrl;
    setUp(() async {
      temp = await Directory.systemTemp.createTemp('paddle-client-test-');
      image = File('${temp.path}/photo.jpg');
      await image.writeAsBytes(img.encodeJpg(img.Image(width: 32, height: 24)));
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      final pb = PocketBaseService.pb;
      oldUrl = pb.baseURL;
      pb.baseURL = 'http://127.0.0.1:${server.port}';
      final payload = base64Url
          .encode(utf8.encode(jsonEncode({'exp': 4102444800})))
          .replaceAll('=', '');
      pb.authStore.save(
        'header.$payload.signature',
        RecordModel.fromJson({'id': 'employee', 'collectionName': 'employees'}),
      );
    });
    tearDown(() async {
      PocketBaseService.pb.baseURL = oldUrl;
      PocketBaseService.logout();
      await server.close(force: true);
      await temp.delete(recursive: true);
    });
    test(
      'Catalog capability 404 is explicit and never grants create access',
      () async {
        server.listen((request) async {
          expect(request.uri.path, '/api/store/catalog/capabilities');
          request.response.statusCode = 404;
          request.response.headers.contentType = ContentType.json;
          request.response.write('{"message":"File not found."}');
          await request.response.close();
        });
        final access = await ProductCatalogService().probe();
        expect(access.available, isFalse);
        expect(access.canCreate, isFalse);
        expect(access.statusCode, 404);
        expect(access.message, contains('не е внедрен'));
      },
    );
    test('Catalog create permission comes from server capability, not a presumed role', () async {
      server.listen((request) async {
        request.response.headers.contentType = ContentType.json;
        request.response.write(
          '{"protocol":3,"catalog":true,"can_manage":false}',
        );
        await request.response.close();
      });
      final access = await ProductCatalogService().probe();
      expect(access.available, isTrue);
      expect(access.canCreate, isFalse);
    });
    test('Only protected PB endpoint receives session token and image, returns full real JSON', () async {
      server.listen((request) async {
        expect(request.uri.path, '/api/store/ocr/recognize');
        expect(
          request.headers.value('Authorization'),
          PocketBaseService.pb.authStore.token,
        );
        expect(
          request.headers.value('X-OCR-Correlation-ID'),
          matches(r'^[a-f0-9]{32}$'),
        );
        List<int> bytes;
        if (ServerOcrEngine.transport == 'legacy') {
          final body =
              jsonDecode(await utf8.decoder.bind(request).join()) as Map;
          expect(body.keys, ['image_base64']);
          bytes = base64Decode(body['image_base64']);
        } else {
          expect(request.headers.contentType!.mimeType, 'multipart/form-data');
          final boundary = request.headers.contentType!.parameters['boundary']!;
          final raw = latin1.decode(
            await request.fold<List<int>>([], (a, b) => a..addAll(b)),
          );
          final parts = raw.split('--$boundary');
          expect(parts.length, 4);
          expect(
            parts[1].substring(0, parts[1].indexOf('\r\n\r\n')),
            contains('name="@jsonPayload"'),
          );
          final split = parts[2].indexOf('\r\n\r\n');
          final headers = parts[2].substring(0, split).toLowerCase();
          expect(headers, contains('name="image"'));
          expect(headers, contains('filename="document.jpg"'));
          expect(headers, contains('content-type: image/jpeg'));
          bytes = latin1.encode(
            parts[2].substring(split + 4, parts[2].length - 2),
          );
        }
        final decoded = img.decodeJpg(Uint8List.fromList(bytes))!;
        expect([decoded.width, decoded.height], [32, 24]);
        request.response.headers.contentType = ContentType.json;
        request.response.write(jsonEncode(realResponse()));
        await request.response.close();
      });
      expect(
        await const ServerOcrEngine().recognize(image.path),
        realResponse(),
      );
    });
    test('Expired session is refused locally before uploading', () async {
      PocketBaseService.logout();
      await expectLater(
        const ServerOcrEngine().recognize(image.path),
        throwsStateError,
      );
    });
    for (final format in ['jpeg', 'png']) {
      test(
        'Original $format multipart preserves SHA-256 without preprocessing',
        () async {
          final original = format == 'jpeg'
              ? await File('test/fixtures/oneplus6/document.jpg').readAsBytes()
              : img.encodePng(img.Image(width: 31, height: 23));
          // Content determines the media type, not the caller's filename.
          final source = File('${temp.path}/original.data');
          await source.writeAsBytes(original);
          final expectedHash = sha256.convert(original).toString();
          var calls = 0;
          server.listen((request) async {
            calls++;
            final boundary =
                request.headers.contentType!.parameters['boundary']!;
            final raw = latin1.decode(
              await request.fold<List<int>>([], (a, b) => a..addAll(b)),
            );
            final part = raw
                .split('--$boundary')
                .singleWhere((p) => p.contains('name="image"'));
            final split = part.indexOf('\r\n\r\n');
            final headers = part.substring(0, split).toLowerCase();
            expect(headers, contains('content-type: image/$format'));
            expect(
              headers,
              contains(
                'filename="document.${format == 'png' ? 'png' : 'jpg'}"',
              ),
            );
            final forwarded = latin1.encode(
              part.substring(split + 4, part.length - 2),
            );
            expect(sha256.convert(forwarded).toString(), expectedHash);
            expect(forwarded, original);
            request.response.headers.contentType = ContentType.json;
            request.response.write(jsonEncode(realResponse()));
            await request.response.close();
          });
          final engine = ServerOcrEngine(
            preprocess: (_) => throw StateError('Compression must not run'),
          );
          expect(await engine.recognize(source.path), realResponse());
          expect(calls, 1);
          expect(
            sha256.convert(await source.readAsBytes()).toString(),
            expectedHash,
          );
        },
        skip:
            ServerOcrEngine.compress ||
            ServerOcrEngine.transport != 'multipart',
      );
    }
    test('Original file survives HTTP error and completed client timeout without retry', () async {
      final before = sha256.convert(await image.readAsBytes()).toString();
      var calls = 0;
      server.listen((request) async {
        final call = ++calls;
        await request.drain<void>();
        if (call == 2) {
          await Future<void>.delayed(const Duration(milliseconds: 100));
        }
        request.response.statusCode = call == 1 ? 400 : 200;
        request.response.headers.contentType = ContentType.json;
        request.response.write(jsonEncode(realResponse()));
        await request.response.close();
      });
      await expectLater(
        const ServerOcrEngine().recognize(image.path),
        throwsStateError,
      );
      await expectLater(
        const ServerOcrEngine(timeout: Duration(milliseconds: 20))
            .recognize(image.path),
        throwsStateError,
      );
      await Future<void>.delayed(const Duration(milliseconds: 180));
      expect(calls, 2);
      expect(sha256.convert(await image.readAsBytes()).toString(), before);
    }, skip: ServerOcrEngine.compress);
    test(
      'repeated requests and HTTP failures clean only derived files',
      () async {
        final outputs = <PreparedOcrImage>[];
        final original = await image.readAsBytes();
        var calls = 0;
        server.listen((request) async {
          await request.drain<void>();
          request.response.statusCode = ++calls == 3 ? 400 : 200;
          request.response.headers.contentType = ContentType.json;
          request.response.write(jsonEncode(calls == 3 ? {} : realResponse()));
          await request.response.close();
        });
        final engine = ServerOcrEngine(
          preprocess: (path) async {
            final output = await prepareOcrImage(path);
            outputs.add(output);
            return output;
          },
        );
        await engine.recognize(image.path);
        await engine.recognize(image.path);
        await expectLater(engine.recognize(image.path), throwsStateError);
        for (var i = 0; i < 50 && await File(outputs.last.path).exists(); i++) {
          await Future<void>.delayed(const Duration(milliseconds: 10));
        }
        expect(outputs.map((e) => e.path).toSet().length, 3);
        for (final output in outputs) {
          expect(await File(output.path).parent.exists(), false);
        }
        expect(await image.readAsBytes(), original);
        expect(calls, 3);
      },
      skip: !ServerOcrEngine.compress,
    );
    test(
      'timeout retains derived file until SDK completes then cleans it',
      () async {
        late PreparedOcrImage output;
        server.listen((request) async {
          await request.drain<void>();
          await Future<void>.delayed(const Duration(milliseconds: 150));
          request.response.headers.contentType = ContentType.json;
          request.response.write(jsonEncode(realResponse()));
          await request.response.close();
        });
        final engine = ServerOcrEngine(
          timeout: const Duration(milliseconds: 20),
          preprocess: (path) async => output = await prepareOcrImage(path),
        );
        await expectLater(engine.recognize(image.path), throwsStateError);
        expect(await File(output.path).exists(), true);
        for (var i = 0; i < 100 && await File(output.path).exists(); i++) {
          await Future<void>.delayed(const Duration(milliseconds: 10));
        }
        expect(await File(output.path).parent.exists(), false);
        expect(await image.exists(), true);
      },
      skip: !ServerOcrEngine.compress,
    );
    for (final status in [400, 401, 403, 413, 429, 503, 504]) {
      test(
        'HTTP $status becomes a readable failure without fallback',
        () async {
          server.listen((request) async {
            await request.drain<void>();
            request.response.statusCode = status;
            request.response.headers.contentType = ContentType.json;
            request.response.write('{}');
            await request.response.close();
          });
          await expectLater(
            const ServerOcrEngine().recognize(image.path),
            throwsStateError,
          );
        },
      );
    }
    test('Client timeout remains a failure for manual entry; oversized file never uploaded', () async {
      server.listen((request) async {
        await request.drain<void>();
      });
      await expectLater(
        const ServerOcrEngine(timeout: Duration(milliseconds: 50))
            .recognize(image.path),
        throwsStateError,
      );
      final handle = await image.open(mode: FileMode.write);
      await handle.truncate(9 * 1024 * 1024 + 1);
      await handle.close();
      await expectLater(
        const ServerOcrEngine().recognize(image.path),
        throwsFormatException,
      );
    });
  });
}
