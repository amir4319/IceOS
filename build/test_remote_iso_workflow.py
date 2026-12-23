#!/usr/bin/env python3
"""Static safety checks for the manual self-hosted ISO workflow and boot test."""

from pathlib import Path

path = Path(".github/workflows/remote-pc-iso.yml")
text = path.read_text(encoding="utf-8")
required = [
    "workflow_dispatch:",
    "runs-on: [self-hosted, linux, x64, iceos-aosp-builder]",
    "permissions:",
    "contents: read",
    "bash build/host_preflight.sh --strict",
    "bash build/fetch_aosp.sh --sync",
    "bash build/build_pc_iso.sh",
    "bash build/record_build_manifest.sh",
    "bash build/validate_pc_iso.sh",
    "bash build/test_pc_iso_qemu.sh",
    "actions/upload-artifact@v4",
]
missing = [item for item in required if item not in text]
if missing:
    raise SystemExit("Missing remote-build workflow requirements: " + ", ".join(missing))

for forbidden in ("pull_request:", "push:", "secrets.GITHUB_TOKEN", "secrets.ANDROID_KEY"):
    if forbidden in text:
        raise SystemExit(f"Unexpected workflow trigger or embedded secret reference: {forbidden}")

if "timeout-minutes: 360" not in text:
    raise SystemExit("Remote build job must have an explicit bounded timeout.")

print("Remote ISO workflow safety checks passed.")
