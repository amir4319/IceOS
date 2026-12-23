#!/usr/bin/env bash
set -Eeuo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BP="$ROOT/apps/IceUpdater/Android.bp"
MANIFEST="$ROOT/apps/IceUpdater/AndroidManifest.xml"
JAVA="$ROOT/apps/IceUpdater/src/com/iceos/updater/MainActivity.java"
VERIFIER="$ROOT/apps/IceUpdater/src/com/iceos/updater/UpdateBundleVerifier.java"
DEVICE="$ROOT/device/iceos/x86_64/device.mk"

for f in "$BP" "$MANIFEST" "$JAVA" "$VERIFIER" "$DEVICE"; do
  [[ -s "$f" ]] || { echo "FAIL: missing or empty $f" >&2; exit 1; }
done

grep -q 'name: "IceUpdater"' "$BP"
grep -q 'certificate: "platform"' "$BP"
grep -q 'privileged: false' "$BP"
grep -q 'IceUpdater' "$DEVICE"
grep -q 'ACTION_OPEN_DOCUMENT' "$JAVA"
grep -q 'ACTION_SEND' "$JAVA"
grep -q 'SHA-256' "$JAVA"
grep -q 'MessageDigest.getInstance("SHA-256")' "$JAVA"
grep -q 'MAX_INSPECT_BYTES' "$JAVA"
grep -q 'وضعیت نصب: غیرفعال' "$JAVA"
grep -q 'Signature.getInstance("Ed25519")' "$VERIFIER"
grep -q 'trustedKey.keyId.equalsIgnoreCase(declaredKeyId)' "$VERIFIER"
grep -q 'payload_sha256' "$VERIFIER"
grep -q 'source_fingerprint' "$VERIFIER"
grep -q 'Build.TIME' "$VERIFIER"
grep -q 'TRUST_KEY_PATH' "$VERIFIER"
grep -q 'کلید عمومی انتشار IceOS در ایمیج سیستم نصب نشده است' "$VERIFIER"

if grep -Eqi 'android:sharedUserId|privileged: true|ProcessBuilder|Runtime\.getRuntime|/dev/block|update_engine' "$BP" "$MANIFEST" "$JAVA" "$VERIFIER"; then
  echo "FAIL: updater UI scaffold contains a privileged execution or raw-partition marker." >&2
  exit 1
fi

python3 - "$MANIFEST" <<'PY'
import sys
import xml.etree.ElementTree as ET
ET.parse(sys.argv[1])
print("AndroidManifest.xml: valid XML")
PY

echo "IceUpdater source and fail-closed verifier static checks passed."
echo "LIMITATION: this is not an Android/Soong compile or OTA installation test."
