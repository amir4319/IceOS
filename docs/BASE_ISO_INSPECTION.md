# Inspecting a candidate base ISO

Before attempting to repackage an existing x86_64 image, inspect it without modifying it:

```bash
bash build/inspect_base_iso.sh --iso /path/to/candidate.iso
```

The report includes the SHA-256 digest, El Torito boot catalog, ISO file listing, and likely Android system/boot payload filenames. It does not extract or execute files.

Use the report to determine whether the candidate contains `system.sfs`, `system.img`, a separate vendor/product image, kernel/initrd, or a different layout. Do not assume that copying APKs into the ISO root installs them into Android. A format-specific, signature-aware integration and a disposable-VM boot test are still required.

Only inspect images from sources you trust and are authorized to use. The report is not a malware scan, signature verification, provenance check, or bootability certification.
