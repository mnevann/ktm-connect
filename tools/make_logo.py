"""Make a clean circular transparent KTM logo plus app icons.

Usage: python make_logo.py <source.png> <project_dir>
"""
import os
import sys

from PIL import Image, ImageDraw

src, proj = sys.argv[1], sys.argv[2]
img = Image.open(src).convert("RGBA")
w, h = img.size

# Find the badge precisely. The source has a white disc, a dark grey rim, then
# black corners. Measure the white disc through the middle row and column so the
# crop is centered on the badge itself, not on the image.
rgb = img.convert("RGB")
px = rgb.load()


def extent(points):
    hits = [i for i, p in points if min(p) > 215]
    return hits[0], hits[-1]


mid_y, mid_x = h // 2, w // 2
x0, x1 = extent([(x, px[x, mid_y]) for x in range(w)])
y0, y1 = extent([(y, px[mid_x, y]) for y in range(h)])
cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
white_r = ((x1 - x0) + (y1 - y0)) / 4

# Outer edge of the grey rim: walk outward until the pixels turn black.
import math

rims = []
for deg in range(0, 360, 15):
    a = math.radians(deg)
    r = white_r
    while r < min(w, h) / 2:
        x, y = int(cx + r * math.cos(a)), int(cy + r * math.sin(a))
        if not (0 <= x < w and 0 <= y < h) or sum(px[x, y]) < 60:
            break
        r += 0.5
    rims.append(r)
rims.sort()
r = rims[len(rims) // 2] - 0.5  # median, so one odd spot cannot skew it
print(f"badge center=({cx:.1f},{cy:.1f}) white_r={white_r:.1f} rim_r={r:.1f}")

scale = 8
mask = Image.new("L", (w * scale, h * scale), 0)
ImageDraw.Draw(mask).ellipse(
    [(cx - r) * scale, (cy - r) * scale, (cx + r) * scale, (cy + r) * scale], fill=255
)
mask = mask.resize((w, h), Image.LANCZOS)
img.putalpha(mask)
# Square crop centered on the badge so the symbol sits exactly in the middle.
img = img.crop((round(cx - r), round(cy - r), round(cx + r), round(cy + r)))

big = img.resize((640, 640), Image.LANCZOS)
out_logo = os.path.join(proj, "assets", "images", "logo_ktm.png")
big.save(out_logo)
print("logo", out_logo, big.size)

BROWN = (0x54, 0x38, 0x22, 255)


def icon(size, pad_ratio=0.12, bg=BROWN, round_bg=False):
    canvas = Image.new("RGBA", (size, size), bg if not round_bg else (0, 0, 0, 0))
    if round_bg:
        ImageDraw.Draw(canvas).ellipse([0, 0, size - 1, size - 1], fill=bg)
    inner = int(size * (1 - 2 * pad_ratio))
    lg = img.resize((inner, inner), Image.LANCZOS)
    off = (size - inner) // 2
    canvas.alpha_composite(lg, (off, off))
    return canvas


# Android launcher icons
dens = {"mdpi": 48, "hdpi": 72, "xhdpi": 96, "xxhdpi": 144, "xxxhdpi": 192}
for d, s in dens.items():
    p = os.path.join(proj, "android", "app", "src", "main", "res", f"mipmap-{d}", "ic_launcher.png")
    icon(s, 0.10).convert("RGBA").save(p)

# Web icons
web = os.path.join(proj, "web")
icon(192, 0.10).save(os.path.join(web, "icons", "Icon-192.png"))
icon(512, 0.10).save(os.path.join(web, "icons", "Icon-512.png"))
icon(192, 0.18).save(os.path.join(web, "icons", "Icon-maskable-192.png"))
icon(512, 0.18).save(os.path.join(web, "icons", "Icon-maskable-512.png"))
icon(64, 0.04, round_bg=True).save(os.path.join(web, "favicon.png"))
print("icons done")
