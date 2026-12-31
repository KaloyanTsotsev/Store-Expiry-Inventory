import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:expiry_tracker/services/ocr_image_preprocessor.dart';

void main() {
  late Directory folder;
  setUp(
    () async => folder = await Directory.systemTemp.createTemp('ocr-input-'),
  );
  tearDown(() async => folder.delete(recursive: true));

  Future<File> fixture(int w, int h, {int orientation = 1}) async {
    final image = img.Image(width: w, height: h);
    img.fill(image, color: img.ColorRgb8(240, 240, 240));
    img.fillRect(
      image,
      x1: 0,
      y1: 0,
      x2: w ~/ 2 - 1,
      y2: h - 1,
      color: img.ColorRgb8(240, 0, 0),
    );
    image.exif.imageIfd.orientation = orientation;
    return File('${folder.path}/original.jpg')
      ..writeAsBytesSync(img.encodeJpg(image));
  }

  for (final dims in [
    [3468, 4624, 1800, 2400],
    [4624, 3468, 2400, 1800],
    [640, 480, 640, 480],
    [2400, 1800, 2400, 1800],
  ]) {
    test(
      'actual JPEG dimensions $dims, original preserved and temp cleaned',
      () async {
        final source = await fixture(dims[0], dims[1]);
        final original = await source.readAsBytes();
        final result = await prepareOcrImage(source.path);
        final bytes = await File(result.path).readAsBytes();
        expect(bytes.take(3), [255, 216, 255]);
        final output = img.decodeJpg(bytes)!;
        expect([output.width, output.height], dims.sublist(2));
        expect(output.exif.imageIfd.orientation ?? 1, 1);
        expect(await source.readAsBytes(), original);
        await result.dispose();
        expect(await File(result.path).parent.exists(), false);
        expect(await source.exists(), true);
      },
    );
  }
  for (var orientation = 2; orientation <= 8; orientation++) {
    test(
      'EXIF $orientation rotates/mirrors pixels and normalizes metadata',
      () async {
        // Exercise both fused resize/orientation and small-image orientation.
        final resized = orientation == 2 || orientation == 6;
        final source = await fixture(
          resized ? 3200 : 80,
          resized ? 1600 : 48,
          orientation: orientation,
        );
        final result = await prepareOcrImage(source.path);
        final output = img.decodeJpg(await File(result.path).readAsBytes())!;
        expect(
          [output.width, output.height],
          orientation >= 5
              ? (resized ? [1200, 2400] : [48, 80])
              : (resized ? [2400, 1200] : [80, 48]),
        );
        for (final point in [
          [5, 5],
          [output.width - 6, 5],
          [5, output.height - 6],
          [output.width - 6, output.height - 6],
        ]) {
          final actual = output.getPixel(point[0], point[1]);
          // Source left half is red, right half white. Expected positions
          // follow EXIF semantics independently of the library transforms.
          final red = switch (orientation) {
            2 || 3 => point[0] > output.width / 2,
            4 => point[0] < output.width / 2,
            5 || 6 => point[1] < output.height / 2,
            7 || 8 => point[1] > output.height / 2,
            _ => false,
          };
          expect(actual.r, greaterThan(180));
          expect(actual.g, red ? lessThan(80) : greaterThan(180));
        }
        expect(output.exif.imageIfd.orientation ?? 1, 1);
        await result.dispose();
      },
    );
  }
  test('corrupt and unsupported data fail without changing original', () async {
    for (final bytes in [
      [255, 216, 255, 0],
      [1, 2, 3],
      <int>[],
    ]) {
      final source = File('${folder.path}/bad.jpg')..writeAsBytesSync(bytes);
      await expectLater(prepareOcrImage(source.path), throwsFormatException);
      expect(await source.readAsBytes(), bytes);
    }
  });
  test('provisional pixel boundary uses overflow-safe validation', () {
    validateOcrDimensions(3468, 4624);
    validateOcrDimensions(5000, 5000);
    validateOcrDimensions(4999, 5001);
    for (final dimensions in [
      [5000, 5001],
      [0, 1],
      [1, 0],
      [-1, 1],
      [0xffffffff, 0xffffffff],
      [0x7fffffffffffffff, 2],
    ]) {
      expect(
        () => validateOcrDimensions(dimensions[0], dimensions[1]),
        throwsFormatException,
      );
    }
  });
  test(
    'JPEG header boundary rejects pixel excess before raster decoding',
    () async {
      final bytes = img.encodeJpg(img.Image(width: 8, height: 8));
      final start = List.generate(bytes.length - 9, (i) => i).firstWhere(
        (i) => bytes[i] == 255 && [192, 193, 194].contains(bytes[i + 1]),
      );
      void size(int w, int h) {
        bytes[start + 5] = h >> 8;
        bytes[start + 6] = h & 255;
        bytes[start + 7] = w >> 8;
        bytes[start + 8] = w & 255;
      }

      for (final d in [
        [4999, 5001],
        [5000, 5000],
        [3468, 4624],
      ]) {
        size(d[0], d[1]);
        final header = readOcrImageHeader(bytes);
        expect([header.width, header.height], d);
      }
      size(5000, 5001);
      expect(() => readOcrImageHeader(bytes), throwsFormatException);
      final source = File('${folder.path}/oversize.jpg')
        ..writeAsBytesSync(bytes);
      await expectLater(prepareOcrImage(source.path), throwsFormatException);
      expect(await source.readAsBytes(), bytes);
    },
  );
  test('PNG header boundaries, invalid CRC and truncated headers', () async {
    final bytes = img.encodePng(img.Image(width: 8, height: 8));
    int crc(List<int> data) {
      var value = 0xffffffff;
      for (final byte in data) {
        value ^= byte;
        for (var bit = 0; bit < 8; bit++) {
          value = (value >> 1) ^ ((value & 1) == 1 ? 0xedb88320 : 0);
        }
      }
      return (value ^ 0xffffffff) & 0xffffffff;
    }

    void size(int w, int h) {
      final data = ByteData.sublistView(bytes);
      data.setUint32(16, w);
      data.setUint32(20, h);
      data.setUint32(29, crc(bytes.sublist(12, 29)));
    }

    for (final d in [
      [4999, 5001],
      [5000, 5000],
      [3468, 4624],
    ]) {
      size(d[0], d[1]);
      final header = readOcrImageHeader(bytes);
      expect([header.width, header.height], d);
    }
    for (final d in [
      [5000, 5001],
      [0, 1],
      [0xffffffff, 0xffffffff],
    ]) {
      size(d[0], d[1]);
      expect(() => readOcrImageHeader(bytes), throwsFormatException);
    }
    size(8, 8);
    bytes[29] ^= 1;
    expect(() => readOcrImageHeader(bytes), throwsFormatException);
    for (final length in [0, 2, 8, 16, 24, 32]) {
      expect(
        () => readOcrImageHeader(Uint8List.sublistView(bytes, 0, length)),
        throwsFormatException,
      );
    }
    final source = File('${folder.path}/valid.png')
      ..writeAsBytesSync(img.encodePng(img.Image(width: 80, height: 48)));
    final result = await prepareOcrImage(source.path);
    final output = img.decodeJpg(await File(result.path).readAsBytes())!;
    expect([output.width, output.height], [80, 48]);
    await result.dispose();
  });
  test(
    'worker queue serializes memory-heavy work and recovers after failure',
    () async {
      final queue = OcrPreprocessingQueue();
      var active = 0, peak = 0;
      Future<int> task(int index) => queue.run(() async {
        active++;
        if (active > peak) peak = active;
        try {
          await Future<void>.delayed(const Duration(milliseconds: 20));
          if (index == 1) throw const FormatException('test');
          return index;
        } finally {
          active--;
        }
      });
      final futures = [task(0), task(1), task(2)];
      await expectLater(futures[1], throwsFormatException);
      expect(await futures[0], 0);
      expect(await futures[2], 2);
      expect(peak, 1);
    },
  );
  test(
    'repeated requests use isolated files and leave UI isolate schedulable',
    () async {
      final source = await fixture(1600, 1200);
      var ticks = 0;
      final timer = Timer.periodic(
        const Duration(milliseconds: 5),
        (_) => ticks++,
      );
      final outputs = await Future.wait(
        List.generate(3, (_) => prepareOcrImage(source.path)),
      );
      timer.cancel();
      expect(ticks, greaterThan(1));
      expect(outputs.map((e) => e.path).toSet(), hasLength(3));
      for (final output in outputs) {
        await output.dispose();
      }
    },
  );
}
