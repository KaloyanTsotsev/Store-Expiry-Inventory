import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:expiry_tracker/models/delivery_draft.dart';
import 'package:expiry_tracker/services/draft_repository.dart';
import 'package:expiry_tracker/services/ocr_pipeline.dart';
import 'package:expiry_tracker/services/pocketbase_service.dart';

void main() {
  const url = String.fromEnvironment('PB_V2_TEST_URL');
  const input = String.fromEnvironment('OCR_RELEASE_INPUT');
  test('Original attachment -> Flutter -> real local PB -> mock OCR preserves SHA-256', () async {
    expect(url, startsWith('http://127.0.0.1:'));
    expect(ServerOcrEngine.transport, 'multipart');
    expect(ServerOcrEngine.compress, false);
    final old = PocketBaseService.pb.baseURL;
    final root = await Directory.systemTemp.createTemp(
      'original-ocr-integration-',
    );
    try {
      PocketBaseService.pb.baseURL = url;
      await PocketBaseService.login('owner', 'synthetic-test-only-40.4!');
      final source = File(input);
      final digest = sha256.convert(await source.readAsBytes()).toString();
      final repo = DraftRepository(rootDirectory: () async => root);
      final draft = DeliveryDraft(
        ownerId: PocketBaseService.pb.authStore.record!.id,
      );
      final page = await repo.importImage(draft, XFile(input));
      final attachmentPath = page.imagePath;
      final engine = ServerOcrEngine(
        preprocess: (_) => throw StateError('Compression must not run'),
      );
      final result = await engine.recognize(attachmentPath);
      expect(
        result,
        jsonDecode(
          await File('test/fixtures/paddle/http-test-v2.json').readAsString(),
        ),
      );
      expect(
        sha256.convert(await File(attachmentPath).readAsBytes()).toString(),
        digest,
      );
      expect(sha256.convert(await source.readAsBytes()).toString(), digest);
      expect(page.imagePath, attachmentPath);
      expect(page.imageHash, digest);
    } finally {
      PocketBaseService.logout();
      PocketBaseService.pb.baseURL = old;
      await root.delete(recursive: true);
    }
  }, skip: url.isEmpty || input.isEmpty);
}
