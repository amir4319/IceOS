# IceHome launcher prototype

IceHome is the first native Android application module in the IceOS repository. It provides a minimal desktop-style HOME activity with a clock/date header, workspace tiles, and a dock.

## Module

- Android package: `com.iceos.home`
- AOSP build module: `IceHome`
- Entry point: HOME/DEFAULT activity
- Source: `apps/IceHome/src/com/iceos/home/MainActivity.java`

## Current behavior

- Renders a desktop-inspired home surface.
- Shows the device-local time and date.
- Opens Android Settings from Settings and Display tiles.
- Opens the system document picker from Files.
- Other tiles are visual placeholders and do not yet launch implemented apps.

## AOSP integration

The module is declared with `Android.bp`. Once a real IceOS product configuration exists, add `IceHome` to that product's `PRODUCT_PACKAGES` and build it with the selected AOSP product.

This is an initial launcher prototype, not a complete HarmonyOS recreation, not yet integrated into a device product, and not hardware-tested on the ThinkPad T530.
