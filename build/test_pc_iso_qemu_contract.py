#!/usr/bin/env python3
"""Static contract tests for the bounded QEMU PC ISO boot smoke test."""

from pathlib import Path

script = Path("build/test_pc_iso_qemu.sh").read_text(encoding="utf-8")
workflow = Path(".github/workflows/remote-pc-iso.yml").read_text(encoding="utf-8")
ci = Path(".github/workflows/ci.yml").read_text(encoding="utf-8")

required_script = [
    "qemu-system-x86_64",
    "timeout --signal=TERM --kill-after=10",
    "-machine q35,accel=tcg",
    "-cdrom",
    "-boot order=d,menu=on",
    "-serial",
    "-d guest_errors",
    "run_one bios",
    "run_one uefi",
    "QEMU process remains alive",
    "does not prove",
]
missing = [item for item in required_script if item not in script]
if missing:
    raise SystemExit("Missing QEMU smoke-test safeguards/features: " + ", ".join(missing))

if "build/test_pc_iso_qemu.sh" not in workflow:
    raise SystemExit("Remote ISO workflow does not invoke the QEMU boot smoke test.")
if "qemu-system-x86_64" not in workflow:
    raise SystemExit("Remote ISO workflow does not preflight QEMU.")
if "build/test_pc_iso_qemu.sh" not in ci or "build/test_pc_iso_qemu_contract.py" not in ci:
    raise SystemExit("CI does not validate the QEMU boot smoke-test tooling.")

print("QEMU PC ISO boot-test contract checks passed.")
