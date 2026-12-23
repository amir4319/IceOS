# Building IceOS on a 16 GB x86_64 PC

## Supported host profile

The default build guard remains the conservative 64 GiB RAM profile. A separate
best-effort profile is available for a nominal 16 GB computer:

- 64-bit x86_64 Linux host (not the Android 17 installation itself).
- At least 14 GiB physical memory visible to Linux.
- At least 24 GiB configured swap.
- At least 500 GiB free disk space on the source/build filesystem.
- All normal BlissOS PC build dependencies, including the Rust Android targets.

The 16 GB profile uses one parallel build job by default to reduce peak memory
pressure. This can make compilation extremely slow. Swap is not a substitute
for RAM: the build can still be killed by the kernel, fail due to disk pressure,
or encounter upstream toolchain/product errors. This profile is experimental
and does not promise that the complete Android 17 source tree will build on
every 16 GB computer.

## Configure swap safely

Use a Linux swap partition or a dedicated swap file on a filesystem that
supports it. Creating or resizing partitions is not part of IceOS setup.
Before creating a swap file, check free disk space and consult the Linux
distribution's official documentation. Do not place the source tree or swap
file on a removable drive with unreliable connectivity.

Verify after setup:

```bash
free -h
swapon --show
df -h "$HOME"
```

## Run the constrained build

From the IceOS repository on the Linux host:

```bash
export ICEOS_BUILD_PROFILE=16gb
export AOSP_WORKSPACE="$HOME/iceos-aosp"
export BUILD_JOBS=1

# Initialize and download the large PC source tree:
bash build/fetch_aosp.sh --sync

# Build Android 17-based IceOS and its PC ISO:
bash build/iceos.sh
bash build/build_pc_iso.sh
```

The source sync is a large download. The full pipeline requires the free-space
and dependency checks to pass before starting. If the build is interrupted,
rerun the same command; do not delete the source tree or output directory
without first checking whether useful build artifacts can be reused.

## Installation model

IceOS targets generic x86_64 PCs and is delivered as a bootable PC ISO, not as
an Android recovery ZIP or a package that can be flashed from the running
Android 17 desktop. Booting the ISO in a live/test environment is the first
validation step. Installing it may replace or repartition the selected target
disk; back up important data and do not proceed until the installer behavior
has been reviewed. The current build scripts themselves do not partition or
write to attached disks.

A successful compilation and ISO9660/El Torito structural check do not prove
that the ISO boots on the user's hardware. Test UEFI and, where supported,
legacy BIOS boot in a virtual machine and on the target PC before treating it
as an installable release.

## Resource report

Run the following to inspect the host without starting a build:

```bash
ICEOS_BUILD_PROFILE=16gb bash build/host_preflight.sh --profile 16gb --path "$HOME"
```

## Windows 11 using WSL2

A Windows 11 machine can provide the Linux userspace through WSL2, but this
is a best-effort development route, not a validated full-build host. WSL2's
virtual disk must have enough room on the Windows drive, and the AOSP tree
must live in the Linux filesystem (for example, under `/home`), not under
`/mnt/c`. Building from the Windows-mounted filesystem is substantially
slower and can cause filesystem/tooling problems.

In an elevated PowerShell window, install or update WSL2:

```powershell
wsl --install -d Ubuntu-24.04
wsl --update
wsl --set-default-version 2
```

Restart Windows if requested, launch Ubuntu 24.04, and finish its first-run
username/password setup. Then close Ubuntu and create or edit
`%UserProfile%\\.wslconfig` in Windows with:

```ini
[wsl2]
memory=12GB
processors=2
swap=24GB
```

This reserves a practical memory ceiling for WSL2 while leaving some RAM for
Windows. Close memory-heavy Windows applications before a build. Apply the
settings from PowerShell:

```powershell
wsl --shutdown
wsl -d Ubuntu-24.04
```

Inside Ubuntu, verify the resources and filesystem location:

```bash
free -h
swapon --show
df -h "$HOME"
pwd
```

Keep the IceOS repository and AOSP workspace under the Linux home directory,
not on `/mnt/c`. The Windows drive backing WSL2 must have at least 500 GiB
free for the current project guard; the WSL virtual disk grows as data is
written. Do not start source synchronization unless this space is genuinely
available.

Install the Linux dependencies required by the current BlissOS manifest and
IceOS scripts, including Git, Git LFS, Repo, the C/C++ build toolchain,
Python, and the required Rust toolchain/Android targets. Then clone IceOS
inside Ubuntu and follow the constrained build commands above. If WSL2 cannot
expose at least 12 GiB RAM and 24 GiB swap, the preflight will stop the build.

WSL2 may be slower or less reliable than native Ubuntu for a build of this
size. If it encounters kernel, memory, or filesystem limitations, use a
native x86_64 Ubuntu installation on a separate disk rather than deleting
Windows or repartitioning the system drive without a verified backup.
