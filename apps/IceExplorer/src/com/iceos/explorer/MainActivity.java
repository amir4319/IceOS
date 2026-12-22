package com.iceos.explorer;

import android.app.Activity;
import android.content.Intent;
import android.content.SharedPreferences;
import android.net.Uri;
import android.os.Bundle;
import android.view.Gravity;
import android.view.View;
import android.widget.Button;
import android.widget.LinearLayout;
import android.widget.ScrollView;
import android.widget.TextView;

public class MainActivity extends Activity {
    private static final int REQUEST_FOLDER = 4101;
    private static final int REQUEST_FILE = 4102;
    private TextView status;
    private LinearLayout recentList;

    @Override
    protected void onCreate(Bundle state) {
        super.onCreate(state);
        buildUi();
        showSavedFolder();
    }

    private int dp(float value) {
        return (int) (value * getResources().getDisplayMetrics().density + 0.5f);
    }

    private TextView text(String value, float size) {
        TextView view = new TextView(this);
        view.setText(value);
        view.setTextSize(size);
        view.setTextColor(0xFFEAF2FF);
        view.setPadding(dp(8), dp(8), dp(8), dp(8));
        return view;
    }

    private Button button(String label, View.OnClickListener listener) {
        Button b = new Button(this);
        b.setText(label);
        b.setAllCaps(false);
        b.setTextSize(15);
        b.setOnClickListener(listener);
        return b;
    }

    private void buildUi() {
        LinearLayout root = new LinearLayout(this);
        root.setOrientation(LinearLayout.VERTICAL);
        root.setPadding(dp(20), dp(24), dp(20), dp(20));
        root.setBackgroundColor(0xFF101A2B);

        TextView title = text("IceExplorer", 27);
        title.setGravity(Gravity.CENTER_VERTICAL);
        root.addView(title);
        root.addView(text("مدیریت فایل‌ها و پوشه‌ها", 14));

        root.addView(button("انتخاب پوشه", v -> chooseFolder()));
        root.addView(button("باز کردن فایل", v -> chooseFile()));
        root.addView(button("باز کردن تنظیمات ذخیره‌سازی", v ->
                startActivity(new Intent(android.provider.Settings.ACTION_INTERNAL_STORAGE_SETTINGS))));

        status = text("هنوز پوشه‌ای انتخاب نشده است.", 14);
        root.addView(status);

        root.addView(text("دسترسی‌ها و حریم خصوصی", 17));
        root.addView(text("IceExplorer فقط به فایل‌ها و پوشه‌هایی دسترسی می‌گیرد که خودت انتخاب می‌کنی. "
                + "برای دسترسی پایدار به پوشه، مجوز انتخاب‌شده در دستگاه ذخیره می‌شود.", 13));

        root.addView(text("موارد اخیر", 17));
        recentList = new LinearLayout(this);
        recentList.setOrientation(LinearLayout.VERTICAL);
        root.addView(recentList);

        ScrollView scroll = new ScrollView(this);
        scroll.addView(root);
        setContentView(scroll);
    }

    private void chooseFolder() {
        Intent intent = new Intent(Intent.ACTION_OPEN_DOCUMENT_TREE);
        intent.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION
                | Intent.FLAG_GRANT_WRITE_URI_PERMISSION
                | Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION);
        startActivityForResult(intent, REQUEST_FOLDER);
    }

    private void chooseFile() {
        Intent intent = new Intent(Intent.ACTION_OPEN_DOCUMENT);
        intent.setType("*/*");
        intent.addCategory(Intent.CATEGORY_OPENABLE);
        intent.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION
                | Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION);
        startActivityForResult(intent, REQUEST_FILE);
    }

    @Override
    protected void onActivityResult(int requestCode, int resultCode, Intent data) {
        super.onActivityResult(requestCode, resultCode, data);
        if (resultCode != RESULT_OK || data == null || data.getData() == null) return;

        Uri uri = data.getData();
        int flags = data.getFlags() & (Intent.FLAG_GRANT_READ_URI_PERMISSION
                | Intent.FLAG_GRANT_WRITE_URI_PERMISSION);
        try {
            getContentResolver().takePersistableUriPermission(uri, flags);
        } catch (SecurityException | IllegalArgumentException ignored) {
            // Some document providers grant only temporary access.
        }

        if (requestCode == REQUEST_FOLDER) {
            getSharedPreferences("ice_explorer", MODE_PRIVATE).edit()
                    .putString("tree_uri", uri.toString()).apply();
            status.setText("پوشهٔ انتخاب‌شده:\n" + uri);
            addRecent("پوشه", uri);
        } else if (requestCode == REQUEST_FILE) {
            status.setText("فایل انتخاب‌شده:\n" + uri);
            addRecent("فایل", uri);
            Intent view = new Intent(Intent.ACTION_VIEW);
            view.setDataAndType(uri, getContentResolver().getType(uri));
            view.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION);
            try {
                startActivity(view);
            } catch (android.content.ActivityNotFoundException ignored) {
                status.append("\nبرنامه‌ای برای باز کردن این نوع فایل پیدا نشد.");
            }
        }
    }

    private void showSavedFolder() {
        String saved = getSharedPreferences("ice_explorer", MODE_PRIVATE)
                .getString("tree_uri", null);
        if (saved != null) status.setText("پوشهٔ ذخیره‌شده:\n" + saved);
    }

    private void addRecent(String kind, Uri uri) {
        TextView item = text(kind + ": " + uri, 12);
        recentList.addView(item, 0);
        while (recentList.getChildCount() > 8) recentList.removeViewAt(8);
    }
}
