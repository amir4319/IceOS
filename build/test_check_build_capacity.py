#!/usr/bin/env python3
"""Deterministic tests for IceOS build-host capacity policy."""
import unittest
from check_build_capacity import evaluate, PROFILES, gib_to_kib


class CapacityPolicyTests(unittest.TestCase):
    def test_16gb_profile_accepts_declared_minimum(self):
        self.assertEqual(evaluate("16gb", gib_to_kib(12), gib_to_kib(24), gib_to_kib(500)), (True, []))

    def test_16gb_profile_rejects_missing_swap(self):
        passed, failures = evaluate("16gb", gib_to_kib(16), 0, gib_to_kib(600))
        self.assertFalse(passed)
        self.assertEqual(failures, ["swap"])

    def test_standard_profile_requires_64_gib_ram(self):
        passed, failures = evaluate("standard", gib_to_kib(16), gib_to_kib(64), gib_to_kib(600))
        self.assertFalse(passed)
        self.assertEqual(failures, ["ram"])

    def test_disk_is_mandatory_for_both_profiles(self):
        for profile in PROFILES:
            passed, failures = evaluate(profile, gib_to_kib(128), gib_to_kib(128), gib_to_kib(14))
            self.assertFalse(passed)
            self.assertEqual(failures, ["disk"])


if __name__ == "__main__":
    unittest.main()
