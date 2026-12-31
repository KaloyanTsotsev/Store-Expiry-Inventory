# StoreFlow transport-only release preparation — 2026-12-31

Status: local release preparation only. **Production deployment, service restarts, APK installation and production OCR requests are not authorized.** Compression acceptance remains NO-GO. This release forwards supported original JPEG/PNG bytes without resize, recompression or re-encoding. Existing OCR engine/Parser V3/models/catalog matching/inventory rules are unchanged.

## Exact configuration and release workflow

```powershell
flutter pub get --offline
flutter build apk --release --build-name=1.0.5 --build-number=6 `
  --dart-define=POCKETBASE_URL=https://oneplus-enchilada.tailb36676.ts.net `
  --dart-define=OCR_TRANSPORT=multipart --dart-define=OCR_COMPRESS=false
```

This explicitly overrides pubspec1.0.4+5 for the prepared APK. Existing saved server URL precedence remains; the default PocketBase URL is the existing OnePlus HTTPS endpoint. Existing Gradle release signing uses the private `StoreFlow-Signing/key.properties` workflow. No key, signing configuration, application ID or pubspec version was changed. Verify the prepared APK against the previous signed1.0.4+5 certificate; never substitute a debug key or uninstall/clear application data.

An initial `--no-pub` release compilation failed on stale generated integration-test plugin registration after the test run. Regenerating plugin metadata through the normal pub-get/build workflow fixes release registration without editing generated Java or changing dependencies. The initial failure log is retained. The dependency lock is checked unchanged, and the existing validation directories are preserved; no workspace-wide flutter clean was used. A stale prior output was explicitly marked unusable and is not the prepared release. Final staging requires a successful build, exact1.0.5/6 metadata and the previous release certificate.

The source build-time compression default remains unchanged; **both defines above are mandatory** for this release. Installed clients cannot switch compression/transport remotely. Compression implementation and private experiment artifacts remain available for future work, but preprocessing is not invoked in this APK configuration. Image header inspection enforces existing JPEG/PNG support and provisional25MP bound without allocating/re-encoding a raster. The9MiB image limit remains; originals exceeding it are rejected rather than silently compressed. HEIC/GIF were not accepted by the prior proxy's JPEG/PNG signature contract and are not silently converted.

The only new production compatibility fix is binary PNG handling: the Flutter client derives media type from the input header and emits matching document.png/image/png or document.jpg/image/jpeg. The proxy requires agreement between filename, declared MIME and byte signature. Mismatches and unsupported formats are rejected; original bytes remain untouched. Existing Ubuntu full-decode/corrupt-image handling remains upstream and unchanged; local contract mocks do not prove native-engine decoding of arbitrary malformed input.

## Verification commands and results

```powershell
flutter analyze --no-pub
flutter test --no-pub --dart-define=OCR_TRANSPORT=multipart --dart-define=OCR_COMPRESS=false
python backend/tool/test_backend.py --binary build/backend-v2/downloads/windows_amd64/bin/pocketbase.exe --catalog --flutter
python backend/tool/package_paddle_proxy.py
```

Static analysis: no issues. Flutter suite:234 passed,7 skipped (live/disposable-only and compression-enabled-only cases). Disposable PocketBase0.40.4:20 V2 checks,12 catalog checks,4 live SDK tests; OCR proxy14 checks,14 byte-exact production-B legacy/error comparisons and13 filesystem cleanup observations passed. Two additional live Flutter SDK cases exercised original JPEG and PNG through the actual local proxy to the localhost OCR mock. All tests are local; no new native OCR request or production connection occurred during this release preparation.

SHA-256 equivalence was checked at both sides of the actual proxy and in the Flutter multipart receiver. The real original JPEG is1,721,406bytes with SHA-256 `552a3bff483aad37a3621151f3af5c36d06e50ae5959cd4f4186f140b69777e6`. The generated PNG format-contract fixture is71bytes with SHA-256 `4800843cc0e08a3f0d741842c5120893456cbda939bd503138133da0ece99082`. These are transport tests, not synthetic substitutes for OCR accuracy. Six recorded upstream byte checks match expected/forwarded hashes across original JPEG/PNG legacy, binary and Flutter-to-real-PocketBase paths. Original attachment paths, stored draft hashes and source-file bytes remain unchanged; full37-row response JSON is preserved without response-field filtering.

Authentication, reloaded employee/manager/admin roles, native request/body and9MiB file limits, unsupported/mismatched media, legacy Base64 JSON/text forms, shared atomic mixed-format concurrency, correlation/performance instrumentation, upstream timeout/status/error mapping, complete response preservation and timeout recovery passed. Native multipart spill files were observed and removed on successful, rejected, oversized/streamed, contended and timeout paths, with an unrelated canary preserved. Original-mode client error/timeout tests verify that original files survive without automatic retry; original-mode creates no derived multipart file to delete. Existing compression cleanup tests remain in the repository for future compressed builds; backend cleanup is exercised in this original release suite.

Test evidence: `build/transport-only-release/{analyze,flutter-tests,backend-tests,android-release-build}.log`, `build/backend-v3/ocr-proxy-report.json`, `build/backend-v2/latest-report.json`, `build/backend-v3/latest-report.json`, and disposable run logs including flutter-original-jpeg/png. Android artifact/signature results and checksums are recorded in the final prepared-artifact section and external release manifest.

## Working-tree review scope

This APK is built from the existing dirty workspace at HEAD `5d8dec9a0e078262d7db40dd8df11f4bb682b7cb`, not a clean committed release. The complete file/status/hash inventory and diff are retained privately in `build/transport-only-release/`. **Review the included pre-existing changes before approving distribution.** No unrelated file was reverted, committed, pushed or merged.

Included pre-existing application changes outside transport: server-settings error presentation/injectable saver in `lib/screens/server_settings_screen.dart`; saved-server/native-error logging and existing OnePlus default in `lib/services/pocketbase_service.dart`; pinned shared_preferences/shared_preferences_android/JNI fixes in pubspec.yaml/lock. These were previously documented/verified by the separate shared-preferences repair and are still uncommitted relative to HEAD. Pubspec's pre-existing1.0.4+5 is overridden to1.0.5+6 only by this build command. They are identified here for explicit release review, not silently categorized as transport work.

Included transport-phase application work: existing `lib/services/ocr_pipeline.dart`, `lib/services/ocr_timing.dart`, `lib/services/ocr_image_preprocessor.dart`, image/http_parser dependencies and delivery-editor timing instrumentation. The current preparation changes only original-format metadata in the inspector and correct JPEG/PNG multipart naming/MIME in the pipeline. It does not alter image pixels, constants, parser/business adapter, catalog matching, delivery finalization or original attachment storage.

Backend candidate: existing dual-format proxy plus this phase's strict PNG compatibility. The route remains unchanged. Test/tool updates are `test/paddle_http_test.dart`, new `test/ocr_original_integration_test.dart`, `backend/tool/test_ocr_proxy.py` and the package guard. Existing transport oracle/tests, experimental tools/docs and unrelated native-verification tests remain in the tree. Tests, document fixtures, ignored validation directories, keys and databases are not APK assets and are not backend deployment members.

## Separately deferred defects

**Existing OCR accuracy/review defect:** printed article900003936 is recognized as900003938 with both exact original and C inputs, repeated2/2 each; requires_review remains false. The read-only catalog snapshot has one correct-code match and no incorrect-code match. The existing matcher proposes a new product for the unrecognized code, risking incorrect identity if accepted. This is not a compression-specific code regression. No OCR model, parser, matching rule or catalog data was changed to fix it.

**Compression regression:** C2400/quality85/average repeatedly changes protected holdout row30 raw evidence `1 1`→`1`; review stays true, but one token is lost. Originals retain both tokens2/2. Compression remains deferred despite prior Document3/4 reference passes. No new compression experiment, parameter tuning or production OCR request was performed during this release preparation.

## Operator gates, staged deployment and rollback

The exact remaining commands, including read-only current-backup inspection, active nftables/full-ruleset verification, approved fresh backup creation, safe isolated Linux extraction/rehearsal and current-B fingerprints, are in `docs/ocr-operator-gates.md` (bundled as ocr-operator-gates.md). Read-only checks are distinguished there from commands that create files/apply ownership/restart services. None were executed by this preparation; operators enter any sudo authentication only in their own terminal, never chat.

Future order after approvals: firewall/current-state verification → authorized fresh B backup and restore rehearsal → deploy only dual-format proxy → verify existing legacy clients → verify original JPEG/PNG multipart → mixed-format concurrency/error/timeout checks → separately approved APK installation → real end-to-end mobile-internet measurement. Stop if OCR is busy. Keep provider/Ubuntu URL, Caddy, route and network restrictions unchanged. Retain the existing OnePlus loopback fallback and never automatically resend an ambiguous request.

For rollback, preserve the fresh verified B proxy and a compatible approved legacy-capable signed client. An installed multipart build has no remote selector: switch clients through a separately approved legacy/no-compression build or retained compatible APK before restoring legacy-only B. Restore only B, not repository A, old environment/Caddy configuration or database/inventory. Keep the dual-format backend if rolling back clients alone. Current Ubuntu routing and OnePlus OCR fallback survive a transport rollback; routing fallback is a separate maintenance decision.

Remaining gates: review the identified dirty-workspace scope and deferred accuracy risk, operator firewall/permissions/protected-backup verification, fresh backup/rehearsal, separate deployment and installation approval, physical-device/mobile-network latency and memory acceptance. Native-engine decoded-pixel exposure remains a documented separate risk; the Ubuntu dimension-limit proposal is not included. No claim is made that OCR now has universal accuracy or that10–15second mobile latency is achieved.

## Prepared artifacts

Final APK signing/version/hash verification is recorded below after compilation. The backend archive is `build/backend-v3/releases/store-paddle-proxy.tar.gz`; its adjacent `.sha256` and external `build/transport-only-release/release-manifest.json` pin the final checksum. The archive contains only the unchanged route, reviewed proxy, three operator/report documents and SHA256SUMS. Only the proxy needs a production content replacement. No fixture, test hook, migration, key, database, model or unrelated hook is bundled. The archive's own checksum is kept outside its bundled documents to avoid a self-referential hash.


### Verified APK

Prepared APK: `build/transport-only-release/StoreFlow-1.0.5-6-multipart-original-release.apk` (57,272,481bytes), versionName1.0.5/versionCode6, application ID `com.expiry_tracker.expiry_tracker`. Compilation succeeded after plugin metadata regeneration. apksigner verifies APK v2 signing with the same public certificate as the prior signed1.0.4+5 release.

APK SHA-256: `8409dc5f405320f9f758f5fbe820ee4ff9f5b61c0cfab85aaba793fc5b33a8f3`.

Signing-certificate SHA-256: `cfc76ffdc03926a810e27c23a2584df743b8e4476ec3ae3bd52ca772f59cc165`.

The adjacent APK `.sha256`, final backend `.sha256` and external `release-manifest.json` are the distribution-review fingerprints. The deliberately marked `STALE-1.0.4-5-copy-NOT-A-RELEASE.apk` is a quarantined copy of an earlier output from the failed first build and is **not** a release artifact. Do not select files by directory recency or rename an old APK as a new release. No APK has been installed or uploaded.
