package com.iceos.window;

import android.app.Activity;
import android.app.AlertDialog;
import android.content.Intent;
import android.content.pm.PackageManager;
import android.content.pm.ResolveInfo;
import android.content.SharedPreferences;
import android.view.KeyEvent;
import android.graphics.Color;
import android.graphics.Typeface;
import android.graphics.drawable.GradientDrawable;
import android.os.Bundle;
import android.view.Gravity;
import android.view.View;
import android.widget.Button;
import android.widget.LinearLayout;
import android.widget.ScrollView;
import android.widget.TextView;
import android.widget.Toast;

import java.util.ArrayList;
import java.util.Collections;
import java.util.Comparator;
import java.util.List;

/**
 * IceWindow is a safe multi-window launch controller.
 * Android's window manager remains responsible for actual split-screen support.
 */
public class MainActivity extends Activity {
    private LinearLayout appList;
    private TextView status;
    private List<ResolveInfo> launchableApps = new ArrayList<>();\n    private static final String PREFS = "ice_window";\n    private static final String KEY_ADJACENT = "prefer_adjacent";\n    private Button modeButton;

    private int dp(float value) {
        return (int) (value * getResources().getDisplayMetrics().density + 0.5f);
    }

    @Override public void onCreate(Bundle state) {
        super.onCreate(state);
        getWindow().setStatusBarColor(Color.rgb(13, 23, 39));
        getWindow().setNavigationBarColor(Color.rgb(13, 23, 39));

        LinearLayout root = new LinearLayout(this);
        root.setOrientation(LinearLayout.VERTICAL);
        root.setPadding(dp(18), dp(16), dp(18), dp(12));
        root.setBackgroundColor(Color.rgb(18, 31, 49));

        TextView title = text("IceWindow", 24, Color.WHITE, true);
        root.addView(title);

        TextView subtitle = text("مدیریت بازکردن برنامه‌ها در فضای چندپنجره‌ای", 13,
                0xFFD0DFED, false);
        LinearLayout.LayoutParams subParams = new LinearLayout.LayoutParams(-1, -2);
        subParams.topMargin = dp(5);
        root.addView(subtitle, subParams);

        status = text("برنامه‌ای را برای اجرا انتخاب کن.", 12, 0xFF9FC5DF, false);
        LinearLayout.LayoutParams statusParams = new LinearLayout.LayoutParams(-1, -2);
        statusParams.topMargin = dp(14);
        root.addView(status, statusParams);

        modeButton = button("");
        modeButton.setOnClickListener(v -> togglePreferredMode());
        LinearLayout.LayoutParams modeParams = new LinearLayout.LayoutParams(-1, dp(46));
        modeParams.topMargin = dp(9);
        root.addView(modeButton, modeParams);
        updateModeButton();

        ScrollView scroll = new ScrollView(this);
        appList = new LinearLayout(this);
        appList.setOrientation(LinearLayout.VERTICAL);
        scroll.addView(appList);
        LinearLayout.LayoutParams scrollParams = new LinearLayout.LayoutParams(-1, 0, 1f);
        scrollParams.topMargin = dp(12);
        root.addView(scroll, scrollParams);

        Button refresh = button("تازه‌سازی فهرست");
        refresh.setOnClickListener(v -> loadApps());
        root.addView(refresh, new LinearLayout.LayoutParams(-1, dp(48)));

        TextView note = text("نکته: بازشدن کنار پنجرهٔ فعلی فقط یک درخواست به Android است؛ "
                + "نمایش واقعی دو پنجره به نسخهٔ Android، دستگاه و حالت پنجره‌ای بستگی دارد.",
                11, 0xFFB7C9D9, false);
        LinearLayout.LayoutParams noteParams = new LinearLayout.LayoutParams(-1, -2);
        noteParams.topMargin = dp(10);
        root.addView(note, noteParams);

        setContentView(root);
        loadApps();
    }

    private TextView text(String value, int size, int color, boolean bold) {
        TextView view = new TextView(this);
        view.setText(value);
        view.setTextSize(size);
        view.setTextColor(color);
        if (bold) view.setTypeface(Typeface.DEFAULT, Typeface.BOLD);
        return view;
    }

    private GradientDrawable shape(int color) {
        GradientDrawable drawable = new GradientDrawable();
        drawable.setColor(color);
        drawable.setCornerRadius(dp(15));
        drawable.setStroke(dp(1), 0x445C7894);
        return drawable;
    }

    private Button button(String value) {
        Button button = new Button(this);
        button.setText(value);
        button.setAllCaps(false);
        button.setTextColor(Color.WHITE);
        button.setTextSize(13);
        button.setBackground(shape(0xFF29435E));
        return button;
    }

