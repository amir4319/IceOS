# Windows base-image IceOS application layer

This is the practical low-resource route for Windows: compile the eight IceOS Java app previews locally with an installed Android SDK, then install them as ordinary user apps onto an already-booted compatible Android-x86/BlissOS base through ADB.

## Requirements
- Windows 10/11 x64
- JDK providing javac, keytool and jar
- Android SDK platform android-35
- Android SDK build-tools (the script selects the newest installed version)
- Android SDK Platform-Tools (adb) for installation
- PowerShell 5.1 or later

## Build locally
Run from the repository root in PowerShell:

    $env:ANDROID_SDK_ROOT = 'C:\Android\Sdk'
    powershell -ExecutionPolicy Bypass -File .\build\build_iceos_windows_layer.ps1

Output: out\iceos-windows-layer. A temporary debug signing key is generated and deleted; rebuilds therefore use a different debug signature. This is not a release signing process.

## Install on a running base OS
Boot a compatible x86_64 Android base OS, enable ADB debugging if supported, connect and authorize this PC. Then run:

    adb devices
    powershell -ExecutionPolicy Bypass -File .\build\install_iceos_windows_layer.ps1

For network ADB, run adb connect HOST:PORT first. Install only on a device you own or are authorized to administer.

## Scope and limitations
- Compiles and signs eight IceOS app prototypes locally on Windows.
- Installs them as ordinary user apps through Android's package manager.
- Does not require Ubuntu, WSL2, a full AOSP checkout, or a full AOSP build host.
- Does not modify system partitions, bootloader, kernel, firmware, or privileged permissions.
- Does not create a bootable IceOS ISO or a fully integrated IceOS system image.
- Does not certify compatibility with every PC; the base OS determines hardware support.

The full AOSP/Soong product and kernel build remains a separate, higher-resource milestone. This application-layer package is a practical development route, not a complete OS falsely presented as one.