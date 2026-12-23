#!/usr/bin/env python3
"""Verify the eight packaged IceOS preview APKs before CI publishes them."""

from __future__ import annotations

import argparse
import hashlib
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
SHA256_LINE = re.compile(r"^([0-9a-fA-F]{64})  (?:\./)?([A-Za-z0-9_-]+-preview\.apk)$")


def run(command: list[str]) -> str:
    result = subprocess.run(command, check=False, capture_output=True, text=True)
    if result.returncode:
        raise RuntimeError(
            f"Command failed ({result.returncode}): {' '.join(command)}\\n"
            f"{result.stdout}\\n{result.stderr}"
        )
    return result.stdout + result.stderr


def verify_checksums(apk_dir: Path, expected_files: set[str]) -> None:
    sums = apk_dir / "SHA256SUMS"
    if sums.is_symlink() or not sums.is_file():
        raise SystemExit("ERROR: SHA256SUMS is missing or is not a regular file")
    try:
        lines = sums.read_text(encoding="ascii").splitlines()
    except (OSError, UnicodeError) as exc:
        raise SystemExit(f"ERROR: cannot read SHA256SUMS: {exc}") from exc
    entries: dict[str, str] = {}
    for number, line in enumerate(lines, start=1):
        match = SHA256_LINE.fullmatch(line)
        if not match:
            raise SystemExit(f"ERROR: invalid SHA256SUMS entry on line {number}")
        digest, filename = match.groups()
        if filename in entries:
            raise SystemExit(f"ERROR: duplicate SHA256SUMS entry: {filename}")
        entries[filename] = digest.lower()
    if set(entries) != expected_files:
        raise SystemExit(
            "ERROR: SHA256SUMS file set mismatch; "
            f"missing={sorted(expected_files - set(entries))}, "
            f"unexpected={sorted(set(entries) - expected_files)}"
        )
    for filename in sorted(expected_files):
        digest = hashlib.sha256((apk_dir / filename).read_bytes()).hexdigest()
        if digest != entries[filename]:
            raise SystemExit(f"ERROR: SHA-256 mismatch for {filename}")
    print("All eight preview APK SHA-256 checksums verified.")


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--apk-dir", required=True, type=Path)
    parser.add_argument("--build-tools", required=True, type=Path)
    args = parser.parse_args()

    aapt = args.build_tools / "aapt"
    apksigner = args.build_tools / "apksigner"
    if not aapt.is_file() or not apksigner.is_file():
        raise SystemExit("ERROR: Android build-tools aapt/apksigner not found")

    if not args.apk_dir.is_dir():
        raise SystemExit("ERROR: APK directory does not exist")
    candidates = list(args.apk_dir.glob("*-preview.apk"))
    symlinks = sorted(p.name for p in candidates if p.is_symlink())
    if symlinks:
        raise SystemExit("ERROR: APK files must not be symlinks: " + str(symlinks))
    actual = {p.name for p in candidates if p.is_file()}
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
    verify_checksums(args.apk_dir, expected_files)
    print("All eight preview APKs passed package-level verification.")
    print("Shared preview signing certificate verified.")
    return 0


if __name__ == "__main__":
    try:
        raise SystemExit(main())
    except (OSError, zipfile.BadZipFile, RuntimeError) as exc:
        print(f"ERROR: {exc}", file=sys.stderr)
        raise SystemExit(1)
