# IceOS x86_64 development/emulator product.
# The long-term hardware target is mainstream Intel/AMD PCs, but this product
# currently inherits the AOSP emulator configuration and is not bare-metal support.
$(call inherit-product, $(SRC_TARGET_DIR)/product/aosp_x86_64.mk)
$(call inherit-product, device/iceos/x86_64/device.mk)
$(call inherit-product, vendor/iceos/products/iceos_apps.mk)

PRODUCT_NAME := iceos_x86_64
PRODUCT_DEVICE := generic_x86_64
PRODUCT_BRAND := IceOS
PRODUCT_MODEL := IceOS x86_64 Development
PRODUCT_MANUFACTURER := IceOS
