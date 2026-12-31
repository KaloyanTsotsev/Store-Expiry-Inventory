# OCR operator verification, backup rehearsal and separate Ubuntu proposal

## Transport-only release operator sequence — prepared, not executed

Release configuration is `OCR_TRANSPORT=multipart`, `OCR_COMPRESS=false`. Only the dual-format `pb_hooks/lib/paddle_proxy.js` is to be replaced after separate deployment approval. The packaged route is for verification: retain the active route when its recorded hash matches. Preserve `STORE_OCR_PROVIDER=paddle-v5`, the current Ubuntu URL, Caddy, Tailscale, firewall, OnePlus loopback fallback and all other hooks/data. Both allowed OCR destinations remain in the proxy; fallback switching is a separate operator action, never an automatic retry.

The commands in **Read-only privileged checks** below are the exact outstanding live checks. They do not create backup files, extract archives, reload firewall rules or restart services. In addition to the dedicated nft table, the operator must inspect the effective full ruleset for earlier accepts/bypass chains:

```sh
# Ubuntu; read-only. Enter sudo authentication only in your own terminal.
sudo nft -a list table inet store_ocr_guard
sudo nft -a list ruleset
```

Use the existing OnePlus archive verification commands below to inspect `/home/user/storeflow-ocr-backup-20261231-102849/pocketbase-ocr-config.tar.gz`. Root-only access and its exact contents remain operator gates. Stop if current live B/route/drop-in hashes differ from the recorded values. Do not treat an uninspected historical archive as a verified rollback.

**State-changing, separately approved:** execute the fresh-backup block below only after authorization to create production backup files. Verify archive member hashes against live B, route and current Ubuntu drop-in before proceeding. Transfer a verified private copy through the separately approved secure channel for rehearsal; do not make a protected backup public or print environment-file contents.

### Exact isolated Linux restore-rehearsal commands — separate approval required

These commands create files and, for the extraction, apply ownership/modes in a disposable Linux directory. They are **not read-only** and have not been run. Run on an approved Linux rehearsal host, not in an active service directory. Supply the actual securely transferred archive and the independently recorded archive checksum; never use the placeholder checksum below as approval to continue.

```sh
set -eu
umask 077
archive='/approved/private/path/current-B-code-config.tar.gz'
expected_archive_sha='<SHA-256 recorded at approved backup creation>'
actual_archive_sha=$(sha256sum "$archive" | cut -d ' ' -f 1)
test "$actual_archive_sha" = "$expected_archive_sha" || exit 1

# Read-only archive safety validation before any extraction.
python3 - "$archive" <<'PY'
import sys, tarfile
expected = {
 'home/user/pocketbase/pb_hooks/lib/paddle_proxy.js',
 'home/user/pocketbase/pb_hooks/ocr_v3.pb.js',
 'etc/systemd/system/pocketbase.service',
 'etc/systemd/system/pocketbase.service.d/95-store-paddle.conf',
 'etc/systemd/system/pocketbase.service.d/storeflow-catalog.conf',
 'etc/systemd/system/pocketbase.service.d/v2.conf',
 'etc/systemd/system/storeflow-caddy.service',
 'home/user/storeflow-proxy/Caddyfile.next',
}
with tarfile.open(sys.argv[1], 'r:gz') as archive:
    members = archive.getmembers()
    assert len(members) == len(expected)
    assert {m.name for m in members} == expected
    assert all(m.isfile() and not m.name.startswith('/') and
               '..' not in m.name.split('/') for m in members)
print('Exact eight regular-file members verified')
PY

# State changes start here, only after rehearsal authorization.
rehearsal_parent="$HOME/storeflow-ocr-rehearsal"
mkdir -p "$rehearsal_parent"
rehearsal=$(mktemp -d "$rehearsal_parent/restore.XXXXXX")
test -z "$(ls -A "$rehearsal")" || exit 1
case "$(realpath "$rehearsal")" in
  "$(realpath "$rehearsal_parent")"/restore.*) ;;
  *) exit 1 ;;
esac
sudo tar --same-owner --same-permissions -xzf "$archive" -C "$rehearsal"

# Read-only extracted-source and metadata checks.
restored_proxy="$rehearsal/home/user/pocketbase/pb_hooks/lib/paddle_proxy.js"
restored_route="$rehearsal/home/user/pocketbase/pb_hooks/ocr_v3.pb.js"
restored_dropin="$rehearsal/etc/systemd/system/pocketbase.service.d/95-store-paddle.conf"
test "$(sudo sha256sum "$restored_proxy" | cut -d ' ' -f 1)" = '866431f0fc9a7a00e97f26eb4f1c88dc1ea4286cc41d2eb1e68dc114c253c84c'
test "$(sudo sha256sum "$restored_route" | cut -d ' ' -f 1)" = 'bda44ae94326908bd1632f669bc655c8f648cb086960a3bcaf1ce4c7fce2db4c'
test "$(sudo sha256sum "$restored_dropin" | cut -d ' ' -f 1)" = '09d8e8795ba4b01b5f878980e5aba39197b18b1c151b077e7ba487930ea6a131'
sudo tar -tzvf "$archive"
sudo find "$rehearsal" -type f -exec stat -c '%U:%G %a %s %n' {} \;
```

