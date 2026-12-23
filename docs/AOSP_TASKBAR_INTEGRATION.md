> **Superseded design note:** This document records an early SystemUI-based experiment. Do not use it as the Android 17 product integration plan. Android 17's existing desktop taskbar is owned by Launcher3 Quickstep; the current IceOS plan is documented in [Launcher3 Taskbar Integration](LAUNCHER3_TASKBAR_INTEGRATION.md). The SystemUI CoreStartable/view sources described below are scaffolding only and must not be added as a second visible taskbar.

# IceOS System Taskbar Integration Plan

## Purpose

This document defines the platform boundary for turning the current IceDock shortcut activity into a real desktop taskbar. It is an implementation plan, not a claim that a persistent taskbar already exists.

## Current state

- IceDock is an ordinary Android activity with saved pinned shortcuts and keyboard shortcuts.
- IceWindow is an ordinary activity that requests normal or adjacent launches.
- The x86_64 product declares AOSP multi-window/freeform configuration through a resource overlay and feature XML.
- No persistent taskbar service, SystemUI extension, privileged task organizer, or custom WindowManager policy has been built or boot-tested.

## Target architecture

1. **SystemUI host:** the taskbar must be hosted by the system UI process, or by a platform-integrated component with an explicitly defined lifecycle. It must not depend on an ordinary activity remaining in the foreground.
2. **Task state source:** use the AOSP-supported task organizer / Shell integration available in the exact selected Android branch. Do not scrape Recents UI or infer task state from app-launch history.
3. **Dock model:** retain the user-facing pinned-package model and ordering from IceDock. A signature-protected, read-only `DockStateProvider` now exposes ordered package names to a future platform-signed SystemUI consumer at `content://com.iceos.dock.provider/pins`. The Activity and provider currently share the same private preference keys. Query cursors register the URI for change notifications, and IceDock notifies observers after pin-list updates. A future host can therefore observe pin changes without polling. This is only a data bridge; it does not grant task-management capability.
4. **Task actions:** expose only supported task operations for focus, minimize, close, and switch. Each action must handle stale task tokens and app removal safely.
5. **Window policy:** keep bounds, snapping, z-order, focus, and multi-display decisions in the platform window-management layer, not in an app overlay.
6. **Fallback:** if the task organizer is unavailable or the desktop display exits, remove the taskbar surface and return to standard Android navigation without losing pinned shortcuts.

## Dock-state observer contract

The platform-side host must declare `<uses-permission android:name="com.iceos.permission.READ_DOCK_STATE" />` and be signed with the same platform certificate as IceDock. The provider exports only the ordered package list; the provider itself never launches applications or performs task actions. When IceDock resumes, it checks pinned packages for an available launcher intent, removes unavailable entries, preserves the remaining order, and notifies observers only if the list changed.

A minimal observer can use the public ContentResolver contract:

```java
Uri pinsUri = Uri.parse("content://com.iceos.dock.provider/pins");
ContentObserver observer = new ContentObserver(new Handler(Looper.getMainLooper())) {
    @Override public void onChange(boolean selfChange, Uri uri) {
        reloadPinnedPackages();
    }
};
getContentResolver().registerContentObserver(pinsUri, false, observer);
reloadPinnedPackages(); // initial state; do not wait for the first notification
```

`reloadPinnedPackages()` should query the URI, read `package_name` and `position`, close the returned Cursor in a `finally` block or try-with-resources, and rebuild the pinned section on the UI thread. Unregister the observer when the host is destroyed. The provider's query cursor also carries the notification URI. This contract is deliberately limited to pinned shortcuts; running-task state and task operations must come from the selected AOSP Shell/TaskOrganizer implementation.

## SystemUI pin-state client scaffold

`platform/systemui/IceDockRepository.java` is a public-API-only SystemUI-side reader for the signature-protected provider. It registers a `ContentObserver`, reads the ordered package list off the main thread, closes its cursor, treats a null provider cursor as unavailable rather than an empty pin list, delivers immutable results on the main thread, and unregisters/shuts down on close. It sorts returned rows by the provider's explicit `position` column, intentionally does not implement task actions or depend on unverified Shell internals. The staging helper copies this source to `vendor/iceos/platform/systemui/` for the next platform-integration patch; this is not yet wired into the AOSP SystemUI build.

## Applying the client to a real AOSP checkout

After syncing the selected Android 17 tree, run:

```bash
bash build/integrate_systemui_dock_client.sh --aosp-root ~/iceos-aosp
```

