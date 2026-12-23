# IceOS application build lane

This directory contains the eight standalone Java application prototypes.
The GitHub Actions workflow at `.github/workflows/iceos-apps.yml` builds debug APKs
for application-level testing. A successful APK build does not produce an operating
system image or validate privileged platform integration.

The APK workflow installs Android SDK platform-tools explicitly and installs the API platform/build tools in a separate step.
