# IceOS PC product layered on the BlissOS/Android-x86 generic PC device.
# Upstream device tree supplies the PC boot flow, x86 kernel, Mesa and hardware HALs.
$(call inherit-product, device/generic/x86_64_tablet/bliss_x86_64_tablet.mk)
$(call inherit-product, device/iceos/x86_64/device.mk)
$(call inherit-product, vendor/iceos/products/iceos_apps.mk)

PRODUCT_NAME := iceos_x86_64
PRODUCT_DEVICE := x86_64_tablet
PRODUCT_BRAND := IceOS
PRODUCT_MODEL := IceOS Generic PC
PRODUCT_MANUFACTURER := IceOS
