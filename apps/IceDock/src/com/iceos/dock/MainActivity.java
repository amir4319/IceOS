package com.iceos.dock;

import android.app.Activity;
import android.app.AlertDialog;
import android.content.Intent;
import android.content.SharedPreferences;
import android.content.pm.PackageManager;
import android.content.pm.ResolveInfo;
import android.graphics.Color;
import android.graphics.drawable.GradientDrawable;
import android.os.Bundle;
import android.view.Gravity;
import android.view.KeyEvent;
import android.view.View;
import android.widget.Button;
import android.widget.HorizontalScrollView;
import android.widget.LinearLayout;
import android.widget.TextView;
import android.widget.Toast;
import java.util.ArrayList;
import java.util.Collections;
import java.util.Comparator;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Set;

public class MainActivity extends Activity {
    private static final String PREFS = "ice_dock";
    private static final String KEY_PINS = "pinned_packages";
    private static final int MAX_PINS = 9;
    private LinearLayout pinRow;
    private TextView status;

    private int dp(float value) {
        return (int)(value * getResources().getDisplayMetrics().density + 0.5f);
    }

    @Override public void onCreate(Bundle state) {
        super.onCreate(state);
        getWindow().setStatusBarColor(Color.rgb(13, 23, 39));
        getWindow().setNavigationBarColor(Color.rgb(13, 23, 39));

        LinearLayout root = new LinearLayout(this);
        root.setOrientation(LinearLayout.VERTICAL);
        root.setPadding(dp(12), dp(10), dp(12), dp(10));
        root.setBackground(background(0xF21A2940, 22));

        LinearLayout header = new LinearLayout(this);
        header.setGravity(Gravity.CENTER_VERTICAL);
        TextView title = label("IceDock", 19, Color.WHITE, true);
        header.addView(title, new LinearLayout.LayoutParams(0, -2, 1));
        Button add = button("+ افزودن برنامه");
        add.setOnClickListener(v -> showAppPicker());
        header.addView(add);
        root.addView(header);

        HorizontalScrollView scroll = new HorizontalScrollView(this);
        scroll.setHorizontalScrollBarEnabled(false);
        pinRow = new LinearLayout(this);
        pinRow.setGravity(Gravity.CENTER_VERTICAL);
        pinRow.setOrientation(LinearLayout.HORIZONTAL);
        scroll.addView(pinRow);
        LinearLayout.LayoutParams scrollParams = new LinearLayout.LayoutParams(-1, -2);
        scrollParams.topMargin = dp(8);
        root.addView(scroll, scrollParams);

        status = label("Alt+1 تا Alt+9: اجرای میان‌برها  •  Alt+A: افزودن برنامه  •  نگه‌داشتن: حذف", 11, 0xFFD1DFEC, false);
        LinearLayout.LayoutParams statusParams = new LinearLayout.LayoutParams(-1, -2);
        statusParams.topMargin = dp(6);
        root.addView(status, statusParams);
        setContentView(root);
        renderPins();
    }

    @Override protected void onResume() {
        super.onResume();
        refreshPinnedPackages();
    }

    /**
     * Remove shortcuts whose launcher activity is no longer installed/available.
     * Preserve the user's order and notify the platform taskbar only on change.
     */
    private void refreshPinnedPackages() {
        Set<String> current = getPins();
        Set<String> available = new LinkedHashSet<>();
        PackageManager manager = getPackageManager();
        for (String packageName : current) {
            if (manager.getLaunchIntentForPackage(packageName) != null) {
                available.add(packageName);
            }
        }
        if (!available.equals(current)) {
            savePins(available);
        } else {
            renderPins();
        }
    }

    private GradientDrawable background(int color, int radius) {
        GradientDrawable shape = new GradientDrawable();
        shape.setColor(color);
        shape.setCornerRadius(dp(radius));
        shape.setStroke(dp(1), 0x446F91B0);
        return shape;
    }

