# IcePDF

Initial PDF viewer and markup prototype.

## Implemented
- Open a user-selected PDF through Android's document picker.
- Render and navigate PDF pages using Android PdfRenderer.
- Draw freehand red annotations, lines, rectangles, and ellipses over displayed pages.
- Keep separate in-memory annotation and undo/redo state for each page while the document remains open.
- Export the current annotated page as PNG.
- Export the complete document as a new PDF with each page rendered and its annotations flattened into the page.

## Important limitations
- The original PDF is never modified; PDF export creates a separate flattened copy.
- The exported PDF pages are rasterized images, so text selection, search, and vector content from the source are not preserved as editable PDF objects.
- Annotation state is still in memory only and is lost when the document is closed or the app process is recreated.
- Text annotations, configurable pen colors/widths, eraser, and persistence across app restarts are not implemented.
- Not yet compiled against AOSP or tested on the ThinkPad T530.
