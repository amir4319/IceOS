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

## Android 17 Dagger source layout (verified)

The Quickstep Dagger sources are not part of the ordinary Java/Kotlin source
folder. Android 17 declares a dedicated `launcher-quickstep-dagger` filegroup
in `packages/apps/Launcher3/Android.bp`, covering
`quickstep/dagger/**/*.java` and `quickstep/dagger/**/*.kt`. The
`Launcher3QuickStepLib` source list includes this filegroup, and the same
library runs the Dagger annotation processor. The Quickstep root component is
located under `quickstep/dagger`, so a source inspector that searches only
`quickstep/src` will miss the actual component and its bindings.

The taskbar factory itself is constructor-injected and obtained through the
Quickstep application component. This means the next patch must first inspect
the component's inherited provision methods and generated binding path; it
must not add a speculative duplicate Dagger module or a second factory binding.
The safe customization point is the existing factory/callback path after its
exact Android 17 component API has been verified.

## Integration status

Already present in this repository:

- A read-only IceDock provider client and package-order normalizer.
- A user-scoped activity resolver that preserves pin order, deterministically chooses one launcher activity per package, and skips unavailable or suspended apps.
- A deterministic package merge helper that preserves the existing hotseat order, appends IceDock pins, removes duplicates, and enforces a caller-supplied item limit. This is package-level logic only; Launcher3 model conversion and overflow policy remain with the caller.
- A staging helper that places the provider client, normalizer, and activity resolver in Quickstep source.
- A signature-protected provider permission and platform-signing checks.
- Fixture tests for staging, idempotence, certificate conflicts, and malformed
  manifests.

Not yet implemented:

- A source-verified customization of the existing constructor-injected taskbar factory/callback path; no duplicate Dagger binding should be added.
- Conversion of resolved `LauncherActivityInfo` entries into Launcher3 `AppInfo` / `WorkspaceItemInfo` model items using the correct user/profile.
- Merge rules that preserve user-pinned hotseat items, predicted apps, task
  items, handoff suggestions, overflow behavior, and drag/drop semantics.
- Per-display observer ownership and teardown in the actual Launcher3 taskbar.
- A full Launcher3/Soong compile and emulator boot test.

## Safe implementation sequence

1. Pin the exact upstream Launcher3 tag and validate all target files before
   modifying the AOSP checkout.
2. Extend the existing constructor-injected taskbar factory/callback path only after verifying its component API; do not create a duplicate Dagger binding. Do this without replacing the
   existing taskbar window, task manager, or recent/running-task controller.
3. Use `IceDockActivityResolver` with the taskbar's explicit `UserHandle` to resolve
   one deterministic launcher activity per pinned package. Then convert those
   activities into normal Launcher3 model items; ignore unavailable, suspended,
   or invalid entries.
4. Merge IceDock pins with existing hotseat and prediction data using explicit
   stable ordering and duplicate suppression.
5. Keep all model/UI mutations on the taskbar UI thread and bind provider
   observation to the corresponding display lifecycle.
6. Build `Launcher3QuickStep` with Soong and test multiple displays, app launch,
   task switching, pin changes, provider absence, and taskbar recreation.

Until these steps are complete, the current helper is only a provider-client
staging tool. It does not claim to integrate the visible taskbar UI.
