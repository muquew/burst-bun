"""上架用的封面：CrazyGames 要横、竖、方三张，itch.io 要一张。

python store.py          四张都写进 submission/web
两家的封面上都只写游戏名。画法和图标、分享图是同一套，见 cover.py。
"""

import math

from cover import CREAM, ROOT, TAU, YOLK, ball, bun, image, rays, thin, word
from doodle import Pad, poly
from PIL import Image

OUT = f"{ROOT}/submission/web"


def shots(d, balls):
    """一串炮：越飞越近，越近越大，后面拖几道风"""
    n = len(balls)
    for i, (x, y, r) in enumerate(balls):
        a, b = balls[max(0, i - 1)], balls[min(n - 1, i + 1)]
        t = math.atan2(b[1] - a[1], b[0] - a[0])
        u, v = (math.cos(t), math.sin(t)), (-math.sin(t), math.cos(t))
        for k in (-1, 0, 1):
            s = r * 1.5 + abs(k) * 4
            p = (x - u[0] * s + v[0] * k * r * 0.62, y - u[1] * s + v[1] * k * r * 0.62)
            e = r * (0.7 + (k + 1) % 2 * 0.5)
            d.ink(poly(p, (p[0] - u[0] * e, p[1] - u[1] * e)), 5, color="#ffe6b4", a=0.9)
    for x, y, r in balls:
        ball(d, x, y, r)


def cover(name, size, base, at, big, title, foe, balls):
    d = Pad(*base, 2, seed=11)
    rays(d, (at[0], at[1] - big * 0.8), 18, TAU / 36, tall=1400)
    bun(d, *at, big)
    shots(d, balls)
    thin(d, *foe)
    for s, x, y, z, c, r in title:
        word(d, s, "lilita.ttf", (x, y), z, c, r)
    im = image(d).convert("RGB").resize(size, Image.LANCZOS)
    im.save(f"{OUT}/{name}.png", optimize=True)


if __name__ == "__main__":
    cover(
        "crazygames/cover-landscape",
        (1920, 1080),
        (1280, 720),
        (930, 476),
        318,
        [("BURST", 336, 178, 222, CREAM, -0.05), ("BUN", 366, 376, 244, YOLK, 0.04)],
        (128, 610, 68),
        [(240, 602, 17), (326, 584, 23), (418, 564, 30), (520, 544, 38)],
    )
    cover(
        "crazygames/cover-portrait",
        (800, 1200),
        (800, 1200),
        (466, 858),
        276,
        [("BURST", 396, 148, 226, CREAM, -0.05), ("BUN", 412, 340, 236, YOLK, 0.04)],
        (92, 1112, 60),
        [(170, 1080, 17), (222, 1040, 24)],
    )
    cover(
        "crazygames/cover-square",
        (800, 800),
        (800, 800),
        (506, 566),
        224,
        [("BURST", 252, 112, 146, CREAM, -0.05), ("BUN", 602, 122, 154, YOLK, 0.05)],
        (92, 706, 56),
        [(172, 686, 16), (234, 660, 22)],
    )
    cover(
        "itch/cover",
        (1260, 1000),
        (945, 750),
        (616, 528),
        222,
        [("BURST", 296, 118, 170, CREAM, -0.05), ("BUN", 706, 130, 180, YOLK, 0.05)],
        (104, 650, 60),
        [(192, 634, 17), (262, 612, 23), (342, 588, 30)],
    )
