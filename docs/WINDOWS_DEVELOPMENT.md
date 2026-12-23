# Windows 11 development and remote ISO build

## What Windows can do locally

IceOS development on Windows 11 does not require Ubuntu or WSL2 for these tasks:

- Edit Java, XML, shell, PowerShell, and documentation files.
- Review Git changes and commit/push source updates.
- Run the read-only PC hardware inventory:
  `powershell -NoProfile -ExecutionPolicy Bypass -File .\build\collect_pc_hardware_windows.ps1`
- Create a reproducible remote-build handoff manifest:
  `powershell -NoProfile -ExecutionPolicy Bypass -File .\build\create_remote_build_handoff.ps1`
- Run lightweight source checks and use GitHub Actions for repository validation.

These tasks do not compile the Android/BlissOS operating-system image.

## Remote full-build handoff

The handoff script writes `iceos-remote-build-handoff.json` with the exact Git commit, branch, product, build target, architecture, expected ISO name, host guidance, and safety flags. It does not upload source, connect to a server, transmit credentials, run a build, or touch local disks.

On a separate supported Linux build host, the operator should:

1. Clone the repository and check out the exact `source_commit` in the manifest.
2. Follow `docs/BUILD_16GB.md` and the current host preflight requirements. The normal planning baseline is 64 GiB RAM and 500 GiB free disk; the 16 GiB profile is best-effort and may fail.
3. Initialize/sync the pinned BlissOS PC source using `build/fetch_aosp.sh`.
4. Run source verification and the full build:
   `bash build/build_pc_iso.sh --workspace "$HOME/iceos-aosp"`
5. Preserve the build log, `repo manifest -r`, ISO SHA-256, and validation output as build artifacts.
6. Boot-test the ISO in a disposable QEMU virtual machine before any physical-device test. Physical tests must begin with live boot; do not install or repartition automatically.

## Important boundaries

- A handoff manifest is metadata, not a build job or an ISO.
- GitHub Actions currently validates the project scaffold, Java sources, scripts, metadata, and the Windows inventory script. It does not fetch/build the full AOSP tree or certify a bootable ISO.
- Never put access tokens, passwords, private keys, or personal device identifiers in the handoff manifest.
- A clean working tree is strongly preferred. If the script reports uncommitted changes, commit and push them before asking a remote builder to use the commit.
- No build host is provisioned by this workflow. A remote host must be separately available and authorized.
