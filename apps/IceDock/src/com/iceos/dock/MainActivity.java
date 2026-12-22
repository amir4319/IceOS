package com.iceos.dock;

import android.app.Activity;
import android.content.Intent;
import android.os.Bundle;
import android.view.Gravity;
import android.widget.Button;
import android.widget.LinearLayout;
import android.widget.TextView;
import android.widget.Toast;

public class MainActivity extends Activity {
    private int dp(float v) { return (int)(v * getResources().getDisplayMetrics().density + 0.5f); }

    private void launch(String packageName, String label) {
        Intent intent = getPackageManager().getLaunchIntentForPackage(packageName);
        if (intent == null) {
            Toast.makeText(this, label + " هنوز نصب نشده است.", Toast.LENGTH_SHORT).show();
            return;
        }
        startActivity(intent);
    }

    private Button item(String label, String pkg) {
        Button b = new Button(this);
        b.setText(label);
        b.setAllCaps(false);
        b.setOnClickListener(v -> launch(pkg, label));
        return b;
    }

    @Override public void onCreate(Bundle state) {
        super.onCreate(state);
        LinearLayout root = new LinearLayout(this);
        root.setOrientation(LinearLayout.HORIZONTAL);
        root.setGravity(Gravity.CENTER);
        root.setPadding(dp(12), dp(8), dp(12), dp(8));
        root.setBackgroundColor(0xE61A2940);
        root.addView(item("خانه", "com.iceos.home"));
        root.addView(item("فایل‌ها", "com.iceos.explorer"));
        root.addView(item("تنظیمات", "com.iceos.settings"));
        TextView hint = new TextView(this);
        hint.setText("IceDock • نوار میان‌بر نمونه");
        hint.setTextColor(0xFFFFFFFF);
        hint.setPadding(dp(8), 0, dp(8), 0);
        root.addView(hint);
        setContentView(root);
    }
}
