#!/usr/bin/env python3
"""Contract tests for the free GitHub-hosted IceOS build capacity gate."""
from pathlib import Path
import re
import unittest

ROOT = Path(__file__).resolve().parents[1]
WORKFLOW = ROOT / ".github/workflows/iceos-github-hosted-build.yml"
CHECKER = ROOT / "build/check_build_capacity.py"
PREFLIGHT = ROOT / "build/host_preflight.sh"
BUILD = ROOT / "build/build_pc_iso.sh"
EXPERIMENTAL_DOC = ROOT / "docs/EXPERIMENTAL_ISO.md"
PIPELINE = ROOT / "build/iceos.sh"


class HostedBuildGateTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.workflow = WORKFLOW.read_text(encoding="utf-8")
        cls.checker = CHECKER.read_text(encoding="utf-8")
        cls.preflight = PREFLIGHT.read_text(encoding="utf-8")
        cls.build = BUILD.read_text(encoding="utf-8")
        cls.experimental_doc = EXPERIMENTAL_DOC.read_text(encoding="utf-8")
        cls.pipeline = PIPELINE.read_text(encoding="utf-8")

    def test_capacity_gate_precedes_expensive_source_sync(self):
        gate = self.workflow.index("Measure runner resources and decide safely")
        preflight = self.workflow.index("Strict IceOS build-host preflight")
        sync = self.workflow.index("Synchronize pinned BlissOS x86_64 source")
        build = self.workflow.index("Build and validate IceOS PC ISO")
        self.assertLess(gate, preflight)
        self.assertLess(preflight, sync)
        self.assertLess(sync, build)

    def test_expensive_steps_require_capacity_output(self):
        for step in (
            "Strict IceOS build-host preflight",
            "Synchronize pinned BlissOS x86_64 source",
            "Build and validate IceOS PC ISO",
            "Upload ISO if built",
        ):
            block = self.workflow.split(f"- name: {step}", 1)[1].split("\n      - name:", 1)[0]
            self.assertIn("steps.capacity.outputs.can_build == 'true'", block, step)

    def test_capacity_gate_is_fail_closed_and_resource_only(self):
        self.assertIn("can_build={'true' if passed else 'false'}", self.checker)
        self.assertIn("return 0 if passed else 3", self.checker)
        self.assertIn('elif [ "$gate_status" -eq 3 ]', self.workflow)
        self.assertIn("Full AOSP/BlissOS build was not started", self.workflow)

    def test_profile_thresholds_match_preflight(self):
        self.assertIn('"16gb": {"ram_gib": 12, "swap_gib": 24, "disk_gib": 500}', self.checker)
        self.assertIn('MIN_MEM_KB=$((12 * 1024 * 1024))', self.preflight)
        self.assertIn('MIN_SWAP_KB=$((24 * 1024 * 1024))', self.preflight)
        self.assertIn('MIN_DISK_KB=$((500 * 1024 * 1024))', self.preflight)
        self.assertRegex(self.build, r"16gb\s+Best-effort: 12 GiB visible RAM \+ 24 GiB swap")

    def test_all_build_entrypoints_document_the_same_16gb_ram_threshold(self):
        self.assertRegex(self.pipeline, r"16gb\s+Best-effort constrained profile: 12 GiB visible RAM, 24 GiB swap")

    def test_experimental_iso_docs_warn_about_stale_upstream_images(self):
        self.assertIn("no current official ISO", self.experimental_doc)
        self.assertIn("archived SourceForge images are frozen snapshots", self.experimental_doc)
        self.assertIn("https://blissos.org/download.html", self.experimental_doc)

    def test_hosted_runner_does_not_bypass_gate(self):
        self.assertIn("runs-on: ubuntu-latest", self.workflow)
        self.assertIn("ICEOS_BUILD_PROFILE: \"16gb\"", self.workflow)
        self.assertIn("--github-output \"$GITHUB_OUTPUT\"", self.workflow)
        self.assertNotIn("continue-on-error: true", self.workflow)


if __name__ == "__main__":
    unittest.main(verbosity=2)
