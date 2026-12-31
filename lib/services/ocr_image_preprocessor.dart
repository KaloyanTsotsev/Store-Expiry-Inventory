import 'dart:io';
import 'dart:isolate';
import 'dart:convert';
import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;

class OcrImageConfig {
  static const maxLongEdge = 2400;
  static const jpegQuality = 85;
  static const maxBytes = 9 * 1024 * 1024;
  // Provisional policy, not a measured/approved Android production budget.
  static const maxPixels = 25000000;
  static const implementationVersion = 'jpeg-2400-q85-linear-v2-header-25mp';
}

/// Pixel-product division avoids overflow, including untrusted PNG uint32s.
void validateOcrDimensions(int width, int height) {
  if (width <= 0 || height <= 0 || width > OcrImageConfig.maxPixels ~/ height) {
    throw const FormatException(
      'Снимката надхвърля допустимите 25 мегапиксела или има невалидни размери.',
    );
  }
}

/// These pinned decoder APIs parse headers without allocating a pixel image.
/// JpegDecoder.readInfo uses prepare:false; PNG checks IHDR before raster data.
({int width, int height, bool jpeg}) readOcrImageHeader(Uint8List bytes) {
  try {
    final jpeg =
        bytes.length >= 3 &&
        bytes[0] == 255 &&
        bytes[1] == 216 &&
        bytes[2] == 255;
    final png =
        bytes.length >= 8 &&
        [
          137,
          80,
          78,
          71,
          13,
          10,
          26,
          10,
        ].asMap().entries.every((e) => bytes[e.key] == e.value);
    if (!jpeg && !png) {
      throw const FormatException('Невалидна JPEG/PNG снимка.');
    }
    final img.Decoder decoder = jpeg
        ? img.JpegDecoder(maxPixels: OcrImageConfig.maxPixels)
        : img.PngDecoder(maxPixels: OcrImageConfig.maxPixels);
    final info = decoder.startDecode(bytes);
    if (info == null) {
      throw const FormatException('Невалидна или прекалено голяма снимка.');
    }
    validateOcrDimensions(info.width, info.height);
    return (width: info.width, height: info.height, jpeg: jpeg);
  } on FormatException {
    rethrow;
  } catch (_) {
    throw const FormatException('Невалидна или прекалено голяма снимка.');
  }
}

/// Serializes workers launched by the UI isolate; isolates share process RAM.
/// Failure releases the queue. This is not a cross-isolate/process semaphore.
class OcrPreprocessingQueue {
  Future<void> _tail = Future<void>.value();
  Future<T> run<T>(Future<T> Function() task) async {
    final previous = _tail;
    final done = Completer<void>();
    _tail = done.future;
    await previous;
    try {
      return await task();
    } finally {
      done.complete();
    }
  }
}

final _preprocessingQueue = OcrPreprocessingQueue();

class PreparedOcrImage {
  final String path;
  final int originalWidth, originalHeight, originalBytes;
  final int width, height, bytes, compressionUs;
  const PreparedOcrImage(
    this.path,
    this.originalWidth,
    this.originalHeight,
    this.originalBytes,
    this.width,
    this.height,
    this.bytes,
    this.compressionUs,
  );

  Future<void> dispose() => File(path).parent.delete(recursive: true);
}

/// Only paths and small metadata cross the isolate boundary. Originals are
/// never rewritten, and the worker owns cleanup until it returns successfully.
Future<PreparedOcrImage> prepareOcrImage(String sourcePath) =>
    _preprocessingQueue.run(() => Isolate.run(() => _prepare(sourcePath)));

Future<String> encodeLegacyOcrImage(String path) =>
    Isolate.run(() => base64Encode(File(path).readAsBytesSync()));

Future<Map<String, Object>> inspectOcrImage(String path) => Isolate.run(() {
  final bytes = File(path).readAsBytesSync();
  final info = readOcrImageHeader(bytes);
  return <String, Object>{
    'original_width': info.width,
    'original_height': info.height,
    'input_bytes': bytes.length,
    'input_format': info.jpeg ? 'jpeg' : 'png',
  };
});

Future<PreparedOcrImage> _prepare(String sourcePath) async {
  final clock = Stopwatch()..start();
  final source = File(sourcePath);
  final size = await source.length();
  if (size > OcrImageConfig.maxBytes) {
    throw const FormatException(
      'Снимката надхвърля 9 MiB. Изберете по-малка снимка.',
    );
  }
  Directory? temp;
  try {
    final bytes = await source.readAsBytes();
    final header = readOcrImageHeader(bytes);
    final img.Decoder decoder = header.jpeg
        ? img.JpegDecoder(maxPixels: OcrImageConfig.maxPixels)
        : img.PngDecoder(maxPixels: OcrImageConfig.maxPixels);
    final decoded = decoder.decode(bytes, frame: 0);
    if (decoded == null) throw const FormatException('Невалидна снимка.');
    validateOcrDimensions(decoded.width, decoded.height);
    // The pinned JPEG fast path can bake EXIF rotations while decoding.
    final same =
        decoded.width == header.width && decoded.height == header.height;
    final rotated =
        decoded.width == header.height && decoded.height == header.width;
    if (!same && !rotated) {
      throw const FormatException('Несъответстващи размери на снимката.');
    }
    final orientation = decoded.exif.imageIfd.orientation ?? 1;
    final swapped = orientation >= 5 && orientation <= 8;
    final ow = swapped ? decoded.height : decoded.width;
    final oh = swapped ? decoded.width : decoded.height;
    final scale = math.min(1.0, OcrImageConfig.maxLongEdge / math.max(ow, oh));
    final w = math.max(1, (ow * scale).round());
    final h = math.max(1, (oh * scale).round());
    // copyResize applies all EXIF rotations/reflections while resizing,
    // avoiding a separate full-resolution orientation copy for large images.
    final output = scale < 1
        ? img.copyResize(
            decoded,
            width: w,
            height: h,
            interpolation: img.Interpolation.linear,
          )
        : orientation != 1
        ? img.bakeOrientation(decoded)
        : decoded;
    output.exif = img.ExifData();
    final jpeg = img.encodeJpg(output, quality: OcrImageConfig.jpegQuality);
    final info = img.JpegDecoder().startDecode(jpeg);
    if (info == null ||
        info.width != w ||
        info.height != h ||
        math.max(info.width, info.height) > OcrImageConfig.maxLongEdge ||
        jpeg.length > OcrImageConfig.maxBytes) {
      throw const FormatException('Неуспешна подготовка на снимката за OCR.');
    }
    temp = await Directory.systemTemp.createTemp('storeflow-ocr-');
    final file = File('${temp.path}/document.jpg');
    await file.writeAsBytes(jpeg);
    return PreparedOcrImage(
      file.path,
      ow,
      oh,
      size,
      w,
      h,
      jpeg.length,
      clock.elapsedMicroseconds,
    );
  } catch (error) {
    if (temp != null) await temp.delete(recursive: true);
    if (error is FormatException) rethrow;
    throw const FormatException(
      'Неуспешна подготовка на снимката за OCR. Изберете валидна JPEG/PNG снимка.',
    );
  }
}
