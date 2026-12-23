# Experimental derivative ISO (base-image route)

This route is a constrained alternative to compiling all of AOSP. It takes an existing, bootable x86_64 ISO supplied by the operator and adds an IceOS payload directory at the ISO root as `/ICEOS`.

## Create a derivative ISO

Install `xorriso`, `file`, and `realpath` on a Linux host, then run:

```bash
mkdir -p iceos-payload
cp -R path/to/approved-iceos-assets/. iceos-payload/
bash build/build_experimental_iso.sh \
  --base-iso /path/to/base-x86_64.iso \
  --payload-dir iceos-payload \
  --output IceOS-Experimental-x86_64.iso
```

The script resolves input and output-parent paths to their physical locations before checking containment, refuses symbolic links anywhere inside the mapped payload, and refuses to overwrite the input or an existing output. It first checks that the base ISO is ISO9660 and has BIOS and UEFI El Torito entries, adds the payload under `/ICEOS`, asks xorriso to replay the recognized boot setup, and validates the resulting ISO structure again. It builds into a temporary directory on the output filesystem and publishes the image only after validation succeeds; failed builds leave no final ISO, and publication refuses to replace a destination created concurrently. The replay operation is deliberately performed after the file mapping; xorriso documents this ordering for preserving boot-image references. See the [xorriso manual](https://manpages.debian.org/unstable/xorriso/xorriso.1.en.html).

## Current base-image availability (checked 2026-12-23)

The official Bliss OS site currently says there is no current official ISO from
the new tree and that archived SourceForge images are frozen snapshots, not
upgrade paths to the current tree. The development status page also says
public images are paused while builders, storage, mirrors, documentation, and
testing are completed. Therefore this derivative-ISO helper is a technical
experiment only; do not make the archived ISO route the IceOS release plan.

References:
- https://blissos.org/download.html
- https://blissos.org/status.html
- https://blissos.org/about

A file advertised in an archive or OTA folder is not automatically a current,
supported, generic-PC ISO. Check its actual format, provenance, architecture,
boot entries, license, and system layout before considering it as a test input.
The current repository does not download or select a base image automatically.

## Important limitations

- This produces a derivative ISO, **not a full AOSP-built IceOS image**.
- Files under `/ICEOS` are data only. Copying APKs or source code there does not install them into Android or grant system privileges.
- It does not modify `system.sfs`, `system.img`, the Android boot image, installer scripts, or device drivers.
- BIOS/UEFI catalog checks are structural checks, not proof of bootability.
- Use an authorized base image and retain its license/notices. Do not distribute a modified image unless its license permits it.
- Boot-test only in a disposable VM first. Do not select installation, formatting, or partition editing on a computer containing personal data.

## What is still needed for a true IceOS derivative

A separate, base-specific integration must identify the Android system partition format, unpack it safely, install correctly built and signed IceOS APKs, update package/privileged permission allowlists where required, repack the filesystem, and test the installer and boot chain. This repository does not yet claim those steps are implemented.
