# IceOS application build lane

This directory contains the eight standalone Java application prototypes.
The GitHub Actions workflow at `.github/workflows/iceos-apps.yml` builds debug APKs
for application-level testing. A successful APK build does not produce an operating
system image or validate privileged platform integration.
