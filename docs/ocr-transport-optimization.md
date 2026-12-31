# StoreFlow OCR transport optimization — 2026-12-31

Status: implemented locally; production deployment is **not authorized and has not occurred**. OCR engine, models, Parser V3, catalog data and production configuration were not changed. The 10–15 second mobile target remains unverified.

**2026-12-31 production preflight update:** the read-only audit at the end of this document supersedes implementation-time statements below that production was uninspected or Document3/4 could not be located. Production/source compatibility is established for the OCR routing fix. The recommendation is **NO-GO for immediate controlled backend deployment** until the remaining backup, privileged firewall-verification and validation/compatibility gates described there are closed. No deployment authorization was granted.

**Latest gate-closure update:** the final section records subsequent local compatibility corrections, filesystem-observed spill cleanup tests, provisional client dimension protection and actual Dart-generated reference images. It supersedes the earlier open local compatibility/cleanup findings. Privileged operator checks, backup/rehearsal and deployment authorization remain open; real OCR and physical-device validation have not been performed.

**Latest controlled real-engine validation:** six authorized requests are now complete; see the final section. **NO-GO for the current Dart2400px/quality85 implementation:** Document4 reproducibly loses requested quantity6 on product row6 (null instead of6), increasing requires_review from false to true. Document3's critical fields match. No parameters, production code/configuration or services were changed. Earlier statements that real OCR was not run describe the preceding phases; physical-device/mobile-network tests remain unperformed.

**Latest compression investigation:** experimental C (2400px/quality85/average) and D (2400px/quality90/linear) preserve all required critical fields on Document3/4 in three runs each. C is the smallest fully validated candidate; B fails a protected raw-expiry evidence field. See the final investigation section for22 new requests, root-cause evidence, full matrix and limitations. Application defaults remain failing A; production deployment remains unauthorized.

**Latest candidate-selection update:** C remains preferable to D on the saved two-reference correctness/payload/performance evidence. One additional37-row document held out from compression selection was checked against independent source transcription: one unflagged article-code error and five incomplete raw-placeholder cells prevent final production compression acceptance. This input was previously used in wider OCR development; it is not globally unseen. See the final section. Defaults and transport remain unchanged; deployment remains unauthorized.

**Latest final adjudication:** paired repeat checks reproduce the wrong article code with both original and C, establishing an existing OCR defect. Catalog lookup finds printed936 once and recognized938 zero times. However, row30 retains protected `1 1` in both original runs and loses one marker in both C runs: compression acceptance remains **NO-GO**. See the final section for all field comparisons and catalog risks. Defaults, engine and transport remain unchanged; deployment remains unauthorized.

**Latest transport-only release preparation:** signed Flutter1.0.5+6 is prepared with `OCR_TRANSPORT=multipart`, `OCR_COMPRESS=false`. Exact original JPEG/PNG bytes pass local SHA-256 integration checks. Strict binary PNG compatibility was corrected locally; compression remains deferred. See the final section and `docs/ocr-transport-only-release.md` for artifacts, identified pre-existing changes and operator commands. Deployment, restarts, installation and further production OCR remain unauthorized.

## Inspection report

Repository: `C:/Users/cocev/AndroidStudioProjects/expiry_tracker`, branch `bugfix/ocr-quantity-expiry-autofill`, starting HEAD `5d8dec9a0e078262d7db40dd8df11f4bb682b7cb`. No `AGENTS.md` was found in the repository or its ancestor directories. Existing Markdown documentation lives in `docs/`, Flutter unit/widget/HTTP tests in `test/`, physical-device tests in `integration_test/`, and disposable PocketBase integration tools in `backend/tool/`.

Pre-existing changes were preserved: `.gitignore`, `lib/screens/server_settings_screen.dart`, `lib/services/pocketbase_service.dart`, `pubspec.yaml`, `pubspec.lock`, `test/server_url_settings_test.dart`, `docs/shared-preferences-android-fix.md`, and the three server-settings tools. The only task additions to the already-modified pubspec files are the image dependencies and their lock entries. In particular, the existing application version, JNI and shared-preferences fixes remain.

References below are repository paths and line numbers in this implementation:

| Area | Inspected implementation and finding |
| --- | --- |
| Acquisition | `lib/services/page_capture_service.dart:13` camera and `:20` gallery use image_picker; no resizing arguments. `lib/screens/deliveries_screen.dart:37` recovers interrupted picker state. |
| Original image | `lib/services/draft_repository.dart:131` `importImage` saves the picked image under the draft, then computes SHA-256 at `:141`. Draft paths and hashes continue to reference these original bytes. |
| OCR call sites | `lib/screens/delivery_editor_screen.dart:225` `_recognize`, invoked for initial OCR and per-page retry. `lib/services/ocr_service.dart:3` defines the unchanged injectable `OcrEngine`. There is one runtime server OCR implementation. |
| Client | `lib/services/ocr_pipeline.dart:14` `ServerOcrEngine`; existing `PocketBaseService.pb` retains base URL, employee authentication and HTTP session behavior. Before this change it read the whole photo, Base64-encoded it, and sent JSON. |
| HTTP dependencies | `pubspec.yaml:37` PocketBase SDK 0.25.2 and http 1.6.0; SDK `Client.send` accepts `files`, supplies Authorization, creates multipart boundaries, adds `@jsonPayload`, and decodes JSON internally. It offers no request cancellation API. |
| Route | `backend/catalog_v3/pb_hooks/ocr_v3.pb.js:2`; `POST /api/store/ocr/recognize`; `:5` retains `$apis.requireAuth('employees')` and `$apis.bodyLimit(12587008)`. Route file is unchanged. |
| Proxy | `backend/catalog_v3/pb_hooks/lib/paddle_proxy.js:17` `recognize`; `:3` legacy `decode`. Runtime-confirmed multipart APIs are `request.parseMultipartForm`, `request.multipartForm`, `$filesystem.fileFromMultipart`, `file.reader.open`, bounded `toBytes`, native `FormData`, and `$http.send`. These are PocketBase APIs, not browser/Node implementations. |
| Roles | Proxy `:29` reloads the employee record; employee, manager and admin are allowed. Middleware authentication precedes the handler; unauthorized requests cannot acquire its lock. |
| Atomic slot | Proxy `:23`, `:58`, `:100`: same `store.paddle.ocr.slot`, mutex-protected `Store.setFunc(old => old || token)`, ownership check, and ownership-checked release in `finally`. Both transports share it. A losing request cannot clear the winner's slot. |
| Parsing/business rules | `lib/services/paddle_document_adapter.dart:46` `parse`, `:60` uses requested_quantity; `:64` validates expiry; original full product JSON remains at `:93`. No adapter/matching/review policy changes. `lib/screens/delivery_editor_screen.dart:274` retains `_prepareIdentity`, catalog matching and evidence application. Existing requires_review values remain in the unchanged response and saved original product JSON. |
| Attachments | `lib/services/delivery_finalization_service.dart:158` hashes original photo; `:242` verifies it and `:255` uploads original `photo`. Compression does not replace these files or hashes. |
| Existing upstream contract | `test/fixtures/paddle/ocr_api.py:36`: multipart `image`, no other required parameters; `:49` fully decodes with OpenCV before OCR; `:32` nonblocking lock; `:76` releases it. This is a historical supplied fixture, not proof of today's Ubuntu code. It was not executed or modified. |

The repository pins PocketBase **0.40.4**, confirmed by downloading its official Windows release with the existing checksum-verifying tool and executing `--version`. SHA-256: `81c30964508fa7df15fe4571a6ee39e059859c566dad03ebf181aebe07366c3e`. Generated runtime declarations are under `build/backend-v2/runs/<run>/pb_data/types.d.ts`: `toBytes` around line 209, filesystem APIs 5607–5674, `parseMultipartForm` 20829, multipart form 23557. Actual JSVM execution tests the APIs used here. The installed **production** PocketBase version has not been inspected.

Operational mismatch: the starting repository hardcoded and gated the loopback URL `http://127.0.0.1:8765/ocr`, whereas the supplied current production context uses `http://100.97.247.4:8765/ocr`. The local change reads `STORE_OCR_URL`, permits only those two exact server-controlled URLs, and forwards to the selected value. `STORE_OCR_PROVIDER=paddle-v5` remains required. Other values fail with `503 paddle_not_configured`; clients cannot supply an upstream address. Live hooks/configuration must be compared before deployment; this repository cannot be assumed byte-identical to production.

## Limits, timeouts and validation

| Layer | Limit / timeout | Verification |
| --- | --- | --- |
| Flutter | Original and derived image <= 9 MiB = 9,437,184 bytes; existing HTTP timeout 205 seconds | Local source and tests |
| Caddy | Active body limits, read/write and upstream timeouts unknown | No live Caddy configuration available; no changes made |
| PocketBase route | 12 MiB + 4096 = 12,587,008 bytes for entire request | Unchanged source; HTTP 413 checked with an oversized Content-Length |
| Legacy proxy | Base64 <= 12,582,912 characters, decoded image <= 9,437,184 bytes | Source and real JSVM tests |
| Multipart proxy | Exactly one JPEG `image`, <= 9,437,184 bytes; 1 MiB parser memory threshold | Real JSVM tests. Memory threshold spills file parts to temporary disk; it is not an increased upload limit. |
| PocketBase → OCR | 195 seconds | Unchanged production source; disposable test copy uses 1 second to exercise actual timeout recovery |
| Historical Flask fixture | Entire body <= 10 MiB = 10,485,760 bytes; subprocess 180 seconds | `ocr_api.py:15`, `:56`; current Ubuntu limits/timeouts unverified |
| Response | status=ok, engine=`PaddleOCR PP-OCRv5`, <=500 products; response <=1,048,576 bytes checked after reading | Existing contract retained |

The binary 9 MiB limit leaves multipart overhead below the historical upstream 10 MiB body cap. No layer's upload limit was increased. Legacy JSON retains its expansion allowance.

Multipart rejects missing/empty images, duplicate image parts, other file fields, unexpected value fields, malformed structure, non-JPEG MIME, wrong extension, non-image signatures, oversized files and bodies. Only `.jpg`/`.jpeg` with `image/jpeg` and JPEG signature are accepted on this new path. Legacy JSON still accepts its existing JPEG/PNG signatures. PocketBase SDK 0.25.2 always emits an empty `@jsonPayload` form value: the endpoint permits exactly one such value equal to `{}`; arbitrary JSON or repeated values are rejected. Standalone multipart clients may omit it.

**A signature is a precheck, not full image validation.** JSVM has no exposed image decoder. Full decode remains the existing upstream validation responsibility, with its HTTP 400 mapped back unchanged. The mock tests establish forwarding/error behavior; they do not prove that the current Ubuntu service rejects every corrupt JPEG or oversized decoded dimension. Verifying full decode and dimension safeguards on the actual upstream is a production-readiness blocker. This task does not change the engine/Parser V3 or invent an unsupported JSVM decoder.

Proxy errors retain `{ "code": "..." }`: invalid input 400, unsupported image 415, file/body too large 413, forbidden role 403, busy 429; middleware supplies its existing 401 schema. Upstream 400/413/429/504 retain their status, other unsuccessful upstream statuses map to 503, connection/proxy timeout maps to 503, and invalid success JSON maps to 502. Success JSON is returned unchanged. `$http.send` buffers the multipart body and response internally; there is no claim of end-to-end streaming or a pre-read response-size cap.

## Client implementation and image lifecycle

`lib/services/ocr_image_preprocessor.dart:8` centralizes long edge **2400**, JPEG quality **85**, and the existing 9 MiB byte limit. `prepareOcrImage` at `:34` runs decoding, orientation, linear interpolation, encoding, output-header verification and temporary-file creation in `Isolate.run`. Only paths/small metadata cross the isolate boundary. There is no separate full-resolution orientation copy when a large image is resized. All EXIF orientations 2–8, including mirrored variants, are applied; output EXIF is cleared. Images are never enlarged. Tests decode the actual resulting JPEG and inspect dimensions and orientation, rather than trusting configuration alone.

