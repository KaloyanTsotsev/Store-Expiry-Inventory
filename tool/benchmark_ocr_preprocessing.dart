import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:image/image.dart' as img;

import 'package:expiry_tracker/services/ocr_image_preprocessor.dart';

Future<void> main() async {
  const source = 'test/fixtures/oneplus6/document.jpg';
  final original = await File(source).readAsBytes();
  final info = img.JpegDecoder().startDecode(original)!;
  final encode = await Isolate.run(() {
    final clock = Stopwatch()..start();
    final value = base64Encode(File(source).readAsBytesSync());
    return {
      'base64_bytes': value.length,
      'read_and_base64_us': clock.elapsedMicroseconds,
    };
  });
  final samples = <Map<String, Object>>[];
  for (var i = 0; i < 6; i++) {
    final clock = Stopwatch()..start();
    final result = await prepareOcrImage(source);
    final elapsed = clock.elapsedMicroseconds;
    if (i == 0) {
      await Directory('build/ocr-transport').create(recursive: true);
      await File(result.path).copy('build/ocr-transport/compressed.jpg');
    }
    samples.add({
      'run': i,
      'cold': i == 0,
      'compression_us': result.compressionUs,
      'isolate_round_trip_us': elapsed,
      'bytes': result.bytes,
      'width': result.width,
      'height': result.height,
    });
    await result.dispose();
  }
  final report = {
    'fixture': source,
    'original_bytes': original.length,
    'original_width': info.width,
    'original_height': info.height,
    ...encode,
    'samples': samples,
    'production_contacted': false,
    'note':
        'Desktop preprocessing only. No OCR engine, phone or mobile network.',
  };
  final text = const JsonEncoder.withIndent('  ').convert(report);
  await File('build/ocr-transport/preprocessing.json').writeAsString(text);
  stdout.writeln(text);
}
