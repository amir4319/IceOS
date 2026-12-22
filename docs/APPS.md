# IceOS application modules

This registry tracks source prototypes in the repository. Presence in this list does not mean an app is included in a system image.

| Module | Current implementation | Not implemented / next work |
|---|---|---|
| IceHome | Launcher-style home screen, clock, tiles, dock-like row | App discovery, desktop window management, settings-backed layout editor |
| IceExplorer | User-selected folder and file access through Storage Access Framework | Folder listing, copy/move/rename/delete, search, tabs, thumbnails |
| IceSettings | Settings dashboard linking to Android settings pages | IceOS-specific settings and hardware integration |
| IceDock | Standalone shortcut launcher | Persistent desktop taskbar, running-app indicators, drag/drop, autohide |
| IceControlCenter | Quick links to Android connectivity, display, sound, and battery settings | Direct system toggles and privileged system-service integration |
| IceNotes | Touch/stylus sketch canvas, pressure-aware strokes, line/rectangle/ellipse tools, undo/redo, PNG export | Editable note format, multipage, shape snapping, PDF annotation |
| IcePDF | PDF open/render/page navigation, pen/line/rectangle/ellipse markup, undo/redo, annotated-page PNG export | Write annotations back into a PDF, multipage annotation persistence, text and shape tools |

## Build and integration status

- Each module has an Android.bp file and a manifest.
- CI currently checks source presence, manifest XML validity, and selected module metadata.
- CI does not compile Android Java modules against AOSP.
- No IceOS product/device configuration currently includes these modules.
- None of these modules has yet been built, installed, or tested on the ThinkPad T530.
- Add modules to PRODUCT_PACKAGES only after the actual IceOS product configuration and dependency set have been created and verified.

## Planned UI direction

HarmonyOS-inspired visual language, adaptive desktop/mobile layouts, user-selectable dock and workspace arrangements, keyboard/mouse plus touch input. These are design targets, not claims about current implementation.
