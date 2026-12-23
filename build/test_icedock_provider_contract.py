#!/usr/bin/env python3
"""Static contract checks for the IceDock provider and Launcher3 trust boundary."""
from pathlib import Path
import xml.etree.ElementTree as ET

ROOT = Path(__file__).resolve().parents[1]
manifest_path = ROOT / "apps/IceDock/AndroidManifest.xml"
bp_path = ROOT / "apps/IceDock/Android.bp"
provider_path = ROOT / "apps/IceDock/src/com/iceos/dock/DockStateProvider.java"
launcher_path = ROOT / "platform/launcher3/IceDockRepository.java"

android = "{http://schemas.android.com/apk/res/android}"
root = ET.parse(manifest_path).getroot()
permission = next(
    (node for node in root.findall("permission")
     if node.attrib.get(android + "name") == "com.iceos.permission.READ_DOCK_STATE"),
    None,
)
assert permission is not None, "signature permission declaration is missing"
assert permission.attrib.get(android + "protectionLevel") == "signature"

provider = next(
    (node for node in root.findall("./application/provider")
     if node.attrib.get(android + "authorities") == "com.iceos.dock.provider"),
    None,
)
assert provider is not None, "IceDock provider authority is missing"
assert provider.attrib.get(android + "exported") == "true"
assert provider.attrib.get(android + "readPermission") == "com.iceos.permission.READ_DOCK_STATE"
assert provider.attrib.get(android + "writePermission") == "com.iceos.permission.READ_DOCK_STATE"

bp = bp_path.read_text(encoding="utf-8")
assert 'certificate: "platform"' in bp, "IceDock must use the platform certificate"

source = provider_path.read_text(encoding="utf-8")
for required in (
    'COLUMN_PACKAGE = "package_name"',
    'COLUMN_POSITION = "position"',
    'cursor.setNotificationUri',
    'UnsupportedOperationException',
    'MatrixCursor',
):
    assert required in source, f"provider contract missing: {required}"
for operation in ("insert(", "delete(", "update("):
    start = source.index(operation)
    body = source[start:source.index("}", start) + 1]
    assert "UnsupportedOperationException" in body, f"{operation} must remain read-only"

client = launcher_path.read_text(encoding="utf-8")
assert 'content://com.iceos.dock.provider/pins' in client
assert '"package_name"' in client and '"position"' in client
print("PASS IceDock provider contract and signing checks")
