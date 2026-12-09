#!/usr/bin/env bash
# Make libcamera_algoup_jni.xiaomi.so depend on libguifix.so so the shim is loaded first.
# usage: patch-algoup.sh <in.so> <out.so>
set -euo pipefail
in="${1:?usage: patch-algoup.sh <in.so> <out.so>}"
out="${2:?usage: patch-algoup.sh <in.so> <out.so>}"
cp "$in" "$out"
patchelf --add-needed libguifix.so "$out"
patchelf --print-needed "$out" | grep -qx libguifix.so
echo "patched: $out (NEEDED libguifix.so)"