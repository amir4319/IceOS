package com.iceos.settings;

import android.app.Activity;
import android.content.ActivityNotFoundException;
import android.content.Intent;
import android.os.Bundle;
import android.provider.Settings;
import android.view.Gravity;
import android.view.View;
import android.widget.Button;
import android.widget.LinearLayout;
import android.widget.ScrollView;
import android.widget.TextView;
import android.widget.Toast;

public class MainActivity extends Activity {
    private int dp(float value) {
        return (int) (value * getResources().getDisplayMetrics().density + 0.5f);
    }

    private TextView text(String value, float size) {
        TextView t = new TextView(this);
        t.setText(value);
        t.setTextSize(size);
        t.setTextColor(0xFFEAF2FF);
        t.setPadding(dp(8), dp(9), dp(8), dp(9));
        return t;
    }

    private void addSection(LinearLayout root, String heading, String description) {
        root.addView(text(heading, 18));
        root.addView(text(description, 13));
    }

    private void addSetting(LinearLayout root, String label, String detail, String action) {
        Button b = new Button(this);
        b.setText(label + "\n" + detail);
        b.setAllCaps(false);
        b.setGravity(Gravity.CENTER_VERTICAL | Gravity.START);
        b.setOnClickListener(v -> open(action));
        root.addView(b, new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT));
    }

    private void open(String action) {
        Intent intent;
        switch (action) {
            case "wifi":
                intent = new Intent(Settings.ACTION_WIFI_SETTINGS);
                break;
            case "bluetooth":
                intent = new Intent(Settings.ACTION_BLUETOOTH_SETTINGS);
                break;
            case "display":
                intent = new Intent(Settings.ACTION_DISPLAY_SETTINGS);
                break;
            case "sound":
                intent = new Intent(Settings.ACTION_SOUND_SETTINGS);
                break;
            case "storage":
                intent = new Intent(Settings.ACTION_INTERNAL_STORAGE_SETTINGS);
                break;
            case "apps":
                intent = new Intent(Settings.ACTION_APPLICATION_SETTINGS);
                break;
            case "security":
                intent = new Intent(Settings.ACTION_SECURITY_SETTINGS);
                break;
            case "system":
                intent = new Intent(Settings.ACTION_SETTINGS);
                break;
            case "updater":
                intent = new Intent().setClassName(
                        "com.iceos.updater", "com.iceos.updater.MainActivity");
                break;
            default:
                return;
        }
        try {
            startActivity(intent);
        } catch (ActivityNotFoundException ex) {
            Toast.makeText(this, "این بخش در رام فعلی در دسترس نیست.", Toast.LENGTH_SHORT).show();
        }
    }

    @Override
    protected void onCreate(Bundle state) {
        super.onCreate(state);
        LinearLayout root = new LinearLayout(this);
        root.setOrientation(LinearLayout.VERTICAL);
        root.setPadding(dp(20), dp(24), dp(20), dp(24));
        root.setBackgroundColor(0xFF101A2B);
        root.addView(text("IceSettings", 28));
        root.addView(text("مرکز تنظیمات IceOS", 14));

        addSection(root, "به‌روزرسانی سیستم", "انتخاب و بررسی دستی بسته‌های به‌روزرسانی");
        addSetting(root, "IceOS Update", "باز کردن مدیر به‌روزرسانی", "updater");

        addSection(root, "اتصالات", "مدیریت شبکه و دستگاه‌های بی‌سیم");
        addSetting(root, "Wi-Fi", "شبکه‌های بی‌سیم", "wifi");
        addSetting(root, "Bluetooth", "اتصال دستگاه‌ها", "bluetooth");

        addSection(root, "نمایش و صدا", "تنظیمات پایهٔ تجربهٔ دسکتاپ");
        addSetting(root, "نمایشگر", "روشنایی و نمایش", "display");
        addSetting(root, "صدا", "خروجی و ورودی صدا", "sound");

        addSection(root, "دستگاه و برنامه‌ها", "فضای ذخیره‌سازی و مجوزها");
        addSetting(root, "ذخیره‌سازی", "وضعیت فضای دستگاه", "storage");
        addSetting(root, "برنامه‌ها", "مدیریت برنامه‌های نصب‌شده", "apps");
        addSetting(root, "امنیت", "گزینه‌های امنیتی اندروید", "security");
        addSetting(root, "تنظیمات کامل اندروید", "باز کردن تنظیمات اصلی سیستم", "system");

        root.addView(text("نسخهٔ فعلی: پوستهٔ اولیه. این صفحه تنظیمات اختصاصی سخت‌افزار یا سرویس‌های IceOS را هنوز پیاده‌سازی نمی‌کند.", 12));
        ScrollView scroll = new ScrollView(this);
        scroll.addView(root);
        setContentView(scroll);
    }
}
