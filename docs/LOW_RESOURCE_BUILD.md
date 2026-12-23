# Low-resource IceOS build path

## Why this path exists

The full Android 17 AOSP build is not realistic on the project's currently available
4 GB machine. The documented AOSP host requirements are far beyond that machine,
and no paid build server is available.

The repository therefore has a second, deliberately limited build lane:
GitHub Actions compiles the eight standalone IceOS Java application modules into
debug APKs using the Android SDK and Gradle. This does **not** compile AOSP,
does not create a bootable ISO, and does not build the Launcher3 Quickstep taskbar integration or privileged desktop features.

## Run it

1. Open the repository's **Actions** tab.
2. Select **IceOS App APK Build**.
3. Choose **Run workflow** on the main branch.
4. When the run completes successfully, open the run and download the
   `IceOS-Apps-debug-<commit>` artifact.

The workflow also runs automatically when files under `apps/` change on main
or in a pull request.

## What the APKs are

The artifact contains debug-signed APKs for IceHome, IceExplorer, IceSettings,
IceDock, IceControlCenter, IceNotes, IcePDF, and IceWindow. They target Android
API 28 behavior while declaring API 29 as their minimum platform, matching the
current source manifests. They are intended for development/testing, not as a
production-signed system image.

Install the APKs on a compatible Android 10+ x86_64 environment for application
testing. Some desktop/system capabilities require platform integration and will
not become available merely by installing these APKs.

## Next image milestone

After the APK lane is green, add a separate reproducible image-packaging workflow
that accepts a legally redistributable Android-x86-compatible base image or a
user-provided base image, verifies its checksum, and adds the IceOS APK bundle.
That image will initially be a customized Android distribution, not a pure
AOSP build. ThinkPad T530 boot, graphics, Wi-Fi, suspend, and installer safety
must be tested separately before calling it supported.

## First successful APK build

Verified on 2026-12-23:
- Workflow: [IceOS App APK Build](https://github.com/amir4319/IceOS/actions/runs/51213278949)
- Source commit: `671bd8457a3970b9b4f14c69b1a040c0c0c7b7c8`
- Result: success; all eight debug APKs were collected and uploaded as artifact `IceOS-Apps-debug-671bd8457a3970b9b4f14c69b1a040c0c0c7b7c8`.
- The downloaded ZIP was inspected: each APK contains an Android manifest, DEX bytecode, resources table, and debug signature metadata.

This validates compilation and packaging only. No app installation/runtime test, AOSP build, ISO build, or ThinkPad hardware test has been completed.
