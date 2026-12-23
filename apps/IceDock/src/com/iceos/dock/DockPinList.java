package com.iceos.dock;

import java.util.ArrayList;
import java.util.LinkedHashSet;
import java.util.List;

/** Shared deterministic pin-list operations used by the IceDock UI and provider. */
public final class DockPinList {
    public static final int MAX_PINS = 9;

    private DockPinList() {}

    /** Parses a comma-separated preference while preserving first-seen order. */
    public static List<String> parse(String stored) {
        LinkedHashSet<String> unique = new LinkedHashSet<>();
        if (stored != null) {
            for (String item : stored.split(",")) {
                String value = item.trim();
                if (!value.isEmpty() && unique.size() < MAX_PINS) unique.add(value);
            }
        }
        return new ArrayList<>(unique);
    }

    /** Serializes names in iteration order. */
    public static String serialize(Iterable<String> packages) {
        StringBuilder result = new StringBuilder();
        if (packages == null) return "";
        for (String packageName : packages) {
            if (packageName == null || packageName.trim().isEmpty()) continue;
            String value = packageName.trim();
            if (result.length() > 0) result.append(',');
            result.append(value);
        }
        return result.toString();
    }

    /** Adds one package if it is new and the nine-slot capacity is not reached. */
    public static boolean add(List<String> packages, String packageName) {
        if (packages == null || packageName == null) return false;
        String value = packageName.trim();
        if (value.isEmpty() || packages.contains(value) || packages.size() >= MAX_PINS) {
            return false;
        }
        packages.add(value);
        return true;
    }

    /** Moves a package by one slot; direction must be -1 (left) or +1 (right). */
    public static boolean move(List<String> packages, String packageName, int direction) {
        if (packages == null || (direction != -1 && direction != 1)) return false;
        int index = packages.indexOf(packageName);
        int target = index + direction;
        if (index < 0 || target < 0 || target >= packages.size()) return false;
        String value = packages.remove(index);
        packages.add(target, value);
        return true;
    }

    public static boolean remove(List<String> packages, String packageName) {
        return packages != null && packages.remove(packageName);
    }
}
