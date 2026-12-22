# AOSP x86_64 output validation

This stage validates the generic AOSP x86_64 product output after a successful source build.

## Run

The full build pipeline is available as `bash build/iceos.sh`. It expects an initialized AOSP source tree at `~/iceos-aosp` by default. Use `--sync` only on a capable Linux host when ready to download the full AOSP source tree.

From the IceOS repository:

```bash
bash build/validate_aosp_output.sh
```

Or provide the product output directory explicitly:

```bash
bash build/validate_aosp_output.sh /path/to/out/target/product/generic_x86_64
```

The validator requires a non-empty `system.img` and reports other common artifacts when present. Optional artifact names can vary between AOSP branches.

## Important boundary

A passing result means only that the expected generic AOSP system image exists. It does not prove that the image boots in an emulator, supports bare-metal PC boot, includes T530 drivers, or is safe to install. Emulator boot testing and T530 hardware validation remain separate milestones.


## IceOS product emulator test

After staging the repository into an initialized AOSP source tree, use `lunch iceos_x86_64-userdebug` and build. The product inherits the upstream generic x86_64 emulator configuration. Any generated image must first be tested in a compatible emulator; passing compilation or image validation alone does not establish successful boot or hardware compatibility.
