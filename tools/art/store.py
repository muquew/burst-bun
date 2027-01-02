"""上架用的封面：CrazyGames 要横、竖、方三张，itch.io 要一张，Google Play 要一张横幅（中英文各一张）和一张图标。

python store.py          都写进 submission
两家的封面上都只写游戏名。画法和图标、分享图是同一套，见 cover.py。
"""

import math

from cover import CREAM, ROOT, TAU, YOLK, ball, bun, image, rays, thin, word
from doodle import Pad, poly
from PIL import Image

OUT = f"{ROOT}/submission"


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
        word(d, s, "lilita.ttf" if s.isascii() else "kuaile.ttf", (x, y), z, c, r)
    im = image(d).convert("RGB").resize(size, Image.LANCZOS)
    im.save(f"{OUT}/{name}.png", optimize=True)


if __name__ == "__main__":
    cover(
        "web/crazygames/cover-landscape",
        (1920, 1080),
        (1280, 720),
        (930, 476),
        318,
        [("BURST", 336, 178, 222, CREAM, -0.05), ("BUN", 366, 376, 244, YOLK, 0.04)],
        (128, 610, 68),
        [(240, 602, 17), (326, 584, 23), (418, 564, 30), (520, 544, 38)],
    )
    cover(
        "web/crazygames/cover-portrait",
        (800, 1200),
        (800, 1200),
        (466, 858),
        276,
        [("BURST", 396, 148, 226, CREAM, -0.05), ("BUN", 412, 340, 236, YOLK, 0.04)],
        (92, 1112, 60),
        [(170, 1080, 17), (222, 1040, 24)],
    )
    cover(
        "web/crazygames/cover-square",
        (800, 800),
        (800, 800),
        (506, 566),
        224,
        [("BURST", 252, 112, 146, CREAM, -0.05), ("BUN", 602, 122, 154, YOLK, 0.05)],
        (92, 706, 56),
        [(172, 686, 16), (234, 660, 22)],
    )
    cover(
        "web/itch/cover",
        (1260, 1000),
        (945, 750),
        (616, 528),
        222,
        [("BURST", 296, 118, 170, CREAM, -0.05), ("BUN", 706, 130, 180, YOLK, 0.05)],
        (104, 650, 60),
        [(192, 634, 17), (262, 612, 23), (342, 588, 30)],
    )
    # Google Play 的横幅：四边都可能被裁掉一点，字和脸离边远些
    for lang, title in (
        ("en", [("BURST", 262, 122, 150, CREAM, -0.05), ("BUN", 286, 254, 160, YOLK, 0.04)]),
        ("zh", [("撑", 178, 212, 214, CREAM, -0.07), ("爆", 384, 212, 222, YOLK, 0.06)]),
    ):
        cover(
            f"app/google-play/{lang}/feature",
            (1024, 500),
            (1024, 500),
            (742, 330),
            206,
            title,
            (104, 432, 44),
            [(178, 426, 12), (240, 416, 17), (312, 402, 22), (394, 388, 28), (488, 372, 34)],
        )
    # 中文短片的封面，只有横的
    cover(
        "video/zh/cover",
        (1920, 1080),
        (1280, 720),
        (930, 476),
        318,
        [("撑", 226, 258, 300, CREAM, -0.07), ("爆", 478, 262, 312, YOLK, 0.06)],
        (128, 610, 68),
        [(240, 602, 17), (326, 584, 23), (418, 564, 30), (520, 544, 38)],
    )
    # 图标要铺满的方图，圆角它自己裁
    icon = Image.open(f"{ROOT}/assets/icon/full.png").convert("RGB")
    icon.save(f"{OUT}/app/google-play/icon.png", optimize=True)
