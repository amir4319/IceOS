package com.iceos.explorer;

import android.app.Activity;
import android.app.AlertDialog;
import android.content.Intent;
import android.database.Cursor;
import android.provider.DocumentsContract;
import android.content.SharedPreferences;
import android.net.Uri;
import android.os.Bundle;
import android.view.Gravity;
import android.view.View;
import android.widget.Button;
import android.widget.EditText;
import android.widget.LinearLayout;
import android.widget.ScrollView;
import android.widget.TextView;

public class MainActivity extends Activity {
    private static final int REQUEST_FOLDER = 4101;
    private static final int REQUEST_FILE = 4102;
    private TextView status;
    private EditText searchBox;
    private Button sortButton;
    private LinearLayout recentList;
    private LinearLayout folderContents;
    private Uri treeUri;
    private int sortMode = 0;
    private String currentDocumentId;
    private final java.util.ArrayList<String> navigationStack = new java.util.ArrayList<>();

    @Override
    protected void onCreate(Bundle state) {
        super.onCreate(state);
        sortMode = getSharedPreferences("ice_explorer", MODE_PRIVATE).getInt("sort_mode", 0);
        if (sortMode < 0 || sortMode > 2) sortMode = 0;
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
        root.addView(button("به‌روزرسانی IceOS", v -> openUpdater()));
        root.addView(button("باز کردن تنظیمات ذخیره‌سازی", v ->
                startActivity(new Intent(android.provider.Settings.ACTION_INTERNAL_STORAGE_SETTINGS))));

        status = text("هنوز پوشه‌ای انتخاب نشده است.", 14);
        root.addView(status);

        root.addView(text("دسترسی‌ها و حریم خصوصی", 17));
        root.addView(text("IceExplorer فقط به فایل‌ها و پوشه‌هایی دسترسی می‌گیرد که خودت انتخاب می‌کنی. "
                + "برای دسترسی پایدار به پوشه، مجوز انتخاب‌شده در دستگاه ذخیره می‌شود.", 13));

        root.addView(text("محتویات پوشه", 17));
        searchBox = new EditText(this);
        searchBox.setSingleLine(true);
        searchBox.setHint("جستجو در پوشهٔ فعلی");
        root.addView(searchBox);
        root.addView(button("جستجو", v -> listFolderContents()));
        sortButton = button(sortLabel(), v -> cycleSortMode());
        root.addView(sortButton);
        root.addView(button("پاک‌کردن جستجو", v -> {
            searchBox.setText("");
            listFolderContents();
        }));
        root.addView(button("ایجاد پوشه", v -> createFolder()));
        root.addView(button("بازگشت به پوشهٔ قبلی", v -> goUp()));
        folderContents = new LinearLayout(this);
        folderContents.setOrientation(LinearLayout.VERTICAL);
        root.addView(folderContents);

        root.addView(text("موارد اخیر", 17));
        recentList = new LinearLayout(this);
        recentList.setOrientation(LinearLayout.VERTICAL);
        root.addView(recentList);

        ScrollView scroll = new ScrollView(this);
        scroll.addView(root);
        setContentView(scroll);
    }

    private void openUpdater() {
        Intent intent = new Intent().setClassName(
                "com.iceos.updater", "com.iceos.updater.MainActivity");
        try {
            startActivity(intent);
        } catch (android.content.ActivityNotFoundException ex) {
            status.setText("IceUpdater در این نسخه نصب نشده است.");
        }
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
            treeUri = uri;
            currentDocumentId = DocumentsContract.getTreeDocumentId(uri);
            navigationStack.clear();
            addRecent("پوشه", uri);
            listFolderContents();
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
        if (saved != null) {
            try {
                treeUri = Uri.parse(saved);
                currentDocumentId = DocumentsContract.getTreeDocumentId(treeUri);
                status.setText("پوشهٔ ذخیره‌شده:\n" + saved);
                listFolderContents();
            } catch (Exception ex) {
                status.setText("دسترسی پوشهٔ ذخیره‌شده معتبر نیست؛ دوباره پوشه را انتخاب کن.");
            }
        }
    }