    private void loadApps() {
        Intent query = new Intent(Intent.ACTION_MAIN);
        query.addCategory(Intent.CATEGORY_LAUNCHER);
        PackageManager pm = getPackageManager();
        launchableApps = new ArrayList<>(pm.queryIntentActivities(query, 0));
        for (int i = launchableApps.size() - 1; i >= 0; i--) {
            if (getPackageName().equals(launchableApps.get(i).activityInfo.packageName)) {
                launchableApps.remove(i);
            }
        }
        Collections.sort(launchableApps, new Comparator<ResolveInfo>() {
            @Override public int compare(ResolveInfo a, ResolveInfo b) {
                return String.valueOf(a.loadLabel(pm)).compareToIgnoreCase(
                        String.valueOf(b.loadLabel(pm)));
            }
        });
        appList.removeAllViews();
        int count = 0;
        for (ResolveInfo info : launchableApps) {
            String packageName = info.activityInfo.packageName;
            String label = String.valueOf(info.loadLabel(pm));
            LinearLayout row = new LinearLayout(this);
            row.setGravity(Gravity.CENTER_VERTICAL);
            row.setPadding(dp(12), dp(7), dp(8), dp(7));
            row.setBackground(shape(0xFF22364D));
            LinearLayout.LayoutParams rowParams = new LinearLayout.LayoutParams(-1, -2);
            rowParams.bottomMargin = dp(7);
            appList.addView(row, rowParams);

            TextView name = text(label, 14, Color.WHITE, true);
            row.addView(name, new LinearLayout.LayoutParams(0, -2, 1f));

            Button preferred = button("اجرای پیش‌فرض");
            row.addView(preferred, new LinearLayout.LayoutParams(-2, dp(44)));
            preferred.setOnClickListener(v -> launch(info, isAdjacentPreferred()));

            Button normal = button("عادی");
            LinearLayout.LayoutParams normalParams = new LinearLayout.LayoutParams(-2, dp(44));
            normalParams.leftMargin = dp(5);
            row.addView(normal, normalParams);
            normal.setOnClickListener(v -> launch(info, false));

            Button adjacent = button("مجاور");
            LinearLayout.LayoutParams adjacentParams = new LinearLayout.LayoutParams(-2, dp(44));
            adjacentParams.leftMargin = dp(5);
            row.addView(adjacent, adjacentParams);
            adjacent.setOnClickListener(v -> launch(info, true));
            count++;
        }
        status.setText(count + " برنامهٔ قابل اجرا پیدا شد.");
        if (count == 0) {
            appList.addView(text("برنامه‌ای برای نمایش پیدا نشد.", 13,
                    0xFFD0DFED, false));
        }
    }


    private boolean isAdjacentPreferred() {
        return getSharedPreferences(PREFS, MODE_PRIVATE).getBoolean(KEY_ADJACENT, true);
    }

    private void updateModeButton() {
        if (modeButton != null) {
            modeButton.setText(isAdjacentPreferred()
                    ? "حالت پیش‌فرض: درخواست پنجرهٔ مجاور  •  تغییر"
                    : "حالت پیش‌فرض: اجرای عادی  •  تغییر");
        }
    }

    private void togglePreferredMode() {
        boolean next = !isAdjacentPreferred();
        getSharedPreferences(PREFS, MODE_PRIVATE).edit().putBoolean(KEY_ADJACENT, next).apply();
        updateModeButton();
        status.setText(next ? "حالت پیش‌فرض روی درخواست پنجرهٔ مجاور قرار گرفت."
                : "حالت پیش‌فرض روی اجرای عادی قرار گرفت.");
    }

    @Override public boolean onKeyDown(int keyCode, KeyEvent event) {
        if (event.isAltPressed() && keyCode >= KeyEvent.KEYCODE_1
                && keyCode <= KeyEvent.KEYCODE_9) {
            int index = keyCode - KeyEvent.KEYCODE_1;
            if (index < launchableApps.size()) {
                launch(launchableApps.get(index), isAdjacentPreferred());
                return true;
            }
        }
        if (event.isAltPressed() && keyCode == KeyEvent.KEYCODE_M) {
            togglePreferredMode();
            return true;
        }
        return super.onKeyDown(keyCode, event);
    }

    private void launch(ResolveInfo info, boolean adjacent) {
        try {
            Intent intent = new Intent();
            intent.setClassName(info.activityInfo.packageName,
                    info.activityInfo.name);
            intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
            if (adjacent) intent.addFlags(Intent.FLAG_ACTIVITY_LAUNCH_ADJACENT);
            startActivity(intent);
            status.setText(adjacent
                    ? "درخواست اجرای مجاور برای " + info.loadLabel(getPackageManager())
                    : "در حال اجرای " + info.loadLabel(getPackageManager()));
        } catch (Exception error) {
            Toast.makeText(this, "اجرای برنامه ممکن نشد.", Toast.LENGTH_SHORT).show();
        }
    }
}
