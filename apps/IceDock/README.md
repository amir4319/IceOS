# IceDock

Configurable IceOS shortcut bar prototype.

- Lists launchable apps installed on the device.
- Lets the user add installed apps to the dock.
- Saves pinned package names between launches.
- Includes IceHome, IceExplorer, IceSettings and IceWindow in the initial default shortcut set.
- Launches a pinned app with one tap.
- Supports Alt+1 through Alt+9 to launch the corresponding pinned shortcut in saved order.
- Supports Alt+A to open the installed-app picker.
- Long-press a shortcut to move it left/right or remove it from the dock.
- Limits the dock to nine shortcuts, matching the Alt+1 through Alt+9 keyboard shortcuts.
- Shows each installed package only once in the app picker, even if it exposes multiple launcher activities.
- Uses a shared `DockPinList` model for ordered parsing, serialization, movement, removal, and capacity checks in both the activity and provider.
- Restored preferences are normalized and capped at nine entries; duplicate and blank package names are discarded.
- Uses a horizontally scrollable, compact desktop-style layout.

The current implementation is a standalone activity. It is not a persistent system overlay, taskbar service, or Android recent-tasks switcher. Those require additional platform integration and target-device testing. No app is installed or removed by pinning/unpinning; only the shortcut list changes.


## Platform taskbar state bridge

- `DockStateProvider` exposes the ordered pinned package list at `content://com.iceos.dock.provider/pins`.
- The provider is read-only and requires the signature-level permission `com.iceos.permission.READ_DOCK_STATE`; the Launcher3 Quickstep consumer must be signed with the same platform certificate.
- Rows contain only `package_name` and `position`. The provider does not expose app data, launch arbitrary activities, or accept writes.
- Query cursors register the pins URI for change notifications; the IceDock activity notifies observers whenever the pinned list changes, so the Launcher3 Quickstep host can refresh without polling.
- When IceDock returns to the foreground, it removes shortcuts whose launcher app is no longer installed/available, preserves the remaining order, and emits a change notification only if the list changed.
- This is a data bridge only. It does not create a persistent taskbar or provide running-task control; those remain platform-side AOSP work.
- IceDock is built with the AOSP platform certificate in `Android.bp`. The Launcher3 consumer must be built with a certificate compatible with the signature permission; CI checks the provider declaration, read-only operations, URI/schema contract, and IceDock signing configuration. Java unit tests cover pin ordering, duplicate handling, movement boundaries, serialization, and the nine-entry cap.
