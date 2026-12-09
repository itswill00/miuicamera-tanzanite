#!/usr/bin/env bash
# Build the native shim that provides BnProducerListener::onBufferDetached(int).
set -euo pipefail
cd "$(dirname "$0")/../shim"
clang -shared -fPIC -nostdlib -Wl,-soname,libguifix.so -o libguifix.so shim.c
echo "built shim/libguifix.so ($(stat -c%s libguifix.so) bytes)"