    private TextView label(String value, int size, int color, boolean bold) {
        TextView view = new TextView(this);
        view.setText(value);
        view.setTextSize(size);
        view.setTextColor(color);
        if (bold) view.setTypeface(android.graphics.Typeface.DEFAULT,
                android.graphics.Typeface.BOLD);
        return view;
    }

    private Button button(String value) {
        Button b = new Button(this);
        b.setText(value);
        b.setAllCaps(false);
        b.setTextSize(12);
        b.setTextColor(Color.WHITE);
        b.setBackground(background(0x334D7698, 15));
        return b;
    }

    private List<ResolveInfo> installedLaunchers() {
        Intent query = new Intent(Intent.ACTION_MAIN);
        query.addCategory(Intent.CATEGORY_LAUNCHER);
        PackageManager manager = getPackageManager();
        List<ResolveInfo> apps = new ArrayList<>(
                manager.queryIntentActivities(query, 0));
        // A package can expose more than one launcher activity. IceDock pins
        // packages, so present each package only once in the picker.
        Set<String> seenPackages = new LinkedHashSet<>();
        List<ResolveInfo> uniqueApps = new ArrayList<>();
        for (ResolveInfo app : apps) {
            if (app.activityInfo != null
                    && seenPackages.add(app.activityInfo.packageName)) {
                uniqueApps.add(app);
            }
        }
        Collections.sort(uniqueApps, new Comparator<ResolveInfo>() {
            @Override public int compare(ResolveInfo left, ResolveInfo right) {
                return String.valueOf(left.loadLabel(manager)).compareToIgnoreCase(
                        String.valueOf(right.loadLabel(manager)));
            }
        });
        return uniqueApps;
    }

    private Set<String> getPins() {
        String stored = getSharedPreferences(PREFS, MODE_PRIVATE)
                .getString(KEY_PINS, "com.iceos.home,com.iceos.explorer,com.iceos.settings,com.iceos.window");
        Set<String> pins = new LinkedHashSet<>();
        if (stored != null && !stored.trim().isEmpty()) {
            for (String item : stored.split(",")) {
                if (!item.trim().isEmpty()) pins.add(item.trim());
            }
        }
        return pins;
    }

    private void savePins(Set<String> pins) {
        StringBuilder value = new StringBuilder();
        for (String pkg : pins) {
            if (value.length() > 0) value.append(',');
            value.append(pkg);
        }
        getSharedPreferences(PREFS, MODE_PRIVATE).edit()
                .putString(KEY_PINS, value.toString()).apply();
        getContentResolver().notifyChange(DockStateProvider.PINS_URI, null);
        renderPins();
    }

    private String appLabel(String packageName) {
        try {
            return String.valueOf(getPackageManager()
                    .getApplicationLabel(getPackageManager().getApplicationInfo(packageName, 0)));
        } catch (Exception ex) {
            return packageName;
        }
    }

    private void renderPins() {
        if (pinRow == null) return;
        pinRow.removeAllViews();
        Set<String> pins = getPins();
        int shown = 0;
        for (String pkg : pins) {
            Intent launch = getPackageManager().getLaunchIntentForPackage(pkg);
            if (launch == null) continue;
            String name = appLabel(pkg);
            Button item = button(name);
            LinearLayout.LayoutParams params = new LinearLayout.LayoutParams(-2, dp(52));
            params.rightMargin = dp(6);
            pinRow.addView(item, params);
            item.setOnClickListener(v -> {
                try {
                    startActivity(launch);
                } catch (Exception ex) {
                    Toast.makeText(this, "اجرای برنامه ممکن نشد.", Toast.LENGTH_SHORT).show();
                }
            });
            item.setOnLongClickListener(v -> {
                List<String> ordered = new ArrayList<>(getPins());
                int position = ordered.indexOf(pkg);
                List<String> actions = new ArrayList<>();
                List<Integer> actionIds = new ArrayList<>();
                if (position > 0) {
                    actions.add("انتقال به چپ");
                    actionIds.add(0);
                }
                if (position >= 0 && position < ordered.size() - 1) {
                    actions.add("انتقال به راست");
                    actionIds.add(1);
                }
                actions.add("حذف از نوار");
                actionIds.add(2);
                new AlertDialog.Builder(this).setTitle(name)
                        .setItems(actions.toArray(new String[0]), (dialog, which) -> {
                            int action = actionIds.get(which);
                            int current = ordered.indexOf(pkg);
                            if (current < 0) return;
                            if (action == 0 && current > 0) {
                                Collections.swap(ordered, current, current - 1);
                            } else if (action == 1 && current < ordered.size() - 1) {
                                Collections.swap(ordered, current, current + 1);
                            } else if (action == 2) {
                                ordered.remove(current);
                            }
                            savePins(new LinkedHashSet<>(ordered));
                        }).show();
                return true;
            });
            shown++;
        }
        if (shown == 0) {
            pinRow.addView(label("هنوز میان‌بری اضافه نشده است.", 13,
                    0xFFD1DFEC, false));
        }
    }

