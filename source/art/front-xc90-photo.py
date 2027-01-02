#!/usr/bin/env python3
"""Homepage XC90 front photo-style assets (0.4.49S rebuild).

Source: art/xc90-front-render.webp -- a photorealistic rendered studio
front view of a facelift XC90 (generated image, NOT a photograph of a
real car; no photo asset was available in the tree). This script cuts
the car out of its white studio background (edge flood-fill, so the
light windshield interior stays), adds a soft ground shadow, and
writes qml/front-xc90-photo.png (night: darker, headlights glowing)
and qml/front-xc90-photo-day.png (day), both 640x450 transparent so
the half-screen (396px) and full home (640px) placements stay sharp.
Needs pillow + numpy.
"""
import os
from collections import deque
import numpy as np
from PIL import Image, ImageDraw, ImageEnhance, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
QML = os.path.join(HERE, "..", "qml")
W, H = 960, 675


def cutout(src):
    """RGBA with the near-white background reached from the edges removed."""
    a = np.asarray(src.convert("RGB")).astype(np.int16)
    h, w, _ = a.shape
    # background candidate: bright and low saturation
    bright = a.min(axis=2) > 205
    spread = a.max(axis=2) - a.min(axis=2)
    cand = bright & (spread < 28)
    seen = np.zeros((h, w), bool)
    q = deque()
    for x in range(w):
        q.append((0, x)); q.append((h - 1, x))
    for y in range(h):
        q.append((y, 0)); q.append((y, w - 1))
    while q:
        y, x = q.popleft()
        if seen[y, x] or not cand[y, x]:
            continue
        seen[y, x] = True
        if y > 0: q.append((y - 1, x))
        if y < h - 1: q.append((y + 1, x))
        if x > 0: q.append((y, x - 1))
        if x < w - 1: q.append((y, x + 1))
    alpha = np.where(seen, 0, 255).astype(np.uint8)
    # feather the cut edge by one pixel
    alpha_img = Image.fromarray(alpha).filter(ImageFilter.GaussianBlur(1.2))
    out = src.convert("RGBA")
    out.putalpha(alpha_img)
    return out


def compose(car, night):
    canvas = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    # soft ground shadow under the tyres
    shadow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(shadow)
    d.ellipse([W * 0.08, H * 0.865, W * 0.92, H * 0.99],
              fill=(0, 0, 0, 150 if night else 95))
    shadow = shadow.filter(ImageFilter.GaussianBlur(30))
    canvas.alpha_composite(shadow)
    # car: fit height 600 (full front incl. roof and tyres), bottom 0.93H
    ch = 600
    cw = round(car.width * ch / car.height)
    img = car.resize((cw, ch), Image.LANCZOS)
    if night:
        rgb = ImageEnhance.Brightness(img.convert("RGB")).enhance(0.82)
        rgb = ImageEnhance.Color(rgb).enhance(0.92)
        img = rgb.convert("RGBA")
        img.putalpha(car.resize((cw, ch), Image.LANCZOS).getchannel("A"))
    x, y = (W - cw) // 2, round(H * 0.93) - ch
    canvas.alpha_composite(img, (x, y))
    if night:
        # headlight glow: soft white-blue blooms over the lamp positions
        # (fractions measured on the source render)
        glow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        d = ImageDraw.Draw(glow)
        for fx in (0.135, 0.865):
            cx, cy = x + cw * fx, y + ch * 0.475
            d.ellipse([cx - 95, cy - 26, cx + 95, cy + 26],
                      fill=(210, 228, 255, 165))
        glow = glow.filter(ImageFilter.GaussianBlur(22))
        canvas.alpha_composite(glow)
    return canvas


if __name__ == "__main__":
    src = Image.open(os.path.join(HERE, "xc90-front-render.webp"))
    car = cutout(src)
    bbox = car.getchannel("A").getbbox()
    car = car.crop(bbox)
    # remove the studio floor slab trapped between the tyres (below the
    # skid plate, between the inner tyre edges); shadow replaces it
    arr = np.asarray(car).astype(np.int16)
    alpha = arr[:, :, 3].copy()
    bright = arr[:, :, :3].min(axis=2) > 105
    spread = arr[:, :, :3].max(axis=2) - arr[:, :, :3].min(axis=2)
    floor = bright & (spread < 24)
    floor[:int(car.height * 0.825), :] = False   # keep skid plate/chrome
    alpha[floor] = 0
    alpha_img = Image.fromarray(alpha.astype(np.uint8))
    alpha_img = alpha_img.filter(ImageFilter.GaussianBlur(1.0))
    car.putalpha(alpha_img)
    print("cutout", car.size, "from", src.size)
    for night, name in ((True, "front-xc90-photo.png"),
                        (False, "front-xc90-photo-day.png")):
        img = compose(car, night)
        path = os.path.join(QML, name)
        img = img.resize((640, 450), Image.LANCZOS)
        img.save(path, optimize=True)
        print(name, img.size, os.path.getsize(path))
