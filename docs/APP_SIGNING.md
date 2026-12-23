# IceOS application installation and signing

## Production AOSP product

The eight IceOS applications are ordinary, non-privileged Soong `android_app` modules:

- IceHome
- IceExplorer
- IceSettings
- IceDock
- IceControlCenter
- IceNotes
- IcePDF
- IceWindow

Each module declares `certificate: "platform"`, `privileged: false`, and `platform_apis: true`. The AOSP staging helper copies the modules under `vendor/iceos/apps`, registers that Soong namespace, and adds all eight modules to `PRODUCT_PACKAGES` through the generated `vendor/iceos/products/iceos_apps.mk`. The IceOS product inherits that makefile.

The CI contract test checks every module's manifest package ID and Soong signing properties, the exact ordered module list, and the product registration link. This is a source-level guard; only a successful Soong build can confirm the actual APKs produced by the selected AOSP tree.

## Signature-protected dock provider

IceDock declares `com.iceos.permission.READ_DOCK_STATE` with `protectionLevel="signature"`. Its exported provider requires that permission for both reads and writes. IceHome requests the same permission. The Launcher3 Quickstep integration adds the read permission to Quickstep and requires its Soong app module to use the platform certificate. This keeps access tied to apps signed with the same platform key rather than making the provider generally readable.

The production build path integrates the pin client into Launcher3 Quickstep's existing taskbar. The older SystemUI CoreStartable/view experiment is not wired into the production pipeline; it is not attached to a system window and must not become a second taskbar.

## Preview APKs are not production system APKs

`build/build_preview_apks.sh` creates installable preview APKs signed with a temporary debug key. `build/verify_preview_apks.py` checks the expected package identities, compiled manifest and DEX presence, ZIP integrity, signature validity, a shared signer across all eight preview APKs, and the SHA-256 manifest.

These preview APKs are for app-level testing only. Their temporary debug certificate is not the AOSP platform certificate and they are not the APKs that the production IceOS image will contain.

## What remains unverified

- The full BlissOS/AOSP source tree has not yet been built with the IceOS product.
- The resulting platform-signed APKs have not yet been inspected from a real product output directory.
- Launcher3 Quickstep has not yet passed a full Soong build or runtime test in a booted IceOS image.
- No bootable IceOS ISO is currently claimed.

The full-image pipeline stages the modules and Launcher3 integration, runs `lunch iceos_x86_64-userdebug`, builds `iso_img`, validates the resulting ISO structure, and records its SHA-256. A successful build and structural validation still need QEMU boot testing and physical-PC validation.
