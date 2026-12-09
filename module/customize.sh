#!/system/bin/sh
SKIPUNZIP=0
ui_print "*******************************"
ui_print "  MiuiCamera - tanzanite (AOSP)"
ui_print "         by itswill00"
ui_print "*******************************"
if [ "$(getprop ro.product.device)" != "tanzanite" ]; then
  abort "! This module is only for tanzanite (found: $(getprop ro.product.device))"
fi
if command -v set_perm_recursive >/dev/null 2>&1; then
  set_perm_recursive "$MODPATH" 0 0 0755 0644
  for s in post-fs-data.sh service.sh common.sh customize.sh uninstall.sh; do
    [ -f "$MODPATH/$s" ] && set_perm "$MODPATH/$s" 0 0 0755
  done
else
  chmod 0755 "$MODPATH"/*.sh 2>/dev/null
fi
ui_print "- Installed. Reboot, then open Camera."
ui_print "- If it crashes: su -c 'logcat -d | grep -iE camera|miui|AndroidRuntime'"
