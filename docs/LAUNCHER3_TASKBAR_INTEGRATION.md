# IceOS Launcher3 Taskbar Integration

## Architecture decision

For the Android 17 baseline, IceOS should extend the existing Launcher3 Quickstep taskbar instead of creating a second taskbar window in SystemUI. Android 17's taskbar lifecycle and desktop-aware app row live in Launcher3 Quickstep. The relevant source locations to inspect in the exact synced checkout are:

- `packages/apps/Launcher3/quickstep/src/com/android/launcher3/taskbar/TaskbarManagerImpl.java`
- `packages/apps/Launcher3/quickstep/src/com/android/launcher3/taskbar/TaskbarActivityContext.java`
- `packages/apps/Launcher3/quickstep/src/com/android/launcher3/taskbar/PerDisplayTaskbarResource.kt`
- `packages/apps/Launcher3/quickstep/src/com/android/launcher3/taskbar/TaskbarRecentAppsController.kt`
- `packages/apps/Launcher3/quickstep/src/com/android/launcher3/taskbar/TaskbarDesktopModeController.kt`
- `packages/apps/Launcher3/quickstep/src/com/android/quickstep/DisplayModel.kt`

The branch source and its tests are authoritative. The exact Android 17 release Soong file confirms `quickstep/src/**/*.java` is included in `Launcher3QuickStepLib`; the guarded helper checks that source glob and target module before staging. These paths are candidate integration points, not proof that a particular private method or constructor is stable.

## Android 17.0.0_r1 source inspection (verified)

The exact release tag is `android-17.0.0_r1` (Launcher3 commit `c612e6ece389f21c40f8cb9cd9a4b44239f00009`). The following source-level behavior was inspected in that tag:

- `TaskbarModelCallbacks` owns the current hotseat item map and predicted items. Its `commitItemsToUI` builds the `ItemInfo[]` array, then passes it through `TaskbarRecentAppsController.updateHotseatItemInfos` before committing it to the view.
- `TaskbarView.updateItems` renders the pinned/hotseat array and recent tasks as separate sections, and already owns overflow behavior for pinned apps and recent tasks.
- `TaskbarView` uses Launcher3's `WorkspaceItemInfo` model and icon-view factory; a package string alone is not a renderable taskbar item.
- `TaskbarModelCallbacks.bindWorkspaceRepository` registers model updates and uses the taskbar UI executor. Any IceDock observer must respect that UI-thread boundary and the owning taskbar context's destruction lifecycle.
- The taskbar view is display-aware and uses existing display/taskbar state; IceOS must not create another window or replace the recent-task pipeline.

This confirms the intended integration seam, but not a ready-made API for inserting arbitrary package names. The exact release tag also confirms the available construction path: `LauncherApps.getActivityList(packageName, user)` supplies launchable activities; `AppInfo(Context, LauncherActivityInfo, UserHandle)` creates Launcher3 app metadata; `AppInfo.makeWorkspaceItem(Context)` creates the `WorkspaceItemInfo`; and `IconCache.getTitleAndIcon(ItemInfoWithIcon, CacheLookupFlag)` fills its title and icon. `LauncherAppState.getInstance(context).getIconCache()` exposes the cache in this tag (although LauncherAppState is marked deprecated in favor of injected dependencies). The next code patch must use these exact APIs, choose a deterministic activity when a package exposes multiple launch activities, set hotseat container/rank metadata, deduplicate pins, preserve user/profile semantics, and respect the existing maximum pinned count and overflow behavior. Missing or unavailable provider data must leave AOSP's normal model untouched.

The read-only inspector and fixture test now explicitly check for `TaskbarModelCallbacks`, `TaskbarView`, `TaskbarViewController`, and `TaskbarPinningController` in addition to the taskbar manager and per-display lifecycle files.

## Pin repository hardening (2026-12-23)

The Launcher3-side client now normalizes provider results through
`IceDockPinOrder`: blank and null entries are discarded, package names are
trimmed, duplicate packages are removed while preserving the first occurrence,
and the resulting list is immutable. The Quickstep staging helper copies both
the repository and this normalizer, refuses conflicting pre-existing files,
and its fixture test verifies both files are staged. CI compiles the helper and
runs a plain-Java regression test for empty input, whitespace, duplicate order,
and immutability.

This is data-contract hardening only. It does not insert IceDock packages into
`TaskbarModelCallbacks`, construct Launcher3 `ItemInfo` instances, or alter
the visible taskbar.

## Manifest-selected Android 17 Launcher3 source verification (2026-12-23)

The IceOS source manifest `BlissOS/platform_manifest` branch `xylobium-x86`
sets its default revision to `refs/heads/lineage-24.0` and maps
`packages/apps/Launcher3` to `LineageOS/android_packages_apps_Launcher3`.
The upstream branch was pinned for repeatable CI verification at commit
`e8af433fa8f0dcfeb01d304e827dd3f5d990d5d1`.

The pinned source confirms:

- `Android.bp` includes `quickstep/src/**/*.java` in
  `Launcher3QuickStepLib` and defines the `Launcher3QuickStep` app target.