Compare the extracted source against the immutable repository B fixture on the rehearsal/development host (`cmp` or SHA-256); preserve the archive's Unix ownership/mode listing for review. Then run the existing disposable Windows PocketBase compatibility command in **Restore rehearsal** below. That command creates only local test data. No production service or database is started/restored by the rehearsal. Keep the approved rehearsal path and output as evidence; do not recursively clear user data.

### Future staged deployment order — not authorized by preparation

1. Operator verifies the effective Ubuntu nftables ruleset, service/file ownership and current production hook/routing hashes using read-only commands.
2. Obtain approval for a fresh current-B code/configuration backup, verify all archive hashes and complete the isolated restore rehearsal. Consistent data backups, if required, use their separately approved process.
3. After separate deployment approval, stage and checksum the reviewed backend archive, then replace **only** the dual-format proxy. Retain the matching active route and Ubuntu routing/drop-ins. Do not deploy migrations, fixtures, parser/models or other hooks. Any required PocketBase reload/restart requires that maintenance authorization.
4. Verify an existing legacy client before changing any installed client. This is future controlled production OCR testing, not permission to issue requests during preparation.
5. Verify original JPEG and PNG multipart requests, response preservation and original attachment hashes under the approved test scope.
6. Verify mixed legacy/multipart atomic contention, timeout recovery and unchanged error contract without interfering with normal OCR work; stop if busy.
7. Only after backend acceptance and separate install approval, verify the approved APK checksum/signing certificate/version and install the transport-only Flutter release without clearing app data. Current preparation installs nothing.
8. Measure real end-to-end OCR latency over mobile internet, separating upload/network, service OCR, JSON/adaptation and display intervals. No 10–15second claim is made in advance.

**Rollback:** preserve an approved legacy-capable signed APK and the fresh B backup before deployment. An installed multipart build has no remote transport switch; use a separately approved `OCR_TRANSPORT=legacy`, `OCR_COMPRESS=false` signed rebuild/compatible retained client before restoring a legacy-only B proxy. Restore only the verified B proxy under maintenance approval; retain current Ubuntu provider/URL, unchanged route/Caddy and OnePlus OCR fallback. Never restore repository A, an old loopback-only environment file, databases or historical inventory as a code rollback. Keep the dual-format backend if legacy clients alone are rolled back. Routing fallback to OnePlus loopback is separate from transport rollback and must preserve authorized network restrictions; it is not an automatic resend after an ambiguous OCR result.

Prepared 2026-12-31. **No production deployment, backup creation, restore, restart, installation or configuration change is authorized by the current task.** This document contains operator procedures, not actions performed by the agent. Enter any sudo authentication only in the operator's own terminal; never send passwords/private keys through chat.

## Read-only privileged checks

On Ubuntu, connect with `ssh -t fynraeth@100.97.247.4`, then run:

```sh
sudo nft -a list table inet store_ocr_guard
sudo stat -c '%U:%G %a %s %n' \
  /etc/store-ocr/firewall.nft \
  /etc/systemd/system/store-ocr-firewall.service \
  /etc/systemd/system/store-ocr-warm.service \
  /etc/systemd/system/store-ocr-warm.service.d/network.conf \
  /home/fynraeth/store-ocr-migration/ocr-paddle-test/ocr_api_warm.py
systemctl show store-ocr-firewall.service \
  --property=ActiveState,Result,ExecMainStatus,ExecMainStartTimestamp
systemctl show store-ocr-warm.service \
  --property=ActiveState,MainPID,User,Group,WorkingDirectory,FragmentPath,DropInPaths
ss -lntp 'sport = :8765'
```