Added `image: 4.15.1` is pure Dart, supports Android/iOS, requires Dart ^3.0.0 (project uses ^3.13.4), and avoids adding native plugin/platform registrations. Its `archive: 4.8.3` and `posix: 6.5.4` are new transitive lock entries. `http_parser: 4.1.2` was already present transitively and is now explicit for `MediaType`. Versions are pinned in the application manifest/lock; future upgrades need orientation, pixel and OCR regression checks. Package documentation: [image](https://pub.dev/packages/image), [PocketBase routing/upload APIs](https://pocketbase.io/docs/js-routing/). API compatibility was additionally tested in the pinned local runtime.

No grayscale, thresholding, sharpening or contrast enhancement was added. Invalid/unsupported inputs fail with a visible FormatException; there is **no silent original-image fallback**. HEIC is not decoded by this implementation; iOS JPEG/PNG handling remains compatible, but actual picker/HEIC behavior and device memory/frame performance require iOS validation on macOS/device hardware.

Each request gets an exclusive system temporary directory `storeflow-ocr-*` with `document.jpg`. The SDK streams that file into its generated multipart request without a client-side readAsBytes/Base64 conversion on the default path. Original draft files stay available for preview, hashing, staging and original-image attachment. Derived files are removed after the underlying SDK request completes, including HTTP errors. A UI timeout does not cancel the SDK Future, so cleanup waits for that Future to settle; this prevents deleting an open upload. A crash or never-settling request can leave an OS-cache temporary file; no broad deletion of user photographs is performed. Cleanup failures log only a fixed diagnostic message.

Centralized build-time selectors in `ServerOcrEngine` follow the existing `String.fromEnvironment` configuration convention:

| Configuration | Defines |
| --- | --- |
| A: original / legacy | `--dart-define=OCR_TRANSPORT=legacy --dart-define=OCR_COMPRESS=false` |
| B: original / multipart | `--dart-define=OCR_TRANSPORT=multipart --dart-define=OCR_COMPRESS=false` |
| C: compressed / legacy | `--dart-define=OCR_TRANSPORT=legacy --dart-define=OCR_COMPRESS=true` |
| D: compressed / multipart (default) | `--dart-define=OCR_TRANSPORT=multipart --dart-define=OCR_COMPRESS=true` |

These are build-time controls, not a remote switch for already-installed clients. No automatic retry or transport fallback was added. Legacy encoding also runs in a worker isolate. Original/multipart comparison mode is intended for the JPEG reference inputs; normal operation always creates a normalized JPEG.

## Request and response examples

Both examples use the **same authenticated StoreFlow endpoint**. Add the normal employee session credential through the existing client; no credential is included here. Do not send these examples to production without separate authorization.

Legacy request:

```http
POST /api/store/ocr/recognize
Content-Type: application/json
X-OCR-Correlation-ID: 0123456789abcdef0123456789abcdef

{"image_base64":"<Base64 JPEG or PNG bytes>"}
```

Binary request (the HTTP library generates the actual boundary):

```http
POST /api/store/ocr/recognize
Content-Type: multipart/form-data; boundary=example-boundary
X-OCR-Correlation-ID: 0123456789abcdef0123456789abcdef

--example-boundary
Content-Disposition: form-data; name="image"; filename="document.jpg"
Content-Type: image/jpeg

<binary JPEG bytes>
--example-boundary--
```

There are no required non-image business parameters in the inspected route/upstream contract. The response schema is the existing complete JSON object, including status, engine, products, raw_text and processing_seconds where supplied. Every product and extra field is preserved; no performance keys are inserted into business JSON.

## Timing definitions and measurement limits

Client logs use `storeflow.ocr` with an opaque 32-hex correlation ID, propagated through `X-OCR-Correlation-ID`. `OcrTiming` (`lib/services/ocr_timing.dart:6`) uses monotonic `Stopwatch`; logs contain dimensions, sizes, durations and statuses, never paths, filenames, tokens, images, Base64, full requests or OCR business data.

* `compression_us`: worker read/decode/orientation/resize/JPEG encode/output checks/write; excludes isolate startup/return.
* `base64_encode_us`: legacy worker file read/encoding plus isolate round trip; `base64_bytes` is encoded image size, excluding the JSON envelope.
* `http_round_trip_including_json_us`: SDK send through receipt and internal JSON decode (or observed timeout/failure). **Not upload time.** Independent SDK JSON-decoding duration is unavailable without changing the existing SDK abstraction.
* `response_adapter_us`: existing response adapter, page evidence and draft product preparation, including catalog identity application.
* `products_displayed.elapsed_us`: per-page OCR start before preprocessing through the first frame scheduled after draft save. This includes request and adapter intervals and is the observed page end-to-end duration. It excludes camera interaction and earlier picker import. If the screen is disposed, no display event is claimed.

PocketBase logs use `Date.now()` wall milliseconds (`clock=wall_ms`) because this JSVM exposes no monotonic timer. `request_parse_ms`, legacy-only `base64_decode_ms`, `signature_validation_ms`, `upstream_form_setup_ms`, `upstream_http_including_multipart_ms`, `handler_ms`, status and input_bytes are logged. SDK form setup is separate from Go multipart serialization, which occurs **inside** `$http.send` and is inseparable from that HTTP interval in this API. Handler time begins after authentication/body-limit middleware and excludes some pre-handler processing, network upload and response delivery. The optional numeric upstream processing_seconds is forwarded as supplied metadata; a fixed fixture value in tests is not a measured engine run.

Do not sum overlapping durations, call round trips upload durations, or subtract unsynchronized machine timestamps. Wall-clock changes can distort server intervals. Pure upload time, middleware parsing time, internal Go serialization-only time, separate SDK JSON decode and current OCR execution timing remain unavailable as isolated observables.

## Baseline and local performance

The supplied production observations (about 45 seconds total, 5.6–7 seconds OCR, 7.61/8.20 MiB photos and Document3/4 compression equivalence) are **user-provided historical context**, not measurements made here. A complete pre-change production baseline cannot be established without deployment authorization. Before functional proxy edits, the existing OCR tests passed (16 Flutter tests; six proxy scenario groups after fixing the local fixture-port collision). No complete per-stage timing existed in that baseline.

`tool/benchmark_ocr_preprocessing.dart` measures the authorized repository fixture `test/fixtures/oneplus6/document.jpg`, not Document3 or Document4:

| Observation | Actual local result |
| --- | --- |
| Original | 2264 × 3152; 1,721,406 bytes |
| Original Base64 | 2,295,208 bytes; one desktop file-read + encoding sample 7.551 ms |
| Compressed JPEG | 1724 × 2400; 676,593 bytes (about 61% smaller) |
| Cold preprocessing worker / isolate round trip | 513.553 / 514.916 ms |
| Five warm workers | 396.656–436.727 ms; median 408.522 ms; average 413.254 ms |

The original JPEG is decoded at its full resolution. The new image package and linear resize may differ from the earlier experiment's tooling; field equivalence still requires real OCR tests. Desktop timings are not phone estimates.

The reproducible four-way local transport measurement lives in `build/backend-v3/ocr-proxy-report.json`, key `local_prepare_and_http_round_trips`. It includes Python request preparation, legacy encoding or multipart assembly, local HTTP, PocketBase parsing/validation/serialization, mock-upstream round trip and response JSON decode. It excludes preprocessing, actual OCR and UI. Five warm successful runs per configuration compare the **entire** response object, with no normalization. No p95 is reported with n=5. These loopback results cannot explain all of the observed production 45 seconds or establish the mobile target.

| Configuration | Image bytes | Local median ms | Average ms | Observed range ms |
| --- | ---: | ---: | ---: | ---: |
| A original + legacy | 1,721,406 | 1589.152 | 1641.559 | 1560.152–1744.084 |
| B original + multipart | 1,721,406 | 58.775 | 64.115 | 48.607–87.136 |
| C compressed + legacy | 676,593 | 654.267 | 669.440 | 615.411–778.181 |
| D compressed + multipart | 676,593 | 19.276 | 26.021 | 18.081–39.958 |

For example, one instrumented 1,721,406-byte legacy request spent 1438 ms in the JS decoder, 91 ms setting up the file/form and 44 ms in the upstream interval, with 1581 ms total handler time. That is a local Windows sample from an earlier test run, not a production baseline. Binary decoding is bypassed entirely in the new path. No inference is made that this accounts for the missing production time.

## Test execution and artifacts

| Check | Actual result |
| --- | --- |
| Pre-change focused Flutter OCR suite | 16 passed, 0 failed |
| Final full Flutter run | 229 passed, 4 skipped, 0 failed; skipped live SDK cases ran separately below |
| Final focused OCR HTTP/parser/widget run after display-timing adjustment | 18 passed, 0 failed |
| Compression suite, including independent EXIF pixel expectations | 13 passed, 0 failed |
| Legacy + compressed selector | 14 passed, 0 failed |
| Legacy + original selector | 12 passed, 2 inapplicable compression tests skipped, 0 failed |
| Multipart + original selector | 12 passed, 2 inapplicable compression tests skipped, 0 failed |
| Real PocketBase V2 scenarios | 20 passed, 0 failed |
| Real PocketBase catalog scenarios | 12 passed, 0 failed |
| Delivery/catalog scenarios | 10 passed, 0 failed |
| Confirmed-finalization console groups | 6 passed, 0 failed |
| OCR proxy scenario groups | 11 passed, 0 failed; includes the 20 successful A/B/C/D warm requests |
| Live SDK cases against disposable backend | 4 passed, 0 failed |
| Flutter static analysis | No issues |
| Android debug build | Successful, not installed |

Scenario groups contain multiple assertions; they are not counted as individually enumerated unit tests. Early diagnostic runs failed on the fixed-port collision, multipart SDK envelope mismatch and Windows early-rejection socket behavior, all corrected before the final passing runs. Current upstream full-decode checks, real-engine document comparisons, physical-phone and iOS checks remain **unexecuted**, not passed.

Reproduce locally, from repository root (no production endpoints or credentials):

```powershell
powershell -NoProfile -File backend/tool/fetch_runtime.ps1
flutter pub get
dart run tool/benchmark_ocr_preprocessing.dart
python backend/tool/test_backend.py --binary build/backend-v2/downloads/windows_amd64/bin/pocketbase.exe --catalog --flutter
flutter analyze --no-pub
flutter test --no-pub
flutter test --no-pub test/paddle_http_test.dart --dart-define=OCR_TRANSPORT=legacy
flutter test --no-pub test/paddle_http_test.dart --dart-define=OCR_TRANSPORT=legacy --dart-define=OCR_COMPRESS=false
flutter test --no-pub test/paddle_http_test.dart --dart-define=OCR_COMPRESS=false
flutter build apk --debug --no-pub
python backend/tool/package_paddle_proxy.py
```

The harness uses a fresh synthetic SQLite database and random localhost HTTP ports. A pre-existing service answered on fixed loopback port 8765 during the first baseline attempt, returning 503 without reaching the mock. The harness now rewrites only the disposable hook copy to a random port. It also reduces only that copy's upstream timeout to one second; shipped source stays at 195. On Windows, early auth/body-limit rejection can reset a socket while urllib is still writing a large body: auth tests use tiny bodies, and the request-body cap test sends an oversized Content-Length header without the rejected body. These are recorded test techniques, not changes to production middleware or retry behavior.

Automated coverage includes actual JPEG output dimensions (portrait 3468×4624→1800×2400, landscape reverse, smaller and exact-limit images), all seven non-normal EXIF orientations with pixel checks, corrupt inputs, original preservation, unique repeated temporary files, cleanup on success/error and after delayed SDK completion, and timer progress on the UI isolate during preprocessing. It verifies authenticated binary client requests, the existing error messages/timeouts, legacy selector, forwarded byte equivalence, exact 9 MiB image boundaries, malformed/excessive multipart parts, wrong MIME/extension/signature, all allowed roles and a forbidden role, missing/invalid authentication, shared-slot contention in both directions, connection failure, actual reduced proxy timeout, upstream error statuses, malformed response and successful recovery. The mock byte comparison uses synthetic padding for size-boundary requests; this tests transport limits, not validity of every padded image.

Available artifact paths (generated under ignored `build/`):

* `build/ocr-transport/preprocessing.json`, `compressed.jpg`, `flutter-tests.log`, three transport-selector logs and `android-build.log`.
* `build/backend-v2/transport-test.log`, `latest-report.json`, disposable run `server.log` timing events.
* `build/backend-v3/ocr-proxy-report.json`, `latest-report.json`, `delivery-catalog-report.json`.
* `build/app/outputs/flutter-apk/app-debug.apk` — local build, **not installed**.

OCR result equivalence: for the original JPEG, legacy and multipart forwarded identical bytes; the compressed JPEG similarly forwarded identically through both transports. A/B/C/D all returned the full supplied 37-row fixture unchanged, so article codes, requested quantities, names, expiry dates, batch values, review flags and all remaining fields compared equal in the mock. This proves response/transport preservation, **not** compressed-image OCR accuracy. Existing parser/catalog/UI tests also pass with their existing real response fixture.

Document3/4 source images and original field-level baseline artifacts were not found in the repository. Their expected 41/409/2 and 43/2082/5 product/quantity/review aggregates, combined 84/2491/7, remain supplied acceptance criteria only. No known-document field-level regression, unseen-document OCR run or manual source-document verification was performed. Matching mock responses is not a substitute.

## Deployment preparation — do not execute without authorization

1. Compare live `/home/user/pocketbase/pb_hooks/ocr_v3.pb.js` and `/home/user/pocketbase/pb_hooks/lib/paddle_proxy.js` against this release. Record `/home/user/pocketbase/pocketbase --version`, hook hashes, effective OCR provider/URL, service unit/drop-in precedence, Caddy route/body/timeouts and current Ubuntu validation/limits. Keep configuration containing secrets private. Resolve the repository/live mismatch and verify JSVM compatibility before proceeding.
2. Record current app version/signing/build configuration and retain a tested legacy-capable client artifact. The selector requires a new build/install through the approved release workflow; it cannot switch an installed app remotely.
3. During an authorized maintenance window, back up exact active hooks and affected service configuration into an access-restricted directory, verifying SHA-256. Existing `docs/paddleocr-integration.md` gives the historical full offline PocketBase backup procedure. Verify current unit names/paths before using it. Do not restore an old database as an automatic code rollback.
4. Build the OCR-only local archive with the command above. The packager verifies that the passed proxy report hashes match current source and packages only two production hooks, this README and SHA256SUMS. No test hooks, port/timeout substitutions, databases, fixtures, OCR engine or migrations enter it. Stage outside the active hooks directory and verify `sha256sum -c SHA256SUMS` after transfer, once transfer is authorized.
5. Deploy the dual-format backend first under separate authorization. Preserve current OCR routing, middleware, concurrency limit, Caddy, Tailscale and firewall. Do not run historical migrations or replace the engine. Verify old released clients with legacy JSON, then an explicitly authorized multipart test request, error/role/size cases, full upstream decode and mixed-format contention.
6. Only after backend acceptance, release the normally signed Flutter client. Test original attachments and physical mobile-network performance; retain legacy support throughout the compatibility period.

No files were copied to OnePlus/Ubuntu, no production processes restarted, no Caddy/Tailscale/firewall/env changes made, no mobile application replaced, and no push/merge performed.

## Independent rollback procedures — plan only

Triggers: critical-field, review-policy, auth/role, size-limit, lock, response-contract regressions; persistent client errors; significant slowdown or production instability. Keep transport and OCR-server rollback independent.

**Flutter:** restore an approved previous signed release or build the current source with `--dart-define=OCR_TRANSPORT=legacy`. Add `--dart-define=OCR_COMPRESS=false` to restore original-image input as well. Choose an approved increasing build number/signing configuration when installing over an existing Android release. Retain draft data; do not uninstall/clear storage. Verify this client against the dual-format backend before contemplating backend rollback.

**PocketBase:** before removing multipart support, ensure every active new client has a verified legacy-capable release. Otherwise retain the dual-format backend and roll back only the client/compression first. With separately approved maintenance and verified `pocketbase.service`, the following commands restore exact prior **code only** from the operator's recorded backup; they have not been executed:

```sh
# backup_dir must be the exact verified backup selected by the operator.
test -s "$backup_dir/pocketbase/pb_hooks/ocr_v3.pb.js" || exit 1
test -s "$backup_dir/pocketbase/pb_hooks/lib/paddle_proxy.js" || exit 1
sudo systemctl stop pocketbase.service
sudo cp -a "$backup_dir/pocketbase/pb_hooks/ocr_v3.pb.js" /home/user/pocketbase/pb_hooks/ocr_v3.pb.js
sudo cp -a "$backup_dir/pocketbase/pb_hooks/lib/paddle_proxy.js" /home/user/pocketbase/pb_hooks/lib/paddle_proxy.js
sha256sum "$backup_dir/pocketbase/pb_hooks/ocr_v3.pb.js" /home/user/pocketbase/pb_hooks/ocr_v3.pb.js
sha256sum "$backup_dir/pocketbase/pb_hooks/lib/paddle_proxy.js" /home/user/pocketbase/pb_hooks/lib/paddle_proxy.js
sudo systemctl start pocketbase.service
sudo systemctl is-active pocketbase.service
```

If the live filenames/registration differ, this command block is blocked until the exact pre-deployment paths are recorded. Restore only affected configuration from the matching backup if configuration was actually changed. Do not restore pb_data or unrelated hooks. A restored repository-era proxy only permits loopback; a current live backup may have a different verified implementation.

**Ubuntu → retained OnePlus OCR:** this implementation honors the effective `STORE_OCR_URL` value and permits exactly `http://127.0.0.1:8765/ocr` or `http://100.97.247.4:8765/ocr`. The historical config path is `/etc/systemd/system/pocketbase.service.d/95-store-paddle.conf`; later drop-ins/other environment sources may override it. The operator must first verify effective precedence and the retained OnePlus health endpoint. Under separate approval, restore the verified OCR environment source or set the effective URL to loopback, retain `STORE_OCR_PROVIDER=paddle-v5`, then `sudo systemctl daemon-reload` and `sudo systemctl restart pocketbase.service`. Verify with an approved test image. Current production precedence/legacy service health are uninspected, so an unconditional working configuration-edit command cannot be supplied honestly. Do not change the OCR engine, Ubuntu firewall or transport as part of this routing rollback.

## Physical phone acceptance procedure — pending deployment authorization

Use the actual StoreFlow phone outside the home network, home Wi-Fi disabled, through mobile internet and the existing StoreFlow backend. Record device/OS/app build, cellular operator/radio/signal and relevant VPN/network conditions where available; do not log credentials or document contents. Use authorized test documents without finalizing real inventory.

Run A/B/C/D from the selector table, using the same source bytes for transport-only comparisons. Record one cold run separately, then at least five successful warm runs per configuration under comparable conditions, alternating configurations when possible. Record failures separately rather than dropping them. Use each correlation ID to join client/proxy metadata, not wall-clock subtraction. Capture original/derived dimensions and bytes, compression, preparation, observed HTTP round trip, handler and upstream interval, existing actual OCR time, adapter and products-displayed total. Actual wire bytes/upload-only time need a separately verified network trace; do not relabel round-trip time.

Report median, average and min/max, omit p95 for five samples. Compare full per-product fields against the actual originals, especially article code, requested quantity, expiry date, batch, requires_review and confirmed catalog names; normalize only identified nondeterministic metadata and list every normalization. Verify original-photo attachment hashes, loading/error states, repeated requests, mixed-format contention and recovery. Manually check unseen documents with varied light/angles/density/small fonts and batch/date formats.

Acceptance: typical 10–15 second total under comparable mobile conditions; about 0.8–1.2 MiB for supplied reference images (not a universal size cap); no critical-field, auth, role, lock or response regressions. None of these real-phone/real-engine acceptance results are claimed by the local tests.

## Remaining blockers and deliverable status

**Implemented:** worker-isolate JPEG preprocessing, authenticated binary uploads, legacy selector/compatibility, shared atomic proxy path, structured correlation/timings, local regression tools, current documentation and release-packaging preparation.

**Tested/verified locally:** output bytes/dimensions/orientations; original preservation and normal/error/timeout cleanup; transport and response equivalence using contract fixtures; unchanged source limits and lock ownership across JSVMs; local Android compilation. iOS compilation and physical-device frame/memory behavior remain pending.

**Blocked/pending:** installed production version/hooks/config, current upstream full-decode/dimension guarantees, active Caddy limits/timeouts, real-engine Document3/4 and unseen-image comparisons, original-image baselines, production before/after timings, physical mobile network and iOS validation, verified production backup/config precedence and deployment authorization. These prevent declaring production readiness or the complete real-device definition of done.

Task-owned modified files: `backend/catalog_v3/pb_hooks/lib/paddle_proxy.js`, `backend/tool/test_backend.py`, `backend/tool/test_ocr_proxy.py`, `backend/tool/package_paddle_proxy.py`, `lib/services/ocr_pipeline.dart`, `lib/screens/delivery_editor_screen.dart`, `pubspec.yaml`, `pubspec.lock`, `test/paddle_http_test.dart`. Added: `lib/services/ocr_image_preprocessor.dart`, `lib/services/ocr_timing.dart`, `test/ocr_image_preprocessor_test.dart`, `tool/benchmark_ocr_preprocessing.dart`, this document. The route and all engine/parser sources remain unchanged. The working tree includes the pre-existing unrelated changes listed above; no commit/push was made.

Git diff summary: 9 touched tracked files, 472 insertions / 63 deletions against HEAD, plus the 5 new files listed above. The raw tracked diff includes the pre-existing edits in pubspec.yaml/lock, which were preserved; it excludes all new untracked files. Unrelated pre-existing settings changes are outside that task-file stat. `git diff --check` passes.

## Read-only production preflight audit — 2026-12-31

### Scope and outcome

Inspected OnePlus over existing key-based SSH as `user@100.126.114.79`, and Ubuntu as the owner-supplied `fynraeth@100.97.247.4`. All remote commands read source, configuration, selected process metadata, package metadata or existing artifacts. No OCR/health HTTP requests, uploads, installs, service restarts/reloads, configuration changes, firewall changes or model/parser execution were performed. Only this local document and ignored local audit evidence under `build/ocr-preflight/` were written. Application/backend implementation files were not changed by this audit.

**Compatibility finding:** the production routing fix is preserved by the candidate. No additional production-only OCR-hook fix was found that the candidate would remove. This is a source comparison, not a production execution test of the new endpoint.

**Recommendation: NO-GO for deployment now.** The current routing backup archive cannot be inspected with the available privileges; live nftables rules cannot be read; native multipart cleanup has source-level assurance but no filesystem-observed error/timeout acceptance check; and malformed-JSON error-contract differences need explicit resolution or acceptance. The old archive must not be assumed to restore today's Ubuntu routing. The Flutter release additionally needs Android memory validation and OCR comparison of the actual Dart-generated JPEGs, rather than the earlier compression experiment's outputs. Deployment also remains explicitly unauthorized.

### OnePlus: verified active backend and environment precedence

* Installed executable `/home/user/pocketbase/pocketbase`: **PocketBase 0.40.4**, Go build string **go1.27.1**. This matches the version used for local JSVM integration tests.
* Active unit `/etc/systemd/system/pocketbase.service`: `User=user` at line 8; working directory `/home/user/pocketbase` at line 9. The base ExecStart at line 10 is overridden by `/etc/systemd/system/pocketbase.service.d/storeflow-catalog.conf:4–5`; effective command is `/home/user/pocketbase/pocketbase serve --http=0.0.0.0:8090 --automigrate=false`.
* Loaded drop-ins in precedence order are `95-store-paddle.conf`, `storeflow-catalog.conf`, then `v2.conf`, all under `/etc/systemd/system/pocketbase.service.d/`. Only `95-store-paddle.conf:2–3` defines OCR provider/URL; later files do not override these two values. No EnvironmentFile is configured in the inspected unit/drop-ins. Unrelated environment values were not printed.
* Both systemd's resolved Environment and the running process's `/proc/<pid>/environ` agree: `STORE_OCR_PROVIDER=paddle-v5`, `STORE_OCR_URL=http://100.97.247.4:8765/ocr`.
* PocketBase remained active with PID **1656622**, start time **2026-12-31 10:34:50 EET**, at both inspection checkpoints.
* Only `/home/user/pocketbase/pb_hooks/ocr_v3.pb.js:2` registers the OCR route. It retains employee auth and a **12,587,008-byte** body limit at line 5. No OnServe/read/write-timeout override was found in active hook sources.
* Production `/home/user/pocketbase/pb_hooks/lib/paddle_proxy.js:24–25` reloads the employee record and permits employee/manager/admin. Lines 26–28 accept only `image_base64` body data and cap its encoded length at 12,582,912; line 36 caps decoded bytes at **9,437,184**. Lines 37–39 perform JPEG/PNG signature checks.
* The current atomic slot is `store.paddle.ocr.slot` at production proxy line 29. Lines 31–32 use mutex-protected setFunc and ownership verification; lines 52–53 release only the owning token in finally. There is one upstream request at a time; the lock has no TTL/lease and remains held until that handler settles.
* Production proxy line 43 uses the configured allowlisted URL with **195-second** timeout. Lines 45–50 preserve upstream 400/413/429/504, map other upstream failures to 503, and reject invalid success JSON with 502. Existing success JSON passes through unchanged.
* Pinned PocketBase 0.40.4 `apis/serve.go:145–154` sets HTTP read/write timeouts to **300 seconds** and header-read timeout to **60 seconds**. These are server I/O defaults, not OCR engine deadlines; no inspected local hook changes them. Unit start/stop timeouts are 90 seconds and are separate from HTTP request timeouts.

### Three-way hook comparison

A is Git HEAD `5d8dec9a0e078262d7db40dd8df11f4bb682b7cb`, before this optimization. B is the active OnePlus source. C is the current local working source. Byte-exact copies and hashes are recorded in `build/ocr-preflight/source-fingerprints.json`; readable normalized diffs were also inspected. Raw route-file differences between Git A and B/C are line endings only.

| File/version | SHA-256 |
| --- | --- |
| A `backend/catalog_v3/pb_hooks/lib/paddle_proxy.js` (Git object) | `5d56935c7268e346d185019f407f075f00e16f6a537bffea84104c6c440fdfa6` |
| B `/home/user/pocketbase/pb_hooks/lib/paddle_proxy.js` | `866431f0fc9a7a00e97f26eb4f1c88dc1ea4286cc41d2eb1e68dc114c253c84c` |
| C `backend/catalog_v3/pb_hooks/lib/paddle_proxy.js` | `1a771ba605cffaab55154ba80ad80e0785ea36ccfadfc0d71714494922ddc26c` |
| A route, Git LF object | `5134b3a828cd88d7edc3d7ee76269c1765af3d753a478d920a6fcd17c91837ca` |
| B route and C working-tree route, byte-identical | `bda44ae94326908bd1632f669bc655c8f648cb086960a3bcaf1ce4c7fce2db4c` |

**Every meaningful A → B hook change:** A proxy line 18 requires the loopback URL and line 38 hardcodes it when forwarding. B lines 18–23 introduce the exact loopback/Ubuntu allowlist and validate the provider; B line 43 forwards to the selected `STORE_OCR_URL`. Authentication, roles, input/response validation, byte limits, status mapping, lock and timeout otherwise match A. There is no functional route-file difference.

**Every meaningful B → C hook change:**

| Behavior | B production reference | C repository reference / assessment |
| --- | --- | --- |
| OCR destination | Proxy 18–23, 43 | Proxy 25–27, 87: same two exact URLs and provider gate; current Ubuntu destination preserved |
| Correlation/timings | None in proxy | 18–22, 57, 64–89, 96–102: adds bounded-ID handling, numeric timings/status and an upstream correlation header; no business-body logging |
| Input formats | 26–28: requestInfo/body/Base64 | 30–57: explicit JSON or multipart dispatch, parse-error mapping, native uploaded-file representation; permits only the SDK's exact empty `@jsonPayload` auxiliary field |
| Multipart validation | Not supported | 36–49: one JPEG file, MIME/extension/size/structure/field validation; 71–79 bounded signature precheck; native file forwarded without Base64 |
| Legacy decoder | 3–16, 35–39 | Same decoder at 3–16; used at 63–69 only for legacy requests, with same encoded/decoded caps and JPEG/PNG signatures |
| Atomic slot | 29–33, 52–53 | 23, 58–61, 99–100: same key and atomic ownership algorithm, shared by both formats; outer finally also covers earlier returns; a losing request cannot clear another token |
| Form/HTTP | 40–44 | 81–89: same upstream `image` contract, 195 seconds; native file or legacy bytes share one forwarding pipeline |
| Response/error contract | 45–51 | 90–97: same upstream status mapping, response predicates and unchanged success object |

Compatibility details needing attention: B delegates request-body decoding to PocketBase's generic binder; C explicitly limits content types to JSON/multipart. Released inspected Flutter code sends JSON `image_base64` with application/json, so its valid requests remain compatible. Other historical form-urlencoded/Base64 callers, if any, would no longer be accepted. For malformed JSON, C's line 54 catches the binder error and returns `{code: invalid_ocr_request}`; B line 26 leaves the binder error to PocketBase's standard error handler. Thus an invalid-request error-body schema changes despite the stable successful legacy contract. This audit did not exercise these cases against production. The catch at C line 50 similarly collapses multipart parse errors to 400; oversized chunked-body errors need an explicit 413/error-contract check in isolation. No code change was made during the audit.

### Caddy and public request path

The active service is **`storeflow-caddy.service`**, not `caddy.service`. Its unit `/etc/systemd/system/storeflow-caddy.service:11` runs `/usr/sbin/caddy run --config /home/user/storeflow-proxy/Caddyfile.next --adapter caddyfile`; user/group are user at lines 8–9. Installed Caddy is **v2.11.4**. PID **259813** started 2026-11-14 01:24:40 EET; the selected config file's modification time precedes that startup. Caddy admin API is disabled (`Caddyfile.next:2`), so no live admin-config export is available; inspected service command/source are the configuration evidence.

The relevant file is `/home/user/storeflow-proxy/Caddyfile.next`, SHA-256 `0026d57a028007b76989a7f620ee3ce2207b5becc2f554d4d62082741366f775`. `/home/user/storeflow-proxy/Caddyfile` only exposes a health route and is **not** the service-selected configuration. `/etc/caddy/Caddyfile` is also not selected.

`Caddyfile.next:5–6` configures HTTP port 18081 bound to loopback. `@store_writes` at lines 28–30 explicitly allows POST `/api/store/ocr/recognize`; lines 58–60 reverse-proxy it to `127.0.0.1:8090`. Other requests fall through to 404 at lines 62–64. No request_body size directive, custom transport read/write/response timeout, or Authorization-header removal is configured in that file. The application's byte cap therefore remains the inspected PocketBase route cap, followed by its image cap and Ubuntu's 10 MiB cap; the file itself adds no explicit OCR body cap/deadline.

Read-only Tailscale Serve status confirms public HTTPS port 443 proxies to `http://127.0.0.1:18081` and **Funnel is already enabled on that 443 endpoint**. This is existing state; this audit did not enable or change it. The Flutter-to-backend public path therefore still depends on Caddy's narrow route matching plus PocketBase employee authentication. This does not expose Ubuntu OCR directly. No Caddy or Tailscale change is required for multipart on the same route.

### Ubuntu: actual running API, engine and network protections

Define the verified root **R = `/home/fynraeth/store-ocr-migration/ocr-paddle-test`**. The active unit is `/etc/systemd/system/store-ocr-warm.service`; its lines 7–10 select user/group fynraeth, working directory R, and `R/venv-openvino/bin/python R/ocr_api_warm.py`. It has `PrivateTmp=true`, `UMask=0077`, `NoNewPrivileges=true`, `KillMode=control-group`, restart-on-failure and 15-second stop timeout. MemoryMax is **infinity**. Drop-in `/etc/systemd/system/store-ocr-warm.service.d/network.conf:2–3` requires and follows the firewall service and follows tailscaled. PID **42667**, start **2026-12-31 08:44:41 UTC**, stayed unchanged during this audit.

Actual API source: **`R/ocr_api_warm.py`**, SHA-256 `8950b262d75d78620eb2545343062c8c5c1c88106ec39681af9f18c728693ccc`. This is a persistent multiprocessing worker behind Waitress, not the historical subprocess-per-request Flask fixture in the repository.

| Item | Verified source behavior |
| --- | --- |
| Request contract | `/ocr` POST at 245; `request.files.get("image")` at 257; missing file/filename ->400 at 259–260. No required non-image business fields. Upstream does not independently reject extra parts, MIME/extension mismatches or duplicate `image` parts; PocketBase must do that for the public binary path. |
| Body limits | `MAX_UPLOAD=10*1024*1024` at 20; Flask MAX_CONTENT_LENGTH at 28; Waitress max_request_body_size at 328: **10,485,760 bytes for the whole body**. |
| Full decoding | Saved to a server-generated TemporaryDirectory at 262–264. Worker executes `cv2.imread` at 105; a None decode result yields400 at 116–118. Exceptions, including decoder exceptions, reach 156–168 and yield500 (mapped to503 by PocketBase). This is an actual decode attempt, not signature-only validation; it is not a guarantee of rejecting every partially recoverable/truncated JPEG. |
| Dimensions | No application-level width/height/pixel cap before the OpenCV allocation. No OPENCV_IO_MAX_IMAGE_* overrides were found in parent/worker environment. Installed RapidOCR subsequently uses Pillow (`rapidocr/utils/load_image.py:67–75`); Pillow `PIL/Image.py:85,3580–3596` has its library decompression-bomb threshold (89,478,485 pixels warning, twice that an error), **after the preliminary OpenCV decode**. This is not a practical application memory budget. |
| Concurrency | One threading.Lock at 39; nonblocking acquire at 247–248 ->429; all entered paths release in finally at 303–304. One worker consumes the image pipe. |
| Timeout/recovery | TIMEOUT180 at 19; pipe poll at 289–291 ->504 and worker restart. stop_worker at 193–212 terminates/joins then kills/joins if needed. Disconnected worker ->500 and restart at 295–299. Worker warming ->503 at 251–255. Waitress channel_timeout210 at327 is a channel setting, not a substitute for the worker deadline. |
| Response | `jsonify(payload), status` at 301. `R/releases/20261224T004356Z-ubuntu-parser-v3/ocr_engine_integrated.py:16–17,57–82` retains status, engine, processing_seconds, detected_text_regions, product_count, products, raw_text; engine label remains `PaddleOCR PP-OCRv5`. |
| Existing timing | perf_counter inference timing 120–124 and parser timing132–143; response processing_seconds145–147 includes inference/adapter/parser but **excludes initial OpenCV validation and upload**. Detailed timing files are written only for an existing diagnostic capture. The correlation header is not consumed by this API. |
| Persistence/cleanup | TemporaryDirectory scope262–301 cleans normal success, invalid image, worker failure and timeout returns. One-shot diagnostic capture at269–282 can intentionally retain image/results when its server-local marker exists; the marker `R/../live-diagnostics/capture-next` was **absent** during this audit. No captures were triggered. |

Network binding was observed with `ss`: only **127.0.0.1:8765** and **100.97.247.4:8765**, owned by PID42667. API `before_request` at30–36 only permits remote_addr127.0.0.1 or100.126.114.79, rejecting others403.

`/etc/store-ocr/firewall.nft:1–10` defines table inet store_ocr_guard, accepts loopback8765 at5, accepts OnePlus100.126.114.79 through tailscale0 to100.97.247.4:8765 at7, then drops other8765 traffic at9. `/etc/systemd/system/store-ocr-firewall.service` loads this file with nft at8–9 and reports active/exited, Result=success, ExecMainStatus=0, startup08:21:18UTC. File mtime08:21:12UTC predates that startup. **Active kernel rules are not verified:** `sudo -n nft list table inet store_ocr_guard` was denied because a password is required. No firewall operation was attempted beyond that read. Tailnet control-plane ACLs were not inspected.

Installed package metadata: RapidOCR **3.10.0**, OpenVINO **2026.5.1**, opencv-python-headless **5.1.0.95**, Flask **3.1.3**, Waitress **3.0.2**, NumPy **2.5.5**. No packages or application modules were imported to initialize OCR; version lookup used package metadata with bytecode writing disabled.

Effective warm settings come from `ocr_api_warm.py:17–18,67–79`: **6 threads**, detector long edge **1280**, recognition batch **1**, OpenVINO for detector and recognizer. Worker environment confirms OMP_NUM_THREADS=6 and OPENBLAS_NUM_THREADS=6. `R/ocr-config.json:15` still says cpu_threads4, but the warm API overrides it with THREADS6; that stale nominal value is not the active thread count. Config selects models/det-v5.onnx, models/eslav-rec.onnx, models/eslav-dict.txt, [3,48,320] recognition shape, classification false and text score0.3. The 1536 fallback value in config is not an active automatic warm-API fallback.

The active pinned Parser V3 release is `R/releases/20261224T004356Z-ubuntu-parser-v3/`. All three files match SHA256-manifest.json: integrated adapter `3717179ef091dddfed5f0413d1696d2c38d1cbb85051d3087c5564754ca2314f`, geometric_parser.py `1f2bb409c877f181452db62528c43d4430c8d216d2db8353148748ca6ac4a6b8`, baseline/geometric_parser.py `02bc2e893aed599a5f7bbde47d0c4840f6736b5c946e2c8a1dde25bcfadb7dd2`. Review policy at geometric_parser.py409–442 checks code/duplicates, missing requested quantity, missing expiry, raw `1 1`, and missing name; nonblocking warnings are separated at414/440. No parser code was executed or changed.

Effective model fingerprints, read from disk without loading models:

| R-relative file | Bytes | SHA-256 |
| --- | ---: | --- |
| models/det-v5.onnx | 88,030,804 | `61824840edf6e74581898930b8091b1b2318f4b2705a2e8a40ad3de7ac480133` |
| models/eslav-rec.onnx | 7,870,092 | `dc6bf0e855247decce214ba6dae5bc135fa0ad725a5918a7fcfb59fad6c9cdee` |
| models/eslav-dict.txt | 1,663 | `3e95f1581557162870cacdba5af91a4c6be2890710d395b0c3c7578e7ee5e6eb` |

### Located Document3/4 and stored field baselines

The correct full-resolution phone captures are in **Ubuntu `/home/fynraeth/store-ocr-migration/live-diagnostics/`**:

| Document | Original and field-level baseline | Verified summary |
| --- | --- | --- |
| Document3 | `request-7p9uq3rx/input.jpg`; `request-7p9uq3rx/result.json` | 3468×4624;7,984,161 bytes;41 products; requested total409; review2 |
| Document4 | `request-qmjts006/input.jpg`; `request-qmjts006/result.json` | 3468×4624;8,597,171 bytes;43 products; requested total2082; review5 |

Each directory also has `input-metadata.json`, `metrics.json`, `regions.json` and `geometry.json`. Image hashes respectively are `4b6e4616a48b4879cacc34ff747eddae924f3e8007998d4f7193de36a85eb6c1` and `88d2d0ab7d2c264e18683cb0059efbaf92c4f02b04699ddb7c58df9e6512e208`; result hashes respectively are `88ad7c76eaf8d397726b522b958665bb40de3155d2e2a760a8c9901d65450078` and `8b5837e2b308021e2fe81b1469222a205199aaf5d0667887836827cf364eb4f6`. Ordered article codes match their named document3/document4 acceptance artifacts, with zero code-position differences.

Existing compression experiment files are under `/home/fynraeth/store-ocr-migration/live-diagnostics/compression-benchmark/20261231-085646/`, named `request-7p9uq3rx-2400.jpg/.json`, `request-qmjts006-2400.jpg/.json`, and corresponding `-3000` files. These were **read**, not generated or rerun, in this audit.

| Stored comparison to original phone baseline | Article/quantity/expiry/batch/review differences | Other differences, not normalized away |
| --- | --- | --- |
| Document3 2400;830,295 JPEG bytes | 0 / 0 / 0 / 0 / 0 across41 rows | name11; unit_raw12; raw_fields32 |
| Document4 2400;813,809 JPEG bytes | 0 / 0 / 0 / 0 / 0 across43 rows | name13; unit_raw11; raw_fields35; difference1 |
| Document3 3000 | 0 / 0 / 0 / 0 / 0 | name8; unit_raw11; raw_fields25 |
| Document4 3000 | 0 / 0 / 0 / **1** / 0 | name11; unit_raw8; raw_fields29; difference1; raw_expiry_batch1 |

All comparisons asserted equal product counts before comparing rows. At2400, raw_expiry_batch and the five critical fields/review flags match for all84 rows; total2491/review7 matches. At3000 there is one batch difference, whose correctness was not independently judged. processing_seconds and raw_text also differ. Names and raw evidence are not universally equivalent; confirmed catalog matching still needs validation. No OCR result contents were printed, and no differences were silently ignored.

Other located artifacts must not be confused with this phone baseline:

* Ubuntu `/home/fynraeth/store-ocr-migration/document3.jpg` (1,820,565 bytes) and `document4.jpg` (1,791,051 bytes), mirrored as `C:/Users/cocev/Downloads/document3.jpg` and `document4.jpg`, are smaller earlier inputs.
* Ubuntu `/home/fynraeth/store-ocr-migration/acceptance-test/20261231-015047/document3/` and `document4/` have resolution1152/1280 result.json, validation-report.json, regions/geometry, metrics and overlays. Copies are in `C:/Users/cocev/Downloads/OCR-Results/document3/` and `document4/`. Their older review counts are41/43, rather than2/5; Document3 at1152 totals403 rather than409. They are historical artifacts, not the current review-policy acceptance baseline.
* OnePlus `/home/user/ocr-migration-baseline/document.json` and `document2.json` contain37 products each, not Document3/4. The broad older D:/OCR-Diagnostics comparisons are also not substitutes for the current full-resolution captures.

The earlier compression experiment does not validate this application's exact `image` package JPEG output/interpolation. No new OCR requests, manual source-document verification or universal accuracy claim was made. Existing stored timings (Document3 inference5.7496s/parser0.0267s/processing5.7842s; Document4 5.6085s/0.0252s/5.6417s) are historical captured observations, not audit-time benchmarks.

### Local implementation review and potential defects

1. **Android decoded-memory budget is unresolved.** `lib/services/ocr_image_preprocessor.dart:62` fully decodes before resizing at74. The3468×4624 source is16,036,032 pixels: RGB alone is45.88MiB, or61.17MiB for RGBA, plus original~8MiB compressed bytes, JPEG decoder buffers, resized~12.36MiB RGB, encoded output and encoder workspace. These are storage calculations/lower bounds, not measured Android peak RSS. An isolate preserves responsiveness but does not reduce process memory. Image4.15.1's default decoder cap (`lib/src/formats/decoder.dart:22`) is268,435,456 pixels, far above an appropriate mobile memory budget. Input byte limits do not bound decoded pixels. Concurrent preprocessing can multiply this cost. Validate peak memory and frame times on the actual Android phone; define a supported dimension/memory budget before treating large/highly compressed inputs as safe. No cap or decoder algorithm was changed in this audit.
2. **Orientation/format logic is sound for tested JPEG/PNG paths**, with no upscale and cleared orientation. The existing independent-color tests cover mirrored and rotated output, including fused resize. HEIC remains unsupported; iOS picker behavior/device compilation remain unverified. Byte-format checks inspect an encoded JPEG header; tests additionally decode output. Synthetic orientation tests and desktop timer progress do not replace device/OCR tests on real text.
3. **PocketBase multipart temporary-file ownership is understood.** Go1.27.1 net/http/request.go parses the whole form, spills file bytes above the memory threshold, and stores the form on the request. PocketBase0.40.4 apis/base.go20–24 preserves that same request pointer. tools/router/router.go137–147 wraps Body in a rereadable reader and defers Close, while Go net/http/server.go1694–1721 removes multipart spill files when the HTTP handler finishes. mime/multipart/formdata.go61–81 removes partially-created files on parse errors. Thus normal returned validation errors,429 and completed upstream timeouts follow cleanup, even though the JS hook does not call removeAll explicitly. This is **source verification**, not a new filesystem-observed timeout/error test. Process termination, filesystem deletion failures and a handler that never completes remain exceptions. Relevant pinned sources: [PocketBase router](https://github.com/pocketbase/pocketbase/blob/v0.40.4/tools/router/router.go), [Go server](https://github.com/golang/go/blob/go1.27.1/src/net/http/server.go), [Go multipart parser](https://github.com/golang/go/blob/go1.27.1/src/mime/multipart/formdata.go).
4. **Native buffering remains.** PocketBase's rereadable body uses a default16MiB in-memory threshold, so a permitted12MiB request can still be buffered there even when the multipart parser spills above1MiB. `$http.send` also serializes/buffers the outgoing form. The binary path removes expensive JS byte arrays/Base64 work, but is not zero-copy/fully streaming. Candidate parsing and disk spooling occur before the shared slot is acquired (proxy36 versus60), so concurrent authenticated requests may consume parsing memory/temp I/O before receiving429. Add filesystem-observed local tests for success, duplicate/malformed parts, oversized/chunked bodies, mixed-format contention and timeout; do not infer disk cleanup solely from a successful JSON response.
5. **Compatibility edges are material but do not remove the production routing fix.** Valid inspected legacy Flutter JSON remains accepted. Malformed-JSON error schema and previously tolerated non-JSON Base64 callers change as noted above; settle the intended compatibility contract before deployment. The existing returned success response/catalog/Parser V3 behavior remains unchanged in source.
6. **Build-time rollback is not an immediate remote switch.** `OCR_TRANSPORT=legacy`/`OCR_COMPRESS=false` require a new approved signed build/install or a compatible retained app release. Never restore a legacy-only backend while multipart-only installed builds remain active. Transport rollback and image-compression rollback are separate decisions.
7. **Original attachment bytes are preserved in source.** DraftRepository.importImage at131–141 continues saving/hashing the original; preprocessing creates a different exclusive system-temp file at93. DeliveryFinalizationService158–160/242/255 still hashes/verifies/uploads the original imagePath. Client timeout cleanup waits for the underlying SDK Future. A never-settling request or crash can leave a cache file; cleanup failures are logged without paths and are not retried. No native cancellation API was added.

### Future deployment files and verified rollback requirements

For a **backend-only** release, the only production file requiring a content change is `/home/user/pocketbase/pb_hooks/lib/paddle_proxy.js`, from local `backend/catalog_v3/pb_hooks/lib/paddle_proxy.js`. `/home/user/pocketbase/pb_hooks/ocr_v3.pb.js` is already byte-identical to the candidate working copy and can be verified/retained; the existing archive includes it for completeness. The effective provider/URL, unit/drop-ins, Caddyfile.next, Tailscale, firewall, Ubuntu API/parser/models and all data files require **no change** for this transport release. No migration is required. The previously prepared archive's README predates this audit; repackage documentation after review before any approved release.

Existing OnePlus backup directory `/home/user/storeflow-ocr-backup-20261231-102849/` contains:

* `paddle_proxy.js.next`, whose866431f0… hash matches current production B;
* `95-store-paddle.conf.next`, whose09d8e879… hash matches the effective Ubuntu OCR drop-in;
* `95-store-paddle.conf.original`, which routes to loopback and is **not today's routing configuration**;
* `pocketbase-ocr-config.tar.gz`,15,536 bytes, mode0600, root:root. User read was denied and `sudo -n cat` requires interactive authentication. Its contents, hashes and restore suitability therefore remain **unverified**. No privilege workaround or backup modification was attempted.

Byte-exact read-only local snapshots of today's hooks, OCR drop-in and Caddyfile.next were successfully captured and independently hashed in `build/ocr-preflight/source-fingerprints.json`. They establish source identity, not a fully verified production restore procedure or data backup.

Before a future separately authorized backend deployment, require:

1. A fresh access-restricted backup of **production B**, route, `/etc/systemd/system/pocketbase.service`, all three named drop-ins, `/etc/systemd/system/storeflow-caddy.service` and `/home/user/storeflow-proxy/Caddyfile.next`, with readable SHA256 manifest and a restore rehearsal outside production. Preserve ownership/modes. Do not rely on repository A or an unreadable pre-routing archive.
2. Privileged read-only confirmation that active nft table inet store_ocr_guard matches the inspected file, plus a recorded effective config/start-state snapshot. The current unprivileged audit cannot complete this.
3. Explicit acceptance or correction of legacy invalid-request error-schema/content-type behavior, and isolated native-spill cleanup/oversized-stream tests. Re-run local source-bound release checks after any correction. Do not change engine/Parser V3 to perform those transport checks.
4. Separate backend deployment approval. Deploy the proxy first, preserving the existing unit/configuration. Only then perform specifically authorized legacy/multipart smoke tests and mixed-format contention. No such smoke request was made in this audit.
5. For a subsequent Flutter release, test the actual Dart-generated2400/85 files against the located field-level baselines with separate authorized OCR execution, investigate all unexpected differences and validate physical-phone memory/mobile-network latency before broad release.

The code rollback target is **production B**, hash866431f0fc9a7a00e97f26eb4f1c88dc1ea4286cc41d2eb1e68dc114c253c84c, with the current Ubuntu drop-in hash09d8e8795ba4b01b5f878980e5aba39197b18b1c151b077e7ba487930ea6a131. Restoring repository A alone while leaving the Ubuntu URL would return503 paddle_not_configured. Under separate approval and only after all active clients can use legacy transport, the code-only rollback sequence is:

```sh
# Plan only. backup_dir must name the verified fresh backup of production B.
sha256sum "$backup_dir/pb_hooks/lib/paddle_proxy.js"
# Stop here unless that hash is the production B fingerprint above.
sudo systemctl stop pocketbase.service
sudo cp -a "$backup_dir/pb_hooks/lib/paddle_proxy.js" /home/user/pocketbase/pb_hooks/lib/paddle_proxy.js
sha256sum /home/user/pocketbase/pb_hooks/lib/paddle_proxy.js
sudo systemctl start pocketbase.service
sudo systemctl is-active pocketbase.service
```

Keep the current Ubuntu provider/URL and unrelated hooks/data during that rollback. No daemon-reload is needed for an unchanged unit/configuration. An independent OCR-server fallback would use `/etc/systemd/system/pocketbase.service.d/95-store-paddle.conf:3` to select the already-allowlisted loopback URL, followed by an approved PocketBase restart; it must not be combined with transport rollback automatically. The retained OnePlus `store-ocr.service` was active at PID1198 with `/home/user/ocr-paddle-test/ocr_api.py`; actual fallback OCR/health execution was not tested during this audit.

### Final audit status

**Verified:** installed PB/runtime, running OCR environment/precedence, active route/proxy and sole registration, current production routing fix preserved in C, auth/roles/limits/lock/timeouts in source, selected Caddy configuration and existing public mapping, actual warm Ubuntu API/model/parser sources and integrity, bound sockets/application IP allowlist, source firewall policy, full-resolution Document3/4 locations and stored critical-field comparison results.

**Not verified / blocked:** active kernel nft rules (sudo password required), protected routing-backup archive contents/restore (root0600 and sudo authentication required), restore rehearsal, new endpoint production behavior, actual Dart-compressed real-document OCR equivalence, physical Android memory/frame/mobile latency, current iOS behavior and universal rejection of corrupt/oversized decoded images. Source review confirms no practical pre-decode pixel budget. Historical name/raw-evidence/difference changes are documented above rather than dismissed.

**Production remained untouched:** PocketBase PID/start time and proxy hash, and Ubuntu OCR PID/start time/API hash were unchanged at audit end. No deploy/restart/install/upload, OCR request, model/parser execution, production data mutation, push or merge occurred. Stop here pending review and closure of the listed gates.

## Pre-deployment gate closure — local work, 2026-12-31

### Current decision and preserved production behavior

**Local backend compatibility and cleanup gates are closed by the tests below. NO-GO for executing a controlled backend-only deployment now:** active kernel firewall verification and protected-backup inspection still require the operator, a fresh verified production-B backup/approved restore rehearsal remain pending, and production deployment is not authorized. No new known local transport-test failure remains. Client OCR equivalence, physical Android memory/frame/mobile-network testing and iOS validation remain additional gates for the later Flutter release; they are not claimed as completed backend transport tests.

Production remains PocketBase0.40.4. The candidate still permits only the same two server-controlled OCR URLs and retains the current Ubuntu routing fix. Only `pb_hooks/lib/paddle_proxy.js` needs a production content change. The route is unchanged/byte-identical to the inspected active route. No Caddy, Tailscale, environment, database, OCR engine, model or Parser V3 change is needed for this transport-only release. No production service/configuration was changed or restarted in this phase; no OCR requests were sent.

### Compatibility corrections and decisions

`backend/catalog_v3/pb_hooks/lib/paddle_proxy.js` now delegates all non-file legacy requests to the **same PocketBase requestInfo/body binder used by production B**, without catching/rewriting legacy malformed-JSON errors. Existing strict image_base64-only keys, strict decoder, image byte/signature validation, auth/role checks, shared atomic slot, upstream timeout/status mapping and complete success-response object remain in place.

Actual0.40.4 tests load an immutable byte-exact production-B oracle from `backend/test/fixtures/ocr_proxy_production_b.js`, fingerprint866431f0fc9a7a00e97f26eb4f1c88dc1ea4286cc41d2eb1e68dc114c253c84c. `.gitattributes` prevents line-ending conversion of that fixture. The test-only route, destination-port substitution and one-second timeout exist only in the disposable harness, never in the release archive.

**14 exact B/candidate response comparisons passed**, without normalizing status, messages, fields or success data:

| Legacy case | Actual status / contract |
| --- | --- |
| Truncated JSON; invalid JSON syntax; wrong JSON array shape | 400, native PocketBase `{status,message,data}` response, exactly equal to B |
| Valid JSON image_base64 | 200, complete supplied upstream JSON exactly equal |
| application/x-www-form-urlencoded Base64 | 200, same strict legacy validation and complete response |
| Multipart text image_base64, no files | 200, exactly equal |
| Multipart SDK @jsonPayload carrying image_base64, no files | 200, exactly equal |
| Plain text; malformed XML; well-formed XML probe | 400, native B error envelope exactly equal; these are not newly supported OCR formats |
| Missing image; invalid Base64; unexpected request key | 400, same existing `{code}` response |
| Multipart text Base64 representing exactly9MiB image bytes | 200, exactly equal and byte-for-byte upstream forwarding |

Legacy multipart **text forms without files** are distinguished from new binary uploads. The native parser's file-memory threshold is now **3MiB**, not1MiB: together with Go's additional10MiB form-value allowance this accommodates legacy Base64 text up to the existing whole-request cap. The upload/body limits themselves have **not** increased. Binary requests still require exactly one JPEG file and reject unexpected fields/parts; only the SDK's exact empty @jsonPayload is permitted. A hybrid binary-file/Base64 form is deliberately rejected rather than preserving production B's incidental ignoring of uploaded files. This is the documented security decision; no valid inspected legacy client needs that hybrid behavior.

Oversized chunked multipart was reproduced as400 before correction. Pinned PocketBase0.40.4 `apis/middlewares_body_limit.go` uses a native413 ApiError with message `Request entity too large`, rather than the standard Go MaxBytesError. The candidate now rethrows that native error through the normal PocketBase handler instead of mapping it to400; the actual chunked-request regression test returns **413**. The unchanged native whole-body limit remains12,587,008 bytes; image bytes remain9,437,184. Existing request headers/boundaries are library-generated. No automatic retry or transport fallback was added.

### Filesystem-observed temporary-file evidence

The harness creates a fresh `build/backend-v2/runs/<run>/request-temp/` and sets only the disposable PocketBase child's TMP/TEMP/TMPDIR to that directory. A26-byte `keep.canary` must survive. Snapshots record relative filenames and sizes, not file contents. A4MiB padded local test JPEG forces real Go multipart spill above the3MiB threshold; a held mock upstream provides a positive in-flight observation before cleanup.

The final report contains **12 completed-request before/after checks plus one positive spill control**, all passing. There were **zero unexpected leftover spill files**. During a rejected competitor request, the winner's4MiB spill file remained unchanged until its own request completed.

| Completed-request scenario | Actual result | Before/after |
| --- | --- | --- |
| Successful binary multipart | 200 | Canary only → canary only; real spill observed while in flight |
| Duplicate image parts | 400 | Identical |
| Malformed multipart after file spooling | 400 | Identical |
| File above9MiB | 413 | Identical |
| Chunked body above route limit | 413 | Identical |
| Legacy holder, competing multipart | 429 | Identical; holder subsequently200; final state canary only |
| Multipart holder, competing multipart/legacy | 429 | Winner's spill retained; no competitor residue; holder200 then canary only |
| Upstream connection closes without a response | 503 | Identical after spill cleanup |
| Actual upstream timeout (test copy1s) | 503 | Identical after spill cleanup |
| Successful request following failures | 200 | Identical |

`backend/tool/test_ocr_transport_gates.py` writes per-run `ocr-transport-gates.json` even on failure. The passing source-bound aggregate is `build/backend-v3/ocr-proxy-report.json`, section transport_gates, with all snapshots and14 contract results. The main proxy suite additionally tests refused upstream connections, auth/roles, exact byte limits, response errors and mixed-format lock ownership. No full images, Base64 or business responses are printed by these gate tests.

These observations close the previously source-only cleanup gate for normal completed/error/timeout requests on the actual local0.40.4 Windows runtime. They do not prove cleanup after process kill, filesystem deletion failure or a never-completing handler, nor replace OS-specific operational disk monitoring. Temporary spill exists until the handler finishes, not merely until a client stops waiting. Boundary fixtures use test padding; they are not new real-document OCR evidence.

### Provisional client memory protection

`lib/services/ocr_image_preprocessor.dart` now centralizes a **25,000,000-pixel provisional maximum** and implementation ID `jpeg-2400-q85-linear-v2-header-25mp`. Before allocating a raster, `readOcrImageHeader` uses pinned image4.15.1 JpegDecoder.startDecode (readInfo with prepare:false) or PngDecoder.startDecode (IHDR checking), then `validateOcrDimensions`. It rejects nonpositive dimensions and tests `width > maxPixels ~/ height` to avoid product overflow. The full JPEG/PNG decoders also receive the same explicit maxPixels as defense in depth. Header validity is not treated as full-image validity.

Current16,036,032-pixel phone images are accepted. JPEG/PNG header tests cover below/exact/above25MP, unsigned32-bit PNG dimensions, invalid/zero dimensions, invalid CRC/truncated input and corrupt JPEG. JPEG's orientation-aware decode can swap the raw header axes; the consistency check permits that swap without weakening the pixel bound. Existing independent-pixel orientation, no-upscale, original-preservation and actual output-format/dimension tests remain passing. No generic contrast/sharpening/thresholding was introduced. The9MiB original/derived byte limit and2400px/quality85 defaults remain.

`OcrPreprocessingQueue` serializes workers launched by the UI isolate and releases the next request after success **or failure**. A concurrency test observes a maximum of one active task; repeated actual preprocessing still creates distinct outputs and leaves the UI timer schedulable. This prevents normal UI-originated simultaneous full-resolution decodes. It is not a cross-isolate/process semaphore and does not limit cached Flutter previews, camera/GPU memory or unrelated image work. The queue includes no automatic retry.

**25MP is not an approved production memory budget.** Even one25MP RGB buffer is about71.5MiB before decoder/encoder copies;16-bit RGBA can need about190.7MiB for its raster alone. Metadata, encoded input, output and Flutter memory also matter. No physical-phone peak-RSS/frame test was run. The guard deliberately rejects >25MP client images rather than silently uploading an original; older clients remain unchanged. Single-frame JPEG/PNG handling and existing EXIF behavior are preserved; HEIC/iOS device validation remain open.

Original draft photos and hashes remain unchanged: preprocessing still writes an exclusive derived system-temp JPEG; original-image delivery attachments continue using the draft's original imagePath. Failure does not overwrite/delete the source. Normal/error/client-timeout cleanup tests still pass. The separate, unimplemented Ubuntu pre-decode proposal and its legacy-client implications are in [operator procedures and proposal](ocr-operator-gates.md).

### Actual application-generated reference images and comparator

Authorized SSH reads retrieved only the two original captures and two baseline JSON files into ignored `build/ocr-validation/document3/` and `document4/`. All four SHA-256 values match the prior audit; `retrieval.json` records remote paths, sizes and fingerprints. The originals were not transformed or overwritten. `tool/prepare_ocr_validation.dart` calls the **exact application's prepareOcrImage**, rather than Python/Pillow or a replacement encoder. It verifies baseline41/409/2 and43/2082/5 aggregates and writes `manifest.json`.

Both JPEG originals have raw header4624×3468 with EXIF orientation6; the oriented source is3468×4624. Both derived files are **1800×2400, JPEG quality85, EXIF orientation1**:

| Document | Ignored local JPEG path | Bytes | Derived SHA-256 |
| --- | --- | ---: | --- |
| Document3 | `build/ocr-validation/document3/dart-2400-q85.jpg` | 849,363 | `f3f9f61da6b55aae562d0a261093f64272e658b119f4da88c4f75c82dbd985a6` |
| Document4 | `build/ocr-validation/document4/dart-2400-q85.jpg` | 823,499 | `5bf438dd28981ca528b323d5f85ac7c25f4963ab6bf13dec8a46b8b024bbd2b3` |

Originals are `original.jpg` and exact field baselines `baseline.json` in each directory; their audited fingerprints are unchanged from the preflight table. The final generation's desktop worker durations were898,929µs and810,030µs respectively, single observations, not phone/warm-network benchmarks. Manifest implementation-source SHA-256 is `472c7d5aeaabc589c8d7fa27017838f9945283cae37c8e4e533b23c2f682525c`; it also records image4.15.1, pubspec.lock hash, all original/derived metadata, worker and call durations, the provisional pixel policy and `ocr_requests:0`.

`tool/compare_ocr_fields.py` is an offline comparison tool, with no network/OCR functionality. It reports exact per-field JSON-pointer differences, including article_code, requested_quantity, expiry_date, batch_number, requires_review, raw_expiry_batch, name, unit_raw, difference, raw_fields/raw evidence, extra fields and top-level metadata. It distinguishes missing/null and numeric-type changes, checks product count/schema and records insertion/deletion differences by array position. No metadata or unexpected differences are silently normalized away. Console output contains only counts; the explicitly selected report file contains business-field differences and should stay private/ignored.

Example for a **future authorized OCR result**, not executed against production:

```powershell
python tool/compare_ocr_fields.py --document document3 --baseline build/ocr-validation/document3/baseline.json --candidate build/ocr-validation/document3/dart-result.json --output build/ocr-validation/document3/field-comparison.json
```

Exit0 means exact equality of all fields; exit1 means differences require review, including known nondeterministic metadata which is still reported. Seven unit tests verify comparison behavior. An explicit baseline-vs-itself self-check returned zero differences, labeled `comparator-self-check.json`; **it is not OCR validation**. No dart-result.json or real field-equivalence result for these newly generated JPEGs exists yet. The earlier Pillow experiment does not stand in for it. No actual OCR invocation or physical-device performance test occurred.

### Final local checks, packaging and files

| Verification | Actual final result |
| --- | --- |
| Full Flutter suite | **233 passed,4 skipped,0 failed**; the four live-backend cases ran separately below |
| Compression/header/orientation/memory-queue suite | **17 passed,0 failed**, also included in full suite |
| Default OCR HTTP/parser/widget cases | Included in full suite, passing |
| Legacy+compressed HTTP selector | **14 passed,0 failed** |
| Legacy+original HTTP selector | **12 passed,2 inapplicable compression tests skipped,0 failed** |
| Multipart+original HTTP selector | **12 passed,2 inapplicable compression tests skipped,0 failed** |
| Real PocketBase0.40.4 groups | **20 V2 +12 catalog +10 delivery/catalog +6 confirmed-finalization**, all passing |
| OCR proxy groups | **12 passed,0 failed**, including14 B/C exact comparisons and13 cleanup observations |
| Live SDK cases | **4 passed,0 failed** against disposable localhost backend |
| Offline comparison tests | **7 passed,0 failed** |
| Static analysis | **No issues** |
| Android debug compilation | **Successful; APK not installed** |

An initial regression run reproduced chunked multipart400; the corrected run returned413. One broader backend run was interrupted by a Windows socket reset in an unrelated batch-deletion unauthenticated-request check; an explicit rerun passed the full suite. No application retry/fallback was added to hide failures. Final test/analysis/build logs use `build/ocr-transport/gate-*.log` and `build/backend-v2/gate-tests.log`. The source-bound report retains actual counts and evidence; planned/operator/real-OCR/device checks are not counted as passed.

Reproduce after the local retrieval step:

```powershell
flutter test --no-pub
python tool/test_compare_ocr_fields.py
dart run tool/prepare_ocr_validation.dart
python backend/tool/test_backend.py --binary build/backend-v2/downloads/windows_amd64/bin/pocketbase.exe --catalog --flutter
flutter analyze --no-pub
flutter build apk --debug --no-pub
python backend/tool/package_paddle_proxy.py
```

The rebuilt local archive is `build/backend-v3/releases/store-paddle-proxy.tar.gz`, with adjacent `store-paddle-proxy.tar.gz.sha256`. Its internal SHA256SUMS covers exactly two production hook sources plus this README and `ocr-operator-gates.md`. The packager now requires14 passing production-B contract cases, passing cleanup observations and matching tested source hashes, and verifies the exact archive member set and bytes. It includes **no database, fixtures, test hooks, models or unrelated hooks**. Nothing was transferred to a production server.

Exact files touched by this gate-closure phase:

* Modified: `backend/catalog_v3/pb_hooks/lib/paddle_proxy.js`, `backend/tool/test_backend.py`, `backend/tool/test_ocr_proxy.py`, `backend/tool/package_paddle_proxy.py`, `lib/services/ocr_image_preprocessor.dart`, `test/ocr_image_preprocessor_test.dart`, `docs/ocr-transport-optimization.md`.
* Added: `.gitattributes`, `backend/test/fixtures/ocr_proxy_production_b.js`, `backend/tool/test_ocr_transport_gates.py`, `tool/prepare_ocr_validation.dart`, `tool/compare_ocr_fields.py`, `tool/test_compare_ocr_fields.py`, `docs/ocr-operator-gates.md`.
* Generated only under ignored build/: read-only source/baseline copies, two Dart-compressed JPEGs/manifests, comparison self-check, disposable databases/temp evidence/logs, debug APK and release archive/checksums. They are not committed or included in the release except the explicitly packaged hooks/docs/manifest.

Unrelated server-settings/version/JNI/shared-preferences working-tree changes and the earlier implementation remain preserved. The production route, Flutter business adapter/catalog matching, image attachment logic and Ubuntu sources/models/Parser V3 were not modified in this phase. No commit, push or merge occurred.

### Remaining operator and release gates

Exact read-only privileged commands, ownership/permission checks, fresh-B backup plan and separately approved restore rehearsal are in [ocr-operator-gates.md](ocr-operator-gates.md). The rollback target remains **production B866431f0fc9a7a00e97f26eb4f1c88dc1ea4286cc41d2eb1e68dc114c253c84c**, not pre-migration A. No sudo authentication bypass was attempted and no credentials were requested through chat. The protected archive/kernel-rule checks were not repeated or misreported as complete.

**Backend-only decision: local gates passed; deployment NO-GO pending operator firewall/backup verification, approved fresh backup/restore rehearsal and separate deployment authorization.** No Caddy/environment/engine change is bundled or required. **Flutter-release decision: additionally pending actual Dart-JPEG OCR field comparison, Android memory/frame tests, mobile-network acceptance and iOS validation.** The server25MP input-limit proposal is separate and unimplemented; its effect on older high-resolution clients needs owner approval. Stop before any production operation.

## Controlled real-engine validation — 2026-12-31

### Result and scope

**NO-GO for the current Dart2400px JPEG quality85 preprocessing implementation.** Three successful runs per document completed against the existing Ubuntu OCR service. Document3 passes the original-image critical-field comparison in3/3 runs. Document4 fails identically in3/3: product row6, zero-based index5, has requested_quantity **6 → null**, with requires_review **false → true**. This is a reproducible quantity omission relative to the supplied original-image baseline; the additional review flag is consistent with the existing missing-quantity policy, not evidence that the policy was altered.

The missing quantity remains unknown. The reported2076 total is the sum of known numeric requested quantities; it does not convert the null to a valid zero quantity or conclude non-delivery. Matching product counts alone is insufficient to accept the configuration.

Only the two specified Dart-generated images were submitted. No new original-image control request, parameter tuning, alternative encoder, diagnostic capture, code/configuration deployment, service restart, network/firewall change, APK installation, product/delivery/batch/inventory operation, commit, push or merge occurred. The existing background worker performed ordinary authorized OCR requests with its existing temporary-file lifecycle. Production deployment remains unauthorized.

### Inputs and controlled execution

The source generation manifest remains `build/ocr-validation/manifest.json`; its generation-time `ocr_requests:0`/NOT RUN fields are preserved as provenance. The completed real-engine results are recorded separately under:

**`build/ocr-validation/real-engine/20261231T101821Z/`**

| Input | Dimensions / orientation | Bytes | SHA-256 |
| --- | --- | ---: | --- |
| document3/dart-2400-q85.jpg | 1800×2400, EXIF1 | 849,363 | `f3f9f61da6b55aae562d0a261093f64272e658b119f4da88c4f75c82dbd985a6` |
| document4/dart-2400-q85.jpg | 1800×2400, EXIF1 | 823,499 | `5bf438dd28981ca528b323d5f85ac7c25f4963ab6bf13dec8a46b8b024bbd2b3` |

The input paths above are relative to `build/ocr-validation/`. Both derived hashes, both original-image hashes and both field-baseline hashes matched the verified manifest before execution and again after the six requests. The exact application source/quality/dimension settings were not changed. Originals are3468×4624 after applying their raw-header4624×3468/EXIF6 orientation; original sizes remain7,984,161 and8,597,171 bytes.

Image bytes streamed over existing SSH stdin to OnePlus, without creating an uploaded file or script on that server. A standard binary multipart `image` request with generic document.jpg filename was then sent from **100.126.114.79** to **http://100.97.247.4:8765/ocr**. This honors both the API's source-IP restriction and the existing network path. The PocketBase route was not used for these engine-only comparisons, so these results do not validate or time the new production multipart hook.

Before each new OCR request, read-only SSH inspection confirmed active service/PID/API hash, absent `live-diagnostics/capture-next` marker, and zero established OCR-port connections. A read-only /health request from OnePlus confirmed worker readiness and closed its connection before the POST. Requests were sequential. No429, readiness failure, timeout or ambiguous HTTP failure occurred. The initial local comparison-reader hit a Windows default-encoding error after its confirmed200 response was saved; that response was reused offline after switching to UTF-8. **Exactly six OCR POSTs succeeded; no OCR request was repeated or retried.**

The service remained PID42667, started2026-12-31 08:44:41UTC, with API hash8950b262d75d78620eb2545343062c8c5c1c88106ec39681af9f18c728693ccc. Initial/final and per-request preflight JSON preserve the observations. No diagnostic marker was created or activated by the validation controller. The persistent worker was already ready; no cold-start/restart experiment was performed.

### Actual timings and aggregates

HTTP round trip is measured with a monotonic timer **on OnePlus**, from HTTP request/connect through complete Ubuntu response receipt. It includes TCP establishment, binary upload, initial image validation, OCR/parser work and response download. It excludes Windows→OnePlus SSH transfer and multipart-body construction, client compression, PocketBase/Caddy processing and Flutter UI. It is not pure upload time or physical-phone end-to-end latency.

OCR time is the service's actual `processing_seconds`, rounded by its API to two decimal places. That timer covers its inference/adapter/parser interval and excludes the initial OpenCV validation and upload. No overlapping durations are summed or inferred from cross-machine wall clocks.

| Document/run | HTTP round trip (s) | Reported OCR processing (s) | Products | Known requested quantity | Review count |
| --- | ---: | ---: | ---: | ---: | ---: |
| Document3 /1 | 5.464060 | 5.08 | 41 | 409 | 2 |
| Document3 /2 | 5.486354 | 5.12 | 41 | 409 | 2 |
| Document3 /3 | 5.612560 | 5.23 | 41 | 409 | 2 |
| Document4 /1 | 6.555915 | 6.13 | 43 | **2076** | **6** |
| Document4 /2 | 6.279268 | 5.86 | 43 | **2076** | **6** |
| Document4 /3 | 6.599066 | 6.23 | 43 | **2076** | **6** |

| Document/interval | Median (s) | Average (s) | Observed range (s) |
| --- | ---: | ---: | ---: |
| Document3 HTTP | 5.486354 | 5.520991 | 5.464060–5.612560 |
| Document3 OCR | 5.12 | 5.143333 | 5.08–5.23 |
| Document4 HTTP | 6.555915 | 6.478083 | 6.279268–6.599066 |
| Document4 OCR | 6.13 | 6.073333 | 5.86–6.23 |

No p95 is reported with three samples. Per corresponding pair of document runs, expected84 products /2491 quantity /7 review becomes **84 /2485 known quantity /8 review**, identically in all three pairs. There are252 returned row instances across six requests, representing84 source-document positions repeated three times.

### Every-product comparison and repeatability

The existing offline `tool/compare_ocr_fields.py` compared each response against its exact original-image baseline, without dropping metadata, values or unexpected differences. All product positions and types are checked. Complete individual JSON-pointer before/after differences are saved for **every run**, including raw evidence. The comparison tool's own `ocr_executed:false` records that the comparator is offline; each run's HTTP metadata and the validation summary separately record the actual real-engine execution.

| Field | Document3, each of3 runs | Document4, each of3 runs |
| --- | --- | --- |
| Article code | All41 match | All43 match |
| requested_quantity | All41 match | **Row6:6→null**; other42 match |
| Expiry date | All41 match | All43 match |
| Batch | All41 match | All43 match |
| requires_review | All41 match | **Row6:false→true**; other42 match |
| raw_expiry_batch | All41 match | All43 match |
| Raw product name | 14 rows differ | 16 rows differ |
| unit_raw | 9 rows differ | 16 rows differ |
| difference | All41 match | Row8 differs; other42 match |
| Raw evidence/raw_fields | 86 nested leaf differences across30 rows | 106 nested leaf differences across38 rows |

The two critical Document4 locations are `/products/5/requested_quantity` and `/products/5/requires_review`, repeated unchanged in all three results: six repeated critical difference instances, **two distinct field locations on one product row**. Do not treat name/unit/difference/raw-evidence changes as proof of ordered-quantity or non-delivery changes; requested_quantity remains the ordered-quantity source. Noncritical/raw-text changes are still recorded and require review; confirmed catalog-name substitution was not executed by this direct engine test.

For Document3, one-based name-change rows are2,4,6,15,16,17,19,21,29,30,31,34,38,40; unit-change rows5,12,14,26,30,31,36,38,39. For Document4, name-change rows are1,2,3,4,7,12,13,14,23,31,35,36,38,39,42,43; unit-change rows8,10,13,14,15,27,31,33,34,36,37,38,39,40,41,43; difference changes on row8. Individual original/new values, including all raw-evidence leaves and affected rows, remain in the private detailed report rather than general-purpose logs or repository documentation.

Relative to the original baselines, full comparisons report154 differences for each Document3 response and181 for each Document4 response, including109/141 product-field leaves respectively, raw_text44/39 entries and processing_seconds. No normalization was applied. **Across repeats of the same compressed input, each complete products array is exactly equal in all three runs.** Raw text and all other top-level values also repeat; the only run-to-run full-response difference is processing_seconds. Thus the Document4 quantity omission is stable in this six-request experiment, not an isolated differing repeat.

### Local validation artifacts

All result documents and private difference values remain in the existing ignored validation tree. Under `build/ocr-validation/real-engine/20261231T101821Z/`:

* `summary.json`: request counts, every run's timings/aggregates, statistics, repeatability and NO-GO assessment.
* `analysis.json`: aggregate/critical-field assessment, affected row indexes and noncritical difference counts.
* `field-differences.md`: **individual product-field before/after changes**, including names/unit/difference/raw evidence, consolidated once per document because products are exactly repeatable. This contains business data; keep it private.
* `document3/run-{1,2,3}-result.json` and equivalent document4 files: actual unchanged OCR JSON responses.
* Each corresponding `run-N-http.json`: observed HTTP time, image fingerprint, source IP, body size and separately named SSH-wall interval.
* Each `run-N-comparison.json`: complete baseline comparison, including every individual field and top-level raw-text/metadata difference.
* `run-2-vs-run-1-repeatability.json` and `run-3-vs-run-1-repeatability.json` within each document folder: complete repeat comparisons.
* `result-fingerprints.json`: hashes of saved response/comparison/timing files; per-run and final `*-preflight.json`: idle/capture/PID/API evidence.

The one-off controller is `build/ocr-validation/run_controlled_real_engine.py`, also ignored; do not invoke it again without fresh request authorization. It is not production code and was not installed on either server. No source/tool implementation or compression setting was modified by this validation phase; only ignored validation artifacts and this document were updated. The existing release archive was not redeployed or regenerated; its bundled README predates this validation and must not be used to imply current compression acceptance.

### Recommendation

**NO-GO for accepting/releasing this current Dart2400px/quality85 output without further investigation:** Document4 has a critical requested-quantity omission in3/3 runs. Do not increase/decrease resolution or quality automatically, infer the missing quantity, suppress the new review flag or conclude non-delivery. The earlier Pillow2400/85 experiment used different image bytes; its successful critical-field comparison does not validate these Dart outputs. This finding does not establish that every2400px/quality85 encoder is inaccurate or that any alternative setting would fix it.

This is a limited two-document, three-repeat comparison against supplied baselines, not universal OCR accuracy or a fresh original-versus-compressed paired trial. No physical-device/mobile-network latency, Android memory/frame behavior, iOS behavior or production multipart-hook deployment was tested here. Backend deployment remains unauthorized and still has its separately documented operator/backup gates. Validation is complete; stop without deployment or parameter changes.


## Compression regression investigation and candidate validation — 2026-12-31

**Decision: recommend experimental C, 2400px / JPEG quality85 / average interpolation. GO for the two-reference critical-field validation gate only.** C is the smallest candidate that preserved every required critical field and review flag on both documents in three successful runs each. D (2400px/quality90/linear) also passed. Application defaults remain A (2400px/quality85/linear), which remains **NO-GO**. No application defaults or transport code were changed; production deployment remains unauthorized. No universal OCR accuracy or mobile latency claim follows from these two references.

### Execution and integrity

The separate `tool/ocr_compression_experiment.dart` uses the actual locked `image`4.15.1 dependency. Linear, cubic and average interpolation are supported. It preserves header-first 25MP protection, explicit bounded decoder, aspect ratio, baked orientation, no upscaling, original bytes, serialized `OcrPreprocessingQueue` and `Isolate.run`. All outputs are uint8 RGB, three channels, upright EXIF1, baseline JPEG YUV444 with no ICC profile. `linearBlend=false` retains processing in sRGB-valued samples. JPEG quality85 and90 use the dependency's quality scale (30 and20 respectively) and corresponding quantization tables. The pure-Dart JPEG encoder derives from the JavaScript encoder implementation bundled by the package. No Pillow-generated image was used as a new OCR variant.

Original and baseline fingerprints were verified against `build/ocr-validation/manifest.json`; all16 variant images were regenerated offline with identical SHA-256 values. A matches the existing app-generated images byte for byte. Original phone inputs are 4624x3468, EXIF6, oriented3468x4624 (16,036,032pixels); original sizes are7,984,161/8,597,171bytes for Document3/4. The unchanged application preprocessor SHA-256 is `472c7d5aeaabc589c8d7fa27017838f9945283cae37c8e4e533b23c2f682525c`. Previously verified PocketBase route/proxy hashes were checked against the local gate report and remain unchanged.

Exactly **22 new successful sequential requests** were made: seven Document4 screening requests B–H and15 additional requests for B/C/D. The screening run counts as Document4 run1. Six prior A runs were reused; no A request was repeated. Each new request used the authorized OnePlus-to-Ubuntu path, multipart `image`, endpoint `http://100.97.247.4:8765/ocr`, without PocketBase/catalog/inventory mutations. Before each request and at both stage ends,24 read-only preflights showed no established OCR connections and no diagnostic-capture marker. No busy response, failure or retry occurred. The active service remained PID42667, started08:44:41UTC; API source SHA-256 remained `8950b262d75d78620eb2545343062c8c5c1c88106ec39681af9f18c728693ccc`. Engine, Parser V3, models, detector, OpenVINO, threads, configuration, access restrictions and firewall were unchanged. No restart, deployment, APK installation, commit, push or merge occurred.

### Root-cause evidence and earlier successful image

The earlier successful Document4 compressed image was read from the existing Ubuntu migration evidence: `/home/fynraeth/store-ocr-migration/live-diagnostics/compression-benchmark/20261231-085646/request-qmjts006-2400.jpg`, with its saved JSON response. Its SHA-256 is `8e870de95924d3a8e7f8609188e93be908b7b934921b55cc7b81552d6926f605`, size813,809bytes. It and failing A are both1800x2400, upright RGB/JFIF1.1 without ICC profiles. Their JPEG quantization tables are exactly equal (canonical table SHA-256 `c63867006bdcac34c348e80c6bbaed1868688b50d457570224d725fda5bcc60b`). The old success uses YUV420; A and every new Dart variant use YUV444. The original photograph uses420 and different quantization tables.

The prior saved resize/encode command, exact filter and producer version could not be located in authorized migration directories. Earlier notes describe a non-Dart/Pillow experiment; measured headers establish the characteristics above, but do not establish its exact resize algorithm. Subsampling alone is not demonstrated as the cause: C and D retain444 and pass. Nominal quality85 and2400px alone therefore do not identify equivalent preprocessing.

The original Document4 geometry associates quantity region35, recognized `6`, with row6. Its original polygon spans approximately x2008.396–2070.654/y657.242–727.161; row6 spans y655.477–752.649. **The failing A response still contains the recognized `6` at raw-text index35 with the same surrounding recognized context as the original and earlier compressed success.** Its assigned row6 `raw_fields` omits this token. This localizes the missing quantity downstream of successful numeral detection/recognition, at geometry-sensitive association/evidence membership. It is not evidence that the recognizer failed to read6.

Frozen parser evidence shows normalized column classification in `pinned-baseline-geometric_parser.py:175`, row ownership/rejection checks near`:262`, and numeric singleton selection near`:294`. Compression can change polygons and layout inputs without changing a token's text. Normal OCR responses do not expose the failing polygons or a rejection trace; the exact column/row/baseline/singleton rejection gate remains unverified. No parser compensation or diagnostic-capture activation was made. Offline quantity-only crops of original, previous success and A were visually inspected;6 is legible in all. Display magnification used nearest-neighbor and was never submitted to OCR.

### Full compression matrix

Sizes are exact bytes, Document3 / Document4. Durations are seconds from the final local desktop generation: worker read, header/full decode, orientation, resize, JPEG encode, output verification and write; they exclude isolate startup/return and recorded hashing. These are individual observations, not Android benchmarks. All16 images were generated, including candidates not advanced to Stage2.

| Variant | Long edge / quality / interpolation | Output dimensions | Bytes D3 / D4 | Preprocessing seconds D3 / D4 | Document4 screening |
| --- | --- | --- | --- | --- | --- |
| A | 2400 / 85 / linear | 1800x2400 | 849,363 / 823,499 | 0.944785 / 0.818766 | FAIL 43/2076/6 |
| B | 2400 / 85 / cubic | 1800x2400 | 904,889 / 879,188 | 0.972868 / 0.949240 | PASS 43/2082/5 |
| C | 2400 / 85 / average | 1800x2400 | 914,367 / 887,984 | 0.864078 / 0.792677 | PASS 43/2082/5 |
| D | 2400 / 90 / linear | 1800x2400 | 1,056,595 / 1,021,661 | 1.263541 / 0.845773 | PASS 43/2082/5 |
| E | 2400 / 90 / cubic | 1800x2400 | 1,129,795 / 1,093,164 | 1.408695 / 0.945210 | PASS 43/2082/5 |
| F | 2800 / 85 / linear | 2100x2800 | 1,092,438 / 1,065,548 | 1.331192 / 1.015761 | FAIL 43/2076/6 |
| G | 3000 / 85 / linear | 2250x3000 | 1,225,956 / 1,196,072 | 1.403411 / 0.935879 | PASS 43/2082/5 |
| H | 3000 / 90 / cubic | 2250x3000 | 1,637,115 / 1,592,328 | 1.160005 / 1.052753 | PASS 43/2082/5 |

Every screening comparison covered all43 products and all six protected fields: article_code, requested_quantity, expiry_date, batch_number, requires_review and raw_expiry_batch, plus every other returned field. A and F both lose row6 requested_quantity6→null and change requires_review false→true; reject them. B/C/D/E/G/H passed the complete Document4 critical-field gate. B/C/D were the three smallest passing payloads with unchanged article-code matching inputs and review policy and were selected for Stage2. E/G/H have only one Document4 run: they are **not validated on Document3 or for repeatability**.

### Actual HTTP and OCR timings

HTTP seconds are measured on OnePlus from the outgoing Ubuntu request through complete response, including connection/read time. They exclude Windows SSH, multipart construction, compression, PocketBase/Caddy and UI. OCR seconds are the service's reported `processing_seconds`, covering inference/adapter/parser processing; initial HTTP body handling and OpenCV decode are outside that metric. Stage1 below includes reused A run1.

| Variant | Document4 HTTP seconds | Document4 OCR seconds |
| --- | --- | --- |
| A | 6.555915 | 6.13 |
| B | 6.233172 | 5.36 |
| C | 6.054148 | 5.60 |
| D | 6.304442 | 5.77 |
| E | 6.390224 | 5.88 |
| F | 6.795593 | 6.24 |
| G | 6.393926 | 5.91 |
| H | 7.012397 | 6.26 |

Three-run candidate results below include the screening run. Counts are products/requested-quantity total/review count. Each series is in run order; medians appear in parentheses.

| Candidate / document | Counts on every run | Critical gate | HTTP seconds (median) | OCR seconds (median) |
| --- | --- | --- | --- | --- |
| B / document3 | 41/409/2 | FAIL 3/3 | 5.288985, 6.185414, 6.319137 (6.185414) | 4.93, 5.85, 5.88 (5.85) |
| B / document4 | 43/2082/5 | PASS 3/3 | 6.233172, 6.374536, 6.514431 (6.374536) | 5.36, 5.98, 6.10 (5.98) |
| C / document3 | 41/409/2 | PASS 3/3 | 6.832467, 8.257415, 8.609767 (8.257415) | 6.42, 7.89, 8.26 (7.89) |
| C / document4 | 43/2082/5 | PASS 3/3 | 6.054148, 8.641873, 8.600916 (8.600916) | 5.60, 8.33, 8.20 (8.20) |
| D / document3 | 41/409/2 | PASS 3/3 | 8.587322, 8.529895, 8.688463 (8.587322) | 8.18, 8.13, 8.20 (8.18) |
| D / document4 | 43/2082/5 | PASS 3/3 | 6.304442, 8.665048, 8.674191 (8.665048) | 5.77, 8.30, 8.22 (8.22) |

C and D preserve all84 products, total2491, review7, all article codes, quantities, expiry dates, batches and raw_expiry_batch values across three runs per document. **B fails Document3 row25 `/products/24/raw_expiry_batch`: `"1 1"`→`"1"` in all three runs.** Counts and the existing true review flag remain unchanged, but required confirmation evidence is lost; B is rejected. No whitespace normalization or aggregate-only acceptance was used.

For every B/C/D document, entire products arrays repeat exactly3/3. Complete responses differ across repeats only in processing_seconds; raw text and other metadata repeat. Earlier A repeats are also stable. Runs were sequential rather than randomized; processing times rose over the session. These observations cannot establish a causal speed ranking between interpolations. The persistent worker was ready; no cold-start restart test or statistically meaningful tail-latency estimate was performed. The10–15second mobile end-to-end target remains unverified.

### Individual differences, catalog matching and generalization

`individual-field-differences.md` in the private ignored experiment directory enumerates each product-field before/after value for every tested document/variant, including raw evidence. Every `run-N-comparison.json` additionally records all individual top-level raw-text/metadata changes and exact paths, without normalization; every response is retained. Since products repeat exactly, the readable per-product report consolidates identical repeats once, while run-level comparisons remain separate. Business names and document contents are deliberately not copied into repository documentation or general-purpose logs.

First-run product-field leaf counts below characterize noncritical differences; they are not accuracy scores. `difference` is separate from ordered requested_quantity. C/D preserve the required business fields while names, units and raw-field ordering/text still differ from the original baseline.

| Variant / document | Name leaves | unit_raw leaves | difference leaves | raw_fields leaves |
| --- | --- | --- | --- | --- |
| A / document3 | 14 | 9 | 0 | 86 |
| A / document4 | 16 | 16 | 1 | 106 |
| B / document3 | 12 | 8 | 0 | 75 |
| B / document4 | 12 | 11 | 1 | 79 |
| C / document3 | 11 | 16 | 0 | 94 |
| C / document4 | 20 | 21 | 1 | 108 |
| D / document3 | 10 | 9 | 0 | 83 |
| D / document4 | 11 | 12 | 1 | 77 |
| E / document4 | 13 | 8 | 1 | 73 |
| F / document4 | 14 | 12 | 1 | 87 |
| G / document4 | 14 | 9 | 1 | 71 |
| H / document4 | 12 | 9 | 1 | 57 |

All C/D article-code inputs to catalog matching are unchanged. `ProductMatcher.articleIdentity` first matches exact article code against barcode; supplier-identity matching also uses verified code/supplier identity. This supports matching-input compatibility with the same catalog, but a live catalog lookup or delivery mutation was not performed. Different raw names do not prove a confirmed catalog-name change; fallback name matching still merits review where code-based matching is unavailable.

No additional previously unseen authorized document was located. Existing document.jpg/document2.jpg were already used in prior regression/warm-up work; they were not relabeled as unseen. No synthetic substitute was generated. There is therefore **no unseen-document validation or manual critical-field verification for unseen documents**. Only the quantity ROI was visually checked here, not all84 source rows. Broader document diversity and physical Android memory/latency tests remain release limitations.

The25MP check bounds accepted dimensions but does not establish a safe peak heap budget on every Android device. The reference raster alone requires about48.1MB RGB or64.1MB RGBA before decoder scratch space, oriented/resized copies, input/output buffers and isolate transfer. Serialized isolated processing protects responsiveness and overlap, not total process memory. Header protection and original-byte retention remain intact; actual Android peak-memory measurement remains required.

### Recommended configuration and independent transport options

C is the smallest fully validated candidate:914,367bytes for Document3 and887,984 for Document4; combined1,802,351bytes. D also passed but totals2,078,256bytes (about15.3%larger). B is smaller but fails a required evidence field. C's recommendation is a limited reference-validation GO, contingent on a separately authorized future application change and broader checks; current A defaults remain NO-GO. Do not select settings per document using expected quantities, and do not add retries. No settings were changed automatically.

| Future release option | D3 / D4 image payload | Assessment |
| --- | --- | --- |
| Original image + binary multipart | 7,984,161 / 8,597,171bytes | Independent transport-only candidate; preserves original bytes and avoids new lossy preprocessing. Previously verified forwarding/legacy compatibility remains intact. Full mobile latency remains unverified. |
| C compressed image + binary multipart | 914,367 / 887,984bytes | About88.55% /89.67% smaller than original; passes both reference critical gates3/3. Requires separately approved client parameter change and broader device/document validation. |
| Original image + existing Base64 JSON | 10,645,548 / 11,462,896Base64 characters before JSON overhead | Legacy compatibility retained; about33% image encoding overhead versus binary. No new original-image OCR request was made in this experiment. |

The binary multipart optimization remains independent and was preserved. A transport-only original-image release remains a candidate even if compression is withheld. No backend-only production GO is implied: the documented privileged operator checks, backup/rehearsal and deployment authorization gates remain. Original delivery attachment bytes remain the original image, regardless of future OCR preprocessing. Compression constants are build-time settings, so changing/rolling them back requires a client build/distribution; retaining legacy transport does not remotely change an installed build's compression parameters.

### Artifacts, fingerprints and verification

Private artifacts are under `build/ocr-validation/compression-investigation/run-20261231/` (ignored):

* `experiment-summary.json`: full parameter/size/hash/duration matrix, each run's timings/aggregates/comparison locations and recommendation.
* `variants.json`: exact generation manifest, source hashes and encoder/worker characteristics; `variants-first-generation.json` and `generator-first-generation.dart` preserve the first generation. Final regeneration reproduced all16 hashes.
* `document{3,4}/variant-{A..H}.jpg`: actual Dart images. `artifact-fingerprints.json` pins all saved variant images, OCR responses, comparisons, manifests and relevant source files.
* `results/document{3,4}/variant-X/run-N-{result,http,comparison}.json`: complete returned JSON, measured HTTP time and per-field comparison, plus attempt sentinels. A copies retain their reused provenance.
* `candidate-selection.json`, `candidate-repeatability.json`, `execution-state.json`: staged selection, complete repeat comparisons and22 successful new requests without retry.
* `individual-field-differences.md`: private individual product differences for every available document/variant; consult this alongside each run comparison for raw text and all other fields.
* `retrieved-evidence.json`, `previous-success-document4.{jpg,json}`, `original-document4-{geometry,regions}.json`, pinned parser source snapshots: read-only migration evidence and provenance.
* `jpeg-characteristics.json`, `variant-jpeg-characteristics.json`, `quantity-roi/`: measured encoding metadata and offline quantity crops. Crop display zooms were not OCR inputs.
* `*-preflight.json`, `run_experiment.py`, `analyze.log`, `generation-verification.log`: safety observations, controlled request harness and local checks. No secrets are recorded.

Recommended C SHA-256 fingerprints:

* Document3: `63bd9e774b8056e059867d3c7f0183a84fa3e36a1e830391eb919e2e317d19d9`.
* Document4: `1ca86498a8d780d98106146793085c4b0beba4a4a8eae30d5a537f10f46097cf`.

The complete16-image hash table is below; matching the manifest is required before reusing a result with an image.

| Variant | Document3 SHA-256 | Document4 SHA-256 |
| --- | --- | --- |
| A | `f3f9f61da6b55aae562d0a261093f64272e658b119f4da88c4f75c82dbd985a6` | `5bf438dd28981ca528b323d5f85ac7c25f4963ab6bf13dec8a46b8b024bbd2b3` |
| B | `551343dc6be7495c7bc7eae01c55b57b9950c7d9598f715c687e822d229a7f8a` | `403b576e9ecd4315f393db1296262f3e4ffb70b5d76366f48cd7e4665062ecdc` |
| C | `63bd9e774b8056e059867d3c7f0183a84fa3e36a1e830391eb919e2e317d19d9` | `1ca86498a8d780d98106146793085c4b0beba4a4a8eae30d5a537f10f46097cf` |
| D | `5da7e18e764b6c6db91711d4ce9ddc678b7bf54636136d1761c1c6bfacc40c1d` | `224611ea9a6347862c88f938d4f7a9cb17a24f7578636d66ea389d51b7b5aa6d` |
| E | `c8730352446baf9e8ba8c58fccea6d6c345f95f2acbe84702287d36b4faaa972` | `96f2b7385d9769a28c0a19725fa48a12a63dba6a9430aafbf08f073efc057fc0` |
| F | `5ce1f307a14e1e1de5a05e6a50511ed13282bbad1c1264f1cd0969252a550be2` | `2f5574d25bd9344920121e7b8261c431fcab4c593b526e83b248c1a5c5192c1a` |
| G | `585f74d332eec154c16324d96906ac42938c74ece22dccebd7d2359acc36bc4c` | `63a2e8fa855e85f16f80764075af49c367633dee0cbacbd915e2d2f48b41ac77` |
| H | `b3289351eb2fe4a2805bcd3c0eff4bbf67d9fe550624faeea049e0949e5a365e` | `07bb169abec0ed569691c9eb0dc5686b5867569f9aabe27a7dd282e616861f51` |

The experimental tool compiled and generated all images using Dart; offline regeneration verified deterministic bytes for both originals and all requested settings. `flutter analyze --no-pub` completed with no issues. Existing application/transport sources and original/baseline fingerprints were rechecked unchanged. No APK or release package was rebuilt. The earlier backend archive is not a newly reviewed or authorized deployment artifact. Investigation and candidate validation are complete; stop here without deployment or default changes.


## C-versus-D candidate selection and held-out document check — 2026-12-31

**C remains the preferred candidate configuration: 2400px long edge, JPEG quality85, average interpolation, YUV444, linearBlend=false. It is not approved as a final production compression setting.** C and D remain equivalent on the two reference critical-field gates. C has smaller payloads, with no demonstrated processing disadvantage. A subsequent held-out-source check found an unflagged article-code error and incomplete raw placeholder evidence, so production compression acceptance remains **NO-GO**. D has not been tested on this held-out input and cannot be presumed safer. No automatic parameter change, new variant matrix or tuning was performed.

### Reused C/D evidence

The saved C/D JPEG, HTTP metadata, OCR response and comparison hashes were verified against the investigation fingerprint inventory. All12 completed C/D OCR requests were reused without another request for Document3 or Document4. Both are1800x2400 upright RGB JPEGs. Values below are Document3 / Document4 unless stated otherwise.

| Criterion | C:2400/85/average | D:2400/90/linear |
| --- | --- | --- |
| Critical fields | All84 products equivalent to original-image baseline,3/3 runs per document | Same |
| Product count / quantity / review | 41/409/2 and43/2082/5 on every run | Same |
| Review flags | Every flag identical to baseline,3/3 | Same |
| Protected raw_expiry_batch | Every value identical to baseline,3/3 | Same |
| Product names different from OCR baseline | 11/41 and20/43 | 10/41 and11/43 |
| Exact JPEG bytes | 914,367 /887,984; combined1,802,351 | 1,056,595 /1,021,661; combined2,078,256 |
| Final desktop preprocessing seconds | 0.864078 /0.792677 | 1.263541 /0.845773 |
| First generation preprocessing seconds | 0.803564 /0.778402 | 0.801109 /0.820730 |
| Median service OCR seconds | 7.89 /8.20 | 8.18 /8.22 |
| Median OnePlus→Ubuntu HTTP seconds | 8.257415 /8.600916 | 8.587322 /8.665048 |
| Repeatability | Entire products arrays identical3/3; only processing_seconds differs in full response | Same |

C saves275,905bytes combined, about13.3% relative to D. Compression timings include worker file read, guarded full decode, orientation, resize, encode, verification and write; they are two individual desktop observations, not a mobile benchmark. The first generation shows near-equal Document3 preprocessing time; do not claim a universal C speed advantage from the slower final D observation. Service timings are three-run medians from sequential, non-randomized runs whose durations rose over the session; C's modest median advantage is observational. HTTP excludes SSH transfer, body construction, preprocessing, PocketBase/Caddy and UI. The10–15second mobile target remains unverified.

C and D differ in11 Document3 names and21 Document4 names. D has fewer name changes relative to the **OCR** baseline (21 versus31 across84 products), not independently established name errors. No manually verified name-quality ranking or live catalog lookup was performed. Both preserve all reference article codes, retaining the same exact-code/barcode and supplier-code matching inputs; name fallback can behave differently when code matching fails. Therefore the name counts do not outweigh C's payload advantage on the measured reference gate, but they prevent a blanket claim of equivalent catalog behavior or universally better OCR text. Individual direct C/D differences are saved privately in `document3-C-versus-D.json` and `document4-C-versus-D.json`; prior baseline per-field reports remain intact.

### Search and holdout qualification

The authorized repository fixtures, existing validation directory, Downloads document/OCR-result locations, `D:/OCR-Diagnostics`, `D:/test1.png`, `D:/test2.png` and Ubuntu `/home/fynraeth/store-ocr-migration` were inspected read-only. The older ground-truth files in `D:/OCR-Diagnostics/{geometry-testing,multiline-testing,production-deployment/...}` refer to the same41/43-row document content as Document3/4: their ordered article-code sequences match exactly. Those PNGs, smaller JPEGs, acceptance overlays and compressed derivatives are not additional independent documents. Vendor package images are not document fixtures.

This task defines unseen relative to **compression candidate selection**, rather than all prior OCR development. Under that definition, the older37-row `document.jpg` qualifies: it was not used to select C/D, although it was already used for parser/OCR regression and preprocessing timing. `document2.jpg` is another capture of the same printed delivery, not a second independent document. The prior investigation's statement that no globally unseen document was available remains true; it did not establish the narrower held-out comparison performed here. No further independent real document was located. No synthetic substitute was used.

### Independent source verification and one authorized request

Printed article codes, quantities, expiry dates and batches were transcribed from the full-page original and cross-checked against the other capture **before** the new OCR request. Placeholder date/lot1 maps to null in normalized fields; the printed raw cells `1 1` remain separate evidence. All37 printed names are present. Expected review flags derive from the inspected Parser V3 policy for14 missing-date/placeholder rows; this is a one-agent visual verification, not a second human adjudication. Source transcription is independent of OCR output and is not an original-image OCR byte-equivalence baseline.

The immutable pre-request transcription initially misread one printed batch character as2. After the response comparison exposed it, a nearest-neighbor magnification of the **original** confirmed Z (`L273Z21`). The initial truth/comparison were preserved and a separate adjudicated truth/comparison was saved. That character is **not an OCR batch error**. A separate source crop confirms the article-code difference described below. No code or compression parameter changed during adjudication.

Exactly **one** new request was made for C on the full-page capture. Source JPEG:2264x3152,1,721,406bytes, SHA-256 `552a3bff483aad37a3621151f3af5c36d06e50ae5959cd4f4186f140b69777e6`. Derived JPEG:1724x2400,722,763bytes, SHA-256 `b1b2b4a52e6abe7d28708d1d6fa24da8c5eb78a3fb68e0343cb938b40c36ba07`; desktop preprocessing0.468776s. HTTP round-trip **5.138530s**; reported OCR **4.84s**. It returned37 products, total230,14 review flags. No repeat request or original-image request was made. Repeatability on this held-out input remains untested.

| Independently checked outcome | Result |
| --- | --- |
| Product count / total requested quantity | 37 /230, both match source |
| Requested quantities | All37 match |
| Expiry dates and normalized batches | All37 match after source-character adjudication;14 placeholder rows correctly retain null normalized values |
| Article codes | 36/37 match. One-based row18: printed `900003936`, returned `900003938` |
| Review flags | All37 match source-derived policy expectations;14 true,23 false |
| Safety impact of wrong code | Row18 is false for requires_review; a plausible nine-digit incorrect code is not caught by format validation |
| Printed raw placeholder evidence | Five rows lose one token: `1 1`→`1` on one-based rows5,16,23,25,30. These rows remain requires_review=true |

The article error can change exact catalog matching, including matching an unintended product if that incorrect code exists. No catalog lookup or inventory mutation was performed. Preserved aggregate quantity/review counts therefore do not establish critical-field correctness. The five raw-cell changes also fail complete source-evidence retention even though missing dates still trigger review. The previous Document3/4 raw-evidence gate remains passed; this held-out source check adds a limitation rather than rewriting the recorded reference results.

These are source-accuracy findings, **not demonstrated compression regressions**. No matched current-engine original-image request was executed in this task; the historical37-row fixture is not a matched pair from this experiment. D was not tried on the heldout after observing C's errors; it has no demonstrated accuracy advantage here. Do not select or tune a replacement using expected quantities, silently correct returned codes, suppress reviews, or attribute the error to the parser without evidence.

The authorized OnePlus→Ubuntu route and existing endpoint were used. Before/after checks showed no established OCR connections, no diagnostic marker, unchanged API hash and the same active PID42667/start time. The HTTP response was200; no busy condition, failure or retry occurred. No engine/parser/model/transport/default/configuration change, restart, deployment, APK installation, product/delivery/inventory write, commit, push or merge occurred.

### Decision and remaining deployment blockers

**Prefer C over D as the next candidate, while withholding final production compression acceptance.** Both pass the reference critical-field/review/raw-evidence checks; C is13.3% smaller than D and has no measured performance penalty. D's closer name agreement to an OCR baseline does not prove better catalog accuracy, and its behavior on the held-out input is unknown. The newly verified, unflagged code error and incomplete placeholder evidence require explicit accuracy-risk adjudication before approving a compression release. Their cause remains open; this task did not start a new experiment to resolve it. Application defaults remain unchanged and A remains rejected.

Client release blockers also remain Android peak-memory/frame/mobile-network acceptance, supported image/memory-budget confirmation, wider independently verified document coverage, and any intended iOS/picker validation. A build-time compression change/rollback requires a new client build and distribution; no remote transport selector can roll back installed compression constants.

Backend-only transport assessment remains independent: original-image binary multipart is still a candidate, not deployed. Remaining operator gates are privileged effective firewall/permissions verification, inspection of protected backup contents, fresh verified current-production-B code/configuration backup, approved isolated restore rehearsal and explicit deployment authorization. The separate Ubuntu decoded-pixel-limit proposal remains unimplemented; backend decoded-memory exposure is a documented risk, not an authorized change bundled into this decision. See `docs/ocr-operator-gates.md`. No transport source was changed to address OCR accuracy.

### Local evidence for this decision

Private artifacts are in `build/ocr-validation/candidate-selection-20261231/`: `C-versus-D-summary.json`, both direct C/D per-field reports, `document-search.json`, `heldout-image.json`, `heldout-independent-truth.json` (frozen pre-request), `heldout-independent-comparison.json` (initial comparison), `heldout-adjudicated-truth.json`, `heldout-adjudicated-comparison.json`, `heldout-adjudicated-summary.json`, the unchanged returned `heldout-result.json`, `heldout-http.json`, request sentinel, before/after preflights and original-source inspection crops. Detailed business evidence remains private, outside repository/general-purpose logs. `artifact-fingerprints.json` pins these files and the unchanged protected source files. Existing original and C/D image/result fingerprints were checked; no image was regenerated for a completed reference OCR run. All new scripts are in ignored validation storage. Investigation stops here, with no further requests or release actions.


## Final targeted original-versus-C regression adjudication — 2026-12-31

**Final targeted verdict: NO-GO for accepting C under exact protected raw-evidence preservation.** The incorrect article code is an existing OCR recognition defect reproduced with both original and compressed inputs; it is not compression-specific. However, one protected raw-placeholder loss is reproducibly specific to C on this image: row30 retains `1 1` in both original runs and only `1` in both C runs. C remains the preferred candidate from the reference matrix, not an accepted production configuration. The broad matrix was not reopened, defaults and transport were unchanged, and deployment remains unauthorized.

### Provenance and minimal targeted requests

The exact original is `test/fixtures/oneplus6/document.jpg`:2264x3152,1,721,406bytes, SHA-256 `552a3bff483aad37a3621151f3af5c36d06e50ae5959cd4f4186f140b69777e6`, matching the original fixture manifest and the holdout transcription's source fingerprint. This is the same older37-row delivery held out from compression candidate selection, not a document globally unseen to prior parser work.

The saved C image is `build/ocr-validation/candidate-selection-20261231/heldout-C.jpg`:1724x2400,722,763bytes, SHA-256 `b1b2b4a52e6abe7d28708d1d6fa24da8c5eb78a3fb68e0343cb938b40c36ba07`. A separate offline derivation verification regenerated C from that exact original into a new ignored file and reproduced its bytes exactly, using the actual image4.15.1 average/2400/quality85/YUV444 settings, existing header protection, worker isolate and serialized queue. Existing C JPEG/response and adjudicated-truth fingerprints were verified before reuse. No source image, saved response or application constant was overwritten.

One original-image request was executed first. Its protected raw evidence differed from the saved C response, so the minimum repeat check added one original repeat and one C repeat. Thus this task made **three new successful requests: two original, one C repeat**, and reused the prior C response. There were no automatic retries or ambiguous failures. Both originals' complete products arrays are identical; both C products arrays are identical. In each same-input pair, the only full-response difference is processing_seconds. No further OCR request is needed for this observed contrast.

All requests used exact input bytes over the existing authorized OnePlus→Ubuntu multipart path. Six before/after idle checks showed zero established OCR connections, no diagnostic marker, unchanged API SHA-256 `8950b262d75d78620eb2545343062c8c5c1c88106ec39681af9f18c728693ccc` and unchanged PID42667/start08:44:41UTC. All HTTP statuses were200; no busy condition occurred. No engine, Parser V3, model, detector, thread, OpenVINO, service or network setting changed.

| Input / run | HTTP round-trip seconds | Reported OCR seconds | Products / quantity / review |
| --- | --- | --- | --- |
| Original1 | 5.997441 | 5.21 | 37 /230 /14 |
| Original2 | 5.358641 | 4.65 | 37 /230 /14 |
| C1, existing response reused | 5.138530 | 4.84 | 37 /230 /14 |
| C2, targeted repeat | 4.823665 | 4.55 | 37 /230 /14 |

HTTP time covers the OnePlus→Ubuntu request through complete response, excluding Windows SSH transfer, body construction, preprocessing, PocketBase/Caddy and UI. These small sequential samples are not a mobile latency or universal performance benchmark.

### Paired and independently transcribed critical fields

Comparisons use exact array positions with all37 product rows, no code-based join, no silent normalization and the existing `tool/compare_ocr_fields.py`. The independently adjudicated source transcription is unchanged, including the previously documented Z-character correction. All counts below repeat in both runs of each input.

| Field | Original versus C | Original versus printed-source transcription | C versus printed-source transcription |
| --- | --- | --- | --- |
| Article code | All37 identical | 36/37 correct; row18 wrong | Same wrong row18 |
| requested_quantity | All37 identical | All37 match; total230 | Same |
| expiry_date | All37 identical | All37 match, including14 null placeholders | Same |
| batch_number | All37 identical | All37 match after source-character adjudication | Same |
| requires_review | All37 identical |14 true/23 false, matching source-derived policy expectations | Same |
| raw_expiry_batch | Six product rows differ | Eight exact raw-string differences | Five exact raw-string differences |

The source-derived review expectation concerns printed missing dates/placeholders; it is not an independent guarantee that a plausible recognized code is correct. The code mismatch row18 remains false for requires_review in both inputs. In addition to protected evidence, names differ between original/C on11 rows, unit_raw on23, raw_fields on36; difference is identical on all37. Full per-field changes, including raw text and metadata, are saved privately. Those names/units/raw arrays were not fully independently transcribed, so their differences are not reported as source-accuracy error counts.

### Article recognition, review behavior and catalog matching

Printed row18 article code is **900003936**. Both original runs and both C runs return **900003938**, with requires_review=false. The incorrect code is present in returned raw OCR text in both inputs; the printed code is absent there. This is an existing OCR recognition error reproduced with the original, not a compression-specific code regression or evidence of a parser row-association substitution.

The inspected Parser V3 review policy (`pinned-geometric_parser.py:419` onward in the prior investigation evidence) checks code format, duplicate codes, missing quantity/expiry/name and blocking parser issues. The wrong code is still a unique nine-digit number with populated fields. That explains the policy blind spot: requires_review=false does not mean an article code was checked against the source or catalog. No review policy was changed.

An authorized read-only transaction queried the production catalog at `/home/user/pocketbase/pb_data/data.db`, using `mode=ro`, `PRAGMA query_only=ON` and SELECTs only. At the recorded snapshot:

| Exact products.barcode lookup after trim | Matching product records |
| --- | ---: |
| Printed900003936 | 1 |
| Recognized900003938 | 0 |

The running PocketBase executable/cwd/default data directory and its open auxiliary.db path confirm the configured pb_data location. The primary data.db descriptor was not held open at the idle inspection; the catalog was read directly from that configured live database in a single transaction. Current products columns include barcode and catalog_revision but **not supplier_identifiers**. The first query's assumption of that optional field failed and was corrected to the actual schema; the final barcode lookup succeeded. Supplier-mapping counts are unavailable because the field is absent, not because authentication failed. No credentials, full catalog dump, unrelated product names or environment variables were printed.

The existing local client path is precise:

* `lib/screens/delivery_editor_screen.dart:92` `_prepareIdentity` sets articleBarcode=true before calling `ProductMatcher.prepare`.
* `lib/services/product_matcher.dart:22` `articleIdentity` compares trimmed supplierCode exactly to trimmed products.barcode. It does not repair936/938, use fuzzy name fallback or substitute the known source code.
* `lib/services/product_matcher.dart:285` `prepare` leaves productId unset and sets proposedNewProduct=true on a missing non-conflicting code. A unique match instead selects that product and substitutes its catalog name.
* `lib/services/pocketbase_service.dart:225` loads products from the catalog. For this snapshot,938 therefore produces “Нов код” rather than selecting an existing wrong product;936 would match one record. Supplier-aware matching is a separate branch and is not the active articleBarcode path here.
* `lib/services/paddle_document_adapter.dart:79` starts OCR items unchecked and retains the original response/evidence. It does not turn the engine's requires_review boolean into proof of identity. Its code uncertainty check uses `validArticleCode`, which accepts this plausible code (`lib/models/delivery_draft.dart:29`).
* `lib/models/delivery_draft.dart:459` requires every item to be checked with no validation errors for allReviewed. Manual checking is still necessary; engine review=false does not itself finalize inventory.

The immediate risk is an incorrectly proposed new product/code if an operator accepts it, rather than a current existing-product misidentification:938 is absent at this snapshot. If that wrong code exists in a future catalog or stale client cache, the exact-match path could select it. No delivery, product, catalog or inventory action was executed to test either risk. This is a source review of current local matching code plus a live read-only catalog snapshot, not verification of the build installed on a physical phone.

### Raw placeholder adjudication and parser boundary

All listed cells print `1 1`. Both same-input repeats preserve the values shown below. Every row in this table remains requires_review=true and has null normalized expiry/batch under both inputs.

| One-based row | Original raw_expiry_batch | C raw_expiry_batch | Classification |
| --- | --- | --- | --- |
| 5 | `1` | `1` | Existing incomplete evidence in both |
| 13 | `1` | `1 1` | C restores the full printed placeholder |
| 16 | null | `1` | Existing original omission; C partially restores it, still incomplete |
| 23 | `1` | `1` | Existing incomplete evidence in both |
| 25 | `1` | `1` | Existing incomplete evidence in both |
| **30** | **`1 1`** | **`1`** | **Reproducible compression/preprocessing-specific protected-evidence regression** |
| 32 | `1` | `1 1` | C restores the full printed placeholder |

The other seven placeholder rows4,24,27,29,33,36,37 retain `1 1` under both inputs. Thus, of the originally reported five C failures (rows5,16,23,25,30), four are already absent/incomplete with the original; **row30 is newly lost with C**. Improvements on other rows do not cancel a required evidence regression.

The remaining two paired raw-string differences are rows14 and22: original concatenates date+batch without a separating space, while C inserts a space. Both normalized dates and batches remain identical. These are exact protected-string differences and are retained in the report rather than silently normalized; they are formatting differences, distinct from losing a placeholder token.

For row30 (article900006614), the original returned raw-text context contains two separate recognized `1` tokens and assigns both to raw_fields. C's returned row context contains only one `1`, and raw_fields also contains one. The changed token is already absent from C's raw OCR sequence; available evidence does **not** show the earlier Document4-style case of a token recognized correctly but lost only during row association. The frozen parser source joins expiry-region text (`pinned-baseline-geometric_parser.py:353`) and asserts raw_text is unchanged through its name-assembly stage (`pinned-geometric_parser.py:297`).

The exact detector-versus-recognizer mechanism cannot be separated from normal responses without polygons/traces. Reordering or upstream region filtering also cannot be fully excluded. No new diagnostic capture was activated, and no parser compensation was attempted. The defensible conclusion is a repeatable **input/preprocessing-sensitive OCR/evidence regression**, not a proven parser-only association bug or a proven JPEG-quantization-only cause; resizing/interpolation/encoding together distinguish the two images.

### Updated acceptance decision and remaining gates

**Existing code defect:** reproduced equally by original and C, so remove it as evidence of a compression-specific article-code regression. It remains a catalog/review accuracy risk requiring human verification.

**Compression acceptance:** still **NO-GO** under the requested requirement to preserve protected raw expiry evidence: row30 loses one printed placeholder only with C in2/2 runs, while originals retain it in2/2. All other normalized critical business fields and review flags are equivalent between these inputs. The prior Document3/4 reference passes remain valid. C remains the preferred matrix candidate, but it does not meet the complete current acceptance criterion; no replacement was selected and no compression settings were changed. This single heldout does not prove universal original-image or compressed-image accuracy.

**Independent transport:** original-image binary multipart remains a candidate for a separately approved transport-only release; it avoids this newly introduced row30 loss but does not fix existing original-image OCR errors. No multipart source was changed.

**Remaining client gates:** an explicit resolution/owner adjudication of the protected-evidence regression and existing code-recognition risk, wider independently verified real-document coverage, Android peak-memory/frame/mobile-network acceptance, supported decoded-image budget and any intended iOS/picker checks. Build-time compression/default rollback still requires a client build and distribution. Current A defaults remain unchanged and rejected; do not interpret this investigation as authorizing their release.

**Remaining backend deployment gates:** privileged effective firewall/permissions verification, protected-backup inspection, fresh verified current-production-B code/configuration backup, approved isolated restore rehearsal and explicit deployment authorization, as detailed in `docs/ocr-operator-gates.md`. The separate Ubuntu decoded-pixel-limit proposal remains unimplemented; decoded-memory exposure is still a documented risk, not a modification authorized here. No production readiness claim is made.

### Private artifacts and checks

All new files are in the ignored `build/ocr-validation/final-adjudication-20261231/` directory:

* `adjudication-summary.json` and `provenance.json`: exact source/derived fingerprints, derivation verification, request counts, field outcomes, catalog snapshot and verdict.
* `original-run-{1,2}-{result,http,started,summary}.json`, corresponding `*-versus-source.json` and `*-versus-C.json`: unchanged returned responses, timers and complete individual differences.
* `C-repeat-run-2-*`: one targeted repeat of the exact prior C JPEG; its first result is reused from `candidate-selection-20261231/heldout-result.json`.
* `original-repeatability.json`, `C-repeatability.json`, `original-versus-C-complete.json`: exact repeat and full paired comparisons, including every noncritical/raw-text/metadata difference.
* `all-placeholder-rows.json`, `row30-association-evidence.json`, `article-code-raw-evidence.json`: all14 placeholder rows and relevant raw OCR/evidence membership. Business text remains private.
* `catalog-readonly.json`, `catalog-active-database.json`: narrowly scoped current code lookup and runtime-directory provenance. `catalog-blocker.json` retains the resolved initial optional-column assumption failure.
* `derivation-verification-C.jpg`, `derivation-verification.json`, `*-preflight.json`, local scripts and `artifact-fingerprints.json`: byte-equivalent derivation check, safety observations and reproducible analysis.

Original/derived/result/truth hashes and unchanged local app/transport/tool sources were checked. No application or backend source change was needed, so no APK/package was rebuilt. No inventory/catalog mutation, deployment, restart, installation, configuration change, commit, push or merge occurred. Targeted adjudication is complete; stop without further requests or release actions.


## Transport-only release preparation — 2026-12-31

**Local preparation complete; deployment/installation NO-GO pending operator gates and separate approval.** The prepared Flutter release explicitly uses `OCR_TRANSPORT=multipart` and `OCR_COMPRESS=false`. Compression production acceptance remains NO-GO, including C's protected row30 evidence regression. Original JPEG/PNG input bytes are forwarded unchanged; no resize, recompression or re-encoding occurs. Existing compression implementation, defaults and private experiments remain for future work, so both release defines are mandatory. No additional compression experiment or production OCR request occurred in this phase.

The independent release guide is `docs/ocr-transport-only-release.md`. It records the complete build command, exact changed/pre-existing scope, tests, signing/version, deferred defects, staged deployment and rollback. `docs/ocr-operator-gates.md` now presents the exact remaining read-only nftables/full-ruleset and backup-inspection commands, separately approved fresh-backup creation block, exact isolated Linux restore-rehearsal commands and future eight-step deployment order. None of those production/state-changing procedures was executed.

### Local compatibility fix and retained protections

Inspection found original-mode multipart mislabeled PNG as JPEG, while the candidate proxy allowed binary JPEG only. Locally corrected `lib/services/ocr_image_preprocessor.dart` to report header-derived input format and `lib/services/ocr_pipeline.dart` to emit matching PNG/JPEG filename/MIME, without changing bytes. The proxy now accepts both JPEG and PNG only when filename, MIME and signature agree; mismatch/unsupported input still returns415. Legacy Base64 JPEG/PNG remains unchanged. This restores format parity rather than silently converting PNG or relaxing header/signature agreement. Existing25MP header guard and9MiB original limit remain; over-limit originals are rejected, not compressed. Upstream full decode/corrupt-image handling remains unchanged; no claim is made that a signature precheck alone validates an entire image.

Retained: `/api/store/ocr/recognize`, employee authentication, refreshed role checks, shared atomic mixed-format slot, request/upload limits,195-second upstream and205-second client timeouts, legacy error/binder compatibility, complete JSON contract, safe correlation/performance instrumentation and original delivery attachment behavior. Current Ubuntu routing and the allowed OnePlus loopback fallback remain; no provider, URL, Caddy, Tailscale, firewall, engine, Parser V3, model, catalog matching or inventory rule was modified.

### Verification and artifacts

* `flutter analyze --no-pub`: no issues.
* Full Flutter suite with multipart/no-compression defines: **234 passed,7 skipped**. Skips are intentional live/disposable-only and compressed-path-only tests, not counted as passed.
* Disposable PocketBase0.40.4 suite:20 V2 checks,12 catalog checks,4 existing live SDK tests; **14 OCR proxy checks,14 production-B legacy/error comparisons and13 filesystem cleanup observations passed**.
* Two added live Flutter cases send original JPEG/PNG through actual local PB to a localhost mock, with preprocessing forbidden. SHA-256, full37-row response, stored original attachment path/hash and source bytes all remain equivalent.
* Six upstream byte records preserve the real original JPEG SHA-256 `552a3bff483aad37a3621151f3af5c36d06e50ae5959cd4f4186f140b69777e6` and generated PNG format-contract fixture SHA-256 `4800843cc0e08a3f0d741842c5120893456cbda939bd503138133da0ece99082`. The PNG fixture is for format/transport, not OCR-accuracy validation.
* Auth/roles, legacy formats, mismatched MIME/signature, boundaries/limits, atomic contention, native spill cleanup after success/errors/timeout, recovery, response preservation and original-file survival without retries passed. Local mock durations do not measure production OCR or mobile end-to-end latency.
* Signed Android release compilation passed with the existing key and version workflow. Initial `--no-pub` compilation failed from stale generated integration-test plugin registration; normal pub-get/build regenerated metadata, with lockfile unchanged and all validation directories retained. No generated Java was manually patched. The stale earlier output copy is explicitly quarantined and excluded from the release manifest.

Prepared APK: `build/transport-only-release/StoreFlow-1.0.5-6-multipart-original-release.apk`, 57,272,481bytes, version1.0.5+6, application ID `com.expiry_tracker.expiry_tracker`, SHA-256 **`8409dc5f405320f9f758f5fbe820ee4ff9f5b61c0cfab85aaba793fc5b33a8f3`**. Public signing certificate SHA-256 `cfc76ffdc03926a810e27c23a2584df743b8e4476ec3ae3bd52ca772f59cc165` matches the prior signed1.0.4+5 APK. No installation occurred.

Backend archive: `build/backend-v3/releases/store-paddle-proxy.tar.gz`; the adjacent `.sha256` and external `build/transport-only-release/release-manifest.json` pin the final archive. The packager now requires14 passing OCR checks, matching JPEG/PNG byte evidence, legacy/cleanup gates and current tested hook hashes. It packages exactly two hooks, three operator/report documents and SHA256SUMS; only the proxy needs an approved production content change, while the active matching route is retained. The archive's checksum is external to its own bundled README to avoid self-reference. No database, migration, key, model, diagnostic fixture or unrelated hook is bundled.

### Scope review and deferred defects

This phase modified the original-format inspector, Flutter multipart naming/MIME, strict PNG proxy validation, related local tests/package guard and release/operator documentation; it added `test/ocr_original_integration_test.dart`. It did **not** change application compression defaults. Existing timing instrumentation remains intact.

The APK intentionally includes the **identified pre-existing** server-settings/native-error presentation and saved-URL work in `lib/screens/server_settings_screen.dart` / `lib/services/pocketbase_service.dart`, and existing pinned shared-preferences/JNI fixes from pubspec.yaml/lock. Their prior version1.0.4+5 is overridden to1.0.5+6 for this artifact only. Existing delivery-editor OCR timing and image/http_parser dependencies are part of the transport implementation. All dirty files relative to HEAD5d8dec9a0e078262d7db40dd8df11f4bb682b7cb are inventoried with hashes and a private diff under `build/transport-only-release/`; reviewing that broader scope is a distribution gate. No unrelated change was silently reverted or excluded, and nothing was committed/pushed/merged.

Deferred independently: printed article900003936→900003938 with both original/C and no review flag is an existing accuracy/catalog-identity risk (correct code exists, incorrect does not; current client proposes a new product). C's row30 `1 1`→`1` loss is a repeatable compression-specific protected-evidence regression with unchanged review flags. Neither was fixed in the transport release. Original-image transport avoids introducing C's loss but does not cure original-image OCR defects.

### Future staged procedure and remaining gates

The operator sequence is: read-only Ubuntu firewall/current-state verification → separately approved fresh B backup and isolated restore rehearsal → separately approved dual-format **proxy-only** deployment → existing legacy-client acceptance → original JPEG/PNG multipart acceptance → shared concurrency/error/timeout verification → separately approved signed APK installation without clearing data → actual end-to-end mobile-internet measurement. Keep current Ubuntu provider/URL and OnePlus OCR fallback unchanged; never automatically resend an ambiguous OCR request. Stop if OCR is busy.

For rollback, retain a verified fresh B proxy backup and an approved legacy-capable signed client. Installed multipart clients do not switch remotely; arrange a separately approved legacy/no-compression client before restoring a legacy-only B proxy. Restore only B, preserving current routing/drop-ins/Caddy and all data. Do not restore repository A, old loopback-only configuration or inventory as a code rollback. Keep the dual-format backend when rolling back clients alone. See the operator document for exact B/route/drop-in hashes and read-only versus state-changing commands.

Remaining gates: review the identified dirty-workspace scope and deferred accuracy risks, privileged firewall/permissions and protected-backup checks, fresh verified backup/approved restore rehearsal, deployment/install authorization, and physical-device/mobile-network latency/memory acceptance. The separate Ubuntu decoded-pixel-limit proposal remains unimplemented. This is a prepared local transport-only candidate, not production readiness or deployment approval. Stop here; no production request, configuration change, restart, deployment, APK installation, commit, push or merge was performed.