The helper checks that the checkout contains the SystemUI module and its existing `src/**/*.java` source glob, copies the client into `frameworks/base/packages/SystemUI/src/com/android/systemui/iceos/`, and idempotently adds the signature permission to SystemUI's manifest. It refuses unknown source layouts and refuses to overwrite a different existing client file. It does not modify the upstream Soong file, instantiate the repository, change task management, or prove a SystemUI build. After staging, build the SystemUI module and inspect the exact Android 17 desktop/Shell integration points before wiring lifecycle callbacks.

## SystemUI CoreStartable integration

Android 17's SystemUI architecture documents `CoreStartable` as the process-startup extension point and Dagger map binding as the mechanism that registers it. IceOS now provides:

- `IceDockTaskbarView.java`: reusable horizontally scrollable dock surface with ordered pinned app icons, accessible labels, keyboard focusability, and app-launch clicks. The horizontal scroll container keeps long pin lists reachable on narrow displays. It deliberately does not create a standalone overlay window.
- `IceDockCoreStartable.java`: starts the pin-state observer and updates the taskbar view model whenever the provider changes.
- `IceDockStartableModule.java`: feature-specific Dagger binding.
- `build/integrate_systemui_startable.sh`: guarded helper that stages the Java classes, declares the signature permission, and includes the feature module in the reference SystemUI Dagger module.
- `build/test_integrate_systemui_startable.sh`: fixture test for staging, Dagger inclusion, permission insertion, and idempotence.

Run after syncing the Android 17 tree:

```bash
bash build/integrate_systemui_startable.sh --aosp-root ~/iceos-aosp
```

This is still source-level integration until the helper is run against a complete Android 17 checkout and the SystemUI Soong target compiles. The CoreStartable now keeps a reusable taskbar view in sync with pinned packages, but the view is not attached to a SystemUI window, is not yet visible on screen, and has no running-task/task-organizer operations. A branch-specific desktop window host must own attachment, visibility, insets, and teardown.

## Read-only source inspection

After initializing or synchronizing the selected AOSP checkout, run `bash build/inspect_aosp_desktop.sh --aosp-root ~/iceos-aosp --output desktop-integration-report.md` from the IceOS repository. The helper inventories actual SystemUI, Shell, task-organizer, desktop-mode, and framework configuration source locations in that checkout. It is read-only and does not infer a supported API solely from a matching symbol. Review the report and the surrounding branch source before implementing a platform patch.

## Branch-specific implementation sequence

- Use `android17-release` as the initial source baseline (the fetch helper default); override `AOSP_BRANCH` only when intentionally changing the baseline. SystemUI and Shell injection points change between Android releases.\n- The current product overlay uses framework resources present in the Android 17 `frameworks/base/core/res/res/values/config.xml`, and enables the SystemUI `config_enableDesktopFeatureSet` resource. This is source-level alignment only; it is not proof of a successful Soong build or desktop boot. See the [Android 17 framework config](https://android.googlesource.com/platform/frameworks/base/+/android17-release/core/res/res/values/config.xml) and [SystemUI config](https://android.googlesource.com/platform/frameworks/base/+/android17-release/packages/SystemUI/res/values/config.xml).
- Inspect the selected branch's SystemUI component registration, Shell initialization, task-organizer interfaces, and existing desktop/freeform implementation.
- Implement a small platform-side controller and UI host in a dedicated IceOS AOSP patch set. Keep the existing IceDock activity as a settings/preview and compatibility fallback until the platform host is proven.
- Add unit tests for task appearance/disappearance, task-token invalidation, package uninstall, user switching, display removal, process restart, and fallback navigation.
- Build the generic x86_64 product and boot an emulator before attempting T530 hardware.
- Only after emulator validation, evaluate Intel HD Graphics 4000, input devices, suspend/resume, UEFI boot, and the laptop's display topology.

## Security and reliability constraints

- Do not grant broad hidden-API access to an ordinary APK.
- Do not use an always-on overlay as a substitute for SystemUI integration.
- Do not force unsupported applications into freeform or split-screen.
- Do not kill application processes to implement a close action; use the supported task-management operation.
- Keep the stock launcher/navigation recovery path available during development.
- No partitioning, formatting, bootloader, or Windows boot changes are part of this taskbar work.

## Acceptance criteria

- The taskbar remains visible only in the intended desktop mode and does not cover required system surfaces.
- App launch, task switching, focus, minimize/restore, and close behave consistently.
- Taskbar state recovers after SystemUI restart and display disconnect.
- Keyboard and pointer navigation work, with accessible focus indication.
- Standard Android navigation remains available as a fallback.
- CI reports source validation separately from full AOSP build and emulator boot results.