Compare active rules against the inspected source: accept loopback TCP8765; accept tailscale0 source100.126.114.79 to100.97.247.4 TCP8765; drop other TCP8765. Investigate missing chains, order differences or any earlier bypass path. Listing the dedicated table does not prove that all other tables/tailnet ACLs are safe; assess the effective packet path if rules differ. These commands do not reload/apply/delete any rules.

On OnePlus, connect with `ssh -t user@100.126.114.79`, then run:

```sh
archive=/home/user/storeflow-ocr-backup-20261231-102849/pocketbase-ocr-config.tar.gz
sudo stat -c '%U:%G %a %s %n' "$archive"
sudo sha256sum "$archive"
sudo tar -tzvf "$archive"
stat -c '%U:%G %a %s %n' \
  /home/user/pocketbase/pb_hooks/lib/paddle_proxy.js \
  /home/user/pocketbase/pb_hooks/ocr_v3.pb.js \
  /etc/systemd/system/pocketbase.service \
  /etc/systemd/system/pocketbase.service.d/95-store-paddle.conf \
  /etc/systemd/system/pocketbase.service.d/storeflow-catalog.conf \
  /etc/systemd/system/pocketbase.service.d/v2.conf \
  /etc/systemd/system/storeflow-caddy.service \
  /home/user/storeflow-proxy/Caddyfile.next
sha256sum /home/user/pocketbase/pb_hooks/lib/paddle_proxy.js
sha256sum /home/user/pocketbase/pb_hooks/ocr_v3.pb.js
sha256sum /etc/systemd/system/pocketbase.service.d/95-store-paddle.conf
```

The current rollback target **B** must have proxy SHA-256:

`866431f0fc9a7a00e97f26eb4f1c88dc1ea4286cc41d2eb1e68dc114c253c84c`

Current route hash: `bda44ae94326908bd1632f669bc655c8f648cb086960a3bcaf1ce4c7fce2db4c`; current Ubuntu OCR drop-in hash: `09d8e8795ba4b01b5f878980e5aba39197b18b1c151b077e7ba487930ea6a131`. Stop and re-audit if live fingerprints have changed. The audit found the existing archive root:root0600 and15,536 bytes; its contents were not readable by the agent.

To inspect an archived hook's hash without printing its contents or extracting files:

```sh
set -o pipefail
# Substitute the exact member name shown by tar -tzvf, without guessing.
proxy_member='<exact archived member ending pb_hooks/lib/paddle_proxy.js>'
sudo tar -xOf "$archive" "$proxy_member" | sha256sum
```

Repeat with the exact archived route/drop-in member names if present. Do not print entire environment files, private keys or database contents. An archive containing repository A or the pre-Ubuntu drop-in is not a verified rollback to B. File existence, successful tar listing and hash checks do not replace restore rehearsal.

## Fresh current-B backup — separate operator approval required

The following writes production backup files. **Do not run it under the read-only/gate-closure authorization.** Obtain separate approval first. Record a change-free maintenance interval, current version, PID/start time and hashes before/after; do not combine this with deployment or routing changes. This is a code/configuration backup, not a live SQLite/data backup.

```sh
expected_b=866431f0fc9a7a00e97f26eb4f1c88dc1ea4286cc41d2eb1e68dc114c253c84c
actual_b=$(sha256sum /home/user/pocketbase/pb_hooks/lib/paddle_proxy.js | cut -d ' ' -f 1)
test "$actual_b" = "$expected_b" || exit 1
backup_dir="/home/user/storeflow-ocr-backups/current-B-$(date -u +%Y%m%dT%H%M%SZ)"
sudo install -d -m 700 -o root -g root "$backup_dir"
sudo tar -czf "$backup_dir/current-B-code-config.tar.gz" -C / \
  home/user/pocketbase/pb_hooks/lib/paddle_proxy.js \
  home/user/pocketbase/pb_hooks/ocr_v3.pb.js \
  etc/systemd/system/pocketbase.service \
  etc/systemd/system/pocketbase.service.d/95-store-paddle.conf \
  etc/systemd/system/pocketbase.service.d/storeflow-catalog.conf \
  etc/systemd/system/pocketbase.service.d/v2.conf \
  etc/systemd/system/storeflow-caddy.service \
  home/user/storeflow-proxy/Caddyfile.next
sudo chmod 600 "$backup_dir/current-B-code-config.tar.gz"
sudo tar -tzvf "$backup_dir/current-B-code-config.tar.gz"
sudo sha256sum "$backup_dir/current-B-code-config.tar.gz"
sha256sum /home/user/pocketbase/pb_hooks/lib/paddle_proxy.js
```

