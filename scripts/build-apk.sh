#!/usr/bin/env bash
# Inject the MIUI framework dex files as extra classesN.dex inside the camera APK, then
# re-sign with APK Signature Scheme v2 (required by PMS for a modified system app).
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SRC="$ROOT/apk/MiuiCamera.apk"
OUT="$ROOT/apk/MiuiCamera.signed.apk"
KS="${KEYSTORE:-$ROOT/miuicam.jks}"
KS_PASS="${KS_PASS:-android}"
KEY_PASS="${KEY_PASS:-android}"
FW="$ROOT/src/system_ext/framework"

[ -f "$SRC" ] || { echo "run scripts/fetch-stock.sh first" >&2; exit 1; }
[ -f "$KS" ] || { echo "missing keystore $KS (set KEYSTORE=)" >&2; exit 1; }

python3 - "$SRC" "$OUT" "$FW/miui-cameraopt.jar" "$FW/miui-framework.jar" "$FW/miui-services.jar" "$FW/miuix.jar" <<'PY'
import sys, zipfile, os
src, out = sys.argv[1], sys.argv[2]
jars = sys.argv[3:]
def dex(p):
    with zipfile.ZipFile(p) as z:
        return z.read("classes.dex")
extra = [("classes%d.dex" % (7 + i), dex(p)) for i, p in enumerate(jars)]
if os.path.exists(out):
    os.remove(out)
with zipfile.ZipFile(src) as zi, zipfile.ZipFile(out, "w", zipfile.ZIP_STORED) as zo:
    for it in zi.infolist():
        if it.filename in {n for n, _ in extra}:
            continue
        zo.writestr(it, zi.read(it.filename))
    for name, data in extra:
        info = zipfile.ZipInfo(name); info.external_attr = 0o644 << 16
        zo.writestr(info, data)
print("injected dex:", [n for n, _ in extra])
PY

mv "$OUT" "$OUT.tmp"
apksigner sign --ks "$KS" --ks-pass "pass:$KS_PASS" --key-pass "pass:$KEY_PASS" \
	--v1-signing-enabled true --v2-signing-enabled true --v3-signing-enabled false \
	--min-sdk-version 24 --out "$OUT" "$OUT.tmp"
rm -f "$OUT.tmp"
apksigner verify --verbose "$OUT" | grep -q "v2 scheme (APK Signature Scheme v2): true"
echo "signed: $OUT"