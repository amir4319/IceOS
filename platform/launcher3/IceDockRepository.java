package com.android.launcher3.iceos;

import android.content.ContentResolver;
import android.content.Context;
import android.database.ContentObserver;
import android.database.Cursor;
import android.net.Uri;
import android.os.Handler;
import android.os.Looper;

import java.util.ArrayList;
import java.util.Collections;
import java.util.List;
import java.util.Map;
import java.util.TreeMap;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.concurrent.RejectedExecutionException;

/**
 * Small public-API-only reader for IceDock's pinned-package provider.
 *
 * This class deliberately does not manage Android tasks. Launcher3 Quickstep must connect
 * task appearance, focus, minimize, and close to the exact AOSP Shell APIs.
 */
public final class IceDockRepository implements AutoCloseable {
    private static final Uri PINS_URI =
            Uri.parse("content://com.iceos.dock.provider/pins");
    private static final String COLUMN_PACKAGE = "package_name";
    private static final String COLUMN_POSITION = "position";

    public interface Listener {
        void onPinsChanged(List<String> packageNames);
        void onUnavailable();
    }

    private final ContentResolver resolver;
    private final Listener listener;
    private final Handler mainHandler = new Handler(Looper.getMainLooper());
    private final ExecutorService worker = Executors.newSingleThreadExecutor();
    private final ContentObserver observer;
    private volatile boolean closed;
    private boolean started;

    public IceDockRepository(Context context, Listener listener) {
        if (context == null) throw new IllegalArgumentException("context == null");
        if (listener == null) throw new IllegalArgumentException("listener == null");
        this.resolver = context.getApplicationContext().getContentResolver();
        this.listener = listener;
        this.observer = new ContentObserver(mainHandler) {
            @Override public void onChange(boolean selfChange, Uri uri) {
                reload();
            }
        };
    }

    /** Register for changes and load the initial pin list. Call on the main thread. */
    public void start() {
        if (closed) throw new IllegalStateException("repository is closed");
        if (started) return;
        try {
            resolver.registerContentObserver(PINS_URI, false, observer);
            started = true;
        } catch (SecurityException | IllegalArgumentException exception) {
            notifyUnavailable();
            return;
        }
        reload();
    }

    private void reload() {
        if (closed) return;
        try {
            worker.execute(() -> {
            List<String> pins;
            try {
                pins = readPins();
            } catch (SecurityException | IllegalArgumentException exception) {
                notifyUnavailable();
                return;
            } catch (RuntimeException exception) {
                notifyUnavailable();
                return;
            }
            List<String> snapshot = Collections.unmodifiableList(pins);
            mainHandler.post(() -> {
                if (!closed) listener.onPinsChanged(snapshot);
            });
            });
        } catch (RejectedExecutionException ignored) {
            // close() may race with a final observer callback.
        }
    }

    private List<String> readPins() {
        Map<Integer, List<String>> ordered = new TreeMap<>();
        Cursor cursor = resolver.query(PINS_URI,
                new String[] { COLUMN_PACKAGE, COLUMN_POSITION },
                null, null, null);
        if (cursor == null) {
            throw new IllegalStateException("IceDock provider returned a null cursor");
        }
        try {
            int packageColumn = cursor.getColumnIndex(COLUMN_PACKAGE);
            int positionColumn = cursor.getColumnIndex(COLUMN_POSITION);
            if (packageColumn < 0 || positionColumn < 0) {
                throw new IllegalArgumentException("IceDock provider schema mismatch");
            }
            while (cursor.moveToNext()) {
                String packageName = cursor.getString(packageColumn);
                if (packageName != null && !packageName.trim().isEmpty()) {
                    int position = cursor.getInt(positionColumn);
                    ordered.computeIfAbsent(position, ignored -> new ArrayList<>())
                            .add(packageName.trim());
                }
            }
        } finally {
            cursor.close();
        }
        return IceDockPinOrder.normalizeByPosition(ordered);
    }

    private void notifyUnavailable() {
        mainHandler.post(() -> {
            if (!closed) listener.onUnavailable();
        });
    }

    /** Unregister observers and stop background reads. Call when the owning Launcher3 taskbar/display host is destroyed. */
    @Override public void close() {
        if (closed) return;
        closed = true;
        try {
            if (started) resolver.unregisterContentObserver(observer);
        } catch (RuntimeException ignored) {
            // Provider teardown may race with package or user removal.
        } finally {
            worker.shutdownNow();
        }
    }
}
