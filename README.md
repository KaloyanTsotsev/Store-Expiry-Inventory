# Store Expiry & Inventory

A mobile inventory and expiration date management application designed for small grocery stores.

The goal is to make it easier to track products, deliveries, batches, stock levels, and expiration dates through a simple and practical interface.

## Tech Stack

- **Flutter & Dart** — Mobile application
- **PocketBase** — Backend, database, and authentication
- **SQLite** — Data storage
- **Linux** — Self-hosted local server

## App Features

- Product and barcode management
- Delivery and batch tracking
- Expiration date monitoring
- Inventory and stock movements
- Employee authentication and roles
- OCR

## Development Status

🚧 Work in progress — early development stage.

This project is being developed for real-world use in a small grocery store, not just as a demo.

## Transport-only release 1.0.5+6

The prepared Android release sends original JPEG/PNG bytes through the employee-authenticated PocketBase endpoint `/api/store/ocr/recognize`. Compression must remain disabled:

```text
OCR_TRANSPORT=multipart
OCR_COMPRESS=false
```

Both flags are required: the experimental compression implementation is retained, and its source default is not the release configuration. Images are not resized, recompressed or re-encoded in this release. Existing upload limits, legacy Base64 clients, role checks, shared atomic OCR concurrency, timeouts, response fields, performance instrumentation and original delivery attachments remain supported.

The operator reports that the dual-format production proxy is deployed with SHA-256 `26e914cf412f3663d40b030cff24ade59a5f410dfd4e0d994a046f17a7c57cef`, and its legacy smoke test returned HTTP200. The authenticated public multipart Document3 smoke test is **still pending**. Its critical-field comparison and production timings must not be reported as passed until the saved result is reviewed. Earlier audit/release documents retain the authorization and deployment status at their respective preparation dates.

### Build and verification

Use the existing private release-signing configuration; signing keys and passwords are not stored in Git. From PowerShell:

```powershell
flutter pub get
flutter analyze --no-pub
flutter test --no-pub --dart-define=OCR_TRANSPORT=multipart --dart-define=OCR_COMPRESS=false
flutter build apk --release --build-name=1.0.5 --build-number=6 `
  --dart-define=POCKETBASE_URL=https://oneplus-enchilada.tailb36676.ts.net `
  --dart-define=OCR_TRANSPORT=multipart --dart-define=OCR_COMPRESS=false
```

The prepared build passed static analysis,234 Flutter tests (7 intentional skips), local PocketBase integration checks, JPEG/PNG SHA-256 forwarding checks, legacy/error compatibility, concurrency, timeout recovery and temporary-file cleanup. Its signing certificate matches the previous signed release. These checks do not replace the pending production multipart smoke test or physical-device/mobile-network acceptance.

The existing local APK is `build/transport-only-release/StoreFlow-1.0.5-6-multipart-original-release.apk`, SHA-256 `8409dc5f405320f9f758f5fbe820ee4ff9f5b61c0cfab85aaba793fc5b33a8f3`. Build outputs, private OCR documents/results and credentials are intentionally excluded from Git. A new build should be verified independently rather than assumed to have the same artifact checksum.

### Included fixes and deferred OCR defects

This changeset also includes the previously tested server-settings error handling and SharedPreferences Android/JNI repair: shared_preferences2.5.6, shared_preferences_android2.5.5 and JNI1.1.2. Existing saved server URL precedence is retained; invalid/offline settings do not silently replace the active connection. The prepared release includes these changes rather than being a transport-only patch against the older Git HEAD.

Compression production acceptance remains **NO-GO**. Experimental C (2400px/quality85/average) loses one protected `1 1` placeholder on holdout row30. Separately, both original and compressed inputs can recognize article900003936 as900003938 without a review flag; the existing matcher may propose an incorrect new product. Neither OCR defect is fixed by the transport release. Verify source evidence and product identity before accepting delivery rows.

Detailed documentation:

- [Transport-only release guide](docs/ocr-transport-only-release.md)
- [Production operator checks, backup/rehearsal and rollback](docs/ocr-operator-gates.md)
- [OCR implementation, validation and regression history](docs/ocr-transport-optimization.md)
- [SharedPreferences/JNI release fix](docs/shared-preferences-android-fix.md)

APK installation, service restarts and further production changes remain separate operator actions. Never automatically retry an ambiguous OCR request, replace production data as a code rollback, or treat a successful upload as proof of universal OCR accuracy.

## AI-Assisted Development

**This is a vibe-coded, AI-assisted project.**

I'm not a professional software developer, and I don't claim to have written all the code myself.

The idea, requirements, architecture decisions, testing, and overall direction come from me, while AI tools help me write, understand, debug, and improve the code.

I'm using this project to learn, experiment, and build something genuinely useful.

**Built with curiosity, AI, and a lot of trial and error.**

## Disclaimer

This project is under active development and is not yet production-ready.
