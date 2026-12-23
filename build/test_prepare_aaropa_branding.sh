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

# Unknown branding must fail without modifying the input.
cat > "$makefile" <<'EOF'
RELEASE_OS_TITLE := VendorOS
SHORTEN_RELEASE_OS_TITLE := VENDOR
EOF
before="$(sha256sum "$makefile" | awk '{print $1}')"
if bash "$ROOT/build/prepare_aaropa_branding.sh" "$makefile" >/dev/null 2>&1; then
  echo "FAIL: unknown upstream branding was accepted." >&2
  exit 1
fi
after="$(sha256sum "$makefile" | awk '{print $1}')"
[[ "$before" == "$after" ]] || {
  echo "FAIL: rejected branding input was modified." >&2
  exit 1
}

# A partially branded makefile must also fail without changing either line.
cat > "$makefile" <<'EOF'
RELEASE_OS_TITLE := IceOS
SHORTEN_RELEASE_OS_TITLE := VENDOR
EOF
before="$(sha256sum "$makefile" | awk '{print $1}')"
if bash "$ROOT/build/prepare_aaropa_branding.sh" "$makefile" >/dev/null 2>&1; then
  echo "FAIL: partially branded makefile was accepted." >&2
  exit 1
fi
after="$(sha256sum "$makefile" | awk '{print $1}')"
[[ "$before" == "$after" ]] || {
  echo "FAIL: partially branded makefile was modified." >&2
  exit 1
}

# Symlink inputs are rejected.
ln -s "$makefile" "$TMP/Android-link.mk"
if bash "$ROOT/build/prepare_aaropa_branding.sh" "$TMP/Android-link.mk" >/dev/null 2>&1; then
  echo "FAIL: symlink makefile was accepted." >&2
  exit 1
fi

echo "Ananda-Aropa branding helper tests passed."
