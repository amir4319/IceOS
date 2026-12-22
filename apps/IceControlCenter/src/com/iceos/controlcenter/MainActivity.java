package com.iceos.controlcenter;

import android.app.Activity;
import android.content.ActivityNotFoundException;
import android.content.Intent;
import android.os.Bundle;
import android.provider.Settings;
import android.view.Gravity;
import android.widget.Button;
import android.widget.LinearLayout;
import android.widget.ScrollView;
import android.widget.TextView;
import android.widget.Toast;

public class MainActivity extends Activity {
    private int dp(float v) { return (int)(v * getResources().getDisplayMetrics().density + 0.5f); }

    private void open(String title, Intent intent) {
        try {
            startActivity(intent);
        } catch (ActivityNotFoundException ex) {
            Toast.makeText(this, title + " در این نسخه موجود نیست.", Toast.LENGTH_SHORT).show();
        }
    }

    private void add(LinearLayout root, String title, Intent intent) {
        Button b = new Button(this);
        b.setText(title);
        b.setAllCaps(false);
        b.setGravity(Gravity.CENTER_VERTICAL | Gravity.START);
        b.setOnClickListener(v -> open(title, intent));
        root.addView(b);
    }

    @Override public void onCreate(Bundle state) {
        super.onCreate(state);
        LinearLayout root = new LinearLayout(this);
        root.setOrientation(LinearLayout.VERTICAL);
        root.setPadding(dp(20), dp(24), dp(20), dp(24));
        root.setBackgroundColor(0xFF101A2B);
        TextView title = new TextView(this);
        title.setText("IceControl Center");
        title.setTextSize(26);
        title.setTextColor(0xFFEAF2FF);
        root.addView(title);
        TextView note = new TextView(this);
        note.setText("دسترسی سریع به کنترل‌های موجود در اندروید");
        note.setTextColor(0xFFB8C8DF);
        root.addView(note);
        add(root, "شبکه و اینترنت", new Intent(Settings.ACTION_WIRELESS_SETTINGS));
        add(root, "Wi-Fi", new Intent(Settings.ACTION_WIFI_SETTINGS));
        add(root, "Bluetooth", new Intent(Settings.ACTION_BLUETOOTH_SETTINGS));
        add(root, "نمایشگر", new Intent(Settings.ACTION_DISPLAY_SETTINGS));
        add(root, "صدا", new Intent(Settings.ACTION_SOUND_SETTINGS));
        add(root, "باتری", new Intent(Intent.ACTION_POWER_USAGE_SUMMARY));
        add(root, "تنظیمات اصلی", new Intent(Settings.ACTION_SETTINGS));
        TextView limitation = new TextView(this);
        limitation.setText("این نسخه میان‌بر است؛ کلیدهای تغییر مستقیم وضعیت شبکه، روشنایی، صدا و حالت دسکتاپ هنوز به سرویس سیستمی اختصاصی نیاز دارند.");
        limitation.setTextColor(0xFFB8C8DF);
        limitation.setPadding(0, dp(18), 0, 0);
        root.addView(limitation);
        ScrollView scroll = new ScrollView(this);
        scroll.addView(root);
        setContentView(scroll);
    }
}