- `TaskbarModelCallbacks` contains the exact field, initialization, hotseat
  loop, model-map iteration, taskbar-size, and close-on-destroy APIs used by
  the guarded patcher.
- `TaskbarActivityContext.getTaskbarSpecsEvaluator()` and
  `TaskbarSpecsEvaluator.getMaxPinnableCount()` are available in this branch.
- `ItemInfo.getTargetPackage()`, `AppInfo(Context, LauncherActivityInfo,
  UserHandle)`, `AppInfo.makeWorkspaceItem(Context)`, and the
  `IconCache.getTitleAndIcon` activity lookup API are present.

CI now performs a sparse checkout of that exact upstream Launcher3 commit,
applies the real IceDock integration script to the checked-out source,
validates the manifest permission and platform certificate configuration,
and reapplies the patch to confirm idempotence. This verifies patch compatibility
with the selected upstream source layout and APIs at source level. It does not
replace a full Soong/Quickstep compile or runtime test on a booted image.

## Native workspace-item conversion (2026-12-23)

Added `IceDockWorkspaceItemFactory` against the current BlissOS xylobium Launcher3 API. The upstream `AppInfo.java` source exposes `AppInfo(Context, LauncherActivityInfo, UserHandle)` and `makeWorkspaceItem(Context)`; `ItemInfo.java` exposes the hotseat container, screen ID, rank, and cell coordinates used by the taskbar model. The factory converts already-resolved activities into immutable, ordered `WorkspaceItemInfo` entries, sets hotseat metadata, enforces a maximum count, and skips activities that disappear or belong to a different user.

The staging helper and fixture test include this factory. It is now invoked by the lifecycle-owned `IceDockTaskbarPinController`, which resolves the current taskbar user and creates native items on Launcher3's model executor. The guarded `TaskbarModelCallbacks` patch owns and closes the observer with the taskbar context, then merges items into free hotseat slots before predictions. Existing persisted hotseat entries are checked by package and Android user/profile. IceDock pins retain priority over predictions; a matching predicted entry is skipped when filling the remaining slots, preventing duplicate icons while keeping the pin in its requested dock position. Full upstream Soong compilation and runtime validation remain outstanding.

## Native icon and label binding (2026-12-23)

The workspace-item factory now runs the same Launcher3 icon-cache lookup used by
the upstream all-apps model: it resolves the activity into `AppInfo`, loads its
title and icon through `IconCache.getTitleAndIcon` with
`CacheLookupFlag.DEFAULT_LOOKUP_FLAG`, and only then creates the
`WorkspaceItemInfo`. This avoids staging blank-label or default-icon taskbar
entries. The factory remains a source-level adapter until the complete Quickstep
module is compiled and exercised on a booted image.

The controller now queues activity resolution and icon-cache population on
Launcher3's `MODEL_EXECUTOR`, then posts the newest completed snapshot to the
taskbar UI executor. A monotonically increasing generation rejects stale
snapshots when pin changes arrive rapidly or the taskbar is destroyed.

CI compiles the Launcher3-side Java bridge against the Android SDK plus narrow
Launcher3 API stubs. This catches Java syntax and API-shape mismatches in the
bridge, but it is not a substitute for the full upstream Soong/Quickstep build.

## Per-taskbar pin controller bridge (2026-12-23)

Added `IceDockTaskbarPinController` as the lifecycle-owned bridge for one
`TaskbarModelCallbacks` instance. It observes the provider through
`IceDockRepository`, resolves packages for an explicit Android user, converts
the activities to native `WorkspaceItemInfo` objects, and dispatches immutable
updates onto Launcher3's taskbar UI executor. Provider unavailability publishes
an empty IceDock snapshot so the owner can remove stale IceDock-only entries
without affecting AOSP-owned hotseat data.

The owner is required to retain the controller for the taskbar session, call
`start()` on the taskbar UI thread, merge the resulting items into the empty
slots of the existing hotseat array, and call `close()` when its taskbar model
callbacks are destroyed. The controller is now staged by the guarded integration
script and covered by its fixture test. The guarded integration script now patches the verified
`TaskbarModelCallbacks` lifecycle: it starts one controller per callbacks
instance, resolves the process user with `UserHandle.getUserHandleForUid(Process.myUid())`,
registers controller cleanup through Launcher3's `SafeCloseable` lifecycle contract,
and places IceDock items into free hotseat slots after persisted pins but before
predictions. Duplicate entries already persisted in the hotseat are skipped only when both
the target package and Android user/profile match the IceDock item. This preserves
the ability to pin the same package independently in personal and managed profiles.
The integration fixture asserts the profile-aware comparison and the Java compile
fixture models Launcher3's user field. A fixture test checks these patch points and
rerun safety. The patch is source-level integration;
a full Launcher3/Soong compile and device runtime validation are still required.

## Why this replaces the first design

A separate SystemUI CoreStartable-owned dock view would create a parallel surface beside the existing Launcher3 taskbar. It would also duplicate display lifecycle, window attachment, insets, transient/stashed behavior, and taskbar navigation. The old SystemUI classes remain experimental source scaffolding only; do not wire them into the product as a second visible taskbar.

