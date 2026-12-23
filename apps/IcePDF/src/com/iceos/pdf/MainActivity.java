package com.iceos.pdf;

import android.app.Activity;
import android.content.Intent;
import android.graphics.Bitmap;
import android.graphics.Canvas;
import android.graphics.Color;
import android.graphics.Paint;
import android.graphics.Path;
import android.graphics.RectF;
import android.graphics.pdf.PdfRenderer;
import android.graphics.pdf.PdfDocument;
import android.os.Bundle;
import android.os.ParcelFileDescriptor;
import android.view.View;
import android.widget.Button;
import android.widget.FrameLayout;
import android.widget.ImageView;
import android.widget.LinearLayout;
import android.widget.TextView;
import android.widget.Toast;
import java.io.OutputStream;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.Map;
import org.json.JSONArray;
import org.json.JSONException;
import org.json.JSONObject;

public class MainActivity extends Activity {
    private static final int OPEN_PDF = 6101;
    private static final int SAVE_PAGE = 6102;
    private static final int SAVE_PDF = 6103;
    private ParcelFileDescriptor file;
    private PdfRenderer renderer;
    private PdfRenderer.Page page;
    private int pageIndex = 0;
    private Bitmap pageBitmap;
    private ImageView pageImage;
    private MarkupView markup;
    private TextView pageLabel;

    private int dp(float v) { return (int)(v * getResources().getDisplayMetrics().density + 0.5f); }

    private Button button(String label, Runnable action) {
        Button b = new Button(this);
        b.setText(label);
        b.setAllCaps(false);
        b.setOnClickListener(v -> action.run());
        return b;
    }

