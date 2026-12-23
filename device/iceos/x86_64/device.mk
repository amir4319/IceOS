# IceOS x86_64 desktop feature configuration.
# This product still inherits AOSP's generic x86_64 emulator/device support.

PRODUCT_PACKAGE_OVERLAYS += device/iceos/x86_64/overlay

# Advertise the standard AOSP freeform window-management feature.
PRODUCT_COPY_FILES += \
    frameworks/native/data/etc/android.software.freeform_window_management.xml:$(TARGET_COPY_OUT_SYSTEM)/etc/permissions/android.software.freeform_window_management.xml
