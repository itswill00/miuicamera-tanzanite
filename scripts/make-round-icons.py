#!/usr/bin/env python3
"""Replace the legacy camera launcher PNGs with circular, alpha-masked versions.

Usage: make-round-icons.py <in.apk> <out.apk>
Requires Pillow. The APK still has to be re-signed afterwards (apksigner).
"""
import sys, zipfile
from PIL import Image, ImageDraw
from io import BytesIO

ICONS = ("res/O9k.png", "res/fB5.png", "res/HAL.png")

def circular(data: bytes) -> bytes:
    im = Image.open(BytesIO(data)).convert("RGBA")
    w, h = im.size
    s = 4
    mask = Image.new("L", (w * s, h * s), 0)
    ImageDraw.Draw(mask).ellipse((0, 0, w * s - 1, h * s - 1), fill=255)
    mask = mask.resize((w, h), Image.LANCZOS)
    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    out.paste(im, (0, 0), mask)
    buf = BytesIO()
    out.save(buf, "PNG")
    return buf.getvalue()

def main() -> None:
    if len(sys.argv) != 3:
        raise SystemExit(__doc__)
    src, dst = sys.argv[1], sys.argv[2]
    with zipfile.ZipFile(src) as zi, zipfile.ZipFile(dst, "w") as zo:
        for it in zi.infolist():
            data = zi.read(it.filename)
            if it.filename in ICONS:
                data = circular(data)
            zo.writestr(it, data)
    print("wrote", dst)

if __name__ == "__main__":
    main()
