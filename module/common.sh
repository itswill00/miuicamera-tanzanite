#!/system/bin/sh
# Shared helpers for the module scripts.
KSUD=/data/adb/ksud
RESETPROP=/data/adb/ksu/bin/resetprop

# Remove stale parse/compile cache of MiuiCamera so the new package is picked up.
clear_camera_package_cache() {
    rm -f /data/system/package_cache/*/MiuiCamera-* 2>/dev/null
    rm -f /data/dalvik-cache/*/*@MiuiCamera@* 2>/dev/null
}

# set_profile <package> <umount_modules true|false>
# KernelSU unmounts module files for non-root apps by default; the camera process
# must see the module's APK/libs, so its profile keeps modules mounted.
set_profile() {
    [ -x "$KSUD" ] || return 1
    tmp=/data/local/tmp/miuicam-profile.json
    "$KSUD" profile get "$1" > "$tmp" 2>/dev/null || return 1
    if [ "$2" = "false" ]; then
        sed -i 's/"use_default": true/"use_default": false/; s/"umount_modules": true/"umount_modules": false/' "$tmp"
    else
        sed -i 's/"use_default": false/"use_default": true/; s/"umount_modules": false/"umount_modules": true/' "$tmp"
    fi
    "$KSUD" profile set "$tmp" >/dev/null 2>&1
    rm -f "$tmp"
}
