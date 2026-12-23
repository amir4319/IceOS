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
import re
import sys
import tempfile

path = Path(sys.argv[1])
with path.open("r", encoding="utf-8", newline="") as stream:
    original = stream.read()

# Match complete make assignment lines, not arbitrary substrings. This avoids
# rewriting similarly named variables or accepting duplicate definitions.
specs = (
    ("RELEASE_OS_TITLE", "BlissOS", "IceOS"),
    ("SHORTEN_RELEASE_OS_TITLE", "BLISS", "ICEOS"),
)
lines = original.splitlines(keepends=True)
updated_lines = list(lines)

for key, upstream, iceos in specs:
    assignment = re.compile(r"^[ \t]*" + re.escape(key) + r"[ \t]*:=")
    candidates = []
    for index, line in enumerate(updated_lines):
        body = line.rstrip("\r\n")
        if assignment.match(body):
            candidates.append((index, body, line[len(body):]))
    if len(candidates) != 1:
        raise SystemExit(
            f"ERROR: refusing unexpected or duplicate {key}; "
            "expected exactly one assignment."
        )

    index, body, ending = candidates[0]
    accepted = re.fullmatch(
        r"([ \t]*" + re.escape(key) + r"[ \t]*:=[ \t]*)"
        + r"(" + re.escape(upstream) + r"|" + re.escape(iceos) + r")"
        + r"([ \t]*)",
        body,
    )
    if accepted is None:
        raise SystemExit(
            f"ERROR: refusing unexpected or partially branded {key}; "
            "expected exactly one upstream or IceOS assignment."
        )
    prefix, value, suffix = accepted.groups()
    if value == upstream:
        updated_lines[index] = prefix + iceos + suffix + ending

updated = "".join(updated_lines)
if updated != original:
    fd, temporary = tempfile.mkstemp(prefix=f".{path.name}.iceos-", dir=str(path.parent))
    try:
        with os.fdopen(fd, "w", encoding="utf-8", newline="") as stream:
            stream.write(updated)
            stream.flush()
            os.fsync(stream.fileno())
        os.chmod(temporary, path.stat().st_mode)
        os.replace(temporary, path)
        directory_fd = os.open(path.parent, os.O_RDONLY)
        try:
            os.fsync(directory_fd)
        finally:
            os.close(directory_fd)
    except BaseException:
        try:
            os.unlink(temporary)
        except FileNotFoundError:
            pass
        raise

print("Ananda-Aropa IceOS media branding is ready.")
PY
