#!/usr/bin/env python3
"""Lysview - makes the pictures behind the page: a car with its headlamps on, standing on the floor, for night and day.

  python art/car.py car.png <folder>            car.png (night) and car-day.png, 640 x 450, see-through
  python art/car.py --walls <folder>            wall.png and wall-day.png, 1080 x 940: the room without a car
  python art/car.py --lamps <folder>            qml/lamps.png, from the car.png there that draw.js made

car.png is a car from the front without its surroundings, 2200 x 1560 or in that ratio, with the lamps and wheels where car.svg has them.
Needs numpy and pillow. The results for car.svg are in qml."""
import os
import sys

import numpy as np
from PIL import Image, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
WIDE, LEFT, TOP, SIZE = 430, 105, 40, (640, 450)       # of the car in its picture; qml/main.qml puts that at 54,128


def spot(size, x, y, rx, ry, power):
    yy, xx = np.mgrid[0:size[1], 0:size[0]]
    return np.clip(1 - np.sqrt(((xx - x) / rx) ** 2 + ((yy - y) / ry) ** 2), 0, 1) ** power


def layer(colour, alpha):
    a = np.zeros((*alpha.shape, 4), "uint8"); a[..., :3] = colour; a[..., 3] = np.clip(alpha * 255, 0, 255)
    return Image.fromarray(a, "RGBA")


def stand(cut, day):
    k = WIDE / cut.width
    car = np.asarray(cut.resize((WIDE, round(cut.height * k)), Image.LANCZOS)).astype(float).copy()
    lit = np.clip((car[..., :3].min(2) - 150) / 80, 0, 1)[..., None]
    air = (.06 if day else .30) * (1 - lit)                       # what is further away is paler; its lamps are not
    car[..., :3] = car[..., :3] * (1 - air) + np.array((120, 126, 134) if day else (22, 26, 32)) * air
    if day: car[..., 3] = np.clip((car[..., 3] / 255 - .45) / .5, 0, 1) * 255
    ground = round(686 / 1019 * WIDE)       # the tyres' lower edge
    whole = Image.fromarray(car.astype("uint8"), "RGBA")
    mirror = np.asarray(whole.crop((0, 0, WIDE, ground)).transpose(Image.FLIP_TOP_BOTTOM).filter(ImageFilter.GaussianBlur(2.5))).astype(float).copy()
    mirror[..., 3] *= (np.clip(1 - np.arange(ground) / 105, 0, 1) ** 1.6 * (.20 if day else .42))[:, None]
    out = Image.new("RGBA", SIZE)

    def put(what, y):
        full = Image.new("RGBA", SIZE); full.paste(what, (LEFT, y)); out.alpha_composite(full)
    put(Image.fromarray(mirror.astype("uint8"), "RGBA"), TOP + ground - 2)
    if day: out.alpha_composite(layer((20, 22, 26), spot(SIZE, SIZE[0] / 2, TOP + ground - 2, WIDE * .56, 20, 1) * .75))
    put(whole.crop((0, 0, WIDE, ground + 2)), TOP)
    for side in (-1, 1):
        x, y = SIZE[0] / 2 + side * WIDE * .385, TOP + 318 / 1019 * WIDE
        out.alpha_composite(layer((190, 214, 255), spot(SIZE, x, y, WIDE * .20, WIDE * .12, 2.2) * (.38 if day else .42)))
        out.alpha_composite(layer((190, 214, 255), spot(SIZE, x, y, 150, 15, 2) * .22))
    return out


def lamps(cut):
    """only the light of the lamps, for the welcome: what is bright there in car.svg, and its glow"""
    k = WIDE / cut.width; car = np.asarray(cut.resize((WIDE, round(cut.height * k)), Image.LANCZOS)).astype(float); out = Image.new("RGBA", SIZE); full = np.zeros(SIZE[::-1])
    y0, y1 = round(275 / 1019 * WIDE), round(370 / 1019 * WIDE); lit = np.clip((car[..., :3].min(2) - 170) / 60, 0, 1) * (car[..., 3] / 255)
    for x0, x1 in ((0, round(WIDE * .22)), (round(WIDE * .78), WIDE)): full[TOP + y0:TOP + y1, LEFT + x0:LEFT + x1] = lit[y0:y1, x0:x1]
    for side in (-1, 1): x, y = SIZE[0] / 2 + side * WIDE * .385, TOP + 318 / 1019 * WIDE; full = np.maximum(full, np.maximum(spot(SIZE, x, y, 100, 60, 2.2) * .8, spot(SIZE, x, y, 210, 17, 1.8) * .7))
    return layer((214, 230, 255), full)


def wall(day):
    size = (1080, 940)
    down = np.linspace(0, 1, size[1])[:, None, None]
    first, last, light, floor = ((236, 238, 241), (206, 210, 216), (18, 16, 13), (15, 14, 11)) if day else ((9, 10, 12), (9, 10, 12), (66, 77, 92), (60, 67, 77))
    w = np.array(first) * (1 - down) + np.array(last) * down
    w = w + spot(size, 540, 296, WIDE * 1.15, 380, 1.8)[..., None] * np.array(light) + spot(size, 540, 465, WIDE * .8, 54, 1.5)[..., None] * np.array(floor)
    w += np.random.default_rng(1).uniform(-.5, .5, size[::-1])[..., None]      # else the dark comes in steps
    return Image.fromarray(np.clip(w + .5, 0, 255).astype("uint8"))


if __name__ == "__main__":
    if len(sys.argv) != 3: sys.exit(__doc__)
    if sys.argv[1] == "--lamps": lamps(Image.open(os.path.join(sys.argv[2], "car.png")).convert("RGBA")).save(os.path.join(os.path.dirname(HERE), "qml", "lamps.png"), optimize=True); sys.exit()
    for day in (False, True):
        name = "-day.png" if day else ".png"
        if sys.argv[1] == "--walls": wall(day).save(os.path.join(sys.argv[2], "wall" + name), optimize=True)
        else: stand(Image.open(sys.argv[1]).convert("RGBA"), day).save(os.path.join(sys.argv[2], "car" + name), optimize=True)
