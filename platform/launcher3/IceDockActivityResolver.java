package com.android.launcher3.iceos;

import android.content.Context;
import android.content.pm.ApplicationInfo;
import android.content.pm.LauncherActivityInfo;
import android.content.pm.LauncherApps;
import android.os.UserHandle;

import java.util.ArrayList;
import java.util.Collections;
import java.util.Comparator;
import java.util.List;

/**
 * Resolves IceDock package pins to launchable activities for one explicit Android user.
 *
 * This class does not create Launcher3 model items or mutate taskbar UI. The caller
 * must keep the returned activities associated with the same user/profile and convert
 * them through the selected Launcher3 model APIs on the taskbar's UI/model lifecycle.
 */
public final class IceDockActivityResolver {
    private static final Comparator<LauncherActivityInfo> ACTIVITY_ORDER =
            Comparator.comparing(info -> info.getComponentName().flattenToString());

    private IceDockActivityResolver() {}

    /**
     * Returns at most one deterministic launchable activity per package, preserving
     * IceDock pin order. Missing, inaccessible, or suspended packages are skipped.
     */
    public static List<LauncherActivityInfo> resolve(
            Context context, UserHandle user, List<String> packageNames) {
        if (context == null || user == null || packageNames == null
                || packageNames.isEmpty()) {
            return Collections.emptyList();
        }

        LauncherApps launcherApps = context.getSystemService(LauncherApps.class);
        if (launcherApps == null) return Collections.emptyList();

        List<String> pins = IceDockPinOrder.normalize(packageNames);
        ArrayList<LauncherActivityInfo> resolved = new ArrayList<>();
        for (String packageName : pins) {
            final List<LauncherActivityInfo> activities;
            try {
                activities = launcherApps.getActivityList(packageName, user);
            } catch (SecurityException | IllegalArgumentException exception) {
                continue;
            }
            if (activities == null || activities.isEmpty()) continue;

            ArrayList<LauncherActivityInfo> candidates = new ArrayList<>(activities);
            candidates.removeIf(info -> info == null
                    || info.getApplicationInfo() == null
                    || (info.getApplicationInfo().flags & ApplicationInfo.FLAG_SUSPENDED) != 0);
            if (candidates.isEmpty()) continue;
            candidates.sort(ACTIVITY_ORDER);
            resolved.add(candidates.get(0));
        }
        return Collections.unmodifiableList(resolved);
    }
}
