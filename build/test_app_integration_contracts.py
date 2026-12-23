#!/usr/bin/env python3
"""Validate manifest, signing, and cross-app contracts for IceOS modules."""

from __future__ import annotations

import re
import sys
import xml.etree.ElementTree as ET
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
ANDROID = "{http://schemas.android.com/apk/res/android}"
MODULES = {
    "IceHome": "com.iceos.home",
    "IceExplorer": "com.iceos.explorer",
    "IceSettings": "com.iceos.settings",
    "IceDock": "com.iceos.dock",
    "IceControlCenter": "com.iceos.controlcenter",
    "IceNotes": "com.iceos.notes",
    "IcePDF": "com.iceos.pdf",
    "IceWindow": "com.iceos.window",
    "IceUpdater": "com.iceos.updater",
}
MAIN = "android.intent.action.MAIN"
HOME = "android.intent.category.HOME"
DEFAULT = "android.intent.category.DEFAULT"
LAUNCHER = "android.intent.category.LAUNCHER"
DOCK_PERMISSION = "com.iceos.permission.READ_DOCK_STATE"
DOCK_AUTHORITY = "com.iceos.dock.provider"


def attr(element: ET.Element, name: str, default: str = "") -> str:
    return element.attrib.get(ANDROID + name, default)


def fail(message: str) -> None:
    raise SystemExit(f"ERROR: {message}")


def verify_soong_signing(module: str) -> None:
    path = ROOT / "apps" / module / "Android.bp"
    if not path.is_file():
        fail(f"missing Soong module definition: {path.relative_to(ROOT)}")
    source = path.read_text(encoding="utf-8")
    blocks = re.findall(r"android_app\s*\{(.*?)\n\}", source, re.DOTALL)
    matching = []
    for block in blocks:
        name = re.search(r'\bname\s*:\s*"([^"]+)"', block)
        if name and name.group(1) == module:
            matching.append(block)
    if len(matching) != 1:
        fail(f"{module}: expected exactly one android_app Soong module")
    block = matching[0]
    if not re.search(r'\bcertificate\s*:\s*"platform"\s*,?', block):
        fail(f"{module}: Soong certificate must be platform")
    if not re.search(r'\bprivileged\s*:\s*false\s*,?', block):
        fail(f"{module}: app must remain non-privileged")
    if not re.search(r'\bplatform_apis\s*:\s*true\s*,?', block):
        fail(f"{module}: expected platform_apis true for the AOSP build")


def verify_product_registration() -> None:
    staging = (ROOT / "build" / "stage_apps_into_aosp.sh").read_text(encoding="utf-8")
    app_array = re.search(r"APPS=\(([^)]*)\)", staging)
    if not app_array or app_array.group(1).split() != list(MODULES):
        fail("AOSP staging list must contain exactly the nine IceOS app modules")
    if "PRODUCT_SOONG_NAMESPACES += vendor/iceos/apps" not in staging:
        fail("AOSP staging must register vendor/iceos/apps as a Soong namespace")
    if "PRODUCT_PACKAGES +=" not in staging:
        fail("AOSP staging must add the app modules to PRODUCT_PACKAGES")
    product = (ROOT / "device" / "iceos" / "x86_64" / "iceos_x86_64.mk").read_text(
        encoding="utf-8"
    )
    if "vendor/iceos/products/iceos_apps.mk" not in product:
        fail("IceOS product must inherit the generated app registration makefile")


def main() -> None:
    verify_product_registration()
    parsed: dict[str, ET.Element] = {}
    packages: set[str] = set()

    for module, expected_package in MODULES.items():
        verify_soong_signing(module)
        path = ROOT / "apps" / module / "AndroidManifest.xml"
        if not path.is_file():
            fail(f"missing manifest: {path.relative_to(ROOT)}")
        try:
            root = ET.parse(path).getroot()
        except ET.ParseError as exc:
            fail(f"invalid XML in {path.relative_to(ROOT)}: {exc}")

        package = root.attrib.get("package", "")
        if package != expected_package:
            fail(f"{module}: expected package {expected_package}, found {package!r}")
        if package in packages:
            fail(f"duplicate application package: {package}")
        packages.add(package)

        uses_sdk = root.find("uses-sdk")
        min_sdk = attr(uses_sdk, "minSdkVersion") if uses_sdk is not None else ""
        if min_sdk != "29":
            fail(f"{module}: expected minSdkVersion 29, found {min_sdk!r}")

        application = root.find("application")
        if application is None:
            fail(f"{module}: missing application element")
        if attr(application, "allowBackup") != "false":
            fail(f"{module}: allowBackup must be false")
        if attr(application, "label") != module:
            fail(f"{module}: application label must be {module}")

        main_activities: list[tuple[ET.Element, set[str]]] = []
        for activity in application.findall("activity"):
            actions: set[str] = set()
            categories: set[str] = set()
            for intent_filter in activity.findall("intent-filter"):
                actions.update(
                    node.attrib.get(ANDROID + "name", "")
                    for node in intent_filter.findall("action")
                )
                categories.update(
                    node.attrib.get(ANDROID + "name", "")
                    for node in intent_filter.findall("category")
                )
            if MAIN in actions:
                main_activities.append((activity, categories))

        if not main_activities:
            fail(f"{module}: no MAIN activity")
        if any(attr(activity, "exported") != "true" for activity, _ in main_activities):
            fail(f"{module}: every MAIN activity must explicitly be exported")

        if module == "IceHome":
            if not any(HOME in categories and DEFAULT in categories
                       for _, categories in main_activities):
                fail("IceHome: exported MAIN activity must handle HOME and DEFAULT")
            if any(LAUNCHER in categories for _, categories in main_activities):
                fail("IceHome: HOME launcher must not be exposed as an ordinary app-drawer launcher")
        else:
            if not any(LAUNCHER in categories for _, categories in main_activities):
                fail(f"{module}: missing MAIN/LAUNCHER activity")

        parsed[module] = root

    dock = parsed["IceDock"]
    declared_permission = next(
        (item for item in dock.findall("permission")
         if item.attrib.get(ANDROID + "name") == DOCK_PERMISSION),
        None,
    )
    if declared_permission is None:
        fail("IceDock: signature permission is not declared")
    if attr(declared_permission, "protectionLevel") != "signature":
        fail("IceDock: READ_DOCK_STATE must remain signature-protected")

    dock_app = dock.find("application")
    provider = next(
        (item for item in dock_app.findall("provider")
         if attr(item, "authorities") == DOCK_AUTHORITY),
        None,
    )
    if provider is None:
        fail("IceDock: dock-state provider authority is missing")
    if attr(provider, "exported") != "true":
        fail("IceDock: provider must be exported for IceHome integration")
    if attr(provider, "readPermission") != DOCK_PERMISSION:
        fail("IceDock: provider read permission does not match signature permission")
    if attr(provider, "writePermission") != DOCK_PERMISSION:
        fail("IceDock: provider write permission does not match signature permission")

    home = parsed["IceHome"]
    if not any(item.attrib.get(ANDROID + "name") == DOCK_PERMISSION
               for item in home.findall("uses-permission")):
        fail("IceHome: missing signature permission for dock-state access")
    home_queries = home.find("queries")
    if home_queries is None or not any(
        attr(item, "authorities") == DOCK_AUTHORITY
        for item in home_queries.findall("provider")
    ):
        fail("IceHome: package visibility query for dock provider is missing")

    print(
        f"Validated {len(MODULES)} unique app manifests, platform signing declarations, "
        "non-privileged status, and the IceHome/IceDock signature-permission contract."
    )


if __name__ == "__main__":
    main()