## Intended design

1. Keep IceDock as the user-facing pin editor and retain its ordered, read-only provider at `content://com.iceos.dock.provider/pins`.
2. Read the pin model from Launcher3 Quickstep using a small repository/client based on public Android ContentResolver APIs.
3. Adapt the existing Launcher3 taskbar's pinned-app/hotseat model and icon binding to IceDock's ordered packages. Do not add a second WindowManager window or a second taskbar root.
4. Preserve Launcher3's own per-display lifecycle. Pins may be shared by user initially, but the taskbar surface and display state must remain owned by each display's existing `TaskbarManager` / `PerDisplayTaskbarResource`.
5. Preserve Launcher3's desktop-aware recent/running task behavior. IceDock pins must augment the pinned section, not replace or fake running-task state.
6. Use Launcher3's existing task launch and task-switching controllers. Do not call hidden task APIs from the IceDock provider or ordinary app process.
7. Keep a safe fallback: if the provider is unavailable, Launcher3 retains its normal pin model and taskbar behavior.

## Provider and signing

IceDock's provider is read-only and requires `com.iceos.permission.READ_DOCK_STATE`, a signature-level permission. The consumer must be signed with a certificate compatible with the provider's signature permission. Verify the actual signing configuration in the full AOSP product; being installed as a privileged app alone does not grant a signature permission.

## Next implementation stages

### Stage 1 — source discovery
Run:

```bash
bash build/inspect_aosp_desktop.sh --aosp-root ~/iceos-aosp --output launcher3-desktop-report.md
```

Review the exact branch's Launcher3 Android.bp source glob, taskbar manager, taskbar view/hotseat, pin storage, recents controller, and display lifecycle.

### Stage 2 — stage the client
The client source is now at `platform/launcher3/IceDockRepository.java`. Run `build/integrate_launcher3_dock_client.sh` to verify the Android 17 Quickstep Soong source glob and manifest, stage the client under `packages/apps/Launcher3/quickstep/src/com/android/launcher3/iceos/`, and add the read permission. The helper refuses unknown layouts and conflicting existing files; its fixture test checks idempotence and safe rejection. The unified `build/build_aosp_x86_64.sh` pipeline now runs this guarded helper automatically after staging. The helper now explicitly sets `certificate: "platform"` on the `Launcher3QuickStep` app target, matching IceDock's platform certificate, and rejects a conflicting pre-existing certificate before modifying the manifest or staging files. Its fixture test covers the insertion, idempotence, and conflict-rejection paths. The final product build must still verify the generated APK signing certificates.

### Stage 3 — adapt the existing taskbar
The guarded patcher now targets the manifest-selected LineageOS `lineage-24.0` `TaskbarModelCallbacks` anchors. CI applies it to the pinned upstream commit and verifies idempotence. It starts and closes the per-taskbar controller, binds native workspace items into free hotseat slots, skips duplicates already in the persisted hotseat, and leaves Launcher3 predictions and recent-task processing in place. The fixture verifies safe rejection, idempotence, and compilation of the patched callback against narrow API stubs.

### Stage 4 — build and validate
Build the Launcher3 Quickstep target in the full AOSP tree, then boot the generic x86_64 development image. Test pin changes, missing apps, app launch, recent/running task display, desktop entry/exit, display add/remove, and narrow-screen overflow. Only after these tests may the integration be called complete.

## Validation hardening (2026-12-23)

- CI now runs the pin-order regression test exactly once as a dedicated plain-Java test.
- The read-only AOSP inspector reports the Launcher3 callback seam symbols
  (`commitItemsToUI`, `updateHotseatItemInfos`,
  `commitHotseatItemUpdates`, and the taskbar UI executor) and the separate
  pinned/recent containers in `TaskbarView`.
- The inspector fixture includes these symbols so regressions in the inspection
  script are caught by CI. This is a source-layout guard, not a Launcher3 build.

## Inspector regression fix (2026-12-23)

The shell inspector now prints discovered symbol names as plain text rather than
using unescaped Markdown backticks inside double-quoted shell strings. This
prevents accidental command substitution under Bash. Its fixture checks both
the positive case (all expected seams are found) and the negative case (missing
symbols are reported explicitly). CI also checks that the pin-order Java
regression test is invoked exactly once through the workflow source.

## Current limitations

- CI applies the guarded source patch to a sparse checkout of the exact manifest-selected upstream Launcher3 commit. It has not yet been applied to a complete synced BlissOS checkout in this environment.
- CI compiles the IceDock Launcher3 bridge and the patched callback fixture against Android SDK APIs plus narrow Launcher3 stubs. It does not compile the complete Launcher3 Quickstep module against the full Android source tree.
- IceDock entries are merged into free hotseat slots for rendering. They are not yet integrated with Launcher3's persisted pin database, drag-and-drop persistence, or full popup/long-press model bookkeeping.
- No full AOSP checkout, full system image, bootable ISO, or physical PC boot validation has been completed.
