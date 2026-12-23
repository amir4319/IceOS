# IceDock

Configurable IceOS shortcut bar prototype.

- Lists launchable apps installed on the device.
- Lets the user add installed apps to the dock.
- Saves pinned package names between launches.
- Includes IceHome, IceExplorer, IceSettings and IceWindow in the initial default shortcut set.
- Launches a pinned app with one tap.
- Supports Alt+1 through Alt+9 to launch the corresponding pinned shortcut in saved order.
- Supports Alt+A to open the installed-app picker.
- Supports Alt+1 through Alt+9 to launch the corresponding pinned shortcut in saved order.
- Supports Alt+A to open the installed-app picker.
- Long-press a shortcut to remove it after confirmation.
- Uses a horizontally scrollable, compact desktop-style layout.

The current implementation is a standalone activity. It is not a persistent system overlay, taskbar service, or Android recent-tasks switcher. Those require additional platform integration and target-device testing. No app is installed or removed by pinning/unpinning; only the shortcut list changes.
