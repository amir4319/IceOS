# IceHome launcher prototype

IceHome is the first native Android application module in the IceOS repository. It provides a minimal desktop-style HOME activity with a clock/date header, workspace tiles, and a dock.

## Module

- Android package: `com.iceos.home`
- AOSP build module: `IceHome`
- Entry point: HOME/DEFAULT activity
- Source: `apps/IceHome/src/com/iceos/home/MainActivity.java`

## Current behavior

- Renders a desktop-inspired home surface.
- Lists installed launcher apps in an alphabetically sorted app drawer.
- Offers persistent two-column and three-column workspace layouts.
- Offers four saved desktop wallpaper color themes.
- Shows the device-local time and date.
- Opens IceSettings from the Settings tile, with Android Settings as fallback.
- Opens IceExplorer from Files, with the system document picker as fallback.
- Opens IceNotes, IcePDF, and IceWindow from their workspace tiles when installed.
- Provides Ctrl+Alt+W as a keyboard shortcut to IceWindow.
- Opens Android display settings and the installed-app settings page from the corresponding tiles.
- Stops its periodic clock refresh while the launcher is paused.
- Reads the ordered pinned-app list from IceDock's signature-protected provider, updates the home dock when pins change, and opens the IceDock manager from the dock's add control.
- Offers normal or adjacent launch for dock shortcuts; falls back to the built-in shortcut set when the provider is unavailable.

## AOSP integration

The module is declared with `Android.bp`. Once a real IceOS product configuration exists, add `IceHome` to that product's `PRODUCT_PACKAGES` and build it with the selected AOSP product.

This is an initial launcher prototype, not a complete HarmonyOS recreation, not yet integrated into a device product, and not hardware-tested on the ThinkPad T530.
