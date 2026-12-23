# IceOS Harmony-style tablet dock

## Visual specification

The IceOS desktop dock follows the interaction language of modern tablet docks without copying HarmonyOS assets:

- A floating, horizontally centered capsule near the bottom edge.
- Translucent deep-blue glass surface, thin cool-white outline, rounded ends and soft elevation.
- Large app icons without permanent text labels, preserving more workspace area.
- Gentle scale-up and upward lift on pointer hover or keyboard focus.
- Horizontal scrolling when the pinned set exceeds the available width.
- App order comes from the existing signature-protected IceDock pin provider.

## Native implementation

`platform/systemui/IceDockTaskbarView.java` implements the reusable dock content view. It reads no private task state and only launches the pinned packages through their normal launch intents.

The SystemUI desktop host remains responsible for:

1. Centering the view horizontally and anchoring it above the bottom display inset.
2. Keeping the dock above desktop windows without covering app content unnecessarily.
3. Rendering the live system status tray separately at the lower-right (Wi-Fi, audio, battery and clock). These values must come from Android system services, not hard-coded UI labels.
4. Connecting running-task state to a future active-app indicator using the selected Android branch's supported Shell/Task APIs.
5. Handling hide/reveal behavior, display changes, keyboard navigation and teardown.

This separation is deliberate: the dock view must not create an unmanaged WindowManager overlay or fake system status.

## Validation boundary

The Java view change is source-level implementation only. It still needs compilation against the exact Android 17/SystemUI branch and runtime verification on a desktop-capable device. The existing app-preview APKs do not contain this SystemUI class and do not prove that the dock is integrated into a bootable image.