Record the archive SHA-256 and exact directory privately. Verify archived proxy, route and OCR drop-in hashes with `tar -xOf ... | sha256sum`; verify the live hashes still match after the backup. Retain ownership/mode metadata from the archive and stat output. If data backup is independently required, use the existing separately approved consistent PocketBase backup process; do not treat a live filesystem copy of SQLite as a verified data backup.

## Restore rehearsal — separate approval required

No restore rehearsal was performed. After explicit approval, transfer the fresh private archive through the approved secure channel to a private, ignored development/rehearsal directory. Verify its recorded SHA-256 before extraction; review the member list for only the eight intended relative paths and no traversal/absolute destinations. Extract into a **new empty disposable directory**, never `/`, `/home/user/pocketbase`, or another active service directory. Preserve the archive itself; do not clear application data.

Verify the extracted proxy matches the full B fingerprint above and is byte-identical to `backend/test/fixtures/ocr_proxy_production_b.js`. The fixture is protected from Git line-ending conversion by `.gitattributes`; the test harness asserts the exact B hash. Verify extracted route/drop-in hashes and ownership/mode records as well. A platform that cannot preserve Unix ownership/modes needs a separate Linux metadata rehearsal.

The existing local regression command exercises these exact B bytes side-by-side with the candidate using PocketBase0.40.4 and a localhost mock:

```powershell
python backend/tool/test_backend.py --binary build/backend-v2/downloads/windows_amd64/bin/pocketbase.exe --catalog --flutter
```

The disposable copies substitute only the localhost test port and one-second test timeout, never a production destination. Confirm all legacy/error comparisons and restored-source hashes; retain `ocr-transport-gates.json` and source-bound report. This demonstrates functional source compatibility after verifying extraction; it does not start production units or validate a production database restore.

For a future **approved code rollback**, first ensure every active client can use legacy transport. The selector is build-time; installed multipart clients do not switch remotely. Restore only the verified B proxy from the fresh backup, preserve the current Ubuntu URL/provider, and restart only PocketBase under the separate maintenance approval. The route is unchanged. Do not restore repository A, old loopback routing, pb_data, unrelated hooks or historical inventory. Do not combine server-routing fallback with a transport rollback.

## Separate minimal Ubuntu pre-decode proposal — not implemented

Target only `/home/fynraeth/store-ocr-migration/ocr-paddle-test/ocr_api_warm.py`, after `uploaded.save(image_path)` and **before** sending the image path to the worker. Use the already-installed Pillow header API to inspect JPEG/PNG dimensions before worker `cv2.imread` allocates the first raster. Do not import/run the engine or parser to inspect dimensions. Keep OpenCV full-image validation, existing worker timeout/lock, models, detector resolution, threads and Parser V3 unchanged.

Proposed logic, requiring a separate reviewed API change and tests:

```python
# Proposal only: this constant does not exist in the active Ubuntu API.
MAX_DECODED_PIXELS = 25_000_000  # provisional; requires owner acceptance
from PIL import Image, UnidentifiedImageError

try:
    with Image.open(image_path, formats=("JPEG", "PNG")) as header:
        width, height = header.size
        if width <= 0 or height <= 0:
            return jsonify({"error": "Invalid image"}), 400
        if width > MAX_DECODED_PIXELS // height:
            return jsonify({"error": "Image dimensions exceed limit"}), 413
except (UnidentifiedImageError, OSError, ValueError, Image.DecompressionBombError):
    return jsonify({"error": "Invalid image"}), 400
# Existing worker/full decoding follows; do not treat header validity as full validity.
```

Pixel area is unaffected by EXIF rotation/mirroring; no raster transpose/load is needed for this check. Reject unknown formats through the existing error envelope, keep the10MiB HTTP body limit, and test malformed headers, JPEG/PNG at/below/above25MP, forged dimensions,16-bit PNG, current16MP originals, worker cleanup/timeouts and next-request recovery in an isolated copy. Add an appropriate header-parser error policy after verifying installed Pillow exception behavior; no unreviewed snippet should be copied directly to production.

**Legacy-client impact:** a server25MP cap would reject previously accepted >25MP images even if their encoded file is below9MiB. Existing legacy apps have no dimension guard and may present a generic413 size error. Current Document3/4 originals (16,036,032 pixels) fit. This input-contract restriction is a separate decision and is **not required or authorized as part of the backend transport-only deployment**. Pixel count alone does not bound all memory:16-bit RGBA and metadata/decoder workspace can exceed8-bit RGB estimates. Validate a real memory budget before accepting25MP as a production policy.
