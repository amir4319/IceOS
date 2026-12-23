#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
ACTIVITY="$ROOT/apps/IceDock/src/com/iceos/dock/MainActivity.java"
PROVIDER="$ROOT/apps/IceDock/src/com/iceos/dock/DockStateProvider.java"

test -f "$ACTIVITY"
test -f "$PROVIDER"
grep -Fq 'private static final int MAX_PINS = 9;' "$ACTIVITY"
grep -Fq 'seenPackages.add(app.activityInfo.packageName)' "$ACTIVITY"
grep -Fq 'Collections.swap(ordered, current, current - 1)' "$ACTIVITY"
grep -Fq 'Collections.swap(ordered, current, current + 1)' "$ACTIVITY"
grep -Fq 'actions.add("حذف از نوار")' "$ACTIVITY"
grep -Fq 'updated.size() >= MAX_PINS' "$ACTIVITY"
grep -Fq 'notifyChange(DockStateProvider.PINS_URI, null)' "$ACTIVITY"
grep -Fq 'COLUMN_POSITION' "$PROVIDER"
grep -Fq 'UnsupportedOperationException("IceDock state is read-only to clients")' "$PROVIDER"

echo "IceDock pin-management UI contract tests passed."
