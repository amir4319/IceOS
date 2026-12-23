# Preparing prebuilt IceOS APKs for an experimental ISO

Build the IceOS APKs using the Android/AOSP build environment first, then collect the resulting APK files into one directory. The payload helper validates package metadata with `aapt`, verifies signatures with `apksigner` by default, copies the APKs, and records their hashes.

For local development only, unsigned APKs can be packaged with `--allow-unsigned`. Do not use that option for a distributable image.

```bash
bash build/prepare_iso_payload.sh \
  --apk-dir /path/to/built-apks \
  --output-dir /tmp/iceos-payload
bash build/build_experimental_iso.sh \
  --base-iso /path/to/authorized-x86_64.iso \
  --payload-dir /tmp/iceos-payload \
  --output IceOS-Experimental-x86_64.iso
```

The APK payload will appear under `/ICEOS/APKS` in the derivative ISO. **This is not installation into Android.** An image-specific integration must still install APKs in the correct system partition, establish signing and privileged permission policy, and test the boot and package manager. Do not treat copying APKs as a completed OS integration.
