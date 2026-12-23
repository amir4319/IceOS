#!/usr/bin/env python3
"""Guard the IceControl Center preview against misleading or unsafe controls."""

from pathlib import Path
import re
import unittest

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "apps/IceControlCenter/src/com/iceos/controlcenter/MainActivity.java"
MANIFEST = ROOT / "apps/IceControlCenter/AndroidManifest.xml"


class IceControlCenterContractTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.source = SOURCE.read_text(encoding="utf-8")
        cls.manifest = MANIFEST.read_text(encoding="utf-8")

    def test_has_adaptive_two_column_shortcut_grid(self):
        self.assertIn("new GridLayout(this)", self.source)
        self.assertIn("grid.setColumnCount(2)", self.source)
        self.assertIn("GridLayout.spec(GridLayout.UNDEFINED, 1f)", self.source)

    def test_shortcuts_use_android_settings_actions(self):
        for action in (
            "Settings.ACTION_WIRELESS_SETTINGS",
            "Settings.ACTION_WIFI_SETTINGS",
            "Settings.ACTION_BLUETOOTH_SETTINGS",
            "Settings.ACTION_DISPLAY_SETTINGS",
            "Settings.ACTION_SOUND_SETTINGS",
            "Settings.ACTION_SETTINGS",
            "Intent.ACTION_POWER_USAGE_SUMMARY",
        ):
            with self.subTest(action=action):
                self.assertIn(action, self.source)

    def test_unavailable_settings_are_handled(self):
        self.assertIn("intent.resolveActivity(getPackageManager())", self.source)
        self.assertRegex(
            self.source,
            r"catch\s*\(ActivityNotFoundException\s*\|\s*SecurityException",
        )

    def test_preview_does_not_claim_to_toggle_system_state(self):
        self.assertIn("وضعیت واقعی سخت‌افزار را تغییر نمی‌دهند", self.source)
        self.assertIn("پس از اتصال سرویس سیستمی فعال می‌شود", self.source)
        self.assertNotRegex(
            self.source,
            r"Settings\.System\.putInt|WifiManager\.setWifiEnabled|"
            r"BluetoothAdapter\.enable\(",
        )

    def test_activity_is_explicitly_exported_as_launcher(self):
        self.assertRegex(self.manifest, r'<activity[^>]*android:exported="true"')
        self.assertIn("android.intent.category.LAUNCHER", self.manifest)
        self.assertIn('android:allowBackup="false"', self.manifest)


if __name__ == "__main__":
    unittest.main()
