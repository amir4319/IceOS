package com.android.launcher3.iceos;

import java.util.ArrayList;
import java.util.Collections;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Map;
import java.util.TreeMap;

/** Normalizes ordered package names from the IceDock provider. */
public final class IceDockPinOrder {
    private IceDockPinOrder() {}

    /**
     * Trims names, drops null/blank entries, and removes duplicates while preserving
     * the first occurrence. The returned list is immutable.
     */
    /**
     * Normalizes rows grouped by provider position. Multiple rows with the same
     * position are retained in their original cursor order rather than overwritten.
     */
    public static List<String> normalizeByPosition(
            Map<Integer, ? extends List<String>> positionedPackages) {
        if (positionedPackages == null || positionedPackages.isEmpty()) {
            return Collections.emptyList();
        }
        TreeMap<Integer, List<String>> ordered = new TreeMap<>(positionedPackages);
        ArrayList<String> flattened = new ArrayList<>();
        for (List<String> group : ordered.values()) {
            if (group != null) flattened.addAll(group);
        }
        return normalize(flattened);
    }

    public static List<String> normalize(List<String> packageNames) {
        if (packageNames == null || packageNames.isEmpty()) {
            return Collections.emptyList();
        }
        LinkedHashSet<String> unique = new LinkedHashSet<>();
        for (String packageName : packageNames) {
            if (packageName == null) continue;
            String normalized = packageName.trim();
            if (!normalized.isEmpty()) unique.add(normalized);
        }
        if (unique.isEmpty()) return Collections.emptyList();
        return Collections.unmodifiableList(new ArrayList<>(unique));
    }
}
