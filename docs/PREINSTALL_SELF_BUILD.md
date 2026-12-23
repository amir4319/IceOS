# IceOS pre-install self-building package

## Intended behavior

IceOS is built **before it is installed**. The pre-install builder runs in a temporary Linux x86_64 live environment (or a suitable Linux workstation), checks capacity, downloads the IceOS source and the pinned BlissOS generic-PC Android source, stages the IceOS product/apps/hardware integration, runs the Soong product build (including the selected Zenith kernel build), creates a BIOS/UEFI bootable ISO, validates its structure, and optionally runs QEMU smoke tests.

The installed IceOS image is not expected to compile itself after installation. Compilation happens in the temporary builder environment, before the user boots the resulting ISO for installation.

## Run

From a Linux x86_64 terminal, with the IceOS repository checked out:

```bash
bash installer/iceos-preinstall-build.sh --profile 16gb
```

For a stronger host:

```bash
bash installer/iceos-preinstall-build.sh --profile standard
```

To select a separate workspace/output location:

```bash
bash installer/iceos-preinstall-build.sh --profile 16gb --workspace /mnt/large-disk/iceos-build --output /mnt/large-disk/iceos-output
```

The script defaults to the constrained best-effort profile (12 GiB visible physical RAM + 24 GiB swap, 500 GiB free disk, one build job). The standard profile requires 64 GiB physical RAM and 500 GiB free disk. These are repository guardrails, not a guarantee of build success. Swap is not equivalent to physical RAM. A 4 GiB machine cannot meet the current full AOSP build guard.

The build host must already have the required toolchain, including Git, Git LFS, repo, Rust/rustup and Android Rust targets, cargo-ndk, bindgen, cbindgen, xorriso, file, and the dependencies required by the pinned BlissOS manifest. The script checks required commands and refuses to start the large source sync when preflight fails; it does not silently install packages or alter the host.

## Output and installation boundary

The resulting ISO and SHA-256 file are placed in the output directory. QEMU tests are enabled by default and can be skipped with `--skip-qemu`; structural ISO validation is never skipped.

**The builder never installs the OS and never writes to a physical disk.** It does not partition, format, or select a target disk. After reviewing the checksum, the user must manually write the ISO to a USB using a trusted imaging tool, boot it, and select the intended installation target in the installer.

## Important limits

- This is a self-building *pre-install package*, not a small offline bundle containing all AOSP source. The large Android source tree is synchronized on demand.
- It requires a capable Linux build environment; booting Linux from USB does not increase physical RAM or storage.
- BIOS/UEFI ISO structure checks and a QEMU process smoke test do not certify successful Android userspace startup or universal PC compatibility.
- The script pins the IceOS source checkout to the builder branch while the change is under review. After the pull request is merged, update `ICEOS_SOURCE_REF` default to `main` in the script.
