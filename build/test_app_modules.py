#!/usr/bin/env python3
"""Validate IceOS Android app module metadata without requiring an AOSP checkout."""
from pathlib import Path
import re
import sys
import xml.etree.ElementTree as ET

ROOT = Path(__file__).resolve().parents[1]
APPS = {
    "IceHome": "com.iceos.home",
    "IceExplorer": "com.iceos.explorer",
    "IceSettings": "com.iceos.settings",
    "IceDock": "com.iceos.dock",
    "IceControlCenter": "com.iceos.controlcenter",
    "IceNotes": "com.iceos.notes",
    "IcePDF": "com.iceos.pdf",
    "IceWindow": "com.iceos.window",
}
ANDROID = "{http://schemas.android.com/apk/res/android}"


def require(condition, message):
    if not condition:
        raise AssertionError(message)


def main():
    for module, package in APPS.items():
        folder = ROOT / "apps" / module
        bp_path = folder / "Android.bp"
        manifest_path = folder / "AndroidManifest.xml"
        java_path = folder / "src" / Path(*package.split(".")) / "MainActivity.java"
        for path in (bp_path, manifest_path, java_path):
            require(path.is_file(), f"{module}: missing {path.relative_to(ROOT)}")

        bp = bp_path.read_text(encoding="utf-8")
        require(re.search(r"android_app\s*\{", bp) is not None,
                f"{module}: not an android_app module")
        module_pattern = r'name:\s*"' + re.escape(module) + r'"'
        require(re.search(module_pattern, bp) is not None,
                f"{module}: Android.bp module name mismatch")
        require('manifest: "AndroidManifest.xml"' in bp,
                f"{module}: Android.bp manifest path missing")
        require('srcs: ["src/**/*.java"]' in bp,
                f"{module}: Java source glob missing")

        root = ET.parse(manifest_path).getroot()
        require(root.tag == "manifest", f"{module}: invalid manifest root")
        require(root.attrib.get("package") == package,
                f"{module}: manifest package mismatch")
        app = root.find("application")
        require(app is not None, f"{module}: application element missing")
        require(app.attrib.get(ANDROID + "label") == module,
                f"{module}: application label mismatch")

        launchers = []
        for activity in app.findall("activity"):
            actions = {node.attrib.get(ANDROID + "name")
                       for filt in activity.findall("intent-filter")
                       for node in filt.findall("action")}
            categories = {node.attrib.get(ANDROID + "name")
                          for filt in activity.findall("intent-filter")
                          for node in filt.findall("category")}
            is_entrypoint = (
                "android.intent.action.MAIN" in actions
                and (
                    "android.intent.category.LAUNCHER" in categories
                    or "android.intent.category.HOME" in categories
                )
            )
            if is_entrypoint:
                launchers.append(activity)
        require(launchers, f"{module}: HOME/LAUNCHER entry activity missing")
        require(all(a.attrib.get(ANDROID + "exported") == "true" for a in launchers),
                f"{module}: launcher activity must explicitly be exported=true")

        java = java_path.read_text(encoding="utf-8")
        package_pattern = r"^\s*package\s+" + re.escape(package) + r"\s*;"
        require(re.search(package_pattern, java, re.MULTILINE) is not None,
                f"{module}: Java package declaration mismatch")
        require("class MainActivity" in java,
                f"{module}: MainActivity class missing")
        if module == "IceHome":
            permission = "com.iceos.permission.READ_DOCK_STATE"
            home_permissions = [node for node in root.findall("uses-permission")
                                if node.attrib.get(ANDROID + "name") == permission]
            require(len(home_permissions) == 1,
                    "IceHome: must declare the IceDock signature-protected read permission")
            require('certificate: "platform"' in bp,
                    "IceHome: must share the platform certificate with IceDock provider")
            queries = root.find("queries")
            require(queries is not None and any(
                node.tag == "provider"
                and node.attrib.get(ANDROID + "authorities") == "com.iceos.dock.provider"
                for node in queries),
                "IceHome: provider authority must be visible under package visibility")
            for token in ("DOCK_PINS_URI", "registerContentObserver",
                          "unregisterContentObserver", "refreshDockPins()",
                          "renderDockPins(List<String> packages)",
                          "com.iceos.dock", "FLAG_ACTIVITY_LAUNCH_ADJACENT"):
                require(token in java, f"IceHome: missing live IceDock integration {token}")

        if module == "IceExplorer":
            for token in ("searchBox.setHint", "listFolderContents()",
                          "java.util.Locale.ROOT", "contains(filter)",
                          "موردی با این عبارت پیدا نشد"):
                require(token in java, f"IceExplorer: missing current-folder search feature {token}")
            for token in ("copyDocumentToCurrentFolder", "DocumentsContract.copyDocument",
                          "کپی به این پوشه", "ارائه‌دهنده ممکن است این عملیات را پشتیبانی نکند"):
                require(token in java, f"IceExplorer: missing safe copy feature {token}")
            for token in ("moveDocumentToCurrentFolder", "DocumentsContract.findDocumentPath",
                          "DocumentsContract.moveDocument", "انتقال یک پوشه به داخل خودش"):
                require(token in java, f"IceExplorer: missing safe move feature {token}")
            for token in ("cycleSortMode()", "COLUMN_SIZE + \" DESC\"",
                          "COLUMN_LAST_MODIFIED + \" DESC\"", "sortButton.setText",
                          'putInt("sort_mode", sortMode)',
                          'getInt("sort_mode", 0)'):
                require(token in java, f"IceExplorer: missing selectable sorting feature {token}")

        if module == "IceDock":
            provider_path = folder / "src" / Path(*package.split(".")) / "DockStateProvider.java"
            require(provider_path.is_file(), "IceDock: DockStateProvider missing")
            provider = provider_path.read_text(encoding="utf-8")
            permission = "com.iceos.permission.READ_DOCK_STATE"
            declared = root.findall("permission")
            require(any(p.attrib.get(ANDROID + "name") == permission
                        and p.attrib.get(ANDROID + "protectionLevel") == "signature"
                        for p in declared),
                    "IceDock: dock-state permission must be signature protected")
            providers = app.findall("provider")
            require(any(p.attrib.get(ANDROID + "name") == ".DockStateProvider"
                        and p.attrib.get(ANDROID + "authorities") == "com.iceos.dock.provider"
                        and p.attrib.get(ANDROID + "exported") == "true"
                        and p.attrib.get(ANDROID + "readPermission") == permission
                        for p in providers),
                    "IceDock: provider authority/export/read permission mismatch")
            for token in ("content://", "/pins", "package_name", "position",
                          "MatrixCursor", "setNotificationUri", "UnsupportedOperationException",
                          'getSharedPreferences(PREFS, 0)'):
                require(token in provider, f"IceDock: provider missing {token}")
            require('private static final String PREFS = "ice_dock"' in provider
                    and 'private static final String KEY_PINS = "pinned_packages"' in provider,
                    "IceDock: provider preference keys mismatch")
            require('private static final String PREFS = "ice_dock"' in java
                    and 'private static final String KEY_PINS = "pinned_packages"' in java,
                    "IceDock: Activity/provider preference keys must match")
            require("getContentResolver().notifyChange(DockStateProvider.PINS_URI, null)" in java,
                    "IceDock: pin changes must notify platform observers")
            require("refreshPinnedPackages()" in java
                    and "protected void onResume()" in java
                    and "getLaunchIntentForPackage(packageName)" in java,
                    "IceDock: stale pinned shortcuts must be pruned on resume")
            require("if (!available.equals(current))" in java
                    and "savePins(available)" in java,
                    "IceDock: prune must save and notify only when pins changed")
            require('certificate: "platform"' in bp
                    and "platform_apis: true" in bp,
                    "IceDock: provider owner must use platform certificate/APIs")
            require('android:writePermission="com.iceos.permission.READ_DOCK_STATE"' in
                    manifest_path.read_text(encoding="utf-8"),
                    "IceDock: provider writes must also be signature protected")
            require("getLaunchIntentForPackage" not in provider,
                    "IceDock: provider must not launch applications")

        if module == "IceNotes":
            for token in ("persist()", "restore()", "encodeStrokes", "decodeStrokes",
                          '"ice_notes"', '"drawing"', "stroke.path.approximate(0.5f)",
                          '"tool_mode"', '"ink_color"', '"base_width"',
                          "saveToolPreferences()", "putFloat(\"base_width\", baseWidth)",
                          "getFloat(\"base_width\", dp(3))"):
                require(token in java, f"IceNotes: missing persistent drawing/tool preference {token}")

        if module == "IcePDF":
            for token in ("PdfDocument", "SAVE_PDF", "exportAnnotatedPdf(OutputStream output)",
                          "drawPageOn(Canvas canvas", "document.writeTo(output)",
                          'i.setType("application/pdf")'):
                require(token in java, f"IcePDF: missing annotated PDF export feature {token}")
            require("savedMarks.get(targetPage)" in java,
                    "IcePDF: PDF export must include annotations from previously visited pages")
            require("document.close()" in java and "sourcePage.close()" in java,
                    "IcePDF: PDF export must close document and source pages")
            for token in ("resetDocument(data.getData().toString())",
                          "persistDocument()", "loadDocument()",
                          "item.approximate(0.5f)", "ice_pdf_annotations",
                          "restorePathMap", "serializePathMap"):
                require(token in java, f"IcePDF: missing persistent annotation feature {token}")

        if module == "IceWindow":
            require("\\n" not in java,
                    "IceWindow: literal escaped newline found in Java source")
            for token in ("KEY_ADJACENT", "togglePreferredMode()",
                          "KeyEvent.KEYCODE_M", "KeyEvent.KEYCODE_1",
                          "KeyEvent.KEYCODE_9", "FLAG_ACTIVITY_LAUNCH_ADJACENT"):
                require(token in java, f"IceWindow: missing control {token}")

        if module in ("IceDock", "IceWindow"):
            readme_path = folder / "README.md"
            require(readme_path.is_file(), f"{module}: README missing")
            readme = readme_path.read_text(encoding="utf-8")
            require("\\n" not in readme,
                    f"{module}: README contains literal escaped newline")
            require(readme.count("Alt+1") <= 1,
                    f"{module}: duplicate Alt+1 documentation")

        print(f"PASS {module} ({package})")

    print(f"Validated {len(APPS)} IceOS Android app modules.")


if __name__ == "__main__":
    try:
        main()
    except (AssertionError, OSError, ET.ParseError) as error:
        print(f"FAIL: {error}", file=sys.stderr)
        sys.exit(1)
