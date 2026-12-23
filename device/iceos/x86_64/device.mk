# IceOS x86_64 desktop feature configuration.
# The IceOS product inherits the BlissOS/Android-x86 generic x86_64 PC device support.

PRODUCT_PACKAGE_OVERLAYS += device/iceos/x86_64/overlay

# Advertise the standard AOSP freeform window-management feature.
PRODUCT_COPY_FILES += \
    frameworks/native/data/etc/android.software.freeform_window_management.xml:$(TARGET_COPY_OUT_SYSTEM)/etc/permissions/android.software.freeform_window_management.xml

# Expose the Soong namespace containing IceOS first-party app modules.
PRODUCT_SOONG_NAMESPACES += apps

# IceOS first-party applications are built as Soong android_app modules in
# the apps/ namespace and installed as part of the system product.
PRODUCT_PACKAGES += \
    IceHome \
    IceExplorer \
    IceSettings \
    IceDock \
    IceControlCenter \
    IceNotes \
    IcePDF \
    IceWindow \
    IceUpdater

# Vendor init service and read-only hardware inventory policy.
PRODUCT_PACKAGES += \
    iceos-hw-init \
    iceos-hardware-policy

# Optional release trust root. The private signing key must never be stored
# in this repository. Without the public key, IceUpdater intentionally rejects
# every OS update bundle (fail-closed behavior).
ICEOS_RELEASE_PUBLIC_KEY := device/iceos/x86_64/keys/iceos-release-ed25519.pub
ifneq ($(wildcard $(ICEOS_RELEASE_PUBLIC_KEY)),)
PRODUCT_COPY_FILES += \
    $(ICEOS_RELEASE_PUBLIC_KEY):$(TARGET_COPY_OUT_SYSTEM)/etc/security/iceos-release-ed25519.pub
endif
