# IceSettings

IceSettings is an AOSP Java prototype for an IceOS-styled settings hub.

## Implemented
- Desktop-friendly grouped settings dashboard.
- Links to Android system settings for Wi-Fi, Bluetooth, display, sound, storage, apps, and security.
- Graceful handling when a system settings activity is unavailable.

## Limitations
- This is a launcher/dashboard, not a replacement for Android Settings or hardware services.
- IceOS-specific display profiles, desktop mode, input mapping, power profiles, drivers, and update controls remain future work.
- It has not yet been compiled against AOSP or tested on the ThinkPad T530.
- Add `IceSettings` to `PRODUCT_PACKAGES` only after a real IceOS product configuration exists.
