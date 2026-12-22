# IceNotes

Initial sketch and handwriting canvas for IceOS.

## Implemented
- Touch/stylus freehand strokes using Android motion events, with pressure-aware width for stylus input.
- Line, rectangle, and ellipse tools.
- Undo/redo, clear canvas, and export the current page as a PNG through Android's document picker.
- No broad storage permission is requested.

## Limitations
- Current export is a PNG image, not an editable notes document.
- Multiple pages, text insertion, shape snapping, cloud sync, and PDF import/annotation are not implemented.
- Not yet compiled against AOSP or tested with a stylus on the ThinkPad T530.
