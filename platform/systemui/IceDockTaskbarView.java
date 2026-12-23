package com.android.systemui.iceos;

import android.content.Context;
import android.content.Intent;
import android.content.ActivityNotFoundException;
import android.content.pm.ApplicationInfo;
import android.content.pm.PackageManager;
import android.graphics.Color;
import android.graphics.Typeface;
import android.graphics.drawable.GradientDrawable;
import android.view.Gravity;
import android.view.View;
import android.widget.HorizontalScrollView;
import android.widget.ImageView;
import android.widget.LinearLayout;
import android.widget.TextView;
import android.widget.Toast;

import java.util.ArrayList;
import java.util.Collections;
import java.util.List;

/**
 * Reusable desktop dock surface for a SystemUI-owned window host.
 *
 * The view deliberately does not create its own WindowManager window. The
 * selected Android branch's desktop display/window host must own attachment,
 * bounds, insets, visibility and teardown.
 */
public final class IceDockTaskbarView extends HorizontalScrollView {
    private static final int SURFACE_COLOR = Color.rgb(27, 31, 40);
    private static final int TILE_COLOR = Color.rgb(49, 56, 69);
    private static final int TEXT_COLOR = Color.WHITE;
    private static final int HEIGHT_DP = 64;
    private static final int ICON_DP = 28;
    private static final int TILE_DP = 52;

    private final PackageManager packageManager;
    private final LinearLayout dockContents;
    private List<String> pinnedPackages = Collections.emptyList();

    public IceDockTaskbarView(Context context) {
        super(context);
        packageManager = context.getPackageManager();
        setHorizontalScrollBarEnabled(false);
        setFillViewport(false);
        setClipToPadding(false);
        setBackground(background(SURFACE_COLOR, 22));
        setFocusable(true);
        setFocusableInTouchMode(true);
        setImportantForAccessibility(View.IMPORTANT_FOR_ACCESSIBILITY_YES);
        setContentDescription("IceOS desktop taskbar");
        setMinimumHeight(dp(HEIGHT_DP));

        dockContents = new LinearLayout(context);
        dockContents.setOrientation(LinearLayout.HORIZONTAL);
        dockContents.setGravity(Gravity.CENTER_VERTICAL);
        dockContents.setPadding(dp(8), dp(6), dp(8), dp(6));
        addView(dockContents, new android.widget.FrameLayout.LayoutParams(
                LayoutParams.WRAP_CONTENT, LayoutParams.MATCH_PARENT));
    }

    /** Replace the dock contents while preserving the provider's explicit order. */
    public void setPinnedPackages(List<String> packages) {
        ArrayList<String> safe = new ArrayList<>();
        if (packages != null) {
            for (String name : packages) {
                if (name != null && !name.trim().isEmpty() && !safe.contains(name.trim())) {
                    safe.add(name.trim());
                }
            }
        }
        pinnedPackages = Collections.unmodifiableList(safe);
        rebuild();
    }

    public List<String> getPinnedPackages() {
        return pinnedPackages;
    }

    private void rebuild() {
        dockContents.removeAllViews();
        for (String packageName : pinnedPackages) {
            LayoutParams params = new LayoutParams(dp(TILE_DP), dp(TILE_DP));
            params.rightMargin = dp(6);
            dockContents.addView(createAppTile(packageName), params);
        }
    }

    private View createAppTile(String packageName) {
        LinearLayout tile = new LinearLayout(getContext());
        tile.setOrientation(LinearLayout.VERTICAL);
        tile.setGravity(Gravity.CENTER);
        tile.setBackground(background(TILE_COLOR, 14));
        tile.setFocusable(true);
        tile.setClickable(true);
        tile.setContentDescription(packageLabel(packageName));
        tile.setOnClickListener(v -> launch(packageName));

        ImageView icon = new ImageView(getContext());
        icon.setScaleType(ImageView.ScaleType.FIT_CENTER);
        LayoutParams iconParams = new LayoutParams(dp(ICON_DP), dp(ICON_DP));
        tile.addView(icon, iconParams);

        TextView label = new TextView(getContext());
        label.setText(packageLabel(packageName));
        label.setTextColor(TEXT_COLOR);
        label.setTextSize(9);
        label.setTypeface(Typeface.DEFAULT, Typeface.BOLD);
        label.setGravity(Gravity.CENTER);
        label.setSingleLine(true);
        label.setMaxEms(6);
        LayoutParams labelParams = new LayoutParams(
                LayoutParams.MATCH_PARENT, LayoutParams.WRAP_CONTENT);
        labelParams.topMargin = dp(2);
        tile.addView(label, labelParams);

        try {
            icon.setImageDrawable(packageManager.getApplicationIcon(packageName));
        } catch (PackageManager.NameNotFoundException ignored) {
            icon.setImageResource(android.R.drawable.sym_def_app_icon);
        }
        return tile;
    }

    private CharSequence packageLabel(String packageName) {
        try {
            ApplicationInfo info = packageManager.getApplicationInfo(packageName, 0);
            return packageManager.getApplicationLabel(info);
        } catch (PackageManager.NameNotFoundException ignored) {
            return packageName;
        }
    }

    private void launch(String packageName) {
        Intent intent;
        try {
            intent = packageManager.getLaunchIntentForPackage(packageName);
            if (intent == null) {
                Toast.makeText(getContext(), "برنامه در دسترس نیست", Toast.LENGTH_SHORT).show();
                return;
            }
            intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK
                    | Intent.FLAG_ACTIVITY_RESET_TASK_IF_NEEDED);
            getContext().startActivity(intent);
        } catch (ActivityNotFoundException | SecurityException exception) {
            Toast.makeText(getContext(), "اجرای برنامه ممکن نشد", Toast.LENGTH_SHORT).show();
        }
    }

    private GradientDrawable background(int color, int radiusDp) {
        GradientDrawable drawable = new GradientDrawable();
        drawable.setColor(color);
        drawable.setCornerRadius(dp(radiusDp));
        return drawable;
    }

    private int dp(int value) {
        return Math.round(value * getResources().getDisplayMetrics().density);
    }
}
