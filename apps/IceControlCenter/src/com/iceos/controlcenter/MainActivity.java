package com.iceos.controlcenter;

import android.app.Activity;
import android.content.ActivityNotFoundException;
import android.content.Intent;
import android.graphics.Color;
import android.graphics.Typeface;
import android.graphics.drawable.GradientDrawable;
import android.os.Bundle;
import android.provider.Settings;
import android.view.Gravity;
import android.view.View;
import android.widget.GridLayout;
import android.widget.LinearLayout;
import android.widget.ScrollView;
import android.widget.TextView;
import android.widget.Toast;

public class MainActivity extends Activity {
    private static final int BACKGROUND = 0xFF0B1220;
    private static final int SURFACE = 0xFF17243A;
    private static final int PRIMARY = 0xFFF1F6FF;
    private static final int SECONDARY = 0xFFB6C5DA;
    private int cardCount;

    private int dp(float value) {
        return (int) (value * getResources().getDisplayMetrics().density + 0.5f);
    }

    private GradientDrawable rounded(int color, int radiusDp) {
        GradientDrawable drawable = new GradientDrawable();
        drawable.setColor(color);
        drawable.setCornerRadius(dp(radiusDp));
        drawable.setStroke(dp(1), 0xFF263750);
        return drawable;
    }

    private TextView text(String value, float size, int color, boolean bold) {
        TextView view = new TextView(this);
        view.setText(value);
        view.setTextSize(size);
        view.setTextColor(color);
        if (bold) view.setTypeface(Typeface.DEFAULT, Typeface.BOLD);
        return view;
    }

    private void open(String label, String action) {
        try {
            Intent intent = "iceos-updater".equals(action)
                    ? new Intent().setClassName("com.iceos.updater", "com.iceos.updater.MainActivity")
                    : new Intent(action);
            if (intent.resolveActivity(getPackageManager()) == null) {
                Toast.makeText(this, label + " در این نسخه در دسترس نیست.", Toast.LENGTH_SHORT).show();
                return;
            }
            startActivity(intent);
        } catch (ActivityNotFoundException | SecurityException error) {
            Toast.makeText(this, "بازکردن " + label + " ممکن نشد.", Toast.LENGTH_SHORT).show();
        }
    }

    private void addCard(GridLayout grid, String symbol, String title,
                         String description, String action) {
        LinearLayout card = new LinearLayout(this);
        card.setOrientation(LinearLayout.VERTICAL);
        card.setGravity(Gravity.CENTER_VERTICAL);
        card.setPadding(dp(16), dp(15), dp(16), dp(15));
        card.setBackground(rounded(SURFACE, 18));
        card.setClickable(true);
        card.setFocusable(true);
        card.setElevation(dp(2));
        card.setContentDescription(title + ". " + description);

        TextView icon = text(symbol, 25, 0xFF8DBBFF, true);
        card.addView(icon);
        TextView heading = text(title, 16, PRIMARY, true);
        LinearLayout.LayoutParams headingParams =
                new LinearLayout.LayoutParams(-1, -2);
        headingParams.topMargin = dp(10);
        card.addView(heading, headingParams);
        TextView detail = text(description, 12, SECONDARY, false);
        LinearLayout.LayoutParams detailParams =
                new LinearLayout.LayoutParams(-1, -2);
        detailParams.topMargin = dp(4);
        card.addView(detail, detailParams);

        card.setOnClickListener(v -> open(title, action));
        GridLayout.LayoutParams params = new GridLayout.LayoutParams();
        params.width = 0;
        params.height = dp(132);
        params.columnSpec = GridLayout.spec(GridLayout.UNDEFINED, 1f);
        params.setMargins(dp(5), dp(5), dp(5), dp(5));
        grid.addView(card, params);
        cardCount++;
    }

