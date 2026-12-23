package com.android.launcher3.iceos;

import android.content.Context;
import android.content.pm.LauncherActivityInfo;
import android.os.UserHandle;

import com.android.launcher3.LauncherAppState;
import com.android.launcher3.LauncherSettings.Favorites;
import com.android.launcher3.icons.cache.CacheLookupFlag;
import com.android.launcher3.model.data.AppInfo;
import com.android.launcher3.model.data.WorkspaceItemInfo;

import java.util.ArrayList;
import java.util.Collections;
import java.util.List;

/**
 * Converts resolved IceDock activities into native Launcher3 hotseat model items.
 *
 * The caller must invoke this on the Launcher3 model/UI lifecycle expected by its
 * owning TaskbarModelCallbacks instance, and must merge the result with existing
 * hotseat entries before binding. This factory does not mutate taskbar state.
 */
public final class IceDockWorkspaceItemFactory {
    private IceDockWorkspaceItemFactory() {}

    /**
     * Creates ordered hotseat items for one user. Activities must already be
     * resolved in IceDock pin order by IceDockActivityResolver.
     */
    public static List<WorkspaceItemInfo> create(
            Context context, UserHandle user,
            List<LauncherActivityInfo> activities, int firstRank, int maxItems) {
        if (context == null || user == null || activities == null
                || activities.isEmpty() || maxItems <= 0) {
            return Collections.emptyList();
        }
        ArrayList<WorkspaceItemInfo> result = new ArrayList<>();
        for (LauncherActivityInfo activity : activities) {
            if (activity == null || result.size() >= maxItems) continue;
            if (!user.equals(activity.getUser())) continue;
            WorkspaceItemInfo item;
            try {
                AppInfo appInfo = new AppInfo(context, activity, user);
                LauncherAppState.getInstance(context).getIconCache().getTitleAndIcon(
                        appInfo, activity, CacheLookupFlag.DEFAULT_LOOKUP_FLAG);
                item = appInfo.makeWorkspaceItem(context);
            } catch (RuntimeException exception) {
                // A package can disappear between resolution and model conversion.
                continue;
            }
            item.container = Favorites.CONTAINER_HOTSEAT;
            item.screenId = firstRank + result.size();
            item.rank = firstRank + result.size();
            item.cellX = firstRank + result.size();
            item.cellY = 0;
            result.add(item);
        }
        return Collections.unmodifiableList(result);
    }
}
