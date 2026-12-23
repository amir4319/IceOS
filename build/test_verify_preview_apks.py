#!/usr/bin/env python3
"""Dependency-free tests for the preview APK verifier."""

from __future__ import annotations

import subprocess
import sys
import tempfile
import unittest
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
VERIFIER = ROOT / "build" / "verify_preview_apks.py"
MODULES = {
    "IceHome": "com.iceos.home",
    "IceExplorer": "com.iceos.explorer",
    "IceSettings": "com.iceos.settings",
    "IceDock": "com.iceos.dock",
    "IceControlCenter": "com.iceos.controlcenter",
    "IceNotes": "com.iceos.notes",
    "IcePDF": "com.iceos.pdf",
    "IceWindow": "com.iceos.window",
}
DIGEST = "0123456789abcdef" * 4


class PreviewApkVerifierTests(unittest.TestCase):
    def setUp(self) -> None:
        self.temp = tempfile.TemporaryDirectory()
        self.root = Path(self.temp.name)
        self.apk_dir = self.root / "apks"
        self.tools = self.root / "tools"
        self.apk_dir.mkdir()
        self.tools.mkdir()
        (self.apk_dir / "SHA256SUMS").write_text("test  preview.apk\n", encoding="utf-8")
        for module in MODULES:
            with zipfile.ZipFile(self.apk_dir / f"{module}-preview.apk", "w") as archive:
                archive.writestr("AndroidManifest.xml", b"manifest")
                archive.writestr("classes.dex", b"dex")
        self.write_tool("aapt", self.aapt_script())
        self.write_tool("apksigner", self.apksigner_script())

    def tearDown(self) -> None:
        self.temp.cleanup()

    def write_tool(self, name: str, source: str) -> None:
        path = self.tools / name
        path.write_text("#!/usr/bin/env python3\n" + source, encoding="utf-8")
        path.chmod(0o755)

    @staticmethod
    def aapt_script() -> str:
        return (
            "import pathlib, sys\n"
            "apk = pathlib.Path(sys.argv[-1]).name\n"
            "module = apk.removesuffix('-preview.apk')\n"
            f"packages = {MODULES!r}\n"
            "print(\"package: name='%s' versionCode='1' versionName='0.1.0-preview'\" % packages[module])\n"
            "if module != 'IceHome': print(\"launchable-activity: name='MainActivity'\")\n"
        )

    @staticmethod
    def apksigner_script() -> str:
        return (
            "import sys\n"
            f"print('Signer #1 certificate SHA-256 digest: {DIGEST}')\n"
        )

    def invoke(self) -> subprocess.CompletedProcess[str]:
        return subprocess.run(
            [
                sys.executable, str(VERIFIER),
                "--apk-dir", str(self.apk_dir),
                "--build-tools", str(self.tools),
            ],
            text=True, capture_output=True, check=False,
        )

    def test_accepts_complete_eight_apk_set(self) -> None:
        result = self.invoke()
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertIn("All eight preview APKs passed", result.stdout)

    def test_rejects_missing_apk(self) -> None:
        (self.apk_dir / "IcePDF-preview.apk").unlink()
        result = self.invoke()
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("APK set mismatch", result.stderr)

    def test_rejects_package_identity_mismatch(self) -> None:
        self.write_tool(
            "aapt",
            self.aapt_script().replace("packages[module]", "'wrong.package'"),
        )
        result = self.invoke()
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("package mismatch", result.stderr)

    def test_rejects_inconsistent_signing_certificates(self) -> None:
        self.write_tool(
            "apksigner",
            "import pathlib, sys\n"
            "digest = 'a' * 64 if pathlib.Path(sys.argv[-1]).name.startswith('IceHome') else 'b' * 64\n"
            "print('Signer #1 certificate SHA-256 digest: ' + digest)\n",
        )
        result = self.invoke()
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("do not share one signing certificate", result.stderr)

    def test_rejects_corrupt_zip(self) -> None:
        (self.apk_dir / "IceNotes-preview.apk").write_bytes(b"not-a-zip")
        result = self.invoke()
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("File is not a zip file", result.stderr)


if __name__ == "__main__":
    unittest.main()
