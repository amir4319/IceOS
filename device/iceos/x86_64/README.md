# IceOS x86_64 development product

This is the first registered IceOS product configuration for AOSP source-build
validation. It inherits the upstream `aosp_x86_64` product and packages the
IceOS app modules staged under `vendor/iceos/apps`.

## Build target

`iceos_x86_64-userdebug`

The inherited AOSP product is explicitly intended for the generic x86_64
emulator/GSI environment. This configuration is for early application and
framework integration only. It does **not** provide a bare-metal PC kernel,
ThinkPad T530 drivers, UEFI/Legacy boot support, an installer, or a bootable
T530 image.

## Stage into an AOSP tree

From this repository:

`bash build/stage_apps_into_aosp.sh --aosp-root /path/to/aosp`

The staging script copies this product directory into
`device/iceos/x86_64`, copies the eight application modules into
`vendor/iceos/apps`, and generates the application package makefile. It also stages the desktop resource overlay and the standard AOSP freeform-window feature declaration.

Then run the build helper from this repository with `AOSP_WORKSPACE` set to
the same AOSP tree.
