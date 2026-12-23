#!/usr/bin/env python3
"""Validate IceOS generic-PC hardware test plans and recorded result files."""

from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path
from typing import Any

ALLOWED_STATUSES = {"not_tested", "pass", "partial", "fail", "not_applicable"}
REQUIRED_PRIVACY_EXCLUSIONS = {
    "serial_numbers", "mac_addresses", "disk_uuids", "volume_ids",
    "usernames", "personal_file_paths",
}


def load_json(path: Path) -> dict[str, Any]:
    try:
        value = json.loads(path.read_text(encoding="utf-8"))
    except (OSError, json.JSONDecodeError) as exc:
        raise ValueError(f"{path}: cannot read valid JSON: {exc}") from exc
    if not isinstance(value, dict):
        raise ValueError(f"{path}: top-level JSON value must be an object")
    return value


def validate_matrix(data: dict[str, Any]) -> list[str]:
    errors: list[str] = []
    if data.get("schema_version") != 1:
        errors.append("schema_version must be 1")
    if data.get("project") != "IceOS":
        errors.append("project must be IceOS")
    target = data.get("target")
    if not isinstance(target, dict) or target.get("architecture") != "x86_64":
        errors.append("target.architecture must be x86_64")

    policy = data.get("status_policy")
    statuses = policy.get("allowed_values") if isinstance(policy, dict) else None
    if not isinstance(statuses, list) or set(statuses) != ALLOWED_STATUSES:
        errors.append("status_policy.allowed_values must contain exactly the supported statuses")

    privacy = data.get("privacy")
    exclusions = privacy.get("exclude") if isinstance(privacy, dict) else None
    if not isinstance(exclusions, list) or not REQUIRED_PRIVACY_EXCLUSIONS.issubset(exclusions):
        errors.append("privacy.exclude is missing required identifying-data exclusions")

    groups = data.get("test_groups")
    if not isinstance(groups, list) or not groups:
        errors.append("test_groups must be a non-empty array")
        groups = []

    group_ids: set[str] = set()
    all_checks: set[str] = set()
    for index, group in enumerate(groups):
        prefix = f"test_groups[{index}]"
        if not isinstance(group, dict):
            errors.append(f"{prefix} must be an object")
            continue
        group_id = group.get("id")
        if not isinstance(group_id, str) or not group_id:
            errors.append(f"{prefix}.id must be a non-empty string")
        elif group_id in group_ids:
            errors.append(f"duplicate test group id: {group_id}")
        else:
            group_ids.add(group_id)
        checks = group.get("checks")
        if not isinstance(checks, list) or not checks:
            errors.append(f"{prefix}.checks must be a non-empty array")
            continue
        if len(checks) != len(set(checks)):
            errors.append(f"{prefix}.checks contains duplicates")
        for check in checks:
            if not isinstance(check, str) or not check:
                errors.append(f"{prefix}.checks entries must be non-empty strings")
            elif check in all_checks:
                errors.append(f"duplicate check id: {check}")
            else:
                all_checks.add(check)

    template = data.get("result_template")
    if not isinstance(template, dict):
        errors.append("result_template must be an object")
    else:
        for field in ("device_label", "tested_at_utc", "iceos_commit", "results"):
            if field not in template:
                errors.append(f"result_template is missing {field}")
    return errors


def validate_result(matrix: dict[str, Any], result: dict[str, Any]) -> list[str]:
    errors: list[str] = []
    expected = {
        check
        for group in matrix["test_groups"]
        for check in group["checks"]
    }
    recorded = result.get("results")
    if not isinstance(recorded, dict):
        return ["results must be an object mapping check IDs to statuses"]
    unknown = set(recorded) - expected
    missing = expected - set(recorded)
    if unknown:
        errors.append("unknown check IDs: " + ", ".join(sorted(unknown)))
    if missing:
        errors.append("missing check IDs: " + ", ".join(sorted(missing)))
    for check, status in recorded.items():
        if status not in ALLOWED_STATUSES:
            errors.append(f"{check}: invalid status {status!r}")
    for field in ("device_label", "tested_at_utc", "iceos_commit"):
        if not isinstance(result.get(field), str) or not result[field].strip():
            errors.append(f"{field} must be a non-empty string")
    return errors


def self_test(matrix: dict[str, Any]) -> None:
    checks = [
        check for group in matrix["test_groups"] for check in group["checks"]
    ]
    good = {
        "device_label": "fixture-pc",
        "tested_at_utc": "2026-01-01T00:00:00Z",
        "iceos_commit": "a" * 40,
        "results": {check: "pass" for check in checks},
    }
    assert not validate_result(matrix, good)
    bad = dict(good)
    bad["results"] = dict(good["results"])
    bad["results"][checks[0]] = "unknown"
    assert validate_result(matrix, bad)
    bad = dict(good)
    bad["results"] = dict(good["results"])
    bad["results"].pop(checks[0])
    assert validate_result(matrix, bad)


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--matrix", type=Path, default=Path("device/pc/hardware-test-matrix.json"))
    parser.add_argument("--result", type=Path, help="optional recorded hardware-result JSON to validate")
    parser.add_argument("--self-test", action="store_true", help="run validator regression checks")
    args = parser.parse_args()

    try:
        matrix = load_json(args.matrix)
        errors = validate_matrix(matrix)
        if errors:
            raise ValueError("matrix validation failed:\n- " + "\n- ".join(errors))
        if args.result:
            result_errors = validate_result(matrix, load_json(args.result))
            if result_errors:
                raise ValueError("result validation failed:\n- " + "\n- ".join(result_errors))
        if args.self_test:
            self_test(matrix)
    except (ValueError, AssertionError) as exc:
        print(f"ERROR: {exc}", file=sys.stderr)
        return 1

    print("IceOS hardware test matrix validation passed.")
    if args.result:
        print(f"Hardware result validation passed: {args.result}")
    if args.self_test:
        print("Hardware validator self-tests passed.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
