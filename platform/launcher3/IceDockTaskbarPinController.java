package com.android.launcher3.iceos;

import android.content.Context;
import android.content.pm.LauncherActivityInfo;
import android.os.UserHandle;

import com.android.launcher3.model.data.WorkspaceItemInfo;
import com.android.launcher3.util.Executors;

import java.util.Collections;
import java.util.List;
import java.util.function.Consumer;

/**
 * Per-taskbar-session bridge from the IceDock provider to native Launcher3 items.
 *
 * The owner must create this on the taskbar UI thread, retain it for the lifetime
 * of its TaskbarModelCallbacks instance, and close it when that instance is destroyed.
 * The consumer is always invoked on Launcher3's taskbar UI executor.
 */
public final class IceDockTaskbarPinController implements AutoCloseable {
    private final Context context;
    private final UserHandle user;
    private final int maxItems;
    private final Consumer<List<WorkspaceItemInfo>> onItemsChanged;
    private final IceDockRepository repository;
    private volatile boolean closed;

    public IceDockTaskbarPinController(
            Context context, UserHandle user, int maxItems,
            Consumer<List<WorkspaceItemInfo>> onItemsChanged) {
        if (context == null || user == null || onItemsChanged == null) {
            throw new IllegalArgumentException("context, user and callback are required");
        }
        this.context = context;
        this.user = user;
        this.maxItems = Math.max(0, maxItems);
        this.onItemsChanged = onItemsChanged;
        repository = new IceDockRepository(context, new IceDockRepository.Listener() {
            @Override
            public void onPinsChanged(List<String> packageNames) {
                publish(packageNames);
            }

            @Override
            public void onUnavailable() {
                publish(Collections.emptyList());
            }
        });
    }

    /** Starts observing and performs the initial provider read. */
    public void start() {
        if (closed) return;
        repository.start();
    }

    private void publish(List<String> packageNames) {
        if (closed) return;
        List<LauncherActivityInfo> activities =
                IceDockActivityResolver.resolve(context, user, packageNames);
        List<WorkspaceItemInfo> items = IceDockWorkspaceItemFactory.create(
                context, user, activities, 0, maxItems);
        Executors.getTaskbarUiThread().execute(() -> {
            if (!closed) onItemsChanged.accept(items);
        });
    }

    @Override
    public void close() {
        if (closed) return;
        closed = true;
        repository.close();
    }
}
