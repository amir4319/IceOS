package com.iceos.updater;

import android.app.Activity;
import android.content.Intent;
import android.database.Cursor;
import android.net.Uri;
import android.os.Bundle;
import android.provider.OpenableColumns;
import android.view.Gravity;
import android.view.View;
import android.widget.Button;
import android.widget.LinearLayout;
import android.widget.ScrollView;
import android.widget.TextView;

import java.io.InputStream;
import java.io.OutputStream;
import java.io.File;
import java.io.FileOutputStream;
import java.security.MessageDigest;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;

public final class MainActivity extends Activity {
    private static final int REQUEST_BUNDLE = 4107;
    private static final long MAX_INSPECT_BYTES = 8L * 1024L * 1024L * 1024L;
    private final ExecutorService worker = Executors.newSingleThreadExecutor();
    private TextView status;
    private TextView details;
    private Button chooseButton;
    private Uri pendingUri;

    @Override
    public void onCreate(Bundle state) {
        super.onCreate(state);
        buildUi();
        handleIncoming(getIntent());
    }

    @Override
    protected void onNewIntent(Intent intent) {
        super.onNewIntent(intent);
        setIntent(intent);
        handleIncoming(intent);
    }

    private void buildUi() {
        ScrollView scroll = new ScrollView(this);
        LinearLayout root = new LinearLayout(this);
        root.setOrientation(LinearLayout.VERTICAL);
        root.setPadding(dp(24), dp(28), dp(24), dp(24));
        root.setGravity(Gravity.TOP);
        scroll.addView(root);

        TextView title = new TextView(this);
        title.setText("IceOS Updater");
        title.setTextSize(26);
        title.setTextColor(0xff172b4d);
        root.addView(title);

        TextView intro = new TextView(this);
        intro.setText("بررسی بستهٔ به‌روزرسانی محلی");
        intro.setTextSize(16);
        intro.setPadding(0, dp(12), 0, dp(18));
        root.addView(intro);

        chooseButton = new Button(this);
        chooseButton.setText("انتخاب بستهٔ به‌روزرسانی");
        chooseButton.setOnClickListener(v -> chooseBundle());
        root.addView(chooseButton);

        status = new TextView(this);
        status.setText("هنوز بسته‌ای انتخاب نشده است.");
        status.setTextSize(16);
        status.setPadding(0, dp(20), 0, dp(12));
        root.addView(status);

        details = new TextView(this);
        details.setTextSize(14);
        details.setTextIsSelectable(true);
        root.addView(details);

        TextView warning = new TextView(this);
        warning.setText("توجه: این نسخه فقط فایل و SHA-256 آن را بررسی می‌کند. اعتبارسنجی امضای انتشار، سازگاری دستگاه و نصب سیستم‌عامل هنوز فعال نیست؛ هیچ پارتیشنی تغییر داده نمی‌شود.");
        warning.setTextSize(13);
        warning.setPadding(0, dp(24), 0, 0);
        warning.setTextColor(0xff9a3412);
        root.addView(warning);

        setContentView(scroll);
    }

    private void chooseBundle() {
        Intent picker = new Intent(Intent.ACTION_OPEN_DOCUMENT);
        picker.addCategory(Intent.CATEGORY_OPENABLE);
        picker.setType("*/*");
        startActivityForResult(picker, REQUEST_BUNDLE);
    }

    @Override
    protected void onActivityResult(int requestCode, int resultCode, Intent data) {
        super.onActivityResult(requestCode, resultCode, data);
        if (requestCode == REQUEST_BUNDLE && resultCode == RESULT_OK && data != null) {
            Uri uri = data.getData();
            if (uri != null) inspect(uri);
        }
    }

    private void handleIncoming(Intent intent) {
        if (intent == null) return;
        Uri uri = intent.getData();
        if (uri == null && Intent.ACTION_SEND.equals(intent.getAction())) {
            Object shared = intent.getParcelableExtra(Intent.EXTRA_STREAM);
            if (shared instanceof Uri) uri = (Uri) shared;
        }
        if (uri != null) inspect(uri);
    }

