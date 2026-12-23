#!/usr/bin/env python3
"""Measure a Linux build host and gate expensive IceOS full-tree builds."""
import argparse
import os
import shutil
import sys


PROFILES = {
    "standard": {"ram_gib": 64, "swap_gib": 0, "disk_gib": 500},
    "16gb": {"ram_gib": 12, "swap_gib": 24, "disk_gib": 500},
}


def gib_to_kib(value):
    return value * 1024 * 1024


def read_meminfo_kib(key):
    try:
        with open("/proc/meminfo", encoding="ascii") as stream:
            for line in stream:
                if line.startswith(key + ":"):
                    return int(line.split()[1])
    except (OSError, ValueError):
        return 0
    return 0


def read_swap_kib():
    total = 0
    try:
        with open("/proc/meminfo", encoding="ascii") as stream:
            for line in stream:
                if line.startswith("SwapTotal:"):
                    total = int(line.split()[1])
                    break
    except (OSError, ValueError):
        pass
    return total


def evaluate(profile, ram_kib, swap_kib, disk_kib):
    required = PROFILES[profile]
    checks = {
        "ram": (ram_kib, gib_to_kib(required["ram_gib"])),
        "swap": (swap_kib, gib_to_kib(required["swap_gib"])),
        "disk": (disk_kib, gib_to_kib(required["disk_gib"])),
    }
    failures = [name for name, (actual, minimum) in checks.items() if actual < minimum]
    return not failures, failures


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--profile", choices=sorted(PROFILES), default="16gb")
    parser.add_argument("--path", default=".", help="Filesystem path whose free space is measured")
    parser.add_argument("--ram-kib", type=int, help="Override detected RAM (testing only)")
    parser.add_argument("--swap-kib", type=int, help="Override detected swap (testing only)")
    parser.add_argument("--disk-kib", type=int, help="Override detected free disk (testing only)")
    parser.add_argument("--github-output", help="Append can_build and reason to this GitHub Actions output file")
    args = parser.parse_args()

    usage = shutil.disk_usage(args.path)
    ram = args.ram_kib if args.ram_kib is not None else read_meminfo_kib("MemTotal")
    swap = args.swap_kib if args.swap_kib is not None else read_swap_kib()
    disk = args.disk_kib if args.disk_kib is not None else usage.free // 1024
    passed, failures = evaluate(args.profile, ram, swap, disk)

    print(f"Profile: {args.profile}")
    print(f"RAM: {ram / 1024 / 1024:.1f} GiB (required {PROFILES[args.profile]['ram_gib']} GiB)")
    print(f"Swap: {swap / 1024 / 1024:.1f} GiB (required {PROFILES[args.profile]['swap_gib']} GiB)")
    print(f"Free disk: {disk / 1024 / 1024:.1f} GiB (required {PROFILES[args.profile]['disk_gib']} GiB)")
    print("Capacity gate: " + ("PASS" if passed else "BLOCKED (" + ", ".join(failures) + ")"))

    if args.github_output:
        with open(args.github_output, "a", encoding="utf-8") as output:
            output.write(f"can_build={'true' if passed else 'false'}\n")
            output.write(f"capacity_reason={','.join(failures) if failures else 'all-requirements-met'}\n")
    return 0 if passed else 3


if __name__ == "__main__":
    sys.exit(main())
