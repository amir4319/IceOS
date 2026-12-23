#!/usr/bin/env bash
set -Eeuo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd -- "$SCRIPT_DIR/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf -- "$TMP"' EXIT

WORKSPACE="$TMP/workspace"
MANIFEST="$WORKSPACE/.repo/manifests"
mkdir -p "$MANIFEST" "$TMP/bin"
git -C "$MANIFEST" init -q -b xylobium-x86
git -C "$MANIFEST" config user.email iceos-test@example.invalid
git -C "$MANIFEST" config user.name IceOS-Test
printf 'test manifest\n' > "$MANIFEST/default.xml"
git -C "$MANIFEST" add default.xml
git -C "$MANIFEST" commit -qm "fixture"
git -C "$MANIFEST" remote add origin https://github.com/BlissOS/platform_manifest.git
mkdir -p "$WORKSPACE/.repo"
# The manifest checkout is sufficient for the helper's existing-workspace guard.
cat > "$TMP/bin/repo" <<'REPO'
#!/usr/bin/env bash
echo "unexpected repo invocation: $*" >&2
exit 99
REPO
chmod +x "$TMP/bin/repo"

export PATH="$TMP/bin:$PATH"
export AOSP_WORKSPACE="$WORKSPACE"
export AOSP_MANIFEST_URL="https://github.com/BlissOS/platform_manifest.git"
export AOSP_BRANCH="xylobium-x86"

bash "$ROOT/build/fetch_aosp.sh" --no-sync >/dev/null

git -C "$MANIFEST" checkout -q -b another-branch
if bash "$ROOT/build/fetch_aosp.sh" --no-sync >"$TMP/mismatch.out" 2>&1; then
  echo "ERROR: mismatched manifest branch was accepted." >&2
  exit 1
fi
grep -q "requested 'xylobium-x86'" "$TMP/mismatch.out"

git -C "$MANIFEST" checkout -q --detach
if bash "$ROOT/build/fetch_aosp.sh" --no-sync >"$TMP/detached.out" 2>&1; then
  echo "ERROR: detached manifest checkout was accepted." >&2
  exit 1
fi
grep -q "Cannot determine the checked-out manifest branch" "$TMP/detached.out"

echo "AOSP fetch branch-guard tests passed."
