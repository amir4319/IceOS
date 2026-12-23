package com.android.launcher3.iceos;

import java.util.ArrayList;
import java.util.Collections;
import java.util.List;

/**
 * Deterministic package-level merge for IceDock pins and the existing Launcher3 hotseat.
 *
 * Existing Launcher3 hotseat entries retain priority and order. IceDock entries are
 * appended in their saved order, with duplicate packages removed. The caller still
 * resolves package names to Launcher3 model items and applies the platform's own
 * prediction, overflow, and UI policies.
 */
public final class IceDockPinMerge {
    private IceDockPinMerge() {}

    /**
     * Merges package names without mutating either input.
     *
     * @param existingHotseatPackages current Launcher3 hotseat package order
     * @param dockPackages IceDock's user-defined package order
     * @param maxItems maximum merged entries; values <= 0 produce an empty list
     */
    public static List<String> merge(
            List<String> existingHotseatPackages,
            List<String> dockPackages,
            int maxItems) {
        if (maxItems <= 0) return Collections.emptyList();
        ArrayList<String> merged = new ArrayList<>();
        appendUnique(merged, existingHotseatPackages, maxItems);
        appendUnique(merged, dockPackages, maxItems);
        return Collections.unmodifiableList(merged);
    }

    private static void appendUnique(
            ArrayList<String> target, List<String> source, int maxItems) {
        if (source == null || target.size() >= maxItems) return;
        for (String value : source) {
            if (value == null) continue;
            String packageName = value.trim();
            if (packageName.isEmpty() || target.contains(packageName)) continue;
            target.add(packageName);
            if (target.size() >= maxItems) return;
        }
    }
}
