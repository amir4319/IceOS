# IcePDF

Initial PDF viewer and markup prototype.

## Implemented
- Open a user-selected PDF through Android's document picker.
- Render and navigate PDF pages using Android PdfRenderer.
- Draw freehand red annotations, lines, rectangles, and ellipses over the displayed page.
- Undo/redo, clear annotations, and export the current annotated page as PNG.

## Important limitations
- The original PDF is never modified.
- Export creates a PNG image of the selected page, not a new annotated PDF.
- Current markup is a simple freehand overlay; undo/redo, pen settings, shapes, text, multi-page annotation persistence, and PDF reassembly are not implemented.
- Not yet compiled against AOSP or tested on the ThinkPad T530.
