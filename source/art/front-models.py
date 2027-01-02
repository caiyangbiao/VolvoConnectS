#!/usr/bin/env python3
"""Derive per-model front-face images for the dashboard from Lysview's
front car (qml/car.png / car-day.png, 640x450), in the same style:
the cabin (above the hood line) and the body are scaled separately per
model class -- tall/wide SUVs, low sedans/wagons, closed-grille EX
models -- so the homepage car follows the car-status model choice.
Writes qml/front-<model>.png and qml/front-<model>-day.png.
Needs pillow."""
import os
from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
QML = os.path.join(HERE, "..", "qml")
# model: (body width scale, cabin height scale, cabin width scale, closed grille)
MODELS = {
    "xc90": (1.06, 1.28, 1.04, False),   # default: tall, wide SUV
    "xc60": (1.02, 1.18, 1.00, False),
    "xc40": (0.96, 1.22, 0.94, False),
    "s90":  (1.03, 0.96, 1.00, False),
    "s60":  (0.97, 0.94, 0.95, False),
    "v90":  (1.03, 1.00, 1.03, False),
    "v60":  (0.98, 0.98, 0.98, False),
    "ex90": (1.05, 1.20, 1.03, True),
    "ex30": (0.93, 1.16, 0.92, True),
}
HOOD = 152          # hood line in the 640x450 source
CX = 320

def scaled(img, sx, sy, anchor_y):
    """Scale about (CX, anchor_y), keeping the canvas 640x450."""
    w, h = round(img.width * sx), round(img.height * sy)
    big = img.resize((w, h), Image.LANCZOS)
    out = Image.new("RGBA", img.size)
    out.alpha_composite(big, (round(CX - CX * sx), round(anchor_y - anchor_y * sy)))
    return out

def derive(src, body_sx, cabin_sy, cabin_sx, closed):
    cabin = src.crop((0, 0, 640, HOOD))
    body = src.crop((0, HOOD, 640, 450))
    # body: wider/narrower about the centre, ground line kept
    body_big = body.resize((round(640 * body_sx), body.height), Image.LANCZOS)
    out = Image.new("RGBA", (640, 450))
    out.alpha_composite(body_big, (round(CX - CX * body_sx), HOOD))
    # cabin: taller/shorter about the hood line, wider/narrower about centre
    cab = Image.new("RGBA", (640, 450))
    cab.alpha_composite(cabin, (0, 0))
    cab = scaled(cab, cabin_sx * body_sx, cabin_sy, HOOD)
    # fade the cabin's bottom edge into the hood, or the join shows as a line
    alpha = cab.getchannel("A")
    px = alpha.load()
    for y in range(HOOD - 16, HOOD + 6):
        f = max(0.0, (HOOD - y) / 16.0)
        for x in range(640):
            px[x, y] = round(px[x, y] * f)
    cab.putalpha(alpha)
    out.alpha_composite(cab.crop((0, 0, 640, HOOD + 6)), (0, 0))
    if closed:
        # EX models: smooth closed panel where the grille was, badge kept
        d = ImageDraw.Draw(out)
        gw, gy0, gy1 = 118 * body_sx, 176, 232
        d.rounded_rectangle([CX - gw, gy0, CX + gw, gy1], radius=26,
                            fill=(40, 44, 50, 255), outline=(150, 158, 168, 255), width=2)
        d.ellipse([CX - 24, 180, CX + 24, 228], outline=(170, 178, 188, 255), width=3)
        d.line([CX - 52, 224, CX + 52, 176], fill=(150, 158, 168, 255), width=3)
    return out

if __name__ == "__main__":
    for day in (False, True):
        src = Image.open(os.path.join(QML, "car-day.png" if day else "car.png")).convert("RGBA")
        for model, (bsx, csy, csx, closed) in MODELS.items():
            img = derive(src, bsx, csy, csx, closed)
            name = "front-%s%s.png" % (model, "-day" if day else "")
            img.quantize(colors=256, method=Image.FASTOCTREE).save(os.path.join(QML, name), optimize=True)
            print(name, img.size, os.path.getsize(os.path.join(QML, name)))
