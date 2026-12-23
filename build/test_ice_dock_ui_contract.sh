#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
ACTIVITY="$ROOT/apps/IceDock/src/com/iceos/dock/MainActivity.java"
PROVIDER="$ROOT/apps/IceDock/src/com/iceos/dock/DockStateProvider.java"

test -f "$ACTIVITY"
test -f "$PROVIDER"
test -f "$ROOT/apps/IceDock/src/com/iceos/dock/DockPinList.java"
grep -Fq 'DockPinList.MAX_PINS' "$ACTIVITY"
grep -Fq 'seenPackages.add(app.activityInfo.packageName)' "$ACTIVITY"
grep -Fq 'DockPinList.move(ordered, pkg, -1)' "$ACTIVITY"
grep -Fq 'DockPinList.move(ordered, pkg, 1)' "$ACTIVITY"
grep -Fq 'actions.add("حذف از نوار")' "$ACTIVITY"
grep -Fq 'DockPinList.add(new ArrayList<>(updated)' "$ACTIVITY"
grep -Fq 'DockPinList.parse(stored)' "$ACTIVITY"
grep -Fq 'DockPinList.serialize(pins)' "$ACTIVITY"
grep -Fq 'DockPinList.parse(stored)' "$PROVIDER"
grep -Fq 'notifyChange(DockStateProvider.PINS_URI, null)' "$ACTIVITY"
grep -Fq 'COLUMN_POSITION' "$PROVIDER"
grep -Fq 'UnsupportedOperationException("IceDock state is read-only to clients")' "$PROVIDER"

echo "IceDock pin-management UI contract tests passed."
