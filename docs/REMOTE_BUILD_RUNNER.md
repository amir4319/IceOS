# Dedicated remote Linux builder

IceOS has a manual GitHub Actions workflow at `.github/workflows/remote-pc-iso.yml`. It is intentionally **not** attached to push or pull-request events. It only targets a dedicated self-hosted Linux x86_64 runner labelled:

`self-hosted`, `linux`, `x64`, `iceos-aosp-builder`

No runner is provisioned by this repository. A repository administrator must separately prepare and register a trusted runner before the workflow can start. Do not add a GitHub runner registration token, personal access token, SSH key, or password to the repository.

## Host requirements

Use a dedicated, disposable or tightly isolated Linux x86_64 machine. Do not register a personal workstation containing private data or a machine that runs untrusted workloads.

The strict preflight profiles are:

| Profile | Visible RAM | Swap | Free disk |
| --- | ---: | ---: | ---: |
| `standard` | 64 GiB minimum | Not required by guard | 500 GiB minimum |
| `16gb` | 12 GiB minimum | 24 GiB minimum | 500 GiB minimum |

The `16gb` profile is best-effort, may be extremely slow, and is not a guarantee of a successful build. The build host must be 64-bit x86_64.

Before registering the runner, provision the complete toolchain required by `build/host_preflight.sh`:

- Git, Git LFS, curl, Python 3, make, GCC and G++.
- Google's `repo` launcher.
- Rust installed with rustup, plus `cargo-ndk`, `bindgen`, and `cbindgen`.
- Rust targets `x86_64-linux-android` and `i686-linux-android`.
- `xorriso` and `file`.

Install the additional host packages required by the pinned BlissOS xylobium-x86 build instructions. The workflow deliberately does not run privileged package installation or change host configuration.

## Start a build

1. Confirm the runner is online and has the exact four labels listed above.
2. Open the repository's **Actions** tab.
3. Select **IceOS remote PC ISO build**.
4. Choose `standard` or `16gb` to match the actual host resources.
5. Start the workflow manually and monitor its logs.

The workflow checks out the exact IceOS commit, runs strict host preflight, synchronizes the pinned BlissOS PC manifest, runs the existing IceOS ISO build pipeline, records the resolved repo manifest and artifact hashes, and uploads the ISO plus evidence logs.

## What success means

A successful workflow means the source build completed and the ISO passed the repository's structural validation. It does **not** prove that the ISO boots in QEMU or on physical hardware. Boot testing and the hardware matrix remain separate release gates. The workflow does not partition or write to attached disks.

If no correctly labelled self-hosted runner is online, the job remains queued; GitHub-hosted runners are intentionally not used because their RAM and free disk are below the project's strict build requirements.
