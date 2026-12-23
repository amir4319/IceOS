package com.iceos.home;

import android.app.Activity;
import android.app.AlertDialog;
import android.content.Intent;
import android.content.pm.PackageManager;
import android.content.pm.ResolveInfo;
import android.graphics.Color;
import android.graphics.Typeface;
import android.graphics.drawable.GradientDrawable;
import android.os.Bundle;
import android.provider.Settings;
import android.view.Gravity;
import android.view.KeyEvent;
import android.view.View;
import android.widget.Button;
import android.widget.GridLayout;
import android.widget.LinearLayout;
import android.widget.TextView;
import android.widget.Toast;

import java.text.DateFormat;
import java.util.Date;
import java.util.ArrayList;
import java.util.Collections;
import java.util.Comparator;
import java.util.List;

public class MainActivity extends Activity {
    private static final int BG_TOP = Color.rgb(17, 34, 57);
    private static final int BG_BOTTOM = Color.rgb(34, 67, 94);
    private TextView clockView;
    private TextView dateView;
    private final Runnable clockUpdater = new Runnable() {
        @Override public void run() {
            updateClock();
            if (clockView != null) clockView.postDelayed(this, 30000);
        }
    };

    @Override
    protected void onCreate(Bundle state) {
        super.onCreate(state);
        getWindow().setStatusBarColor(Color.rgb(17, 34, 57));
        getWindow().setNavigationBarColor(Color.rgb(17, 34, 57));
        getWindow().getDecorView().setSystemUiVisibility(0);
        setContentView(createDesktop());
        updateClock();
    }

    @Override protected void onResume() {
        super.onResume();
        if (clockView != null) {
            clockView.removeCallbacks(clockUpdater);
            updateClock();
            clockView.postDelayed(clockUpdater, 30000);
        }
    }

    @Override protected void onPause() {
        if (clockView != null) clockView.removeCallbacks(clockUpdater);
        super.onPause();
    }

