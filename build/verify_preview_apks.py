#!/usr/bin/env python3
"""Verify the eight packaged IceOS preview APKs before CI publishes them."""

from __future__ import annotations

import argparse
import re
import subprocess
import sys
import zipfile
from pathlib import Path

EXPECTED = {
    "IceHome": "com.iceos.home",
    "IceExplorer": "com.iceos.explorer",
    "IceSettings": "com.iceos.settings",
    "IceDock": "com.iceos.dock",
    "IceControlCenter": "com.iceos.controlcenter",
    "IceNotes": "com.iceos.notes",
    "IcePDF": "com.iceos.pdf",
    "IceWindow": "com.iceos.window",
}


def run(command: list[str]) -> str:
    result = subprocess.run(command, check=False, capture_output=True, text=True)
    if result.returncode:
        raise RuntimeError(
            f"Command failed ({result.returncode}): {' '.join(command)}\n"
            f"{result.stdout}\n{result.stderr}"
        )
    return result.stdout + result.stderr


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--apk-dir", required=True, type=Path)
    parser.add_argument("--build-tools", required=True, type=Path)
    args = parser.parse_args()

    aapt = args.build_tools / "aapt"
    apksigner = args.build_tools / "apksigner"
    if not aapt.is_file() or not apksigner.is_file():
        raise SystemExit("ERROR: Android build-tools aapt/apksigner not found")

    actual = {p.name for p in args.apk_dir.glob("*-preview.apk")}
    expected_files = {f"{name}-preview.apk" for name in EXPECTED}
    if actual != expected_files:
        raise SystemExit(
            f"ERROR: APK set mismatch; missing={sorted(expected_files - actual)}, "
            f"unexpected={sorted(actual - expected_files)}"
        )

    signer_digests: set[str] = set()
    for module, package in EXPECTED.items():
        apk = args.apk_dir / f"{module}-preview.apk"
        with zipfile.ZipFile(apk) as archive:
            bad_member = archive.testzip()
            if bad_member:
                raise SystemExit(f"ERROR: corrupt ZIP member in {apk.name}: {bad_member}")
            if "AndroidManifest.xml" not in archive.namelist():
                raise SystemExit(f"ERROR: {apk.name} has no compiled AndroidManifest.xml")
            if "classes.dex" not in archive.namelist():
                raise SystemExit(f"ERROR: {apk.name} has no classes.dex")

        badging = run([str(aapt), "dump", "badging", str(apk)])
        package_match = re.search(r"^package: name='([^']+)'", badging, re.MULTILINE)
        if not package_match or package_match.group(1) != package:
            found = package_match.group(1) if package_match else "missing"
            raise SystemExit(
                f"ERROR: {apk.name} package mismatch; expected {package}, found {found}"
            )
        if module != "IceHome" and "launchable-activity:" not in badging:
            raise SystemExit(f"ERROR: {apk.name} has no launcher activity")
        if module == "IceHome" and "launchable-activity:" in badging:
            raise SystemExit("ERROR: IceHome must be a HOME app, not an app-drawer launcher")

        signature = run([str(apksigner), "verify", "--verbose", "--print-certs", str(apk)])
        digest_match = re.search(
            r"Signer #1 certificate SHA-256 digest: ([0-9a-fA-F]+)", signature
        )
        if not digest_match:
            raise SystemExit(f"ERROR: no signer certificate digest reported for {apk.name}")
        signer_digests.add(digest_match.group(1).lower())
        print(f"OK {module}: package, manifest, DEX, ZIP and APK signature")

    if len(signer_digests) != 1:
        raise SystemExit("ERROR: preview APKs do not share one signing certificate")
    sums = args.apk_dir / "SHA256SUMS"
    if not sums.is_file():
        raise SystemExit("ERROR: SHA256SUMS is missing")
    print("All eight preview APKs passed package-level verification.")
    print("Shared preview signing certificate verified.")
    return 0


if __name__ == "__main__":
    try:
        raise SystemExit(main())
    except (OSError, zipfile.BadZipFile, RuntimeError) as exc:
        print(f"ERROR: {exc}", file=sys.stderr)
        raise SystemExit(1)
