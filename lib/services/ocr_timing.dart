import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';

class OcrTiming {
  final clock = Stopwatch()..start();
  final String id = List.generate(
    16,
    (_) => Random.secure().nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();
  final values = <String, Object>{};

  void emit(String stage) {
    debugPrint(
      'storeflow.ocr ${jsonEncode({'correlation_id': id, 'stage': stage, 'elapsed_us': clock.elapsedMicroseconds, ...values})}',
    );
  }
}