    private void inspect(Uri uri) {
        pendingUri = uri;
        chooseButton.setEnabled(false);
        status.setText("در حال آماده‌سازی و اعتبارسنجی بسته…");
        details.setText("");
        worker.execute(() -> {
            String name = queryName(uri);
            File staged = new File(getCacheDir(), "iceos-update-inspect.tmp");
            String archiveHash = "";
            long bytes = 0;
            String error = null;
            UpdateBundleVerifier.Result verification = null;
            try {
                MessageDigest digest = MessageDigest.getInstance("SHA-256");
                try (InputStream input = getContentResolver().openInputStream(uri);
                     OutputStream output = new FileOutputStream(staged, false)) {
                    if (input == null) throw new IllegalStateException("فایل قابل خواندن نیست.");
                    byte[] buffer = new byte[64 * 1024];
                    int count;
                    while ((count = input.read(buffer)) != -1) {
                        bytes += count;
                        if (bytes > MAX_INSPECT_BYTES) {
                            throw new IllegalStateException("حجم فایل از سقف بررسی این نسخه بیشتر است.");
                        }
                        digest.update(buffer, 0, count);
                        output.write(buffer, 0, count);
                    }
                    output.flush();
                }
                archiveHash = toHex(digest.digest());
                verification = UpdateBundleVerifier.verify(staged);
            } catch (Exception e) {
                error = e.getMessage() == null ? e.getClass().getSimpleName() : e.getMessage();
            } finally {
                // Keep no staged copy after inspection; installation is not implemented.
                //noinspection ResultOfMethodCallIgnored
                staged.delete();
            }
            final long finalBytes = bytes;
            final String finalArchiveHash = archiveHash;
            final String finalError = error;
            final UpdateBundleVerifier.Result finalVerification = verification;
            runOnUiThread(() -> {
                chooseButton.setEnabled(true);
                if (finalError != null) {
                    status.setText("بررسی بسته ناموفق بود.");
                    details.setText("نام: " + name + "\nعلت: " + finalError
                            + "\n\nوضعیت نصب: غیرفعال");
                    return;
                }
                if (finalVerification == null || !finalVerification.verified) {
                    status.setText("بسته تأیید نشد؛ نصب مجاز نیست.");
                    details.setText("نام: " + name
                            + "\nحجم فایل: " + finalBytes + " بایت"
                            + "\nSHA-256 فایل: " + finalArchiveHash
                            + "\nنتیجهٔ اعتبارسنجی: "
                            + (finalVerification == null ? "ناموفق" : finalVerification.message)
                            + "\n\nوضعیت نصب: غیرفعال");
                    return;
                }
                status.setText("امضا و محتوای بسته معتبر است؛ نصب هنوز فعال نیست.");
                details.setText("نام: " + name
                        + "\nمحصول: " + finalVerification.product
                        + "\nمعماری: " + finalVerification.architecture
                        + "\nنسخهٔ هدف: " + finalVerification.version
                        + "\nکانال: " + finalVerification.channel
                        + "\nنوع بسته: " + finalVerification.payloadType
                        + "\nشناسهٔ کلید: " + finalVerification.keyId
                        + "\nحجم محموله: " + finalVerification.payloadSize + " بایت"
                        + "\nSHA-256 محموله: " + finalVerification.payloadSha256
                        + "\nزمان ساخت هدف: " + finalVerification.targetBuildTimestamp
                        + "\n\nیادداشت انتشار: " + finalVerification.releaseNotes
                        + "\n\nنتیجه: " + finalVerification.message
                        + "\nوضعیت نصب: غیرفعال؛ سرویس اعمال و بازگشت هنوز ساخته نشده است.");
            });
        });
    }

    private String queryName(Uri uri) {
        try (Cursor cursor = getContentResolver().query(uri,
                new String[]{OpenableColumns.DISPLAY_NAME}, null, null, null)) {
            if (cursor != null && cursor.moveToFirst()) {
                int index = cursor.getColumnIndex(OpenableColumns.DISPLAY_NAME);
                if (index >= 0) return cursor.getString(index);
            }
        } catch (Exception ignored) {
        }
        return uri.getLastPathSegment() == null ? "فایل انتخاب‌شده" : uri.getLastPathSegment();
    }

    private static String toHex(byte[] bytes) {
        StringBuilder out = new StringBuilder(bytes.length * 2);
        for (byte value : bytes) out.append(String.format(java.util.Locale.ROOT, "%02x", value & 0xff));
        return out.toString();
    }

    private int dp(int value) {
        return (int) (value * getResources().getDisplayMetrics().density + 0.5f);
    }

    @Override
    protected void onDestroy() {
        worker.shutdownNow();
        super.onDestroy();
    }
}
