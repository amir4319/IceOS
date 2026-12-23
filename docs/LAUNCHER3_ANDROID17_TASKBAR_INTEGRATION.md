# IceDock integration with Android 17 Launcher3 Taskbar

## Verified upstream baseline

The integration target is the AOSP Launcher3 tag `android-17.0.0_r1`
(commit `c612e6ece389f21c40f8cb9cd9a4b44239f00009`).

Relevant upstream sources:

- `quickstep/src/com/android/launcher3/taskbar/TaskbarModelCallbacks.java`
- `quickstep/src/com/android/launcher3/taskbar/TaskbarModelCallbacksFactory.kt`
- `quickstep/src/com/android/launcher3/taskbar/TaskbarRecentAppsController.kt`
- `quickstep/src/com/android/launcher3/taskbar/TaskbarActivityContext.java`
- `quickstep/src/com/android/launcher3/taskbar/PerDisplayTaskbarResource.kt`

## Confirmed taskbar update path

In this Android 17 baseline, `TaskbarModelCallbacks` receives workspace/model
updates, builds the hotseat item list, passes that list through
`TaskbarRecentAppsController.updateHotseatItemInfos`, and commits the resulting
items together with recent tasks and handoff suggestions to `TaskbarView`.

The recent-apps controller owns the existing distinction between recent tasks
and running desktop tasks. IceDock must not replace that behavior or synthesize
task identities. Its pinned package list should augment the pinned/hotseat item
model while leaving the recent/running task data and callbacks intact.

## Factory and lifecycle findings

Android 17 provides `TaskbarModelCallbacksFactory`, whose `create` method
constructs `TaskbarModelCallbacks`. In this release it is obtained from the
Launcher Dagger application component (`context.appComponent`), not through
the older ResourceBasedOverride string mechanism. Any custom callback factory
therefore needs an explicit, source-verified Dagger binding in the selected
Launcher3 tree.

Taskbar resources are display-scoped. The IceDock provider observer must be
owned and closed with the matching per-display taskbar lifecycle; a process-wide
singleton observer would risk mixing pins between displays or surviving a
destroyed taskbar.

## Integration status

Already present in this repository:

- A read-only IceDock provider client and package-order normalizer.
- A staging helper that places the provider client in Quickstep source.
- A signature-protected provider permission and platform-signing checks.
- Fixture tests for staging, idempotence, certificate conflicts, and malformed
  manifests.

Not yet implemented:

- The Android 17 Dagger binding for an IceDock-aware taskbar model callback.
- Conversion of provider package names into Launcher3 model items using the
  correct user/profile and launcher activity resolution.
- Merge rules that preserve user-pinned hotseat items, predicted apps, task
  items, handoff suggestions, overflow behavior, and drag/drop semantics.
- Per-display observer ownership and teardown in the actual Launcher3 taskbar.
- A full Launcher3/Soong compile and emulator boot test.

## Safe implementation sequence

1. Pin the exact upstream Launcher3 tag and validate all target files before
   modifying the AOSP checkout.
2. Add a Dagger-provided factory/callback implementation without replacing the
   existing taskbar window, task manager, or recent/running-task controller.
3. Resolve each IceDock package for the active Android user and create normal
   Launcher3 model items; ignore unavailable, suspended, or invalid entries.
4. Merge IceDock pins with existing hotseat and prediction data using explicit
   stable ordering and duplicate suppression.
5. Keep all model/UI mutations on the taskbar UI thread and bind provider
   observation to the corresponding display lifecycle.
6. Build `Launcher3QuickStep` with Soong and test multiple displays, app launch,
   task switching, pin changes, provider absence, and taskbar recreation.

Until these steps are complete, the current helper is only a provider-client
staging tool. It does not claim to integrate the visible taskbar UI.
