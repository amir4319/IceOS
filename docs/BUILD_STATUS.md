# IceOS build status

## Completed repository preparation
- AOSP source initialization/download helper.
- Linux build-host preflight script.
- Generic x86_64 PC hardware inventory script with a test that checks serial/MAC filtering.
- CI checks for required files and shell syntax.
- Reproducible AOSP x86_64 prototype build command.

## Current milestone: source-build preparation
The build scripts now initialize the BlissOS `xylobium-x86` manifest and stage IceOS modules into a product layered on `device/generic/x86_64_tablet`. This upstream PC tree includes x86 kernel, firmware, Mesa/DRM, and PC device integrations. The full IceOS build and bootable image have not yet been validated. The upstream BlissOS project currently reports that public image publishing is paused while its new-tree builders, storage, mirrors, documentation, and testing are completed; therefore an upstream ISO target or release date must not be assumed.

## Taskbar integration progress

Android 17's persistent desktop taskbar is implemented in Launcher3 Quickstep, not as a standalone SystemUI dock. The current product direction is to extend the existing Launcher3 taskbar and preserve its display lifecycle, recent/running-task behavior, and window attachment.

- IceDock remains the user-facing pinned-app editor and exposes ordered pins through a signature-protected read-only provider.
- The standalone IceDock activity is not a persistent system taskbar.
- The earlier SystemUI CoreStartable/view implementation is experimental scaffolding only and is explicitly superseded; it must not be wired as a second visible taskbar.
- The branch-specific integration plan is in [LAUNCHER3_TASKBAR_INTEGRATION.md](LAUNCHER3_TASKBAR_INTEGRATION.md).
- The read-only AOSP inspector now searches Launcher3 taskbar and display-lifecycle sources alongside SystemUI, Shell, task organizer, and framework configuration.

**Not yet complete:** no Launcher3 patch has been applied to a full Android 17 checkout; no Launcher3 Quickstep Soong build or physical-PC boot test has been performed. No IceOS PC image or bootable installer has been produced.

## Required before a general-PC release
1. Complete a full build from the selected BlissOS PC manifest and record `repo manifest -r`.
2. Resolve Soong/product conflicts introduced by IceOS overlays and app modules.
3. Produce a live UEFI image and validate its boot chain.
4. Collect anonymized hardware inventories from multiple Intel- and AMD-based PCs.
5. Test graphics acceleration, storage, USB, keyboard, touchpad, audio, Wi-Fi, Bluetooth, suspend/resume, and external displays on each device.
6. Publish only per-component results supported by real test evidence.
7. Only then package a non-destructive installer.

## Build resource requirements and guard

