# IceOS generic x86_64 PC product

This product is built on the **BlissOS / Android-x86 generic PC device tree**, not the AOSP emulator-only product.

## Upstream PC platform

The pinned source strategy uses the BlissOS `xylobium-x86` manifest. Its manifest includes:
- `device/generic/x86_64_tablet`: generic x86_64 PC device configuration
- `kernel/x86/common`, `kernel/x86/surface`, and `kernel/x86/zenith`: PC kernel source trees
- Android-x86 boot, firmware, Mesa, DRM, audio, and input components

IceOS inherits `bliss_x86_64_tablet.mk` and layers its own product identity, desktop overlays, and applications on top. The upstream board configuration selects the PC kernel, Mesa GPU drivers, ALSA audio, and generic wireless stack. Actual component support still depends on the hardware and test results.

## CPU compatibility

The upstream PC board configuration targets the Sandy Bridge CPU architecture and the current BlissOS compatibility guidance specifies x86_64-v2. Very old 64-bit CPUs without the required instruction features may not boot. Do not claim compatibility with every x86_64 processor.

## Build target

`iceos_x86_64-userdebug`

The product output directory is `out/target/product/x86_64_tablet`. It is intended for UEFI PC live-image development; boot and installer generation still require successful full-tree builds and hardware validation.

## Stage into the PC source tree

Initialize the upstream PC manifest with `build/fetch_aosp.sh`, then run:

`bash build/stage_apps_into_aosp.sh --aosp-root /path/to/pc-source`

The staging script refuses to install the IceOS product into an emulator-only AOSP checkout that lacks the generic PC device tree.
