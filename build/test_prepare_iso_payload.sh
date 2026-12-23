#!/usr/bin/env bash
set -Eeuo pipefail
ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
SCRIPT="$ROOT/build/prepare_iso_payload.sh"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

bash "$SCRIPT" --help >/dev/null
if bash "$SCRIPT" >/dev/null 2>&1; then
  echo "ERROR: missing arguments were accepted." >&2; exit 1
fi
mkdir "$TMP/apks"
if bash "$SCRIPT" --apk-dir "$TMP/missing" --output-dir "$TMP/out" >/dev/null 2>&1; then
  echo "ERROR: missing APK directory was accepted." >&2; exit 1
fi
if bash "$SCRIPT" --apk-dir "$TMP/apks" --output-dir "$TMP/out" >/dev/null 2>&1; then
  echo "ERROR: empty APK directory was accepted." >&2; exit 1
fi

# Stub Android build-tools to exercise packaging logic without pretending to
# validate real APK contents or cryptographic signatures.
mkdir -p "$TMP/bin" "$TMP/input" "$TMP/success"
cat > "$TMP/bin/aapt" <<'AAPT'
#!/usr/bin/env bash
set -e
[[ "$1" == "dump" && "$2" == "badging" ]]
[[ "$(basename "$3")" != "corrupt.apk" ]]
case "$(basename "$3")" in
  duplicate.apk) pkg="com.iceos.home" ;;
  *) pkg="com.iceos.$(basename "$3" .apk)" ;;
esac
printf "package: name='%s' versionCode='1' versionName='1'\n" "$pkg"
AAPT
cat > "$TMP/bin/apksigner" <<'SIGNER'
#!/usr/bin/env bash
[[ "$1" == "verify" ]]
[[ "$(basename "$3")" != "bad-signature.apk" ]]
SIGNER
chmod +x "$TMP/bin/aapt" "$TMP/bin/apksigner"
printf 'synthetic-not-an-apk\n' > "$TMP/input/home.apk"
PATH="$TMP/bin:$PATH" bash "$SCRIPT" --apk-dir "$TMP/input" --output-dir "$TMP/success"
grep -q $'^home.apk\tcom.iceos.home\t[0-9a-f]\{64\}\tverified$' "$TMP/success/iceos-apks.tsv"
cmp "$TMP/input/home.apk" "$TMP/success/APKS/home.apk"

mkdir -p "$TMP/aapt-failure-input" "$TMP/aapt-failure-output"
printf 'synthetic-unreadable-apk\\n' > "$TMP/aapt-failure-input/corrupt.apk"
if PATH="$TMP/bin:$PATH" bash "$SCRIPT" --apk-dir "$TMP/aapt-failure-input" --output-dir "$TMP/aapt-failure-output" >/dev/null 2>&1; then
  echo "ERROR: unreadable APK was accepted." >&2; exit 1
fi
[[ -d "$TMP/aapt-failure-output" ]] && [[ -z "$(find "$TMP/aapt-failure-output" -mindepth 1 -print -quit)" ]]
[[ -z "$(find "$TMP" -maxdepth 1 -name '.aapt-failure-output.iceos.*' -print -quit)" ]]

mkdir -p "$TMP/signature-failure-input" "$TMP/signature-failure-output"
printf 'synthetic-invalid-signature-apk\\n' > "$TMP/signature-failure-input/bad-signature.apk"
if PATH="$TMP/bin:$PATH" bash "$SCRIPT" --apk-dir "$TMP/signature-failure-input" --output-dir "$TMP/signature-failure-output" >/dev/null 2>&1; then
  echo "ERROR: APK with rejected signature was accepted." >&2; exit 1
fi
[[ -d "$TMP/signature-failure-output" ]] && [[ -z "$(find "$TMP/signature-failure-output" -mindepth 1 -print -quit)" ]]
[[ -z "$(find "$TMP" -maxdepth 1 -name '.signature-failure-output.iceos.*' -print -quit)" ]]

mkdir -p "$TMP/collision"; echo keep > "$TMP/collision/keep.txt"
if PATH="$TMP/bin:$PATH" bash "$SCRIPT" --apk-dir "$TMP/input" --output-dir "$TMP/collision" >/dev/null 2>&1; then
  echo "ERROR: non-empty output directory was accepted." >&2; exit 1
fi
[[ -f "$TMP/collision/keep.txt" ]]

mkdir -p "$TMP/duplicates"; : > "$TMP/input/duplicate.apk"
if PATH="$TMP/bin:$PATH" bash "$SCRIPT" --apk-dir "$TMP/input" --output-dir "$TMP/duplicates" >/dev/null 2>&1; then
  echo "ERROR: duplicate package names were accepted." >&2; exit 1
fi
[[ -d "$TMP/duplicates" ]] && [[ -z "$(find "$TMP/duplicates" -mindepth 1 -print -quit)" ]]
[[ -z "$(find "$TMP" -maxdepth 1 -name '.duplicates.iceos.*' -print -quit)" ]]

mkdir -p "$TMP/unsigned-input"
printf 'synthetic-development-apk\n' > "$TMP/unsigned-input/notes.apk"
PATH="$TMP/bin:$PATH" bash "$SCRIPT" --apk-dir "$TMP/unsigned-input" --output-dir "$TMP/unsigned-output" --allow-unsigned
awk -F '\t' 'NR == 2 { if ($1 != "notes.apk" || $2 != "com.iceos.notes" || length($3) != 64 || $3 ~ /[^0-9a-f]/ || $4 != "unsigned-development") exit 1; found=1 } END { if (!found) exit 1 }' "$TMP/unsigned-output/iceos-apks.tsv"

echo "ISO APK payload argument and packaging tests passed."
