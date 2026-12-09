#!/system/bin/sh
# Restore the default KernelSU profile for the camera on uninstall.
MODDIR=${0%/*}
. "$MODDIR/common.sh"
set_profile com.android.camera true