    private void listFolderContents() {
        folderContents.removeAllViews();
        if (treeUri == null || currentDocumentId == null) return;
        Uri childrenUri = DocumentsContract.buildChildDocumentsUriUsingTree(
                treeUri, currentDocumentId);
        String[] columns = {
                DocumentsContract.Document.COLUMN_DOCUMENT_ID,
                DocumentsContract.Document.COLUMN_DISPLAY_NAME,
                DocumentsContract.Document.COLUMN_MIME_TYPE,
                DocumentsContract.Document.COLUMN_SIZE,
                DocumentsContract.Document.COLUMN_LAST_MODIFIED
        };
        String sortOrder;
        if (sortMode == 1) {
            sortOrder = DocumentsContract.Document.COLUMN_SIZE + " DESC";
        } else if (sortMode == 2) {
            sortOrder = DocumentsContract.Document.COLUMN_LAST_MODIFIED + " DESC";
        } else {
            sortOrder = DocumentsContract.Document.COLUMN_DISPLAY_NAME + " COLLATE NOCASE ASC";
        }
        try (Cursor cursor = getContentResolver().query(childrenUri, columns,
                null, null, sortOrder)) {
            if (cursor == null) throw new IllegalStateException("Folder query returned no cursor");
            int idCol = cursor.getColumnIndexOrThrow(DocumentsContract.Document.COLUMN_DOCUMENT_ID);
            int nameCol = cursor.getColumnIndexOrThrow(DocumentsContract.Document.COLUMN_DISPLAY_NAME);
            int typeCol = cursor.getColumnIndexOrThrow(DocumentsContract.Document.COLUMN_MIME_TYPE);
            int sizeCol = cursor.getColumnIndexOrThrow(DocumentsContract.Document.COLUMN_SIZE);
            int count = 0;
            String filter = searchBox == null ? "" : searchBox.getText().toString().trim()
                    .toLowerCase(java.util.Locale.ROOT);
            while (cursor.moveToNext()) {
                String id = cursor.getString(idCol);
                String name = cursor.getString(nameCol);
                if (!filter.isEmpty() && (name == null
                        || !name.toLowerCase(java.util.Locale.ROOT).contains(filter))) {
                    continue;
                }
                String mime = cursor.getString(typeCol);
                long size = cursor.isNull(sizeCol) ? -1 : cursor.getLong(sizeCol);
                boolean directory = DocumentsContract.Document.MIME_TYPE_DIR.equals(mime);
                Button item = button((directory ? "📁  " : "📄  ") + name
                        + (!directory && size >= 0 ? "  •  " + readableSize(size) : ""),
                        v -> openDocument(id, mime, name));
                item.setGravity(Gravity.CENTER_VERTICAL | Gravity.START);
                item.setOnLongClickListener(v -> { showDocumentActions(id, name, mime); return true; });
                folderContents.addView(item);
                count++;
            }
            if (count == 0) {
                folderContents.addView(text(filter.isEmpty()
                        ? "این پوشه خالی است." : "موردی با این عبارت پیدا نشد.", 13));
            }
            status.setText((filter.isEmpty() ? "موارد نمایش‌داده‌شده: " : "نتایج جستجو: ") + count);
        } catch (Exception ex) {
            folderContents.addView(text("خواندن محتویات پوشه ممکن نشد. ممکن است ارائه‌دهندهٔ فایل دسترسی را لغو کرده باشد.", 13));
        }
    }

    private void cycleSortMode() {
        sortMode = (sortMode + 1) % 3;
        getSharedPreferences("ice_explorer", MODE_PRIVATE).edit()
                .putInt("sort_mode", sortMode).apply();
        sortButton.setText(sortLabel());
        status.setText("مرتب‌سازی بر اساس " + sortLabelValue());
        listFolderContents();
    }