    private View createDesktop() {
        LinearLayout root = new LinearLayout(this);
        root.setOrientation(LinearLayout.VERTICAL);
        root.setPadding(dp(28), dp(22), dp(28), dp(18));
        int theme = getSharedPreferences("ice_home", MODE_PRIVATE)
                .getInt("desktop_theme", 0);
        int[][] palettes = {
                {BG_TOP, BG_BOTTOM},
                {Color.rgb(12, 18, 34), Color.rgb(38, 48, 70)},
                {Color.rgb(20, 58, 76), Color.rgb(64, 112, 132)},
                {Color.rgb(39, 28, 67), Color.rgb(91, 62, 126)}
        };
        int[] palette = palettes[Math.max(0, Math.min(theme, palettes.length - 1))];
        root.setBackground(new GradientDrawable(
                GradientDrawable.Orientation.TOP_BOTTOM, palette));

        LinearLayout header = new LinearLayout(this);
        header.setGravity(Gravity.CENTER_VERTICAL);
        header.setOrientation(LinearLayout.HORIZONTAL);

        TextView brand = text("IceOS", 25, Color.WHITE, true);
        header.addView(brand, new LinearLayout.LayoutParams(0, -2, 1));

        Button layoutButton = new Button(this);
        layoutButton.setText("چیدمان");
        layoutButton.setAllCaps(false);
        layoutButton.setTextSize(12);
        layoutButton.setTextColor(Color.WHITE);
        layoutButton.setBackground(roundRect(0x334D7698, 14));
        layoutButton.setOnClickListener(v -> showLayoutPicker());
        header.addView(layoutButton, new LinearLayout.LayoutParams(-2, dp(42)));

        Button themeButton = new Button(this);
        themeButton.setText("پس‌زمینه");
        themeButton.setAllCaps(false);
        themeButton.setTextSize(12);
        themeButton.setTextColor(Color.WHITE);
        themeButton.setBackground(roundRect(0x334D7698, 14));
        themeButton.setOnClickListener(v -> showThemePicker());
        LinearLayout.LayoutParams themeParams = new LinearLayout.LayoutParams(-2, dp(42));
        themeParams.leftMargin = dp(5);
        header.addView(themeButton, themeParams);

        LinearLayout timeBox = new LinearLayout(this);
        timeBox.setOrientation(LinearLayout.VERTICAL);
        timeBox.setGravity(Gravity.END);
        clockView = text("--:--", 23, Color.WHITE, true);
        dateView = text("", 12, 0xFFD4E3F0, false);
        timeBox.addView(clockView);
        timeBox.addView(dateView);
        header.addView(timeBox);
        root.addView(header);

        TextView greeting = text("Your space. Your workflow.", 17, 0xFFE0EDF7, false);
        LinearLayout.LayoutParams greetingParams =
                new LinearLayout.LayoutParams(-1, -2);
        greetingParams.topMargin = dp(38);
        root.addView(greeting, greetingParams);

        TextView section = text("Workspace", 14, 0xFFB8D1E4, true);
        LinearLayout.LayoutParams sectionParams =
                new LinearLayout.LayoutParams(-1, -2);
        sectionParams.topMargin = dp(24);
        root.addView(section, sectionParams);

        GridLayout grid = new GridLayout(this);
        int columns = getSharedPreferences("ice_home", MODE_PRIVATE)
                .getInt("desktop_columns", 3);
        grid.setColumnCount(columns);
        String[] names = {"Files", "Settings", "Display", "Notes", "PDF", "Windows", "All apps"};
        String[] symbols = {"▤", "⚙", "▣", "✎", "▧", "▣", "＋"};
        for (int i = 0; i < names.length; i++) {
            final String name = names[i];
            Button tile = new Button(this);
            tile.setAllCaps(false);
            tile.setText(symbols[i] + "\n" + name);
            tile.setTextColor(Color.WHITE);
            tile.setTextSize(14);
            tile.setGravity(Gravity.CENTER);
            tile.setBackground(roundRect(0x334D7698, 18));
            GridLayout.LayoutParams lp = new GridLayout.LayoutParams();
            lp.width = 0;
            lp.height = dp(92);
            lp.columnSpec = GridLayout.spec(i % columns, 1f);
            lp.setMargins(dp(5), dp(7), dp(5), dp(7));
            grid.addView(tile, lp);
            tile.setOnClickListener(v -> openSection(name));
            tile.setOnLongClickListener(v -> { showLaunchOptions(name); return true; });
        }
        LinearLayout.LayoutParams gridParams =
                new LinearLayout.LayoutParams(-1, -2);
        gridParams.topMargin = dp(8);
        root.addView(grid, gridParams);

        TextView hint = text("A clean desktop built around your apps", 13,
                0xFFB8D1E4, false);
        LinearLayout.LayoutParams hintParams =
                new LinearLayout.LayoutParams(-1, 0, 1);
        hintParams.gravity = Gravity.BOTTOM;
        root.addView(hint, hintParams);

        LinearLayout dock = new LinearLayout(this);
        dock.setGravity(Gravity.CENTER);
        dock.setPadding(dp(8), dp(7), dp(8), dp(7));
        dock.setBackground(roundRect(0x553A5D7D, 24));
        addDockItem(dock, "Home", null);
        addDockItem(dock, "Files", "Files");
        addDockItem(dock, "Settings", "Settings");
        root.addView(dock, new LinearLayout.LayoutParams(-1, -2));
        return root;
    }

    private void addDockItem(LinearLayout dock, String label, String action) {
        Button item = new Button(this);
        item.setText(label);
        item.setAllCaps(false);
        item.setTextColor(Color.WHITE);
        item.setTextSize(12);
        item.setBackgroundColor(Color.TRANSPARENT);
        dock.addView(item, new LinearLayout.LayoutParams(0, dp(46), 1));
        item.setOnClickListener(v -> {
            if (action != null) openSection(action);
        });
        item.setOnLongClickListener(v -> {
            if (action != null) showLaunchOptions(action);
            return action != null;
        });
    }

