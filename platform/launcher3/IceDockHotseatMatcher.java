package com.android.launcher3.iceos;

import com.android.launcher3.model.data.ItemInfo;

import java.util.Objects;

/** Profile-aware identity check for persisted Launcher3 hotseat entries. */
public final class IceDockHotseatMatcher {
    private IceDockHotseatMatcher() {}

    /**
     * Returns true only when both entries target the same package in the same
     * Android user/profile. A matching package in another profile is distinct.
     */
    public static boolean isDuplicateForSameUser(ItemInfo candidate, ItemInfo existing) {
        if (candidate == null || existing == null
                || candidate.user == null || existing.user == null) {
            return false;
        }
        String candidatePackage = candidate.getTargetPackage();
        return candidatePackage != null
                && candidatePackage.equals(existing.getTargetPackage())
                && Objects.equals(candidate.user, existing.user);
    }
}
