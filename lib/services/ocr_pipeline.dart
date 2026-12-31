import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:pocketbase/pocketbase.dart';

import 'ocr_image_preprocessor.dart';
import 'ocr_timing.dart';
import 'ocr_service.dart';
import 'pocketbase_service.dart';

class ServerOcrEngine implements OcrEngine {
  const ServerOcrEngine({
    this.timeout = const Duration(seconds: 205),
    this.preprocess = prepareOcrImage,
  });
  final Duration timeout;
  final Future<PreparedOcrImage> Function(String) preprocess;
  // Build-time rollback/test controls; never retry an ambiguous OCR request.
  static const transport = String.fromEnvironment(
    'OCR_TRANSPORT',
    defaultValue: 'multipart',
  );
  static const compress = bool.fromEnvironment(
    'OCR_COMPRESS',
    defaultValue: true,
  );
  @override
  Future<Map<String, dynamic>> recognize(String imagePath) =>
      recognizeMeasured(imagePath, OcrTiming());

  Future<Map<String, dynamic>> recognizeMeasured(
    String imagePath,
    OcrTiming timing,
  ) async {
    final pb = PocketBaseService.pb;
    if (!pb.authStore.isValid ||
        pb.authStore.record?.collectionName != 'employees') {
      throw StateError('Сесията е изтекла. Влезте отново.');
    }
    final file = File(imagePath);
    final originalSize = await file.length();
    timing.values['original_bytes'] = originalSize;
    if (originalSize > OcrImageConfig.maxBytes) {
      throw const FormatException(
        'Снимката надхвърля 9 MiB. Изберете по-малка снимка.',
      );
    }
    PreparedOcrImage? prepared;
    var inputFormat = 'jpeg';
    Future<Map<String, dynamic>>? pending;
    timing.values['result'] = 'failed';
    try {
      if (transport != 'multipart' && transport != 'legacy') {
        throw StateError('Invalid OCR_TRANSPORT build configuration');
      }
      if (compress) {
        prepared = await preprocess(imagePath);
        timing.values.addAll({
          'original_width': prepared.originalWidth,
          'original_height': prepared.originalHeight,
          'compressed_width': prepared.width,
          'compressed_height': prepared.height,
          'compressed_bytes': prepared.bytes,
          'compression_us': prepared.compressionUs,
        });
      } else {
        final inspected = await inspectOcrImage(imagePath);
        inputFormat = inspected['input_format'] as String;
        timing.values.addAll(inspected);
      }
      final upload = prepared == null ? file : File(prepared.path);
      final body = <String, dynamic>{};
      final files = <http.MultipartFile>[];
      if (transport == 'legacy') {
        final encodeClock = Stopwatch()..start();
        final encoded = await encodeLegacyOcrImage(upload.path);
        body['image_base64'] = encoded;
        timing.values['base64_encode_us'] = encodeClock.elapsedMicroseconds;
        timing.values['base64_bytes'] = encoded.length;
      } else {
        files.add(
          await http.MultipartFile.fromPath(
            'image',
            upload.path,
            filename: inputFormat == 'png' ? 'document.png' : 'document.jpg',
            contentType: MediaType('image', inputFormat),
          ),
        );
      }
      timing.values['transport'] = transport;
      final requestClock = Stopwatch()..start();
      pending = pb.send<Map<String, dynamic>>(
        '/api/store/ocr/recognize',
        method: 'POST',
        body: body,
        files: files,
        headers: {'X-OCR-Correlation-ID': timing.id},
      );
      final Map<String, dynamic> response;
      try {
        response = await pending.timeout(timeout);
      } finally {
        // SDK interval includes upload, server work, download and JSON decoding.
        timing.values['http_round_trip_including_json_us'] =
            requestClock.elapsedMicroseconds;
      }
      timing.values['result'] = 'ok';
      timing.emit('response');
      return response;
    } on TimeoutException {
      timing.values['result'] = 'client_timeout';
      throw StateError(
        'OCR отне твърде дълго. Опитайте отново или въведете ръчно.',
      );
    } on ClientException catch (error) {
      timing.values['http_status'] = error.statusCode;
      final message = switch (error.statusCode) {
        401 => 'Сесията е изтекла. Влезте отново.',
        403 => 'Нямате право да обработвате документи.',
        400 || 415 => 'Файлът не е валидна JPEG/PNG снимка.',
        413 => 'Снимката е прекалено голяма (лимит 9 MiB).',
        429 => 'OCR услугата е заета. Изчакайте и опитайте отново.',
        504 => 'OCR обработката надхвърли времето за изчакване.',
        _ => 'PaddleOCR е недостъпен. Опитайте отново или въведете ръчно.',
      };
      throw StateError(message);
    } finally {
      // Future.timeout doesn't cancel the SDK request. Keep its file alive
      // until the underlying request settles, including after a UI timeout.
      if (prepared != null) {
        final image = prepared;
        if (pending == null) {
          await _cleanup(image);
        } else {
          unawaited(
            pending.then<void>(
              (_) => _cleanup(image),
              onError: (Object _, StackTrace stack) => _cleanup(image),
            ),
          );
        }
      }
      timing.emit('client_finished');
    }
  }

  static Future<void> _cleanup(PreparedOcrImage image) async {
    try {
      await image.dispose();
    } on FileSystemException {
      debugPrint('storeflow.ocr temporary_cleanup_failed');
    }
  }
}
