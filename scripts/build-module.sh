#!/usr/bin/env bash
# Assemble the KernelSU/Magisk module zip from the module skeleton + fetched files.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT="$ROOT/out"
M="$OUT/module"
APP="$M/system/priv-app/MiuiCamera/lib/arm64"

rm -rf "$M"
mkdir -p "$APP"
cp -a "$ROOT/module/." "$M/"

# camera APK (patched + re-signed)
cp "$ROOT/apk/MiuiCamera.signed.apk" "$M/system/priv-app/MiuiCamera/MiuiCamera.apk"

# MIUI camera JNI libs + MIUI libgui/libui + shim
for f in "$ROOT"/src/system_ext/lib64/*.so; do
	b=$(basename "$f")
	case "$b" in
		*camera*|*miui*|*virtualcamera*|*opencl*|*mtkisp*) cp "$f" "$APP/" ;;
	esac
done
cp "$ROOT/src/system/system/lib64/libgui.so" "$APP/"
cp "$ROOT/src/system/system/lib64/libui.so"   "$APP/"

# shim + patched algoup
cp "$ROOT/shim/libguifix.so" "$APP/"
"$ROOT/scripts/patch-algoup.sh" "$ROOT/src/system_ext/lib64/libcamera_algoup_jni.xiaomi.so" \
	"$APP/libcamera_algoup_jni.xiaomi.so"

chmod 0644 "$APP"/*.so

# build zip
mkdir -p "$OUT"
python3 - "$M" "$OUT/miuicamera-tanzanite.zip" <<'PY'
import sys, os, zipfile
root, outp = sys.argv[1], sys.argv[2]
if os.path.exists(outp):
    os.remove(outp)
def mode(p):
    return 0o755 if os.path.basename(p).endswith(".sh") else 0o644
with zipfile.ZipFile(outp, "w", zipfile.ZIP_STORED) as z:
    for d, _, files in os.walk(root):
        for f in files:
            full = os.path.join(d, f)
            arc = os.path.relpath(full, root).replace("\\", "/")
            info = zipfile.ZipInfo(arc)
            info.external_attr = (mode(full) & 0xFFFF) << 16
            with open(full, "rb") as fh:
                z.writestr(info, fh.read(), zipfile.ZIP_STORED)
print("built", outp, os.path.getsize(outp), "bytes")
PY