    private void showLayoutPicker() {
        int selected = getSharedPreferences("ice_home", MODE_PRIVATE)
                .getInt("desktop_columns", 3) == 2 ? 1 : 0;
        new AlertDialog.Builder(this)
                .setTitle("چیدمان فضای کاری")
                .setSingleChoiceItems(new String[]{"سه‌ستونه", "دوستونه"}, selected,
                        (dialog, which) -> {
                            getSharedPreferences("ice_home", MODE_PRIVATE).edit()
                                    .putInt("desktop_columns", which == 0 ? 3 : 2).apply();
                            dialog.dismiss();
                            rebuildDesktop();
                        })
                .setNegativeButton("بستن", null)
                .show();
    }

    private void showThemePicker() {
        int selected = getSharedPreferences("ice_home", MODE_PRIVATE)
                .getInt("desktop_theme", 0);
        String[] themes = {"اقیانوسی", "شب", "یخی", "بنفش"};
        new AlertDialog.Builder(this)
                .setTitle("پس‌زمینهٔ دسکتاپ")
                .setSingleChoiceItems(themes, selected, (dialog, which) -> {
                    getSharedPreferences("ice_home", MODE_PRIVATE).edit()
                            .putInt("desktop_theme", which).apply();
                    dialog.dismiss();
                    rebuildDesktop();
                })
                .setNegativeButton("بستن", null)
                .show();
    }

    private void rebuildDesktop() {
        if (clockView != null) clockView.removeCallbacks(clockUpdater);
        setContentView(createDesktop());
        updateClock();
        if (clockView != null) clockView.postDelayed(clockUpdater, 30000);
    }


    private void showLaunchOptions(String sectionName) {
        new AlertDialog.Builder(this).setTitle(sectionName)
                .setItems(new String[]{"بازکردن عادی", "بازکردن کنار پنجرهٔ فعلی"}, (dialog, which) -> {
                    if (which == 0) openSection(sectionName);
                    else openSectionAdjacent(sectionName);
                }).setNegativeButton("لغو", null).show();
    }

