# IceOS window-management design

## Current implementation boundary

The current `IceWindow` module is an application-level controller. It enumerates apps that expose a launcher activity and offers:
- normal launch;
- an adjacent-task launch request using `Intent.FLAG_ACTIVITY_LAUNCH_ADJACENT`.

`IceHome` exposes IceWindow from its workspace and through Ctrl+Alt+W. Its long-press launch menu can also request adjacent placement for supported apps.

These requests are advisory. Android's system WindowManager decides whether split-screen or adjacent placement is allowed. Neither application can guarantee that another app appears in a particular region, force unsupported apps into multi-window, or create a persistent desktop taskbar.

## IceWindow controls\n\nThe controller stores the preferred launch mode in app-private preferences. The visible mode button changes between normal launch and an adjacent-launch request; each app row also exposes explicit normal and adjacent actions. The numeric shortcuts use the same sorted, filtered app list shown on screen, so the index corresponds to the visible entry. These controls improve desktop usability but do not alter Android window policy or guarantee a particular window placement.\n\n## AOSP desktop-windowing configuration

The x86_64 product now stages a framework resource overlay that enables `config_supportsMultiWindow`, `config_isDesktopModeSupported`, and `config_enterDesktopByDefaultOnFreeformDisplay`, with an initial limit of eight active desktop tasks. Its product makefile also installs the standard `android.software.freeform_window_management` system feature declaration. This connects IceOS to AOSP's built-in freeform/desktop-windowing path rather than pretending an ordinary app can control system windows.

This configuration is not yet verified by a full Soong/AOSP build or emulator boot. The effective behavior also depends on the selected AOSP release, display eligibility, memory classification, and framework support.

## Target desktop architecture

A complete IceOS desktop environment is intended to have these separately testable layers:

1. **Workspace shell** — IceHome owns the wallpaper, desktop shortcuts, workspace switching, keyboard focus entry points and launcher.
2. **Taskbar and dock** — IceDock becomes a system-owned taskbar only after the platform build grants the required system integration. The current module remains a normal activity.
3. **Window policy** — IceWindow evolves into a settings/controller front end for window layouts, snapping, display selection and keyboard shortcuts.
4. **System window/task integration** — platform-side changes in AOSP WindowManager and task/task-organizer services enforce layout, bounds, focus, z-order, lifecycle and multi-display behavior.
5. **Recovery path** — if a layout or display mode fails, the user must be able to return to the standard Android launcher and window policy.

## Implementation sequence

- Phase A: validate the current app-level adjacent launch behavior on an AOSP emulator.
- Phase B: implement desktop keyboard navigation and a task overview using public Android APIs.
- Phase C: prototype platform changes in a dedicated AOSP branch, with tests for task lifecycle, focus, orientation, display removal and recovery.
- Phase D: integrate a persistent taskbar and window policy only in a built IceOS system image; do not rely on hidden APIs from an ordinary third-party APK.
- Phase E: validate on generic x86_64 emulator first, then on separately prepared PC hardware.

## Acceptance criteria

- Existing apps continue to launch normally when multi-window is unsupported.
- A failed adjacent launch never traps the user or changes storage/partition state.
- Keyboard and pointer focus remain predictable.
- Window layouts recover after app crashes, screen rotation, display disconnect and system restart.
- CI distinguishes Java compilation from actual AOSP framework builds and emulator tests.

## Current limitations

No AOSP WindowManager source has been patched yet. The x86_64 product now declares AOSP's standard freeform/desktop-windowing configuration, but it has not been built or boot-tested. No IceOS-specific privileged taskbar, custom window policy, bootable image, or T530 hardware support is implemented. The repository's current CI validates source and Java SDK compilation only.
