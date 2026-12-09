#!/system/bin/sh
# Runs before zygote starts, so the package scanner sees the mounted MiuiCamera.
MODDIR=${0%/*}
. "$MODDIR/common.sh"

# Drop stale caches of any previous MiuiCamera install.
clear_camera_package_cache

# The camera must see the module's files (APK, libs, framework jar).
set_profile com.android.camera false

# Allow privileged permissions we might have missed in the allowlist; keeps boot safe.
[ -x "$RESETPROP" ] && "$RESETPROP" ro.control_privapp_permissions log

# Avoid ArcSoft MFN R abort on capture (MTK HAL)
[ -x "$RESETPROP" ] && "$RESETPROP" vendor.debug.camera.ancmfnr.bypass 1
[ -x "$RESETPROP" ] && "$RESETPROP" vendor.debug.camera.ancmfnr.enable 0
