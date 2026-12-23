# IceDock native integration boundary

The Harmony-tablet-inspired dock is implemented as a native Android view in
`platform/systemui/IceDockTaskbarView.java`. It is not a browser widget.

## What is implemented

- Floating translucent capsule styling, rounded app tiles and larger icons.
- App pin ordering supplied by the existing IceDock provider bridge.
- Launch of pinned apps through normal package launch intents.
- Pointer hover and keyboard-focus scale/lift feedback.
- Horizontal scrolling when the dock contains more shortcuts than fit.

## What is not yet integrated

The current repository does not include the exact Android 17 PC SystemUI desktop
window host source that owns the bottom taskbar region. The existing
`IceDockCoreStartable` observes pin data and maintains a view model, but it does
not attach the view to a display. The view must be attached by that host; creating
a separate unmanaged overlay would cause incorrect z-order, insets, multi-display,
and lifecycle behavior.

The host integration must provide:
- centered bottom-edge placement above the navigation/display inset;
- live status items (network, audio, battery and clock) using Android services;
- running-task indicators and task switching using the selected branch's Shell APIs;
- reveal/hide behavior, display changes, keyboard navigation and teardown.

## Validation

The dedicated GitHub Actions check compiles the view against Android SDK API 35.
This checks Java/API syntax only. It is not a substitute for compiling the full
SystemUI target against the exact Android 17 source tree or boot-testing an ISO.