    private String sortLabel() { return "مرتب‌سازی: " + sortLabelValue(); }

    private String sortLabelValue() {
        String[] labels = {"نام", "حجم", "آخرین تغییر"};
        return labels[sortMode];
    }

    private String readableSize(long bytes) {
        if (bytes < 1024) return bytes + " B";
        if (bytes < 1024L * 1024) return (bytes / 1024) + " KB";
        return (bytes / (1024L * 1024)) + " MB";
    }

    private void openDocument(String documentId, String mime, String name) {
        if (DocumentsContract.Document.MIME_TYPE_DIR.equals(mime)) {
            navigationStack.add(currentDocumentId);
            currentDocumentId = documentId;
            listFolderContents();
            return;
        }
        Uri documentUri = DocumentsContract.buildDocumentUriUsingTree(treeUri, documentId);
        Intent view = new Intent(Intent.ACTION_VIEW);
        view.setDataAndType(documentUri, mime == null ? "*/*" : mime);
        view.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION);
        try {
            startActivity(view);
        } catch (android.content.ActivityNotFoundException ex) {
            status.setText("برنامه‌ای برای بازکردن «" + name + "» پیدا نشد.");
        }
    }

    private void createFolder() {
        if (treeUri == null || currentDocumentId == null) return;
        EditText name = new EditText(this);
        name.setSingleLine(true);
        name.setHint("نام پوشه");
        new AlertDialog.Builder(this).setTitle("پوشهٔ جدید")
                .setView(name)
                .setNegativeButton("لغو", null)
                .setPositiveButton("ایجاد", (dialog, which) -> {
                    String value = name.getText().toString().trim();
                    if (value.isEmpty()) return;
                    try {
                        Uri parent = DocumentsContract.buildDocumentUriUsingTree(treeUri, currentDocumentId);
                        DocumentsContract.createDocument(getContentResolver(), parent,
                                DocumentsContract.Document.MIME_TYPE_DIR, value);
                        listFolderContents();
                    } catch (Exception ex) {
                        status.setText("ایجاد پوشه انجام نشد؛ ارائه‌دهنده ممکن است این عملیات را پشتیبانی نکند.");
                    }
                }).show();
    }

    private void showDocumentActions(String documentId, String name, String mime) {
        String[] actions = {"تغییر نام", "کپی به این پوشه", "انتقال به این پوشه", "حذف"};
        new AlertDialog.Builder(this).setTitle(name).setItems(actions, (dialog, which) -> {
            if (which == 0) renameDocument(documentId, name);
            else if (which == 1) copyDocumentToCurrentFolder(documentId, name);
            else if (which == 2) moveDocumentToCurrentFolder(documentId, name);
            else confirmDelete(documentId, name);
        }).show();
    }

    private void renameDocument(String documentId, String oldName) {
        EditText input = new EditText(this);
        input.setSingleLine(true);
        input.setText(oldName);
        new AlertDialog.Builder(this).setTitle("تغییر نام")
                .setView(input)
                .setNegativeButton("لغو", null)
                .setPositiveButton("ذخیره", (dialog, which) -> {
                    String newName = input.getText().toString().trim();
                    if (newName.isEmpty()) return;
                    try {
                        Uri document = DocumentsContract.buildDocumentUriUsingTree(treeUri, documentId);
                        DocumentsContract.renameDocument(getContentResolver(), document, newName);
                        listFolderContents();
                    } catch (Exception ex) {
                        status.setText("تغییر نام انجام نشد؛ ارائه‌دهنده ممکن است این عملیات را پشتیبانی نکند.");
                    }
                }).show();
    }

    private void copyDocumentToCurrentFolder(String documentId, String name) {
        if (treeUri == null || currentDocumentId == null) return;
        try {
            Uri source = DocumentsContract.buildDocumentUriUsingTree(treeUri, documentId);
            Uri destination = DocumentsContract.buildDocumentUriUsingTree(
                    treeUri, currentDocumentId);
            Uri copied = DocumentsContract.copyDocument(getContentResolver(), source, destination);
            if (copied == null) {
                status.setText("ارائه‌دهنده فایل کپی را تأیید نکرد.");
            } else {
                status.setText("یک نسخه از «" + name + "» در پوشهٔ فعلی ایجاد شد.");
            }
            listFolderContents();
        } catch (Exception ex) {
            status.setText("کپی انجام نشد؛ ارائه‌دهنده ممکن است این عملیات را پشتیبانی نکند.");
        }
    }

    private void moveDocumentToCurrentFolder(String documentId, String name) {
        if (treeUri == null || currentDocumentId == null) return;
        try {
            Uri source = DocumentsContract.buildDocumentUriUsingTree(treeUri, documentId);
            Uri destination = DocumentsContract.buildDocumentUriUsingTree(
                    treeUri, currentDocumentId);
            DocumentsContract.Path sourcePath =
                    DocumentsContract.findDocumentPath(getContentResolver(), source);
            java.util.List<String> ids = sourcePath == null ? null : sourcePath.getPath();
            if (ids == null || ids.size() < 2) {
                status.setText("مسیر والد فایل مشخص نشد؛ انتقال ممکن نیست.");
                return;
            }
            String parentId = ids.get(ids.size() - 2);
            if (parentId.equals(currentDocumentId)) {
                status.setText("این مورد از قبل در پوشهٔ فعلی قرار دارد.");
                return;
            }
            DocumentsContract.Path destinationPath =
                    DocumentsContract.findDocumentPath(getContentResolver(), destination);
            java.util.List<String> destinationIds =
                    destinationPath == null ? null : destinationPath.getPath();
            if (destinationIds != null && destinationIds.contains(documentId)) {
                status.setText("انتقال یک پوشه به داخل خودش یا زیرپوشه‌اش مجاز نیست.");
                return;
            }
            Uri sourceParent = DocumentsContract.buildDocumentUriUsingTree(treeUri, parentId);
            Uri moved = DocumentsContract.moveDocument(
                    getContentResolver(), source, sourceParent, destination);
            status.setText(moved == null
                    ? "ارائه‌دهنده فایل انتقال را تأیید نکرد."
                    : "«" + name + "» به پوشهٔ فعلی منتقل شد.");
            listFolderContents();
        } catch (Exception ex) {
            status.setText("انتقال انجام نشد؛ ارائه‌دهنده ممکن است این عملیات را پشتیبانی نکند.");
        }
    }

    private void confirmDelete(String documentId, String name) {
        new AlertDialog.Builder(this).setTitle("حذف مورد")
                .setMessage("«" + name + "» حذف شود؟ این عملیات ممکن است قابل بازگشت نباشد.")
                .setNegativeButton("لغو", null)
                .setPositiveButton("حذف", (dialog, which) -> {
                    try {
                        Uri document = DocumentsContract.buildDocumentUriUsingTree(treeUri, documentId);
                        if (!DocumentsContract.deleteDocument(getContentResolver(), document)) {
                            status.setText("ارائه‌دهنده فایل حذف را تأیید نکرد.");
                        }
                        listFolderContents();
                    } catch (Exception ex) {
                        status.setText("حذف انجام نشد؛ ارائه‌دهنده ممکن است این عملیات را پشتیبانی نکند.");
                    }
                }).show();
    }

    private void goUp() {
        if (navigationStack.isEmpty()) return;
        currentDocumentId = navigationStack.remove(navigationStack.size() - 1);
        listFolderContents();
    }

    private void addRecent(String kind, Uri uri) {
        TextView item = text(kind + ": " + uri, 12);
        recentList.addView(item, 0);
        while (recentList.getChildCount() > 8) recentList.removeViewAt(8);
    }
}