    @Override
    public void onCreate(Bundle state) {
        super.onCreate(state);
        cardCount = 0;

        ScrollView scroll = new ScrollView(this);
        scroll.setFillViewport(true);
        scroll.setBackgroundColor(BACKGROUND);

        LinearLayout page = new LinearLayout(this);
        page.setOrientation(LinearLayout.VERTICAL);
        page.setPadding(dp(18), dp(28), dp(18), dp(24));

        TextView eyebrow = text("ICEOS  •  DESKTOP", 11, 0xFF8DBBFF, true);
        page.addView(eyebrow);

        TextView title = text("Control Center", 29, PRIMARY, true);
        LinearLayout.LayoutParams titleParams =
                new LinearLayout.LayoutParams(-1, -2);
        titleParams.topMargin = dp(8);
        page.addView(title, titleParams);

        TextView subtitle = text(
                "تنظیمات اصلی دستگاه، یک‌جا و با دسترسی سریع",
                14, SECONDARY, false);
        LinearLayout.LayoutParams subtitleParams =
                new LinearLayout.LayoutParams(-1, -2);
        subtitleParams.topMargin = dp(7);
        page.addView(subtitle, subtitleParams);

        LinearLayout status = new LinearLayout(this);
        status.setOrientation(LinearLayout.VERTICAL);
        status.setPadding(dp(16), dp(14), dp(16), dp(14));
        status.setBackground(rounded(0xFF142B45, 16));
        TextView statusTitle = text("میان‌برهای تنظیمات", 15, PRIMARY, true);
        status.addView(statusTitle);
        TextView statusBody = text(
                "این کارت‌ها صفحه‌های تنظیمات اندروید را باز می‌کنند؛ "
                + "وضعیت واقعی سخت‌افزار را تغییر نمی‌دهند.",
                12, SECONDARY, false);
        LinearLayout.LayoutParams statusBodyParams =
                new LinearLayout.LayoutParams(-1, -2);
        statusBodyParams.topMargin = dp(5);
        status.addView(statusBody, statusBodyParams);
        LinearLayout.LayoutParams statusParams =
                new LinearLayout.LayoutParams(-1, -2);
        statusParams.topMargin = dp(22);
        statusParams.bottomMargin = dp(18);
        page.addView(status, statusParams);

        GridLayout grid = new GridLayout(this);
        grid.setColumnCount(2);
        grid.setAlignmentMode(GridLayout.ALIGN_BOUNDS);
        addCard(grid, "⌁", "شبکه و اینترنت",
                "اتصالات و تنظیمات شبکه", Settings.ACTION_WIRELESS_SETTINGS);
        addCard(grid, "◉", "Wi-Fi",
                "شبکه‌های بی‌سیم", Settings.ACTION_WIFI_SETTINGS);
        addCard(grid, "ᛒ", "Bluetooth",
                "دستگاه‌های بلوتوث", Settings.ACTION_BLUETOOTH_SETTINGS);
        addCard(grid, "▣", "نمایشگر",
                "روشنایی و صفحه‌نمایش", Settings.ACTION_DISPLAY_SETTINGS);
        addCard(grid, "♫", "صدا",
                "صدا و خروجی صوتی", Settings.ACTION_SOUND_SETTINGS);
        addCard(grid, "▤", "باتری",
                "مصرف انرژی دستگاه", Intent.ACTION_POWER_USAGE_SUMMARY);
        addCard(grid, "↻", "به‌روزرسانی IceOS",
                "انتخاب و بررسی بستهٔ به‌روزرسانی", "iceos-updater");
        addCard(grid, "⚙", "تنظیمات اصلی",
                "همه تنظیمات اندروید", Settings.ACTION_SETTINGS);

        page.addView(grid, new LinearLayout.LayoutParams(-1, -2));

        TextView footer = text(
                "IceOS Preview  •  کنترل مستقیم کلیدها و سرویس‌های دسکتاپ "
                + "پس از اتصال سرویس سیستمی فعال می‌شود.",
                11, SECONDARY, false);
        footer.setGravity(Gravity.CENTER);
        footer.setPadding(dp(8), dp(20), dp(8), dp(8));
        page.addView(footer);

        scroll.addView(page);
        setContentView(scroll);
    }
}
