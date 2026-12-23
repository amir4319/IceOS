package com.iceos.dock;

import android.content.ContentProvider;
import android.content.ContentValues;
import android.content.SharedPreferences;
import android.database.Cursor;
import android.database.MatrixCursor;
import android.net.Uri;
import android.os.Bundle;
import java.util.LinkedHashSet;
import java.util.Set;

/**
 * Read-only, signature-protected bridge for the existing Launcher3 Quickstep taskbar integration.
 * The provider exposes only the user's ordered pinned package names.
 */
public final class DockStateProvider extends ContentProvider {
    public static final String AUTHORITY = "com.iceos.dock.provider";
    public static final Uri PINS_URI = Uri.parse("content://" + AUTHORITY + "/pins");
    public static final String COLUMN_PACKAGE = "package_name";
    public static final String COLUMN_POSITION = "position";

    private static final String PREFS = "ice_dock";
    private static final String KEY_PINS = "pinned_packages";
    private static final String DEFAULT_PINS =
            "com.iceos.home,com.iceos.explorer,com.iceos.settings,com.iceos.window";

    @Override public boolean onCreate() {
        return getContext() != null;
    }

    @Override public Cursor query(Uri uri, String[] projection, String selection,
            String[] selectionArgs, String sortOrder) {
        if (uri == null || !PINS_URI.equals(uri)) {
            throw new IllegalArgumentException("Unsupported IceDock URI");
        }
        SharedPreferences prefs = getContext().getSharedPreferences(PREFS, 0);
        String stored = prefs.getString(KEY_PINS, DEFAULT_PINS);
        Set<String> packages = new LinkedHashSet<>();
        if (stored != null && !stored.trim().isEmpty()) {
            for (String item : stored.split(",")) {
                String value = item.trim();
                if (!value.isEmpty()) packages.add(value);
            }
        }

        MatrixCursor cursor = new MatrixCursor(
                new String[] { COLUMN_PACKAGE, COLUMN_POSITION });
        cursor.setNotificationUri(getContext().getContentResolver(), PINS_URI);
        int position = 0;
        for (String packageName : packages) {
            cursor.addRow(new Object[] { packageName, position++ });
        }
        return cursor;
    }

    @Override public String getType(Uri uri) {
        if (uri == null || !PINS_URI.equals(uri)) {
            throw new IllegalArgumentException("Unsupported IceDock URI");
        }
        return "vnd.android.cursor.dir/vnd.iceos.dock-pin";
    }

    @Override public Uri insert(Uri uri, ContentValues values) {
        throw new UnsupportedOperationException("IceDock state is read-only to clients");
    }

    @Override public int delete(Uri uri, String selection, String[] selectionArgs) {
        throw new UnsupportedOperationException("IceDock state is read-only to clients");
    }

    @Override public int update(Uri uri, ContentValues values, String selection,
            String[] selectionArgs) {
        throw new UnsupportedOperationException("IceDock state is read-only to clients");
    }

    @Override public Bundle call(String method, String arg, Bundle extras) {
        if ("get_version".equals(method)) {
            Bundle result = new Bundle();
            result.putInt("version", 1);
            return result;
        }
        return super.call(method, arg, extras);
    }
}
