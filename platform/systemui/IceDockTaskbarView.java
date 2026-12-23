package com.android.systemui.iceos;

import android.content.Context;
import android.content.Intent;
import android.content.ActivityNotFoundException;
import android.content.pm.ApplicationInfo;
import android.content.pm.PackageManager;
import android.graphics.Color;
import android.graphics.drawable.GradientDrawable;
import android.view.Gravity;
import android.view.View;
import android.view.animation.DecelerateInterpolator;
import android.widget.FrameLayout;
import android.widget.HorizontalScrollView;
import android.widget.ImageView;
import android.widget.LinearLayout;
import android.widget.Toast;

import java.util.ArrayList;
import java.util.Collections;
import java.util.List;

/**
 * Harmony-tablet-inspired floating shortcut dock for the IceOS desktop.
 *
 * The dock is intentionally a content view, not a WindowManager overlay.
 * The SystemUI desktop host owns placement, display cutouts/insets, task
 * integration, visibility and teardown. A separate host-owned status area
 * should render live Wi-Fi, audio, battery and clock information.
 */
public final class IceDockTaskbarView extends HorizontalScrollView {
    private static final int DOCK_HEIGHT_DP = 76;
    private static final int TILE_SIZE_DP = 58;
    private static final int ICON_SIZE_DP = 42;
    private static final int DOCK_FILL = Color.argb(218, 16, 38, 72);
    private static final int DOCK_STROKE = Color.argb(105, 220, 240, 255);
    private static final int TILE_FOCUS = Color.argb(55, 225, 242, 255);
    private static final int TILE_IDLE = Color.TRANSPARENT;

    private final PackageManager packageManager;
    private final LinearLayout dockContents;
    private List<String> pinnedPackages = Collections.emptyList();

    public IceDockTaskbarView(Context context) {
        super(context);
        packageManager = context.getPackageManager();
        setHorizontalScrollBarEnabled(false);
        setFillViewport(false);
        setClipToPadding(false);
        setOverScrollMode(View.OVER_SCROLL_NEVER);
        setFocusable(true);
        setContentDescription("IceOS floating application dock");

        GradientDrawable surface = new GradientDrawable();
        surface.setColor(DOCK_FILL);
        surface.setCornerRadius(dp(30));
        surface.setStroke(dp(1), DOCK_STROKE);
        setBackground(surface);
        setElevation(dp(14));
        setMinimumHeight(dp(DOCK_HEIGHT_DP));

        dockContents = new LinearLayout(context);
        dockContents.setOrientation(LinearLayout.HORIZONTAL);
        dockContents.setGravity(Gravity.CENTER);
        dockContents.setPadding(dp(10), dp(8), dp(10), dp(8));
        addView(dockContents, new FrameLayout.LayoutParams(
                LayoutParams.WRAP_CONTENT, LayoutParams.MATCH_PARENT));
    }

    /** Replace dock contents while preserving the provider's explicit order. */
    public void setPinnedPackages(List<String> packages) {
        ArrayList<String> safe = new ArrayList<>();
        if (packages != null) {
            for (String name : packages) {
                if (name != null && !name.trim().isEmpty()
                        && !safe.contains(name.trim())) {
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
            LayoutParams params = new LayoutParams(dp(TILE_SIZE_DP), dp(TILE_SIZE_DP));
            params.rightMargin = dp(3);
            params.leftMargin = dp(3);
            dockContents.addView(createAppTile(packageName), params);
        }
    }

    private View createAppTile(String packageName) {
        FrameLayout tile = new FrameLayout(getContext());
        tile.setBackground(tileBackground(TILE_IDLE));
        tile.setFocusable(true);
        tile.setClickable(true);
        tile.setLongClickable(false);
        tile.setContentDescription(packageLabel(packageName));
        tile.setOnClickListener(v -> launch(packageName));

        ImageView icon = new ImageView(getContext());
        icon.setScaleType(ImageView.ScaleType.FIT_CENTER);
        FrameLayout.LayoutParams iconParams = new FrameLayout.LayoutParams(
                dp(ICON_SIZE_DP), dp(ICON_SIZE_DP), Gravity.CENTER);
        tile.addView(icon, iconParams);

        try {
            icon.setImageDrawable(packageManager.getApplicationIcon(packageName));
        } catch (PackageManager.NameNotFoundException ignored) {
            icon.setImageResource(android.R.drawable.sym_def_app_icon);
        }

        View.OnFocusChangeListener focusListener = (view, focused) ->
                animateTile(tile, focused);
        tile.setOnFocusChangeListener(focusListener);
        tile.setOnHoverListener((view, event) -> {
            switch (event.getAction()) {
                case android.view.MotionEvent.ACTION_HOVER_ENTER:
                    animateTile(tile, true);
                    return true;
                case android.view.MotionEvent.ACTION_HOVER_EXIT:
                    animateTile(tile, tile.hasFocus());
                    return true;
                default:
                    return false;
            }
        });
        return tile;
    }

    private void animateTile(View tile, boolean emphasized) {
        tile.animate().cancel();
        tile.animate()
                .scaleX(emphasized ? 1.14f : 1f)
                .scaleY(emphasized ? 1.14f : 1f)
                .translationY(emphasized ? -dp(4) : 0f)
                .setDuration(150)
                .setInterpolator(new DecelerateInterpolator())
                .start();
        tile.setBackground(tileBackground(emphasized ? TILE_FOCUS : TILE_IDLE));
        tile.setElevation(emphasized ? dp(8) : 0);
    }

    private GradientDrawable tileBackground(int color) {
        GradientDrawable drawable = new GradientDrawable();
        drawable.setColor(color);
        drawable.setCornerRadius(dp(18));
        return drawable;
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
        try {
            Intent intent = packageManager.getLaunchIntentForPackage(packageName);
            if (intent == null) {
                Toast.makeText(getContext(), "برنامه در دسترس نیست",
                        Toast.LENGTH_SHORT).show();
                return;
            }
            intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK
                    | Intent.FLAG_ACTIVITY_RESET_TASK_IF_NEEDED);
            getContext().startActivity(intent);
        } catch (ActivityNotFoundException | SecurityException exception) {
            Toast.makeText(getContext(), "اجرای برنامه ممکن نشد",
                    Toast.LENGTH_SHORT).show();
        }
    }

    private int dp(int value) {
        return Math.round(value * getResources().getDisplayMetrics().density);
    }
}