    @Override public void onCreate(Bundle state) {
        super.onCreate(state);
        LinearLayout root = new LinearLayout(this);
        root.setOrientation(LinearLayout.VERTICAL);
        root.setBackgroundColor(0xFF101A2B);
        LinearLayout bar = new LinearLayout(this);
        bar.addView(button("باز کردن PDF", () -> choosePdf()));
        bar.addView(button("صفحه قبل", () -> showPage(pageIndex - 1)));
        bar.addView(button("صفحه بعد", () -> showPage(pageIndex + 1)));
        bar.addView(button("قلم", () -> markup.setMode(0)));
        bar.addView(button("خط", () -> markup.setMode(1)));
        bar.addView(button("مستطیل", () -> markup.setMode(2)));
        bar.addView(button("بیضی", () -> markup.setMode(3)));
        bar.addView(button("بازگشت", () -> { if (markup != null) markup.undo(); }));
        bar.addView(button("انجام دوباره", () -> { if (markup != null) markup.redo(); }));
        bar.addView(button("پاک‌کردن یادداشت", () -> { if (markup != null) markup.clear(); }));
        bar.addView(button("خروجی صفحه", () -> savePage()));
        bar.addView(button("خروجی PDF", () -> saveAnnotatedPdf()));
        android.widget.HorizontalScrollView toolbar = new android.widget.HorizontalScrollView(this);
        toolbar.setHorizontalScrollBarEnabled(false);
        toolbar.addView(bar);
        root.addView(toolbar);
        pageLabel = new TextView(this);
        pageLabel.setTextColor(Color.WHITE);
        pageLabel.setPadding(dp(10), dp(6), dp(10), dp(6));
        root.addView(pageLabel);

        FrameLayout canvas = new FrameLayout(this);
        pageImage = new ImageView(this);
        pageImage.setScaleType(ImageView.ScaleType.FIT_CENTER);
        canvas.addView(pageImage, new FrameLayout.LayoutParams(
                FrameLayout.LayoutParams.MATCH_PARENT, FrameLayout.LayoutParams.MATCH_PARENT));
        markup = new MarkupView();
        canvas.addView(markup, new FrameLayout.LayoutParams(
                FrameLayout.LayoutParams.MATCH_PARENT, FrameLayout.LayoutParams.MATCH_PARENT));
        root.addView(canvas, new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, 0, 1));
        setContentView(root);
        pageLabel.setText("یک فایل PDF باز کن.");
    }

    private void choosePdf() {
        Intent i = new Intent(Intent.ACTION_OPEN_DOCUMENT);
        i.addCategory(Intent.CATEGORY_OPENABLE);
        i.setType("application/pdf");
        i.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION | Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION);
        startActivityForResult(i, OPEN_PDF);
    }

    @Override protected void onActivityResult(int requestCode, int resultCode, Intent data) {
        super.onActivityResult(requestCode, resultCode, data);
        if (resultCode != RESULT_OK || data == null || data.getData() == null) return;
        if (requestCode == OPEN_PDF) {
            closePdf();
            try {
                try { getContentResolver().takePersistableUriPermission(
                        data.getData(), Intent.FLAG_GRANT_READ_URI_PERMISSION); }
                catch (SecurityException | IllegalArgumentException ignored) { }
                file = getContentResolver().openFileDescriptor(data.getData(), "r");
                if (file == null) throw new IllegalStateException("PDF file unavailable");
                renderer = new PdfRenderer(file);
                pageIndex = 0;
                markup.resetDocument(data.getData().toString());
                showPage(pageIndex);
            } catch (Exception ex) {
                closePdf();
                Toast.makeText(this, "باز کردن PDF ناموفق بود.", Toast.LENGTH_SHORT).show();
            }
        } else if (requestCode == SAVE_PAGE) {
            Bitmap result = null;
            try (OutputStream out = getContentResolver().openOutputStream(data.getData())) {
                result = composePage();
                if (out == null || !result.compress(Bitmap.CompressFormat.PNG, 100, out)) {
                    throw new IllegalStateException("PNG export failed");
                }
                Toast.makeText(this, "تصویر صفحه ذخیره شد.", Toast.LENGTH_SHORT).show();
            } catch (Exception ex) {
                Toast.makeText(this, "ذخیره‌سازی ناموفق بود.", Toast.LENGTH_SHORT).show();
            } finally {
                if (result != null) result.recycle();
            }
        } else if (requestCode == SAVE_PDF) {
            try (OutputStream out = getContentResolver().openOutputStream(data.getData())) {
                if (out == null) throw new IllegalStateException("PDF destination unavailable");
                exportAnnotatedPdf(out);
                Toast.makeText(this, "PDF حاشیه‌نویسی‌شده ذخیره شد.", Toast.LENGTH_SHORT).show();
            } catch (Exception ex) {
                Toast.makeText(this, "خروجی PDF ناموفق بود.", Toast.LENGTH_SHORT).show();
            }
        }
    }

    private void showPage(int index) {
        if (renderer == null) return;
        if (index < 0 || index >= renderer.getPageCount()) return;
        try {
            if (page != null) page.close();
            if (pageBitmap != null) pageBitmap.recycle();
            pageIndex = index;
            page = renderer.openPage(index);
            int width = Math.max(1, page.getWidth() * 2);
            int height = Math.max(1, page.getHeight() * 2);
            pageBitmap = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888);
            pageBitmap.eraseColor(Color.WHITE);
            page.render(pageBitmap, null, null, PdfRenderer.Page.RENDER_MODE_FOR_DISPLAY);
            pageImage.setImageBitmap(pageBitmap);
            markup.switchPage(pageIndex);
            pageLabel.setText("صفحه " + (pageIndex + 1) + " از " + renderer.getPageCount()
                    + " • خروجی PNG و PDF حاشیه‌نویسی‌شده در دسترس است.");
        } catch (Exception ex) {
            Toast.makeText(this, "نمایش صفحه ناموفق بود.", Toast.LENGTH_SHORT).show();
        }
    }

    private void savePage() {
        if (pageBitmap == null) {
            Toast.makeText(this, "ابتدا یک PDF باز کن.", Toast.LENGTH_SHORT).show();
            return;
        }
        Intent i = new Intent(Intent.ACTION_CREATE_DOCUMENT);
        i.addCategory(Intent.CATEGORY_OPENABLE);
        i.setType("image/png");
        i.putExtra(Intent.EXTRA_TITLE, "IcePDF-page-" + (pageIndex + 1) + ".png");
        startActivityForResult(i, SAVE_PAGE);
    }

    private void saveAnnotatedPdf() {
        if (renderer == null) {
            Toast.makeText(this, "ابتدا یک PDF باز کن.", Toast.LENGTH_SHORT).show();
            return;
        }
        Intent i = new Intent(Intent.ACTION_CREATE_DOCUMENT);
        i.addCategory(Intent.CATEGORY_OPENABLE);
        i.setType("application/pdf");
        i.putExtra(Intent.EXTRA_TITLE, "IcePDF-annotated.pdf");
        startActivityForResult(i, SAVE_PDF);
    }

    /**
     * Rebuilds a visually faithful PDF by rendering each source page and flattening
     * that page's saved markup into it. The selected source PDF is never modified.
     */
    private void exportAnnotatedPdf(OutputStream output) throws Exception {
        if (renderer == null) throw new IllegalStateException("No PDF is open");
        int pageToRestore = pageIndex;
        if (page != null) {
            page.close();
            page = null;
        }
        PdfDocument document = new PdfDocument();
        try {
            for (int i = 0; i < renderer.getPageCount(); i++) {
                PdfRenderer.Page sourcePage = renderer.openPage(i);
                Bitmap bitmap = null;
                PdfDocument.Page outputPage = null;
                try {
                    int width = sourcePage.getWidth();
                    int height = sourcePage.getHeight();
                    bitmap = Bitmap.createBitmap(width * 2, height * 2,
                            Bitmap.Config.ARGB_8888);
                    bitmap.eraseColor(Color.WHITE);
                    sourcePage.render(bitmap, null, null,
                            PdfRenderer.Page.RENDER_MODE_FOR_DISPLAY);

                    PdfDocument.PageInfo info = new PdfDocument.PageInfo.Builder(
                            width, height, i + 1).create();
                    outputPage = document.startPage(info);
                    Canvas canvas = outputPage.getCanvas();
                    canvas.drawBitmap(bitmap, null,
                            new RectF(0, 0, width, height), null);
                    markup.drawPageOn(canvas, width, height, i);
                } finally {
                    try {
                        if (outputPage != null) document.finishPage(outputPage);
                    } finally {
                        if (bitmap != null) bitmap.recycle();
                        sourcePage.close();
                    }
                }
            }
            document.writeTo(output);
        } finally {
            try {
                document.close();
            } finally {
                showPage(pageToRestore);
            }
        }
    }

    private Bitmap composePage() {
        Bitmap result = Bitmap.createBitmap(pageBitmap.getWidth(), pageBitmap.getHeight(), Bitmap.Config.ARGB_8888);
        Canvas c = new Canvas(result);
        c.drawBitmap(pageBitmap, 0, 0, null);
        markup.drawOn(c, pageBitmap.getWidth(), pageBitmap.getHeight());
        return result;
    }

    private void closePdf() {
        if (markup != null) markup.persistDocument();
        if (page != null) { page.close(); page = null; }
        if (renderer != null) { renderer.close(); renderer = null; }
        if (file != null) {
            try { file.close(); } catch (Exception ignored) { }
            file = null;
        }
        if (pageBitmap != null) { pageBitmap.recycle(); pageBitmap = null; }
    }

    @Override protected void onDestroy() {
        closePdf();
        super.onDestroy();
    }

    private class MarkupView extends View {
        private final Paint pen = new Paint(Paint.ANTI_ALIAS_FLAG);
        private final Path path = new Path();
        private final ArrayList<Path> marks = new ArrayList<>();
        private final ArrayList<Path> undone = new ArrayList<>();
        private final HashMap<Integer, ArrayList<Path>> savedMarks = new HashMap<>();
        private final HashMap<Integer, ArrayList<Path>> savedUndone = new HashMap<>();
        private int activePageIndex = -1;
        private float startX, startY;
        private int mode = 0;
        private String annotationKey;

        void setMode(int value) { mode = value; }

        MarkupView() {
            super(MainActivity.this);
            setBackgroundColor(Color.TRANSPARENT);
            setLayerType(View.LAYER_TYPE_SOFTWARE, null);
            pen.setColor(Color.RED);
            pen.setStrokeWidth(dp(3));
            pen.setStrokeCap(Paint.Cap.ROUND);
            pen.setStrokeJoin(Paint.Join.ROUND);
            pen.setStyle(Paint.Style.STROKE);
        }

        void clear() { marks.clear(); undone.clear(); path.reset(); persistDocument(); invalidate(); }

        void resetDocument(String documentUri) {
            marks.clear();
            undone.clear();
            savedMarks.clear();
            savedUndone.clear();
            activePageIndex = -1;
            path.reset();
            annotationKey = annotationKey(documentUri);
            loadDocument();
            invalidate();
        }

        private String annotationKey(String uri) {
            try {
                byte[] digest = java.security.MessageDigest.getInstance("SHA-256")
                        .digest(uri.getBytes(java.nio.charset.StandardCharsets.UTF_8));
                StringBuilder hex = new StringBuilder();
                for (byte value : digest) hex.append(String.format(java.util.Locale.ROOT, "%02x", value & 0xff));
                return "document_" + hex;
            } catch (java.security.NoSuchAlgorithmException impossible) {
                return "document_" + Integer.toHexString(uri.hashCode());
            }
        }

        private void loadDocument() {
            if (annotationKey == null) return;
            String saved = getSharedPreferences("ice_pdf_annotations", MODE_PRIVATE)
                    .getString(annotationKey, null);
            if (saved == null) return;
            try {
                JSONObject root = new JSONObject(saved);
                restorePathMap(root.optJSONObject("marks"), savedMarks);
                restorePathMap(root.optJSONObject("undone"), savedUndone);
            } catch (JSONException ignored) {
                savedMarks.clear();
                savedUndone.clear();
            }
        }

        private void restorePathMap(JSONObject source, HashMap<Integer, ArrayList<Path>> target)
                throws JSONException {
            if (source == null) return;
            JSONArray keys = source.names();
            if (keys == null) return;
            for (int i = 0; i < keys.length(); i++) {
                String key = keys.getString(i);
                int pageNumber;
                try { pageNumber = Integer.parseInt(key); }
                catch (NumberFormatException ignored) { continue; }
                JSONArray paths = source.optJSONArray(key);
                if (paths == null) continue;
                ArrayList<Path> restored = new ArrayList<>();
                for (int j = 0; j < paths.length(); j++) {
                    JSONArray points = paths.optJSONArray(j);
                    if (points == null || points.length() < 3) continue;
                    Path item = new Path();
                    for (int k = 0; k + 2 < points.length(); k += 3) {
                        float x = (float) points.optDouble(k + 1, 0);
                        float y = (float) points.optDouble(k + 2, 0);
                        if (k == 0) item.moveTo(x, y); else item.lineTo(x, y);
                    }
                    restored.add(item);
                }
                target.put(pageNumber, restored);
            }
        }

        void persistDocument() {
            if (annotationKey == null) return;
            try {
                JSONObject root = new JSONObject();
                root.put("version", 1);
                root.put("marks", serializePathMap(savedMarks, marks));
                root.put("undone", serializePathMap(savedUndone, undone));
                getSharedPreferences("ice_pdf_annotations", MODE_PRIVATE).edit()
                        .putString(annotationKey, root.toString()).apply();
            } catch (JSONException ignored) {
                // Keep the in-memory annotations available if serialization fails.
            }
        }

        private JSONObject serializePathMap(
                HashMap<Integer, ArrayList<Path>> saved, ArrayList<Path> active) throws JSONException {
            JSONObject result = new JSONObject();
            for (Map.Entry<Integer, ArrayList<Path>> entry : saved.entrySet()) {
                result.put(String.valueOf(entry.getKey()), serializePaths(entry.getValue()));
            }
            if (activePageIndex >= 0) {
                result.put(String.valueOf(activePageIndex), serializePaths(active));
            }
            return result;
        }

        private JSONArray serializePaths(ArrayList<Path> paths) throws JSONException {
            JSONArray result = new JSONArray();
            for (Path item : paths) {
                float[] approximation = item.approximate(0.5f);
                JSONArray points = new JSONArray();
                for (float value : approximation) points.put((double) value);
                result.put(points);
            }
            return result;
        }

        void switchPage(int newIndex) {
            if (activePageIndex == newIndex) return;
            if (activePageIndex >= 0) {
                savedMarks.put(activePageIndex, new ArrayList<>(marks));
                savedUndone.put(activePageIndex, new ArrayList<>(undone));
            }
            marks.clear();
            undone.clear();
            ArrayList<Path> pageStrokes = savedMarks.get(newIndex);
            ArrayList<Path> pageUndone = savedUndone.get(newIndex);
            if (pageStrokes != null) marks.addAll(pageStrokes);
            if (pageUndone != null) undone.addAll(pageUndone);
            activePageIndex = newIndex;
            path.reset();
            persistDocument();
            invalidate();
        }
        void undo() {
            if (!marks.isEmpty()) undone.add(marks.remove(marks.size() - 1));
            persistDocument();
            invalidate();
        }
        void redo() {
            if (!undone.isEmpty()) marks.add(undone.remove(undone.size() - 1));
            persistDocument();
            invalidate();
        }

        @Override public boolean onTouchEvent(android.view.MotionEvent e) {
            float x = e.getX(), y = e.getY();
            if (e.getActionMasked() == android.view.MotionEvent.ACTION_DOWN) {
                startX = x; startY = y;
                path.reset();
                if (mode == 0) path.moveTo(x, y);
                invalidate(); return true;
            }
            if (e.getActionMasked() == android.view.MotionEvent.ACTION_MOVE) {
                updateMarkupPath(x, y);
                invalidate(); return true;
            }
            if (e.getActionMasked() == android.view.MotionEvent.ACTION_UP) {
                updateMarkupPath(x, y);
                Path saved = new Path(path);
                marks.add(saved);
                undone.clear();
                path.reset();
                persistDocument();
                invalidate();
                return true;
            }
            return true;
        }

        private void updateMarkupPath(float x, float y) {
            if (mode == 0) {
                path.lineTo(x, y);
                return;
            }
            path.reset();
            if (mode == 1) {
                path.moveTo(startX, startY);
                path.lineTo(x, y);
            } else {
                RectF rect = new RectF(Math.min(startX, x), Math.min(startY, y),
                        Math.max(startX, x), Math.max(startY, y));
                if (mode == 2) path.addRect(rect, Path.Direction.CW);
                else path.addOval(rect, Path.Direction.CW);
            }
        }

        @Override protected void onDraw(Canvas c) {
            super.onDraw(c);
            pen.setColor(Color.RED);
            for (Path p : marks) c.drawPath(p, pen);
            c.drawPath(path, pen);
        }

        void drawPageOn(Canvas canvas, int targetWidth, int targetHeight, int targetPage) {
            ArrayList<Path> pageMarks = targetPage == activePageIndex
                    ? marks : savedMarks.get(targetPage);
            if (pageMarks == null || pageMarks.isEmpty()
                    || getWidth() <= 0 || getHeight() <= 0) return;
            float fit = Math.min((float) getWidth() / targetWidth,
                    (float) getHeight() / targetHeight);
            float left = (getWidth() - targetWidth * fit) / 2f;
            float top = (getHeight() - targetHeight * fit) / 2f;
            canvas.save();
            canvas.translate(-left / fit, -top / fit);
            canvas.scale(1f / fit, 1f / fit);
            pen.setColor(Color.RED);
            for (Path mark : pageMarks) canvas.drawPath(mark, pen);
            canvas.restore();
        }

        void drawOn(Canvas c, int targetWidth, int targetHeight) {
            if (getWidth() <= 0 || getHeight() <= 0) return;
            float fit = Math.min((float) getWidth() / targetWidth,
                    (float) getHeight() / targetHeight);
            float left = (getWidth() - targetWidth * fit) / 2f;
            float top = (getHeight() - targetHeight * fit) / 2f;
            c.save();
            c.translate(-left / fit, -top / fit);
            c.scale(1f / fit, 1f / fit);
            pen.setColor(Color.RED);
            for (Path p : marks) c.drawPath(p, pen);
            c.restore();
        }
    }
}
