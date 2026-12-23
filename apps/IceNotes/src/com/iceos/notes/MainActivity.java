package com.iceos.notes;

import android.app.Activity;
import android.app.AlertDialog;
import android.content.Intent;
import android.graphics.Canvas;
import android.graphics.Color;
import android.graphics.Paint;
import android.graphics.Path;
import android.graphics.RectF;
import android.os.Bundle;
import android.view.Gravity;
import android.view.MotionEvent;
import android.view.View;
import android.widget.Button;
import android.widget.LinearLayout;
import android.widget.HorizontalScrollView;
import android.widget.Toast;
import java.io.OutputStream;
import org.json.JSONArray;
import org.json.JSONException;
import org.json.JSONObject;

public class MainActivity extends Activity {
    private static final int SAVE_REQUEST = 5201;
    private DrawingView drawing;

    private int dp(float v) { return (int)(v * getResources().getDisplayMetrics().density + 0.5f); }

    private Button tool(String name, Runnable action) {
        Button b = new Button(this);
        b.setText(name);
        b.setAllCaps(false);
        b.setTextSize(12);
        b.setOnClickListener(v -> action.run());
        return b;
    }

    @Override public void onCreate(Bundle state) {
        super.onCreate(state);
        LinearLayout root = new LinearLayout(this);
        root.setOrientation(LinearLayout.VERTICAL);
        root.setBackgroundColor(0xFF101A2B);

        HorizontalScrollView toolbarScroll = new HorizontalScrollView(this);
        toolbarScroll.setHorizontalScrollBarEnabled(false);
        LinearLayout bar = new LinearLayout(this);
        bar.setGravity(Gravity.CENTER_VERTICAL);
        bar.addView(tool("قلم", () -> drawing.setMode(DrawingView.PEN)));
        bar.addView(tool("خط", () -> drawing.setMode(DrawingView.LINE)));
        bar.addView(tool("مستطیل", () -> drawing.setMode(DrawingView.RECT)));
        bar.addView(tool("دایره", () -> drawing.setMode(DrawingView.CIRCLE)));
        bar.addView(tool("رنگ", () -> chooseColor()));
        bar.addView(tool("ضخامت", () -> chooseWidth()));
        bar.addView(tool("پاک‌کن", () -> drawing.setInkColor(Color.WHITE)));
        bar.addView(tool("بازگشت", () -> drawing.undo()));
        bar.addView(tool("انجام دوباره", () -> drawing.redo()));
        bar.addView(tool("پاک‌کردن", () -> confirmClear()));
        bar.addView(tool("ذخیره", () -> save()));
        toolbarScroll.addView(bar);
        root.addView(toolbarScroll, new LinearLayout.LayoutParams(-1, -2));

        drawing = new DrawingView();
        root.addView(drawing, new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, 0, 1));
        setContentView(root);
    }

    private void chooseColor() {
        String[] names = {"مشکی", "آبی", "قرمز", "سبز", "نارنجی"};
        int[] colors = {Color.BLACK, Color.rgb(25, 90, 190), Color.RED,
                Color.rgb(20, 145, 85), Color.rgb(235, 125, 25)};
        new AlertDialog.Builder(this).setTitle("رنگ قلم")
                .setItems(names, (dialog, which) -> drawing.setInkColor(colors[which]))
                .setNegativeButton("بستن", null).show();
    }

    private void chooseWidth() {
        String[] labels = {"نازک", "معمولی", "ضخیم"};
        float[] widths = {dp(2), dp(4), dp(7)};
        new AlertDialog.Builder(this).setTitle("ضخامت قلم")
                .setItems(labels, (dialog, which) -> drawing.setBaseWidth(widths[which]))
                .setNegativeButton("بستن", null).show();
    }

    private void confirmClear() {
        new AlertDialog.Builder(this).setTitle("پاک‌کردن صفحه")
                .setMessage("تمام خطوط این صفحه پاک شوند؟")
                .setNegativeButton("لغو", null)
                .setPositiveButton("پاک‌کردن", (dialog, which) -> drawing.clear())
                .show();
    }

    private void save() {
        Intent intent = new Intent(Intent.ACTION_CREATE_DOCUMENT);
        intent.addCategory(Intent.CATEGORY_OPENABLE);
        intent.setType("image/png");
        intent.putExtra(Intent.EXTRA_TITLE, "IceNotes.png");
        startActivityForResult(intent, SAVE_REQUEST);
    }

    @Override protected void onActivityResult(int requestCode, int resultCode, Intent data) {
        super.onActivityResult(requestCode, resultCode, data);
        if (requestCode != SAVE_REQUEST || resultCode != RESULT_OK || data == null) return;
        android.graphics.Bitmap bitmap = null;
        try (OutputStream out = getContentResolver().openOutputStream(data.getData())) {
            if (out == null) throw new IllegalStateException("Output stream unavailable");
            bitmap = drawing.exportBitmap();
            if (!bitmap.compress(android.graphics.Bitmap.CompressFormat.PNG, 100, out)) {
                throw new IllegalStateException("PNG encoding failed");
            }
            Toast.makeText(this, "تصویر یادداشت ذخیره شد.", Toast.LENGTH_SHORT).show();
        } catch (Exception ex) {
            Toast.makeText(this, "ذخیره‌سازی ناموفق بود.", Toast.LENGTH_SHORT).show();
        } finally {
            if (bitmap != null) bitmap.recycle();
        }
    }

    private class DrawingView extends View {
        static final int PEN = 0, LINE = 1, RECT = 2, CIRCLE = 3;
        private final Paint paint = new Paint(Paint.ANTI_ALIAS_FLAG);
        private final java.util.ArrayList<Stroke> strokes = new java.util.ArrayList<>();
        private final java.util.ArrayList<Stroke> undone = new java.util.ArrayList<>();
        private Stroke active;
        private int mode = PEN;
        private int ink = Color.BLACK;
        private float baseWidth;

        DrawingView() {
            super(MainActivity.this);
            setBackgroundColor(Color.WHITE);
            baseWidth = dp(3);
            paint.setColor(ink);
            paint.setStrokeWidth(baseWidth);
            paint.setStrokeCap(Paint.Cap.ROUND);
            paint.setStrokeJoin(Paint.Join.ROUND);
            paint.setStyle(Paint.Style.STROKE);
            restore();
        }

        void setMode(int value) {
            if (value < PEN || value > CIRCLE) return;
            mode = value;
            saveToolPreferences();
        }
        void setInkColor(int value) {
            ink = value;
            saveToolPreferences();
        }
        void setBaseWidth(float value) {
            baseWidth = Math.max(dp(1), Math.min(dp(16), value));
            saveToolPreferences();
        }

        private void saveToolPreferences() {
            getSharedPreferences("ice_notes", MODE_PRIVATE).edit()
                    .putInt("tool_mode", mode)
                    .putInt("ink_color", ink)
                    .putFloat("base_width", baseWidth)
                    .apply();
        }
        void clear() { strokes.clear(); undone.clear(); active = null; persist(); invalidate(); }
        void undo() {
            if (!strokes.isEmpty()) undone.add(strokes.remove(strokes.size() - 1));
            persist();
            invalidate();
        }
        void redo() {
            if (!undone.isEmpty()) strokes.add(undone.remove(undone.size() - 1));
            persist();
            invalidate();
        }

        @Override protected void onDraw(Canvas canvas) {
            super.onDraw(canvas);
            for (Stroke s : strokes) drawStroke(canvas, s);
            if (active != null) drawStroke(canvas, active);
        }

        private void drawStroke(Canvas canvas, Stroke s) {
            paint.setColor(s.color);
            paint.setStrokeWidth(s.width);
            if (s.mode == PEN) {
                canvas.drawPath(s.path, paint);
            } else {
                RectF r = new RectF(Math.min(s.x1, s.x2), Math.min(s.y1, s.y2),
                        Math.max(s.x1, s.x2), Math.max(s.y1, s.y2));
                if (s.mode == LINE) canvas.drawLine(s.x1, s.y1, s.x2, s.y2, paint);
                else if (s.mode == RECT) canvas.drawRect(r, paint);
                else canvas.drawOval(r, paint);
            }
        }

        @Override public boolean onTouchEvent(MotionEvent event) {
            float x = event.getX(), y = event.getY();
            switch (event.getActionMasked()) {
                case MotionEvent.ACTION_DOWN:
                    active = new Stroke(mode, x, y, ink, strokeWidth(event));
                    active.path.moveTo(x, y);
                    invalidate();
                    return true;
                case MotionEvent.ACTION_MOVE:
                    if (active != null && active.mode == PEN) active.path.lineTo(x, y);
                    if (active != null) {
                        active.x2 = x; active.y2 = y;
                        if (event.getToolType(0) == MotionEvent.TOOL_TYPE_STYLUS) {
                            active.width = strokeWidth(event);
                        }
                    }
                    invalidate();
                    return true;
                case MotionEvent.ACTION_UP:
                    if (active != null) {
                        active.x2 = x; active.y2 = y;
                        if (active.mode == PEN) active.path.lineTo(x, y);
                        strokes.add(active);
                        undone.clear();
                        active = null;
                        persist();
                    }
                    invalidate();
                    return true;
                case MotionEvent.ACTION_CANCEL:
                    active = null;
                    invalidate();
                    return true;
            }
            return true;
        }

        private void persist() {
            try {
                JSONObject root = new JSONObject();
                root.put("version", 1);
                root.put("strokes", encodeStrokes(strokes));
                root.put("undone", encodeStrokes(undone));
                getSharedPreferences("ice_notes", MODE_PRIVATE).edit()
                        .putString("drawing", root.toString()).apply();
            } catch (JSONException ignored) {
                // Keep the current drawing available in memory if persistence fails.
            }
        }

        private JSONArray encodeStrokes(java.util.ArrayList<Stroke> source)
                throws JSONException {
            JSONArray array = new JSONArray();
            for (Stroke stroke : source) {
                JSONObject item = new JSONObject();
                item.put("mode", stroke.mode);
                item.put("color", stroke.color);
                item.put("width", stroke.width);
                item.put("x1", stroke.x1);
                item.put("y1", stroke.y1);
                item.put("x2", stroke.x2);
                item.put("y2", stroke.y2);
                JSONArray points = new JSONArray();
                for (float value : stroke.path.approximate(0.5f)) points.put((double) value);
                item.put("points", points);
                array.put(item);
            }
            return array;
        }

        private void restore() {
            android.content.SharedPreferences preferences =
                    getSharedPreferences("ice_notes", MODE_PRIVATE);
            mode = preferences.getInt("tool_mode", PEN);
            if (mode < PEN || mode > CIRCLE) mode = PEN;
            ink = preferences.getInt("ink_color", Color.BLACK);
            baseWidth = Math.max(dp(1), Math.min(dp(16),
                    preferences.getFloat("base_width", dp(3))));
            String saved = preferences.getString("drawing", null);
            if (saved != null) {
                try {
                    JSONObject root = new JSONObject(saved);
                    decodeStrokes(root.optJSONArray("strokes"), strokes);
                    decodeStrokes(root.optJSONArray("undone"), undone);
                } catch (JSONException ignored) {
                    strokes.clear();
                    undone.clear();
                }
            }
            invalidate();
        }

        private void decodeStrokes(JSONArray array, java.util.ArrayList<Stroke> target)
                throws JSONException {
            if (array == null) return;
            for (int i = 0; i < array.length(); i++) {
                JSONObject item = array.optJSONObject(i);
                if (item == null) continue;
                int savedMode = item.optInt("mode", PEN);
                if (savedMode < PEN || savedMode > CIRCLE) savedMode = PEN;
                Stroke stroke = new Stroke(savedMode,
                        (float) item.optDouble("x1", 0),
                        (float) item.optDouble("y1", 0),
                        item.optInt("color", Color.BLACK),
                        (float) item.optDouble("width", dp(3)));
                stroke.x2 = (float) item.optDouble("x2", stroke.x1);
                stroke.y2 = (float) item.optDouble("y2", stroke.y1);
                JSONArray points = item.optJSONArray("points");
                if (points != null) {
                    for (int j = 0; j + 2 < points.length(); j += 3) {
                        float x = (float) points.optDouble(j + 1, 0);
                        float y = (float) points.optDouble(j + 2, 0);
                        if (j == 0) stroke.path.moveTo(x, y);
                        else stroke.path.lineTo(x, y);
                    }
                }
                target.add(stroke);
            }
        }
        private float strokeWidth(MotionEvent event) {
            float base = baseWidth;
            if (event.getToolType(0) != MotionEvent.TOOL_TYPE_STYLUS) return base;
            float pressure = Math.max(0.15f, Math.min(1.0f, event.getPressure()));
            return base * (0.55f + pressure * 0.9f);
        }

        android.graphics.Bitmap exportBitmap() {
            android.graphics.Bitmap bitmap = android.graphics.Bitmap.createBitmap(
                    Math.max(1, getWidth()), Math.max(1, getHeight()),
                    android.graphics.Bitmap.Config.ARGB_8888);
            Canvas canvas = new Canvas(bitmap);
            canvas.drawColor(Color.WHITE);
            for (Stroke s : strokes) drawStroke(canvas, s);
            if (active != null) drawStroke(canvas, active);
            return bitmap;
        }
    }

    private static class Stroke {
        final int mode, color;
        float width;
        final float x1, y1;
        float x2, y2;
        final Path path = new Path();
        Stroke(int mode, float x, float y, int color, float width) {
            this.mode = mode; this.x1 = x; this.y1 = y;
            this.x2 = x; this.y2 = y; this.color = color; this.width = width;
        }
    }
}
