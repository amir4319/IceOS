package com.android.launcher3.iceos;

import java.util.ArrayList;
import java.util.Collections;
import java.util.LinkedHashSet;
import java.util.List;

/** Normalizes ordered package names from the IceDock provider. */
public final class IceDockPinOrder {
    private IceDockPinOrder() {}

    /**
     * Trims names, drops null/blank entries, and removes duplicates while preserving
     * the first occurrence. The returned list is immutable.
     */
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
