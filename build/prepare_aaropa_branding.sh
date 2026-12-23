#!/usr/bin/env bash
set -Eeuo pipefail

if [[ "$#" -ne 1 ]]; then
  echo "Usage: prepare_aaropa_branding.sh PATH_TO_AAROPA_ANDROID_MK" >&2
  exit 2
fi
MAKEFILE="$1"
[[ -f "$MAKEFILE" && ! -L "$MAKEFILE" ]] || {
  echo "ERROR: expected a regular, non-symlink Ananda-Aropa Android.mk." >&2
  exit 1
}

python3 - "$MAKEFILE" <<'PY'
from pathlib import Path
import os
import sys
import tempfile

path = Path(sys.argv[1])
original = path.read_text()
pairs = (
    ("RELEASE_OS_TITLE", "BlissOS", "IceOS"),
    ("SHORTEN_RELEASE_OS_TITLE", "BLISS", "ICEOS"),
)
updated = original
for key, upstream, iceos in pairs:
    upstream_line = f"{key} := {upstream}"
    iceos_line = f"{key} := {iceos}"
    if updated.count(upstream_line) == 1 and updated.count(iceos_line) == 0:
        updated = updated.replace(upstream_line, iceos_line, 1)
    elif updated.count(iceos_line) == 1 and updated.count(upstream_line) == 0:
        pass
    else:
        raise SystemExit(
            f"ERROR: refusing unexpected or partially branded {key}; "
            f"expected exactly one upstream or IceOS assignment."
        )

if updated != original:
    fd, temporary = tempfile.mkstemp(prefix=f".{path.name}.iceos-", dir=str(path.parent))
    try:
        with os.fdopen(fd, "w") as stream:
            stream.write(updated)
            stream.flush()
            os.fsync(stream.fileno())
        os.chmod(temporary, path.stat().st_mode)
        os.replace(temporary, path)
    except BaseException:
        try:
            os.unlink(temporary)
        except FileNotFoundError:
            pass
        raise

print("Ananda-Aropa IceOS media branding is ready.")
PY
