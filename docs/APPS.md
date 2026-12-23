# IceOS application modules

This registry tracks source prototypes in the repository. Presence in this list does not mean an app is included in a system image.

| Module | Current implementation | Not implemented / next work |
|---|---|---|
| IceHome | Launcher-style home screen, clock, tiles, dock-like row, installed-app drawer, persistent two/three-column layout, four saved wallpaper palettes, Ctrl+Alt keyboard shortcuts including Ctrl+Alt+W for IceWindow, long-press launch menu with adjacent-window request | Desktop window management, app icon grid with drag/drop, settings-backed customization |
| IceExplorer | User-selected folder and file access through Storage Access Framework, current-folder name search, copy/move-to-current-folder | Recursive search, move, tabs, thumbnails |
| IceSettings | Settings dashboard linking to Android settings pages | IceOS-specific settings and hardware integration |
| IceDock | Configurable app shortcut bar, installed-app picker, persistent pinned shortcuts, launch/unpin actions, read-only signature-protected DockStateProvider for ordered pin state | Persistent SystemUI taskbar, running-app indicators, task actions, drag/drop, autohide |
| IceControlCenter | Dark adaptive dashboard with two-column shortcut cards for network, Wi-Fi, Bluetooth, display, sound, battery and system settings; handles unavailable settings destinations without crashing | Direct system toggles and privileged system-service integration |
| IceNotes | Touch/stylus sketch canvas, pressure-aware strokes, line/rectangle/ellipse tools, undo/redo, PNG export | Editable note format, multipage, shape snapping, PDF annotation |
| IcePDF | PDF open/render/page navigation, per-page annotation and undo state persisted per document, pen/line/rectangle/ellipse markup, undo/redo, annotated-page PNG export, full multipage flattened PDF export | Editable/vector-preserving PDF modification, text annotations, configurable pen colors/widths, eraser, editable/vector-preserving PDF modification |
| IceWindow | Installed-app discovery, normal launch and Android adjacent-window launch requests | Privileged floating-window manager, taskbar integration, guaranteed split-screen placement; these require platform WindowManager integration |

The IceWindow platform-integration roadmap and current boundaries are documented in [ICEWINDOW_DESIGN.md](ICEWINDOW_DESIGN.md).

## Hosted preview APKs

The GitHub-hosted CI workflow now builds and signature-verifies installable preview APKs for all eight modules without syncing or compiling the full AOSP tree:

- Run: [latest IceOS CI](https://github.com/amir4319/IceOS/actions/workflows/ci.yml)
- Artifact name: `IceOS-app-previews-<commit-sha>`
- The artifact contains eight APK files and `SHA256SUMS`; it is retained for seven days.
- Download it from the completed workflow run's **Artifacts** section.

All preview APKs in one artifact share a temporary debug certificate so the IceDock signature-protected provider and IceHome preview can communicate during testing. The certificate is regenerated for each CI run; uninstall an older preview set before installing APKs from a newer run if Android reports a signature conflict.

Before upload, CI now independently inspects every APK with Android build-tools:

- Confirms the exact package identity expected for each of the eight modules.
- Confirms all seven ordinary apps expose a launcher activity while IceHome remains a HOME-only launcher.
- Checks the compiled manifest and `classes.dex` are present and the APK ZIP archive is readable.
- Verifies each APK signature and confirms all eight use the same per-run preview certificate.
- Runs dependency-free regression tests for missing APKs, wrong package identities, corrupt archives and inconsistent certificates.

The verifier is `build/verify_preview_apks.py`; its regression tests are `build/test_verify_preview_apks.py`. IceControl Center also has a source-level behavior contract test at `build/test_control_center_contract.py`. These checks validate packaging and declared behavior, not successful runtime behavior on a physical PC.

These are installable application previews, not platform-signed privileged apps. They do not include the AOSP framework, kernel, drivers, Launcher3 integration, bootloader, or installer, and they are not an IceOS PC ISO. They are suitable for app-level UI and behavior checks on Android 10+ devices, not certification of the desktop OS.

For a local preview build, install Android SDK platform 35 and build-tools 35.0.0, then run:

```bash
bash build/build_preview_apks.sh --output ./iceos-preview-apks
```

## Build and integration status

- Each module has an Android.bp file and a manifest; `apps/Android.bp` declares the shared Soong namespace used by the product package list.
- CI checks source presence, manifest XML validity, selected module metadata, shell scripts, and compiles all Java sources against the Android 35 SDK.
- This SDK compilation is not an AOSP Soong build; the modules still have not been built inside an AOSP source tree.
- A registered `iceos_x86_64-userdebug` development product now inherits AOSP's generic x86_64 emulator product and includes the staged app package list plus the AOSP freeform/desktop-windowing overlay.
- This is not a T530 hardware product and does not imply bare-metal PC support.
- None of these modules has yet been installed and runtime-tested on a broad physical-PC hardware matrix.\n- IceDock now exposes a read-only pin-state provider for a future platform SystemUI consumer; it is not itself a taskbar.
- `bash build/stage_apps_into_aosp.sh --aosp-root PATH` stages the current app modules under `vendor/iceos/apps`, copies the x86_64 product including its desktop resource overlay, and generates `vendor/iceos/products/iceos_apps.mk`.
- Include that generated makefile from a real IceOS product makefile before compiling. The helper does not modify upstream AOSP product files; the IceOS product's own `device.mk` declares its overlay and freeform feature.

## Planned UI direction

HarmonyOS-inspired visual language, adaptive desktop/mobile layouts, user-selectable dock and workspace arrangements, keyboard/mouse plus touch input. These are design targets, not claims about current implementation.
