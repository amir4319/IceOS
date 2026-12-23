#!/usr/bin/env bash
set -Eeuo pipefail
ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
SCRIPT="$ROOT/build/build_pc_iso.sh"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

bash "$SCRIPT" --help >/dev/null
grep -Fq 'mktemp "$WORKSPACE/.iceos-iso-build-start.XXXXXX"' "$SCRIPT" || {
  echo "FAIL: ISO build marker must live outside the cleanable product output directory." >&2
  exit 1
}
grep -Fq 'find_new_iso.sh' "$SCRIPT" || {
  echo "FAIL: PC ISO pipeline does not use the fresh-artifact selector." >&2
  exit 1
}
grep -Fq 'prepare_aaropa_branding.sh' "$SCRIPT" || {
  echo "FAIL: PC ISO pipeline does not use the guarded, idempotent branding helper." >&2
  exit 1
}
if grep -Fq "grep -q '^RELEASE_OS_TITLE := BlissOS
# The selected fresh artifact must be validated before it can be linked into
# the stable release filename or removed from its temporary name.
python3 - "$SCRIPT" <<'PY'
from pathlib import Path
import sys
s = Path(sys.argv[1]).read_text()
required = [
    'BUILT_ISO="$(bash "$SCRIPT_DIR/find_new_iso.sh"',
    'bash "$SCRIPT_DIR/validate_pc_iso.sh" "$BUILT_ISO"',
    'ln -- "$BUILT_ISO" "$FINAL_ISO"',
    'rm -- "$BUILT_ISO"',
    'sha256sum "$FINAL_ISO"',
]
positions = [s.find(item) for item in required]
if any(pos < 0 for pos in positions):
    raise SystemExit("FAIL: expected fresh ISO validation/publication/hash steps are missing.")
if positions != sorted(positions):
    raise SystemExit("FAIL: ISO validation, publication, cleanup, and hashing are out of order.")
PY
if bash "$SCRIPT" --jobs 0 >/dev/null 2>&1; then
  echo "FAIL: zero build jobs were accepted." >&2
  exit 1
fi
if bash "$SCRIPT" --installer-source unknown >/dev/null 2>&1; then
  echo "FAIL: unknown installer flavor was accepted." >&2
  exit 1
fi
if AOSP_WORKSPACE="$TMP/not-a-source-tree" bash "$SCRIPT" --workspace "$TMP/not-a-source-tree" >/dev/null 2>&1; then
  echo "FAIL: missing source tree was accepted." >&2
  exit 1
fi
echo "PC ISO build-pipeline argument and preflight tests passed."
" "$SCRIPT"; then
  echo "FAIL: PC ISO pipeline still rejects an already IceOS-branded checkout." >&2
  exit 1
fi

# The selected fresh artifact must be validated before it can be linked into
# the stable release filename or removed from its temporary name.
python3 - "$SCRIPT" <<'PY'
from pathlib import Path
import sys
s = Path(sys.argv[1]).read_text()
required = [
    'BUILT_ISO="$(bash "$SCRIPT_DIR/find_new_iso.sh"',
    'bash "$SCRIPT_DIR/validate_pc_iso.sh" "$BUILT_ISO"',
    'ln -- "$BUILT_ISO" "$FINAL_ISO"',
    'rm -- "$BUILT_ISO"',
    'sha256sum "$FINAL_ISO"',
]
positions = [s.find(item) for item in required]
if any(pos < 0 for pos in positions):
    raise SystemExit("FAIL: expected fresh ISO validation/publication/hash steps are missing.")
if positions != sorted(positions):
    raise SystemExit("FAIL: ISO validation, publication, cleanup, and hashing are out of order.")
PY
if bash "$SCRIPT" --jobs 0 >/dev/null 2>&1; then
  echo "FAIL: zero build jobs were accepted." >&2
  exit 1
fi
if bash "$SCRIPT" --installer-source unknown >/dev/null 2>&1; then
  echo "FAIL: unknown installer flavor was accepted." >&2
  exit 1
fi
if AOSP_WORKSPACE="$TMP/not-a-source-tree" bash "$SCRIPT" --workspace "$TMP/not-a-source-tree" >/dev/null 2>&1; then
  echo "FAIL: missing source tree was accepted." >&2
  exit 1
fi
echo "PC ISO build-pipeline argument and preflight tests passed."