    @Override public boolean onKeyDown(int keyCode, KeyEvent event) {
        if (event.isAltPressed() && keyCode >= KeyEvent.KEYCODE_1
                && keyCode <= KeyEvent.KEYCODE_9) {
            int index = keyCode - KeyEvent.KEYCODE_1;
            launchPinnedAt(index);
            return true;
        }
        if (event.isAltPressed() && keyCode == KeyEvent.KEYCODE_A) {
            showAppPicker();
            return true;
        }
        return super.onKeyDown(keyCode, event);
    }

    private void launchPinnedAt(int index) {
        List<String> pins = new ArrayList<>(getPins());
        if (index < 0 || index >= pins.size()) {
            status.setText("برای این شماره میان‌بری ثبت نشده است.");
            return;
        }
        String pkg = pins.get(index);
        Intent launch = getPackageManager().getLaunchIntentForPackage(pkg);
        if (launch == null) {
            status.setText("برنامه دیگر قابل اجرا نیست؛ فهرست را تازه‌سازی کن.");
            return;
        }
        try {
            startActivity(launch);
        } catch (Exception ex) {
            Toast.makeText(this, "اجرای برنامه ممکن نشد.", Toast.LENGTH_SHORT).show();
        }
    }

    private void showAppPicker() {
        List<ResolveInfo> apps = installedLaunchers();
        if (apps.isEmpty()) {
            Toast.makeText(this, "برنامهٔ قابل اجرایی پیدا نشد.", Toast.LENGTH_SHORT).show();
            return;
        }
        PackageManager manager = getPackageManager();
        ArrayList<ResolveInfo> available = new ArrayList<>();
        ArrayList<String> names = new ArrayList<>();
        Set<String> pins = getPins();
        if (pins.size() >= MAX_PINS) {
            Toast.makeText(this, "حداکثر ۹ میان‌بر قابل ثبت است.", Toast.LENGTH_SHORT).show();
            return;
        }
        for (ResolveInfo app : apps) {
            String pkg = app.activityInfo.packageName;
            if (pins.contains(pkg)) continue;
            available.add(app);
            names.add(String.valueOf(app.loadLabel(manager)));
        }
        if (available.isEmpty()) {
            Toast.makeText(this, "تمام برنامه‌های قابل نمایش اضافه شده‌اند.", Toast.LENGTH_SHORT).show();
            return;
        }
        new AlertDialog.Builder(this).setTitle("افزودن به IceDock")
                .setItems(names.toArray(new String[0]), (dialog, which) -> {
                    Set<String> updated = getPins();
                    if (updated.size() >= MAX_PINS) {
                        Toast.makeText(this, "حداکثر ۹ میان‌بر قابل ثبت است.",
                                Toast.LENGTH_SHORT).show();
                        return;
                    }
                    updated.add(available.get(which).activityInfo.packageName);
                    savePins(updated);
                }).setNegativeButton("بستن", null).show();
    }
}
