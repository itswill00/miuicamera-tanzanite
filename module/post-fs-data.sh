#!/system/bin/sh
# Runs before zygote starts, so the package scanner sees the mounted MiuiCamera.
MODDIR=${0%/*}
. "$MODDIR/common.sh"

# Drop stale caches of any previous MiuiCamera install.
clear_camera_package_cache

# The camera must see the module's files (APK, libs, framework jar).
set_profile com.android.camera false
# Gallery is also shipped by the module (APK + MiCloud shared library).
set_profile com.miui.gallery false

# Allow privileged permissions we might have missed in the allowlist; keeps boot safe.
[ -x "$RESETPROP" ] && "$RESETPROP" ro.control_privapp_permissions log

# Keep ArcSoft MFNR off (the patched APK no longer requests it)
[ -x "$RESETPROP" ] && "$RESETPROP" vendor.debug.camera.ancmfnr.bypass 0
[ -x "$RESETPROP" ] && "$RESETPROP" vendor.debug.camera.ancmfnr.enable 0

# This stale debug prop breaks IspInterface.nativeClassInit on AOSP. Purge it
# from both the running property service and the persistent property store.
[ -x "$RESETPROP" ] && "$RESETPROP" -n -d persist.sys.miui.camera.algo.disable 2>/dev/null
[ -x "$RESETPROP" ] && "$RESETPROP" -p -d persist.sys.miui.camera.algo.disable 2>/dev/null