The selected BlissOS PC source tree recommends a 64-bit x86_64 Linux workstation with at least 64 GB RAM and roughly 500 GB or more of fast free storage for checkout and build output. Its current build documentation also requires Rust installed through rustup, including `cargo-ndk`, `bindgen`, `cbindgen`, and the `x86_64-linux-android` and `i686-linux-android` standard-library targets used by Mesa. This is a conservative planning guard for this larger PC tree, not a requirement for running the finished OS. See the [BlissOS PC build instructions](https://github.com/BlissOS/platform_manifest/tree/xylobium-x86).

`build/host_preflight.sh` reports host resources and required build tools. Its `--strict` mode returns a blocking error when architecture, RAM, free disk space, required tools, or Rust Android targets are missing. The unified pipeline, direct build helper, and explicit source-sync path invoke strict preflight before expensive work. This prevents accidental full sync/build attempts on low-resource machines. A report-only invocation remains available without `--strict`.

The current GitHub Actions workflow performs repository and application/bridge validation only; it does not compile AOSP. It now compiles the eight app modules and the Launcher3-side IceDock bridge against Android SDK APIs (using narrow Launcher3 API stubs for platform-only types), tests the generic PC hardware inventory script, and verifies that serial numbers and MAC addresses are not included. AOSP sync/build should be run only on a suitable dedicated Linux workstation. Android 17's build process also documents read-only source-tree behavior; platform build changes must follow the branch's documented source-tree write rules.

## Safety
No script in this repository formats disks, changes partitions, installs a bootloader or modifies Windows.


## Application source prototypes

The repository now includes source-level prototypes for:
- IceHome: launcher-style workspace.
- IceExplorer: user-selected file and folder access.
- IceSettings: Android settings dashboard.
- IceDock: configurable app shortcut bar with saved pins; still a standalone activity, not a persistent system taskbar.
- IceControlCenter: quick links to Android system settings.
- IceNotes: touch/stylus sketch canvas with PNG export.
- IcePDF: PDF page viewer with freehand markup and annotated-page PNG export.
- IceWindow: installed-app launcher with normal and adjacent-window launch requests.

These are not yet included in a product image, compiled against the AOSP tree, installed, or tested across physical PC hardware. See [APPS.md](APPS.md) for implemented scope and remaining work.


## AOSP application staging

CI now compiles the Java source of all eight app modules against the Android 35 SDK. This verifies Java/API compilation at the SDK level, but does not replace a Soong build inside AOSP.

A staging helper copies the eight Java app modules into `vendor/iceos/apps` inside the initialized generic PC source tree and generates a `PRODUCT_PACKAGES` makefile snippet. The IceOS product inherits the upstream PC device and adds its own desktop overlay and feature declaration without modifying upstream product files. The selected PC manifest includes Android 17-based platform sources plus the Android-x86 device, kernel, Mesa, and boot integration. The staging helper is covered by a temporary-tree integration test, but it has not yet been run against a complete initialized AOSP source tree.


## Registered x86_64 development product

The repository now contains `device/iceos/x86_64/AndroidProducts.mk` and `iceos_x86_64.mk`. The staging helper copies this product into the AOSP tree and the build helper selects `iceos_x86_64-userdebug`. The product now includes a framework resource overlay enabling AOSP multi-window/desktop-windowing settings and the standard freeform-window feature XML. This enables early product-level integration of IceOS applications on the upstream generic x86_64 PC device configuration only. It is a PC-oriented device configuration, but still needs a full build and real-hardware validation.


## Unified build pipeline

`build/iceos.sh` now orchestrates host preflight, optional AOSP synchronization, application/product staging, the `iceos_x86_64-userdebug` build, output validation, and build-manifest recording. A source sync is opt-in via `--sync` because it is a large download. The pipeline has not been run against a complete BlissOS/Android-x86 PC source tree in this environment.

## IceDock taskbar state bridge

IceDock now includes a read-only `DockStateProvider` that exposes the ordered pinned package names through `content://com.iceos.dock.provider/pins`. Access requires the signature-level `com.iceos.permission.READ_DOCK_STATE` permission, intended for a future SystemUI consumer signed with the platform certificate. The provider shares the existing private preference keys with the IceDock activity and rejects insert, update, and delete operations. When the activity resumes, it prunes unavailable launcher shortcuts while preserving order and notifies observers only when the list actually changes. CI compiles this provider and checks its manifest/security contract; the AOSP staging integration test verifies that its source is copied into the vendor app tree.

The read-only pin provider remains the data contract. A Launcher3-side repository observes ordered pins asynchronously and manages its observer lifecycle. `IceDockPinOrder` normalizes provider order, including colliding position values. `IceDockActivityResolver` resolves each pin against an explicit Android `UserHandle`, deterministically selects one launchable activity per package, and skips suspended or unavailable packages. `IceDockWorkspaceItemFactory` converts resolved activities into native `WorkspaceItemInfo` records and populates labels/icons through Launcher3's icon cache. `IceDockTaskbarPinController` performs package resolution and icon loading on `MODEL_EXECUTOR`, then delivers only the newest snapshot on the taskbar UI executor. The guarded integration script stages these classes and patches `TaskbarModelCallbacks` to place dock pins into otherwise-empty taskbar hotseat slots, preserving existing persisted entries and predictions. Existing entries are deduplicated only within the same Android user/profile, so personal and managed-profile instances of one package remain distinct. CI covers patcher safety/idempotence, asserts the profile-aware comparison, and compiles the bridge against Android SDK APIs plus narrow Launcher3 API stubs. The patch has not yet been applied to a complete AOSP checkout or validated by a full Soong/Quickstep build or booted PC image. The earlier SystemUI CoreStartable/view files are legacy experiment scaffolding and are not the product taskbar path. The current taskbar plan extends Launcher3 Quickstep's existing taskbar rather than creating a second window.

## Desktop platform source inspection

A read-only inspector is available at `build/inspect_aosp_desktop.sh`. After an AOSP checkout is initialized, run:

```bash
bash build/inspect_aosp_desktop.sh --aosp-root ~/iceos-aosp --output desktop-integration-report.md
```

It inventories Launcher3 taskbar and per-display lifecycle sources alongside SystemUI, Shell initialization, task organizer, desktop-mode controllers, and framework freeform configuration. Its fixture test verifies report generation against a small temporary source tree. No real AOSP checkout has been inspected yet, so the exact branch-specific integration APIs and platform patch plan remain unverified. A matching symbol in the report is only a navigation hint, not proof of API stability or runtime support.


## Product image validation

The product-output validator rejects missing, empty, symlinked, and unrecognized `system.img` artifacts. Android sparse images receive a structural chunk-layout check without expanding the image. Raw ext2/ext3/ext4 images are identified by file type; an optional consistency pass can be enabled with `ICEOS_CHECK_EXT_FS=1`, which invokes `e2fsck -f -n` in read-only mode. The filesystem check is opt-in because it can take time on large images. Neither check proves Android partition correctness or bootability.

## Latest repository validation

Verified on 2026-12-23:
- CI run: [IceOS CI](https://github.com/amir4319/IceOS/actions/runs/51215103741)
- Commit: `02bc5cfafbdf5c5c30684cb6ca806154d5810d19`
- Result: success. Android SDK compilation included the eight app sources, the Launcher3-side pin repository, and the retained experimental SystemUI classes.
- The Launcher3 integration helper fixture test passed, including manifest permission insertion, repeat-run idempotence, and rejection of an unsupported source layout.
- AOSP staging, desktop source-inspector, and other repository helper tests passed.

This validates repository scripts and Java compilation against Android SDK APIs only. It does not validate a full Launcher3 Soong build, a booted IceOS PC image, or compatibility on physical computers.



## AOSP build and PC ISO pipeline

The exact xylobium-x86 ISO chain has now been inspected: the pinned manifest includes `Ananda-Aropa/bootable_aaropa` at `bootable/aaropa`. Its `Android.mk` defines the `iso_img` target and constructs the hybrid BIOS/UEFI ISO using the upstream GRUB/EFI boot assets. IceOS now has `build/build_pc_iso.sh`, which stages the product, fetches the Ananda-Aropa installer assets, applies guarded local IceOS media labels, runs `lunch iceos_x86_64-userdebug` and `m iso_img`, then validates and hashes the resulting ISO.

The ISO validator checks the ISO9660 format and requires BIOS and UEFI labels on actual `El Torito boot img` report records; unrelated summary text mentioning those architectures is not accepted. This matches the inspected upstream recipe's boot-entry structure, but it does not claim that the ISO boots. The build pipeline now records a timestamp marker immediately before `iso_img` and accepts only one non-empty ISO newer than that marker, preventing a stale ISO from a previous build from being published as the current result. The marker is kept outside the product-output directory so output cleanup cannot silently erase it.

The pipeline and its argument guards pass GitHub Actions CI. Latest verified run: [IceOS CI](https://github.com/amir4319/IceOS/actions/runs/51272105798), commit `8cf55cb458618aae005ecf501c6c2e3549b54fb7` (success). The documentation-only follow-up is also being checked by CI.

**Actual build blocker:** GitHub-hosted CI reported 15 GiB RAM and 86 GiB free disk, below the strict 64 GiB RAM / 500 GiB free-disk guard. The user's previously reported Windows PC has 4 GiB RAM. No connected capable Linux host or paid cloud machine is available in this session. Therefore full source sync, AOSP compilation, ISO generation, QEMU boot, and physical-PC testing have not yet run. No ISO artifact is claimed.


## Constrained 16 GB build profile

A separate best-effort `16gb` profile is available for x86_64 Linux hosts with at least 12 GiB RAM visible to Linux, 24 GiB swap, and the same 500 GiB free-disk guard. It defaults to one parallel AOSP build job and two source-sync jobs. The original 64 GiB standard profile remains the default. The constrained profile is not a guarantee: heavy swapping can make builds extremely slow and the build can still fail from memory pressure or upstream issues. See [BUILD_16GB.md](BUILD_16GB.md) for setup and commands. The profile only changes host checks and parallelism; it does not reduce AOSP source requirements or convert IceOS into an Android recovery-flashable ZIP.

## Generic-PC hardware integration layer

The x86_64 product now packages a vendor init service and a read-only hardware inventory executable through Soong. After Android boot completion it records a privacy-filtered inventory under `/data/vendor/iceos/hardware/summary.txt`; the product also installs a machine-readable compatibility policy. A candidate Zenith kernel capability fragment and a post-build kernel-config validator are included. The fragment is deliberately not forced over the upstream BlissOS defconfig because the exact kernel configuration merge hook has not yet been verified. CI exercises the inventory against a synthetic sysfs fixture, validates policy JSON, and checks that required kernel capabilities are detected. This remains source-level integration: full Soong/kernel build, init/SELinux runtime validation, ISO boot, and physical PC tests are still outstanding. See [HARDWARE_INTEGRATION.md](HARDWARE_INTEGRATION.md).
