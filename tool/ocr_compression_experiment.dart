// Experimental only. Does not change the application's compression defaults.
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;

import 'package:crypto/crypto.dart';
import 'package:image/image.dart' as img;
import 'package:expiry_tracker/services/ocr_image_preprocessor.dart';

const variants = [
  ('A', 2400, 85, img.Interpolation.linear),
  ('B', 2400, 85, img.Interpolation.cubic),
  ('C', 2400, 85, img.Interpolation.average),
  ('D', 2400, 90, img.Interpolation.linear),
  ('E', 2400, 90, img.Interpolation.cubic),
  ('F', 2800, 85, img.Interpolation.linear),
  ('G', 3000, 85, img.Interpolation.linear),
  ('H', 3000, 90, img.Interpolation.cubic),
];

Future<Map<String, Object>> generate(
  String source,
  String output,
  String letter,
  int edge,
  int quality,
  img.Interpolation interpolation,
) async {
  final clock = Stopwatch()..start();
  final file = File(source);
  if (await file.length() > OcrImageConfig.maxBytes) {
    throw const FormatException('Input exceeds existing byte cap');
  }
  final bytes = await file.readAsBytes();
  final header = readOcrImageHeader(bytes);
  final img.Decoder decoder = header.jpeg
      ? img.JpegDecoder(maxPixels: OcrImageConfig.maxPixels)
      : img.PngDecoder(maxPixels: OcrImageConfig.maxPixels);
  final decoded = decoder.decode(bytes, frame: 0);
  if (decoded == null) throw const FormatException('Decode failed');
  validateOcrDimensions(decoded.width, decoded.height);
  final same = decoded.width == header.width && decoded.height == header.height;
  final rotated =
      decoded.width == header.height && decoded.height == header.width;
  if (!same && !rotated) throw const FormatException('Header/raster mismatch');
  final orientation = decoded.exif.imageIfd.orientation ?? 1;
  final swapped = orientation >= 5 && orientation <= 8;
  final ow = swapped ? decoded.height : decoded.width;
  final oh = swapped ? decoded.width : decoded.height;
  final scale = math.min(1.0, edge / math.max(ow, oh));
  final width = math.max(1, (ow * scale).round());
  final height = math.max(1, (oh * scale).round());
  final resized = scale < 1
      ? img.copyResize(
          decoded,
          width: width,
          height: height,
          interpolation: interpolation,
        )
      : orientation != 1
      ? img.bakeOrientation(decoded)
      : decoded;
  resized.exif = img.ExifData();
  final jpeg = img.encodeJpg(
    resized,
    quality: quality,
    chroma: img.JpegChroma.yuv444,
  ); // exactly the app encoder default
  final actual = readOcrImageHeader(jpeg);
  final tag = img.decodeJpgExif(jpeg)?.imageIfd.orientation ?? 1;
  if (!actual.jpeg ||
      actual.width != width ||
      actual.height != height ||
      math.max(width, height) > edge ||
      tag != 1 ||
      jpeg.length > OcrImageConfig.maxBytes) {
    throw const FormatException('Output verification failed');
  }
  await File(output).writeAsBytes(jpeg);
  final elapsed = clock.elapsedMicroseconds;
  return {
    'variant': letter,
    'long_edge': edge,
    'jpeg_quality': quality,
    'interpolation': interpolation.name,
    'linear_blend': false,
    'width': width,
    'height': height,
    'bytes': jpeg.length,
    'sha256': sha256.convert(jpeg).toString(),
    'compression_us': elapsed,
    'output_exif_orientation': tag,
    'decoded_format': decoded.format.name,
    'decoded_channels': decoded.numChannels,
    'jpeg_chroma': 'yuv444',
    'encoder': 'image 4.15.1 JpegEncoder',
    'output_path': output,
  };
}

Future<void> main(List<String> args) async {
  if (args.length != 1) {
    throw ArgumentError('Provide an ignored local output directory');
  }
  final root = Directory(args.single);
  await root.create(recursive: true);
  final source = jsonDecode(
    await File('build/ocr-validation/manifest.json').readAsString(),
  ) as Map;
  final queue = OcrPreprocessingQueue();
  final records = <Map<String, Object>>[];
  for (final doc in source['documents'] as List) {
    final path = doc['original_path'] as String;
    final raw = await File(path).readAsBytes();
    if (sha256.convert(raw).toString() != doc['original_sha256']) {
      throw StateError('Original hash mismatch');
    }
    final folder = Directory('${root.path}/${doc['document']}');
    await folder.create(recursive: true);
    for (final (letter, edge, quality, interpolation) in variants) {
      final output = '${folder.path}/variant-$letter.jpg';
      final record = await queue.run(
        () => Isolate.run(
          () => generate(path, output, letter, edge, quality, interpolation),
        ),
      );
      if (letter == 'A' && record['sha256'] != doc['derived_sha256']) {
        throw StateError(
          'Variant A does not reproduce the exact application bytes',
        );
      }
      record['document'] = doc['document'] as String;
      record['original_sha256'] = doc['original_sha256'] as String;
      record['variant_A_application_bytes_match'] = letter == 'A';
      records.add(record);
      stdout.writeln(jsonEncode(record));
    }
    if (sha256.convert(await File(path).readAsBytes()).toString() !=
        doc['original_sha256']) {
      throw StateError('Original changed');
    }
  }
  final report = {
    'experimental_only': true,
    'app_defaults_modified': false,
    'source_tool_sha256': sha256
        .convert(
          await File('tool/ocr_compression_experiment.dart').readAsBytes(),
        )
        .toString(),
    'application_source_sha256': sha256
        .convert(
          await File('lib/services/ocr_image_preprocessor.dart').readAsBytes(),
        )
        .toString(),
    'image_package_version': '4.15.1',
    'provisional_max_pixels': OcrImageConfig.maxPixels,
    'worker_execution':
        'Isolate.run through OcrPreprocessingQueue, one at a time',
    'duration_scope': 'worker read/header/full-decode/orient/resize/JPEG/output verification/write; excludes isolate startup/return and recorded hash calculation',
    'records': records,
    'ocr_requests': 0,
  };
  await File('${root.path}/variants.json')
      .writeAsString(const JsonEncoder.withIndent('  ').convert(report));
}
