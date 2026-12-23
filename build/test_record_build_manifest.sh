#!/usr/bin/env bash
set -Eeuo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd -- "$SCRIPT_DIR/.." && pwd)"
SCRIPT="$ROOT_DIR/build/record_build_manifest.sh"
TMP="$(mktemp -d)"
trap 'rm -rf -- "$TMP"' EXIT

WORKSPACE="$TMP/workspace"
mkdir -p "$WORKSPACE/.repo" "$WORKSPACE/out/target/product/x86_64_tablet" "$TMP/bin"
printf 'artifact-data\n' > "$WORKSPACE/out/target/product/x86_64_tablet/system.img"
cat > "$TMP/bin/repo" <<'EOF'
#!/usr/bin/env bash
if [[ "$*" == "manifest -r" ]]; then
  echo '<manifest revision="test"/>'
else
  exit 2
fi
EOF
chmod +x "$TMP/bin/repo"

REPORT="$TMP/reports/build-report.txt"
mkdir -p "$(dirname "$REPORT")"
printf 'old report\n' > "$REPORT"
PATH="$TMP/bin:$PATH" AOSP_WORKSPACE="$WORKSPACE" ICEOS_BUILD_REPORT="$REPORT" \
  bash "$SCRIPT" "$WORKSPACE/out/target/product/x86_64_tablet"

grep -q 'IceOS generic x86_64 PC Build Report' "$REPORT"
grep -q '<manifest revision="test"/>' "$REPORT"
grep -q 'system.img' "$REPORT"
if grep -q '^old report$' "$REPORT"; then
  echo "ERROR: old report content was not replaced." >&2
  exit 1
fi
if find "$(dirname "$REPORT")" -maxdepth 1 -name '.iceos-build-report.*' | grep -q .; then
  echo "ERROR: temporary report file was left behind." >&2
  exit 1
fi

mkdir "$TMP/report-is-directory"
if PATH="$TMP/bin:$PATH" AOSP_WORKSPACE="$WORKSPACE" ICEOS_BUILD_REPORT="$TMP/report-is-directory" \
  bash "$SCRIPT" "$WORKSPACE/out/target/product/x86_64_tablet" >/dev/null 2>&1; then
  echo "ERROR: directory report destination was accepted." >&2
  exit 1
fi

if AOSP_WORKSPACE="$TMP/missing-workspace" ICEOS_BUILD_REPORT="$TMP/no-report.txt" \
  bash "$SCRIPT" >/dev/null 2>&1; then
  echo "ERROR: missing AOSP workspace was accepted." >&2
  exit 1
fi

echo "Build report writer tests passed."
