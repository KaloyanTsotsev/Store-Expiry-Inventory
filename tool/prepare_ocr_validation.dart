import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:image/image.dart' as img;
import 'package:expiry_tracker/services/ocr_image_preprocessor.dart';

Future<String> digest(File file) async =>
    (await sha256.bind(file.openRead()).first).toString();

Future<void> main() async {
  final root = Directory('build/ocr-validation');
  final implementation = await digest(
    File('lib/services/ocr_image_preprocessor.dart'),
  );
  final lock = await File('pubspec.lock').readAsString();
  final block = lock
      .split(RegExp(r'\r?\n  image:\r?\n'))
      .last
      .split(RegExp(r'\r?\n  image_picker:'))
      .first;
  final imageVersion = RegExp(r'version: "([^"]+)"')
      .firstMatch(block)!
      .group(1)!;
  final retrieval = jsonDecode(
    await File('${root.path}/retrieval.json').readAsString(),
  ) as Map;
  final documents = <Map<String, Object>>[];
  for (final (name, count, total, review) in [
    ('document3', 41, 409, 2),
    ('document4', 43, 2082, 5),
  ]) {
    final source = File('${root.path}/$name/original.jpg');
    final baseline = File('${root.path}/$name/baseline.json');
    for (final file in [source, baseline]) {
      final expected =
          (retrieval[file.path.replaceAll('/', Platform.pathSeparator)] ??
                  retrieval[file.path])
              as Map?;
      if (expected == null || await digest(file) != expected['sha256']) {
        throw StateError('Audited fingerprint mismatch: $name');
      }
    }
    final data = jsonDecode(await baseline.readAsString()) as Map;
    final rows = data['products'] as List;
    final actualTotal = rows.fold<num>(
      0,
      (sum, row) => sum + (row['requested_quantity'] as num),
    );
    final actualReview = rows
        .where((row) => row['requires_review'] == true)
        .length;
    if (rows.length != count ||
        actualTotal != total ||
        actualReview != review) {
      throw StateError('Unexpected audited baseline aggregates: $name');
    }
    final original = await source.readAsBytes();
    final originalHeader = readOcrImageHeader(original);
    final originalOrientation =
        img.decodeJpgExif(original)?.imageIfd.orientation ?? 1;
    final clock = Stopwatch()..start();
    final prepared = await prepareOcrImage(source.path);
    final elapsed = clock.elapsedMicroseconds;
    final output = File('${root.path}/$name/dart-2400-q85.jpg');
    try {
      await File(prepared.path).copy(output.path);
    } finally {
      await prepared.dispose();
    }
    final bytes = await output.readAsBytes();
    final header = readOcrImageHeader(bytes);
    final orientation = img.decodeJpgExif(bytes)?.imageIfd.orientation ?? 1;
    if (!header.jpeg ||
        orientation != 1 ||
        header.width != prepared.width ||
        header.height != prepared.height) {
      throw StateError('Invalid generated JPEG: $name');
    }
    documents.add({
      'document': name,
      'original_path': source.path,
      'original_sha256': await digest(source),
      'original_bytes': original.length,
      'original_header_width': originalHeader.width,
      'original_header_height': originalHeader.height,
      'original_exif_orientation': originalOrientation,
      'oriented_original_width': prepared.originalWidth,
      'oriented_original_height': prepared.originalHeight,
      'baseline_path': baseline.path,
      'baseline_sha256': await digest(baseline),
      'baseline_products': count,
      'baseline_requested_quantity': total,
      'baseline_review_count': review,
      'derived_path': output.path,
      'derived_sha256': await digest(output),
      'derived_bytes': bytes.length,
      'derived_width': header.width,
      'derived_height': header.height,
      'derived_exif_orientation': orientation,
      'compression_us': prepared.compressionUs,
      'client_round_trip_us': elapsed,
      'ocr_validation': 'NOT RUN',
      'orientation_pixel_validation':
          'automated fixture suite; real OCR not run',
    });
  }
  final result = {
    'implementation_version': OcrImageConfig.implementationVersion,
    'implementation_sha256': implementation,
    'image_package_version': imageVersion,
    'pubspec_lock_sha256': await digest(File('pubspec.lock')),
    'jpeg_quality': OcrImageConfig.jpegQuality,
    'max_long_edge': OcrImageConfig.maxLongEdge,
    'provisional_max_pixels': OcrImageConfig.maxPixels,
    'documents': documents,
    'ocr_requests': 0,
    'physical_device_test': false,
  };
  final text = const JsonEncoder.withIndent('  ').convert(result);
  await File('${root.path}/manifest.json').writeAsString(text);
  stdout.writeln(text);
}
