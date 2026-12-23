#!/usr/bin/env bash
set -Eeuo pipefail
ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

makefile="$TMP/Android.mk"
cat > "$makefile" <<'EOF'
RELEASE_OS_TITLE := BlissOS
SHORTEN_RELEASE_OS_TITLE := BLISS
OTHER_SETTING := keep-me
EOF

bash "$ROOT/build/prepare_aaropa_branding.sh" "$makefile" >/dev/null
grep -qx 'RELEASE_OS_TITLE := IceOS' "$makefile"
grep -qx 'SHORTEN_RELEASE_OS_TITLE := ICEOS' "$makefile"
grep -qx 'OTHER_SETTING := keep-me' "$makefile"
first="$(sha256sum "$makefile" | awk '{print $1}')"

# Running twice must leave the already branded file byte-for-byte unchanged.
bash "$ROOT/build/prepare_aaropa_branding.sh" "$makefile" >/dev/null
second="$(sha256sum "$makefile" | awk '{print $1}')"
[[ "$first" == "$second" ]] || {
  echo "FAIL: branding helper is not idempotent." >&2
  exit 1
}

reject_unchanged() {
  local label="$1"
  shift
  printf '%s\n' "$@" > "$makefile"
  local before after
  before="$(sha256sum "$makefile" | awk '{print $1}')"
  if bash "$ROOT/build/prepare_aaropa_branding.sh" "$makefile" >/dev/null 2>&1; then
    echo "FAIL: $label was accepted." >&2
    exit 1
  fi
  after="$(sha256sum "$makefile" | awk '{print $1}')"
  [[ "$before" == "$after" ]] || {
    echo "FAIL: rejected $label input was modified." >&2
    exit 1
  }
}

reject_unchanged "unknown branding" \
  'RELEASE_OS_TITLE := VendorOS' \
  'SHORTEN_RELEASE_OS_TITLE := VENDOR'

reject_unchanged "partially branded makefile" \
  'RELEASE_OS_TITLE := IceOS' \
  'SHORTEN_RELEASE_OS_TITLE := VENDOR'

reject_unchanged "duplicate assignments" \
  'RELEASE_OS_TITLE := BlissOS' \
  'RELEASE_OS_TITLE := IceOS' \
  'SHORTEN_RELEASE_OS_TITLE := BLISS'

reject_unchanged "assignment with unsupported suffix" \
  'RELEASE_OS_TITLE := BlissOS # vendor override' \
  'SHORTEN_RELEASE_OS_TITLE := BLISS'

# A similarly named variable must not be mistaken for the exact target key.
cat > "$makefile" <<'EOF'
PREFIX_RELEASE_OS_TITLE := BlissOS
RELEASE_OS_TITLE := BlissOS
SHORTEN_RELEASE_OS_TITLE := BLISS
EOF
bash "$ROOT/build/prepare_aaropa_branding.sh" "$makefile" >/dev/null
grep -qx 'PREFIX_RELEASE_OS_TITLE := BlissOS' "$makefile"
grep -qx 'RELEASE_OS_TITLE := IceOS' "$makefile"

# CRLF line endings are preserved during a real rewrite.
printf 'RELEASE_OS_TITLE := BlissOS\r\nSHORTEN_RELEASE_OS_TITLE := BLISS\r\n' > "$makefile"
bash "$ROOT/build/prepare_aaropa_branding.sh" "$makefile" >/dev/null
python3 - "$makefile" <<'PY'
from pathlib import Path
import sys
data = Path(sys.argv[1]).read_bytes()
assert data == b"RELEASE_OS_TITLE := IceOS\r\nSHORTEN_RELEASE_OS_TITLE := ICEOS\r\n"
PY

# Symlink inputs are rejected.
ln -s "$makefile" "$TMP/Android-link.mk"
if bash "$ROOT/build/prepare_aaropa_branding.sh" "$TMP/Android-link.mk" >/dev/null 2>&1; then
  echo "FAIL: symlink makefile was accepted." >&2
  exit 1
fi

echo "Ananda-Aropa branding helper tests passed."