    private void openSectionAdjacent(String name) {
        Intent target = null;
        if ("Files".equals(name)) {
            target = getPackageManager().getLaunchIntentForPackage("com.iceos.explorer");
            if (target == null) {
                target = new Intent(Intent.ACTION_OPEN_DOCUMENT);
                target.setType("*/*");
                target.addCategory(Intent.CATEGORY_OPENABLE);
            }
        } else if ("Settings".equals(name)) {
            target = getPackageManager().getLaunchIntentForPackage("com.iceos.settings");
            if (target == null) target = new Intent(Settings.ACTION_SETTINGS);
        } else if ("Notes".equals(name)) {
            target = getPackageManager().getLaunchIntentForPackage("com.iceos.notes");
        } else if ("PDF".equals(name)) {
            target = getPackageManager().getLaunchIntentForPackage("com.iceos.pdf");
        } else if ("Display".equals(name)) {
            target = new Intent(Settings.ACTION_DISPLAY_SETTINGS);
        } else if ("Windows".equals(name)) {
            target = getPackageManager().getLaunchIntentForPackage("com.iceos.window");
        } else if ("All apps".equals(name)) {
            showAppDrawer();
            return;
        }
        if (target == null) {
            Toast.makeText(this, "این برنامه در نسخهٔ فعلی نصب نیست.", Toast.LENGTH_SHORT).show();
            return;
        }
        target.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_LAUNCH_ADJACENT);
        startSafely(target);
    }

    private void openSection(String name) {
        if ("Files".equals(name)) {
            if (!launchPackage("com.iceos.explorer")) {
                Intent picker = new Intent(Intent.ACTION_OPEN_DOCUMENT);
                picker.setType("*/*");
                picker.addCategory(Intent.CATEGORY_OPENABLE);
                startSafely(picker);
            }
        } else if ("Settings".equals(name)) {
            if (!launchPackage("com.iceos.settings")) startSafely(new Intent(Settings.ACTION_SETTINGS));
        } else if ("Notes".equals(name)) {
            launchOrMessage("com.iceos.notes", "IceNotes");
        } else if ("PDF".equals(name)) {
            launchOrMessage("com.iceos.pdf", "IcePDF");
        } else if ("Windows".equals(name)) {
            launchOrMessage("com.iceos.window", "IceWindow");
        } else if ("Display".equals(name)) {
            startSafely(new Intent(Settings.ACTION_DISPLAY_SETTINGS));
        } else if ("All apps".equals(name)) {
            showAppDrawer();
        }
    }

    private void showAppDrawer() {
        Intent query = new Intent(Intent.ACTION_MAIN);
        query.addCategory(Intent.CATEGORY_LAUNCHER);
        PackageManager manager = getPackageManager();
        List<ResolveInfo> apps = new ArrayList<>(
                manager.queryIntentActivities(query, 0));
        Collections.sort(apps, new Comparator<ResolveInfo>() {
            @Override public int compare(ResolveInfo left, ResolveInfo right) {
                String a = String.valueOf(left.loadLabel(manager));
                String b = String.valueOf(right.loadLabel(manager));
                return a.compareToIgnoreCase(b);
            }
        });
        if (apps.isEmpty()) {
            Toast.makeText(this, "برنامه‌ای برای نمایش پیدا نشد.", Toast.LENGTH_SHORT).show();
            return;
        }
        String[] labels = new String[apps.size()];
        for (int i = 0; i < apps.size(); i++) {
            labels[i] = String.valueOf(apps.get(i).loadLabel(manager));
        }
        new AlertDialog.Builder(this)
                .setTitle("همهٔ برنامه‌ها")
                .setItems(labels, (dialog, which) -> {
                    ResolveInfo selected = apps.get(which);
                    Intent launch = new Intent(Intent.ACTION_MAIN);
                    launch.addCategory(Intent.CATEGORY_LAUNCHER);
                    launch.setClassName(selected.activityInfo.packageName,
                            selected.activityInfo.name);
                    startSafely(launch);
                })
                .setNegativeButton("بستن", null)
                .show();
    }

    private boolean launchPackage(String packageName) {
        Intent launch = getPackageManager().getLaunchIntentForPackage(packageName);
        if (launch == null) return false;
        startSafely(launch);
        return true;
    }

    private void launchOrMessage(String packageName, String label) {
        if (!launchPackage(packageName)) {
            Toast.makeText(this, label + " هنوز در این نسخه نصب نشده است.", Toast.LENGTH_SHORT).show();
        }
    }

    private void startSafely(Intent intent) {
        try {
            startActivity(intent);
        } catch (Exception ignored) {
            Toast.makeText(this, "این بخش در نسخهٔ فعلی در دسترس نیست.", Toast.LENGTH_SHORT).show();
        }
    }


    @Override public boolean onKeyDown(int keyCode, KeyEvent event) {
        if (event.isCtrlPressed() && event.isAltPressed()) {
            switch (keyCode) {
                case KeyEvent.KEYCODE_A:
                    showAppDrawer();
                    return true;
                case KeyEvent.KEYCODE_F:
                    openSection("Files");
                    return true;
                case KeyEvent.KEYCODE_S:
                    openSection("Settings");
                    return true;
                case KeyEvent.KEYCODE_N:
                    openSection("Notes");
                    return true;
                case KeyEvent.KEYCODE_P:
                    openSection("PDF");
                    return true;
                case KeyEvent.KEYCODE_D:
                    openSection("Display");
                    return true;
                case KeyEvent.KEYCODE_W:
                    openSection("Windows");
                    return true;
            }
        }
        return super.onKeyDown(keyCode, event);
    }

    private void updateClock() {
        if (clockView != null) {
            Date now = new Date();
            clockView.setText(DateFormat.getTimeInstance(DateFormat.SHORT).format(now));
            dateView.setText(DateFormat.getDateInstance(DateFormat.MEDIUM).format(now));
        }
    }

    private TextView text(String value, int size, int color, boolean bold) {
        TextView view = new TextView(this);
        view.setText(value);
        view.setTextSize(size);
        view.setTextColor(color);
        if (bold) view.setTypeface(Typeface.DEFAULT, Typeface.BOLD);
        return view;
    }

    private GradientDrawable roundRect(int color, int radius) {
        GradientDrawable drawable = new GradientDrawable();
        drawable.setColor(color);
        drawable.setCornerRadius(dp(radius));
        return drawable;
    }

    private int dp(int value) {
        return (int) (value * getResources().getDisplayMetrics().density + 0.5f);
    }
}
