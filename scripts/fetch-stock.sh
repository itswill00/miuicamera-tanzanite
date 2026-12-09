#!/usr/bin/env bash
# Fetch the stock HyperOS dump files that match the device vendor build.
# Source: public dump for tanzanite, branch == vendor fingerprint OS2.0.214.0.VOGEUXM.
set -euo pipefail

BR="missi-user-15-AP3A.240905.015.A2-OS2.0.214.0.VOGEUXM-release-keys"
BASE="https://raw.githubusercontent.com/naifi1954/redmi_tanzanite_dump/$BR"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"

mkdir -p "$ROOT/apk" "$ROOT/src"

# --- MiuiCamera APK (split in parts, joined) ---
GP="$BASE/product/priv-app/MiuiCamera"
for p in aa ab ac ad; do
	[ -s "$ROOT/apk/MiuiCamera.apk.$p" ] || curl -fsSL -o "$ROOT/apk/MiuiCamera.apk.$p" "$GP/MiuiCamera.apk.$p"
done
cat "$ROOT"/apk/MiuiCamera.apk.a? > "$ROOT/apk/MiuiCamera.apk"

# --- MIUI framework jars + system_ext camera libs + configs ---
FILES="
system_ext/framework/miui-cameraopt.jar
system_ext/framework/miui-framework.jar
system_ext/framework/miui-services.jar
system_ext/framework/miuix.jar
system_ext/lib64/libcamera_algoup_jni.xiaomi.so
system_ext/lib64/libcamera_ispinterface_jni.xiaomi.so
system_ext/lib64/libcamera_mianode_jni.xiaomi.so
system_ext/lib64/libcameradngimpl.so
system_ext/lib64/libcameraimpl.so
system_ext/lib64/libcameramind.so
system_ext/lib64/libcameraopt.so
system_ext/lib64/libcameraopt_jni.so
system_ext/lib64/libvirtualcamera_imageutils_jni.so
system_ext/lib64/libvirtualcamera_surfaceutils_jni.so
system_ext/lib64/libopencl-camera.so
system_ext/lib64/libmtkisp_metadata_sys.so
system_ext/etc/camera_perfetto.cfg
system_ext/etc/cameracustomize.json
system_ext/etc/cameraopt.json
system_ext/etc/cameraopt_thirdParty.json
system_ext/etc/camerascene.json
system_ext/etc/task_profiles_cameraopt.json
system_ext/etc/permissions/miui-cameraopt.xml
system_ext/etc/permissions/privapp-permissions-miui-system-ext.xml
system/system/lib64/libgui.so
system/system/lib64/libui.so
"
for f in $FILES; do
	if [ ! -s "$ROOT/src/$f" ]; then
		mkdir -p "$ROOT/src/$(dirname "$f")"
		curl -fsSL -o "$ROOT/src/$f" "$BASE/$f" || echo "WARN: failed $f" >&2
	fi
done
echo "fetched into $ROOT/src and $ROOT/apk"
