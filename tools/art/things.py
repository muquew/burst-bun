"""行头、头上长的、小怪、配料、铜板、关卡图标，拼成一张图。

python things.py 输出目录
"""

import math
import sys

import numpy as np
import sheet
import skia
from doodle import (
    INK,
    PAPER,
    RED,
    TAU,
    YOLK,
    Pad,
    arc,
    bez,
    circle,
    dark,
    poly,
    rrect,
    spath,
    star,
    turn,
)
from stalls import bun

ITEMS = []


def item(name, x0, y0, x1, y1, k, fn):
    """画布从 (x0, y0) 到 (x1, y1)，原点在 (0, 0)"""
    d = Pad(x1 - x0, y1 - y0, k, (-x0, -y0), seed=len(ITEMS) + 301)
    fn(d)
    ITEMS.append((name, d))


# ---- 行头：身子半径 96，圆心在原点，头顶在 (0, -86) ----
U = 96.0
TOP = -0.9 * U


def P(*p, at=(0, 0)):
    """按身子半径写的点，从头顶那一点算起"""
    return np.array(p, float) * U + (at[0] * U, TOP + at[1] * U)


def B(*p, n=60, **k):
    return bez(*P(*p, **k), n=n)


def h_chef(d):
    p = np.vstack(
        [
            B(
                (-0.31, 0.0),
                (-0.33, -0.2),
                (-0.52, -0.26),
                (-0.52, -0.52),
                (-0.26, -0.64),
                (-0.1, -0.84),
                (0.16, -0.82),
                (0.28, -0.64),
                (0.54, -0.52),
                (0.52, -0.26),
                (0.33, -0.2),
                (0.31, 0.0),
                n=110,
            )
        ]
    )
    d.draw(p, "#fffaf0", 5, (9, 8), True, hg=7, tex=0.4)
    for a in ((-0.2, -0.24), (0.02, -0.2), (0.2, -0.26)):
        d.ink(
            B((a[0], a[1]), (a[0] * 1.15, a[1] - 0.16), (a[0] * 1.4, a[1] - 0.27)),
            3,
            color="#c9ad92",
            taper=0.3,
        )
    b = np.vstack(
        [B((-0.34, -0.12), (0, -0.05), (0.34, -0.12)), B((0.33, 0.09), (0, 0.16), (-0.33, 0.09))]
    )
    d.draw(b, "#fffaf0", 5, (5, 4), hg=6, tex=0.4)
    d.ink(B((-0.32, 0.03), (0, 0.1), (0.32, 0.03)), 5, color=RED)


def h_flower(d):
    x, y = P((0.42, 0.12))[0]
    for s in (-1, 1):
        l = turn(bez((0, 0), (14, -9), (34, 0), (14, 9), (0, 0)), 0.9 + s * 0.8) + (x, y)
        d.draw(l, "#6fae3f", 3.4, None)
    for k in range(5):
        a = k * TAU / 5 - 1.2
        q = turn(bez((2, 0), (12, -13), (27, -9), (27, 9), (12, 13), (2, 0)), a) + (x, y)
        d.draw(q, "#ff6a84", 4, (4, 4), hg=5)
        d.ink(turn(poly((8, 0), (18, 0)), a) + (x, y), 2.2, color="#c8304e", taper=0.3)
    d.draw(circle(x, y, 9.5), "#ffd84d", 3.6, None)
    for k in range(3):
        d.dot(x - 3 + k * 3, y - 2 + (k % 2) * 4, 1.4, "#c8781c")


def h_shades(d):
    y = -0.06 * U
    for s in (-1, 1):
        q = np.array([(4, -10), (41, -13), (38, 6), (28, 14), (15, 13), (6, 4)], float) * (s, 1) + (
            0,
            y,
        )
        q = bez(*q, q[0], n=60)
        d.draw(q, "#2a2338", 4.6, None, tex=0.4)
        d.ink(poly((s * 23 - 6, y + 2), (s * 23 + 2, y - 7)), 4, color="#ffffff", a=0.8, taper=0.3)
        d.ink(
            poly((s * 23 + 2, y + 4), (s * 23 + 7, y - 2)), 2.6, color="#ffffff", a=0.7, taper=0.3
        )
    d.ink(poly((-9, y - 8), (0, y - 11), (9, y - 8)), 7)
    for s in (-1, 1):
        d.ink(poly((s * 40, y - 9), (s * 62, y - 13)), 5)


def h_band(d):
    a = np.linspace(-math.pi * 0.87, -math.pi * 0.13, 40)
    c = np.stack([np.cos(a) * 0.98, np.sin(a) * 0.82 + 0.02], 1) * U
    lo = np.stack([np.cos(a) * 0.95, np.sin(a) * 0.62 + 0.02], 1) * U
    for k in (1, 0):
        t = np.vstack(
            [
                [(80, -44)],
                bez((98, -40 + k * 16), (118, -48 + k * 26), (126, -30 + k * 30)),
                bez((112, -28 + k * 30), (100, -26 + k * 20), (82, -30)),
            ]
        )
        d.draw(t, "#e23b2e", 4, (4, 3), hg=5)
    q = np.vstack([c, lo[::-1]])
    d.draw(q, "#e23b2e", 4.8, (3, 5), hg=6)
    d.draw(circle(0, -0.71 * U, 13, 11.5), "#fff3dc", 3.4, None)
    d.dot(0, -0.71 * U, 6, "#e23b2e")
    d.draw(circle(82, -38, 8), "#c42a20", 3.6, None)


def h_scarf(d):
    a = np.linspace(math.pi * 0.06, math.pi * 0.94, 44)
    o = np.stack([np.cos(a) * 1.0, np.sin(a) * 0.76 + 0.17], 1) * U
    i = np.stack([np.cos(a) * 0.92, np.sin(a) * 0.50 + 0.14], 1) * U
    c = "#3f8fd0"
    t = np.array([(36, 62), (62, 54), (72, 96), (66, 104), (46, 104)], float)
    d.draw(t, c, 4.4, (5, 5), hg=6)
    for k in range(4):
        d.ink(poly((47 + k * 6.5, 102), (48 + k * 7, 112)), 4)
        d.ink(poly((47 + k * 6.5, 102), (48 + k * 7, 110)), 1.8, color="#fff3dc")
    d.ink(poly((43, 80), (66, 76)), 4.6, color="#fff3dc")
    q = np.vstack([o, i[::-1]])
    d.draw(q, c, 4.8, (3, 5), hg=6)
    for k in range(4, 42, 6):
        d.ink(
            np.array([o[k] * 0.97 + i[k] * 0.03, i[k] * 0.9 + o[k] * 0.1]),
            5,
            color="#fff3dc",
            a=0.95,
        )
    d.ink(q, 4.8, True)


def h_duck(d):
    x, y = 0, TOP - 14
    b = bez(
        (-31, 0),
        (-33, -14),
        (-20, -10),
        (0, -14),
        (22, -14),
        (31, 0),
        (22, 18),
        (0, 23),
        (-22, 18),
        (-31, 0),
        n=70,
    ) + (x, y)
    d.draw(b, "#ffd42e", 4.6, (7, 6), hg=5.5)
    d.draw(circle(x + 16, y - 21, 17.5), "#ffd42e", 4.4, (4, 4), True, hg=5)
    w = bez((-20, -1), (-4, -7), (9, 1), (-2, 11), (-14, 9), (-20, -1), n=40) + (x, y)
    d.draw(w, "#ffbe1c", 3.2, None)
    m = poly((29, -27), (47, -22), (44, -14), (30, -13)) + (x, y)
    d.draw(m, "#ff7a1f", 3.6, None)
    d.ink(poly((31, -20), (43, -19)) + (x, y), 2)
    d.dot(x + 20, y - 26, 3.4, INK)
    d.dot(x + 12, y - 17, 3, "#ff9a7a", 0.8)


def h_balloon(d):
    d.ink(B((0, 0), (0.09, -0.2), (0.06, -0.42), (0.2, -0.64)), 3)
    x, y = P((0.2, -1.0))[0]
    p = bez(
        (0, 34),
        (-24, 16),
        (-30, -8),
        (-17, -31),
        (0, -35),
        (17, -31),
        (30, -8),
        (24, 16),
        (0, 34),
        n=80,
    ) + (x, y)
    d.draw(p, "#ff4f5e", 4.8, (9, 8), True, hg=6.5)
    d.draw(poly((-6, 42), (0, 33), (6, 42)) + (x, y), "#ff4f5e", 3.6, None)
    d.face(x - 2, y - 4, 26, "u")


def h_lid(d):
    e = circle(0, TOP + 3, 61, 19)
    d.draw(e, "#c08a48", 4.8, (3, 5), hg=6)
    q = bez((-57, 0), (-34, -17), (0, -24), (34, -17), (57, 0), n=50) + (0, TOP - 3)
    q = np.vstack([q, bez((57, 0), (30, 11), (0, 14), (-30, 11), (-57, 0), n=40) + (0, TOP - 3)])
    d.fill(q, "#f0cd8a", 1.0, ang=0, gap=9)
    for k in range(-4, 5):
        d.ink(
            bez((k * 12.5, 11 - abs(k) * 2.4), (k * 8, -8), (k * 3, -22 + abs(k))) + (0, TOP - 3),
            2.2,
            color="#b98a48",
        )
    d.shade(q, 9, 5, base="#c08a48", gap=6)
    d.ink(q, 4.6, True)
    d.draw(circle(0, TOP - 28, 9), "#b57f3c", 4.2, (3, 3), hg=4)


def h_ingot(d):
    p = np.vstack(
        [
            B((-0.48, -0.32), (-0.34, -0.16), (0, -0.09), (0.34, -0.16), (0.48, -0.32)),
            B(
                (0.48, -0.32),
                (0.42, -0.04),
                (0.27, 0.09),
                (0, 0.12),
                (-0.27, 0.09),
                (-0.42, -0.04),
                (-0.48, -0.32),
            ),
        ]
    )
    d.draw(circle(0, TOP - 17, 25, 18), "#ffe27a", 4.2, (4, 3), True, hg=5)
    d.draw(p, "#ffc62e", 4.8, (9, 6), hg=6)
    d.ink(B((-0.36, -0.06), (-0.2, 0.02), (-0.04, 0.03)), 4, color="#fff3b8", taper=0.3)
    d.spark(37, TOP - 34, 9, "#fffbe0", 3)


def h_lantern(d):
    y = TOP - 33
    for k in (-1, 0, 1):
        d.ink(bez((k * 5, y + 30), (k * 7, y + 40), (k * 5, y + 48)), 3.4, color="#ffc62e")
    p = circle(0, y, 36, 28)
    d.fill(p, "#ee3a24", 0.9, ang=math.pi / 2, gap=9)
    d.fill(circle(0, y, 19, 27), "#ff7a4a", 0.4, off=(0, 0))
    d.fill(circle(0, y, 6, 26), "#ffc79a", 0, off=(0, 0))
    for r in (19, 6):
        d.ink(circle(0, y, r, 27.4), 2.2, True, "#a81c14")
    d.shade(p, 8, 6, base="#c42a1c", gap=5.5)
    d.ink(p, 4.6, True)
    for s in (-1, 1):
        d.draw(rrect(-17, y + s * 28 - 6, 34, 11, 4), "#ffc62e", 3.8, None)


def h_cracker(d):
    d.ink(bez((60, -78), (52, -40), (62, 0), (56, 34)), 3)
    for k in range(6):
        x, y = 57 + (9 if k % 2 else -9), -70 + k * 16.5
        q = turn(rrect(-7.5, -13, 15, 26, 4), 0.5 if k % 2 else -0.5)
        d.draw(q + (x, y), "#ee3322", 3.6, (3, 3), hg=4.5)
        for v in (-8, 8):
            d.ink(
                turn(poly((-6, v), (6, v)), 0.5 if k % 2 else -0.5) + (x, y), 3.4, color="#ffc62e"
            )
    for k in range(7):
        a = k * TAU / 7
        d.ink(
            poly(
                (59 + 5 * math.cos(a), 36 + 5 * math.sin(a)),
                (59 + 16 * math.cos(a), 36 + 16 * math.sin(a)),
            ),
            3.6,
            color="#ffd84d",
            taper=0.3,
        )
    d.dot(59, 36, 5, "#fff3b8")


def h_scallion(d):
    for k in (0, 2, 1):
        s = k - 1
        q = B(
            (s * 0.05 - 0.04, -0.1),
            (s * 0.16 - 0.06, -0.42),
            (s * 0.3, -0.8 + abs(s) * 0.14),
            (s * 0.22 + 0.06, -0.4),
            (s * 0.05 + 0.05, -0.1),
        )
        d.draw(q, ["#4fa33a", "#6fbc4e", "#5cae44"][k], 4, (3, 0), hg=5)
        d.ink(
            B((s * 0.06, -0.2), (s * 0.18, -0.45), (s * 0.27, -0.66 + abs(s) * 0.1)),
            2,
            color="#2f6b24",
            taper=0.3,
        )
    w = B(
        (-0.08, 0.1),
        (-0.1, -0.12),
        (-0.07, -0.3),
        (0, -0.33),
        (0.07, -0.3),
        (0.1, -0.12),
        (0.08, 0.1),
    )
    d.draw(w, "#f4fbe4", 4.2, (4, 2), hg=5, tex=0.4)
    d.ink(poly((-3, TOP - 2), (-3, TOP - 24)), 2, color="#a9cf8f")


def h_tanghulu(d):
    d.ink(P((0.02, 0.1), (0.26, -1.16)), 8.4)
    d.ink(P((0.02, 0.1), (0.255, -1.13)), 4, color="#f0cd8a")
    for k in range(3):
        x, y = P((0.075 + k * 0.06, -0.24 - k * 0.32))[0]
        d.draw(circle(x, y, 19.5), "#e2202c", 4.6, (5, 5), True, hg=5)
        d.ink(arc(x + 3, y + 5, 11, 0.2, 1.5), 2.4, color="#ff8a7a", taper=0.3)


def h_mill(d):
    x, y = P((0, -0.62))[0]
    d.ink(poly((0, TOP + 7), (x, y)), 8)
    d.ink(poly((0, TOP + 5), (x, y)), 3.8, color="#f0cd8a")
    for k in range(4):
        c = ["#ff4f5e", "#ffc62e", "#49b6e8", "#7cc14a"][k]
        q = turn(poly((0, 0), (46, 0), (40, -23), (2, -7)) + 0.0, k * math.pi / 2 + 0.3) + (x, y)
        d.draw(q, c, 4.2, None)
        d.ink(
            turn(bez((4, -4), (22, -8), (39, -20)), k * math.pi / 2 + 0.3) + (x, y),
            2.6,
            color=dark(c, 0.35),
        )
    d.draw(circle(x, y, 7), "#fff3dc", 3.8, None)


def h_tiger(d):
    for s in (-1, 1):
        x, y = s * 0.46 * U, TOP + 1
        d.draw(circle(x, y, 17.5), "#ffa01f", 4.6, (3, 3), hg=5)
        d.fill(circle(x, y + 1, 8.5), "#fff0d0", 0.2)
    a = np.linspace(-math.pi * 0.91, -math.pi * 0.09, 40)
    q = np.vstack(
        [
            np.stack([np.cos(a) * 0.86, np.sin(a) * 1.0], 1) * U,
            bez(
                (0.44 * U, -0.52 * U),
                (0.2 * U, -0.62 * U),
                (0, -0.56 * U),
                (-0.2 * U, -0.62 * U),
                (-0.44 * U, -0.52 * U),
            ),
        ]
    )
    d.draw(q, "#ffa01f", 4.8, (8, 6), hg=6.5)
    for k, w in enumerate((13, 17, 13)):
        yy = (-0.90 + k * 0.085) * U
        d.ink(bez((-w, yy), (0, yy + 2), (w, yy)), 4)
    d.ink(poly((0, -0.93 * U), (0, -0.71 * U)), 4)
    for s in (-1, 1):
        for k in (0, 1):
            d.ink(
                bez(
                    (s * (74 - k * 8), (-0.5 - k * 0.12) * U),
                    (s * (62 - k * 8), (-0.54 - k * 0.12) * U),
                    (s * (54 - k * 8), (-0.52 - k * 0.12) * U),
                ),
                4.6,
                taper=0.4,
            )


def h_crown(d):
    p = P(
        (-0.4, 0.07),
        (-0.47, -0.36),
        (-0.21, -0.14),
        (0, -0.48),
        (0.21, -0.14),
        (0.47, -0.36),
        (0.4, 0.07),
        (0, 0.12),
    )
    d.draw(p, "#ffc62e", 5, (9, 4), hg=6)
    d.ink(B((-0.36, -0.02), (0, 0.03), (0.36, -0.02)), 3, color="#b8781c")
    for x, y, c in ((-0.47, -0.39, "#ff4f5e"), (0, -0.52, "#ff4f5e"), (0.47, -0.39, "#ff4f5e")):
        d.draw(circle(*P((x, y))[0], 7.6), c, 3.6, (2, 2), hg=4)
    d.draw(circle(*P((0, -0.12))[0], 7.4, 9), "#49b6e8", 3.4, (2, 3), hg=4)
    for s in (-1, 1):
        d.dot(*P((s * 0.24, -0.06))[0], 4, "#ff7a5e")
    d.ink(P((-0.36, -0.2), (-0.3, -0.1)), 4, color="#fff3b8", taper=0.3)


def h_horns(d):
    for s in (-1, 1):
        q = P(
            (s * 0.18, 0.12),
            (s * 0.28, -0.22),
            (s * 0.19, -0.5),
            (s * 0.38, -0.34),
            (s * 0.52, -0.8),
            (s * 0.57, -0.36),
            (s * 0.76, -0.46),
            (s * 0.55, -0.1),
            (s * 0.45, 0.18),
        )
        d.draw(q, "#ffc62e", 4.8, (5, 5), hg=6)
        d.ink(
            B((s * 0.36, 0.0), (s * 0.41, -0.26), (s * 0.49, -0.52)),
            3.6,
            color="#fff0a8",
            taper=0.3,
        )
        for k in range(3):
            d.ink(
                B(
                    (s * (0.3 + k * 0.02), 0.04 - k * 0.1),
                    (s * (0.38 + k * 0.02), 0.07 - k * 0.1),
                    (s * (0.46 + k * 0.02), 0.03 - k * 0.1),
                ),
                2.4,
                color="#b8781c",
            )


def h_halo(d):
    x, y = 0, TOP - 25
    d.ink(circle(x, y, 63, 17), 17, True)
    d.ink(circle(x, y, 63, 17), 8.5, True, "#ffc62e")
    d.ink(arc(x, y, 63, 3.4, 4.6, 17), 3, color="#fff3b8", taper=0.3)
    for px, py, r in (
        (-0.36, -0.44, 12),
        (0.36, -0.44, 12),
        (-0.66, -0.28, 15),
        (0.66, -0.28, 15),
        (0, -0.12, 21),
    ):
        d.draw(star(*P((px, py))[0], r, 5, 0.5), "#ffe36a", 4, (3, 3), hg=4.5)


def h_wok(d):
    for s in (-1, 1):
        d.ink(circle(s * 72, TOP + 1, 12, 10), 8, True)
        d.ink(circle(s * 72, TOP + 1, 12, 10), 2.4, True, "#8a8694")
    p = np.vstack(
        [
            B(
                (-0.76, 0.05),
                (-0.62, -0.26),
                (-0.3, -0.46),
                (0, -0.5),
                (0.3, -0.46),
                (0.62, -0.26),
                (0.76, 0.05),
            ),
            B((0.76, 0.05), (0, 0.13), (-0.76, 0.05)),
        ]
    )
    d.draw(p, "#5a5560", 5, (12, 6), hg=6.5)
    d.ink(B((-0.52, -0.16), (-0.38, -0.3), (-0.2, -0.38)), 6, color="#a9a4b4", taper=0.3)
    d.ink(B((-0.72, 0.0), (0, 0.07), (0.72, 0.0)), 2.6, color="#8a8694")
    d.draw(circle(0, TOP - 48, 7), "#3a3640", 3.6, None)


# ---- 自己头上长的 ----
def leaf(d, s, y, up, c):
    f = -1 if up else 1
    q = np.vstack(
        [
            bez(
                (0, y),
                (s * 26, y - f * -1 * 0 + (-20 if up else 14)),
                (s * 62, y + (4 if up else -9)),
            ),
            bez((s * 62, y + (4 if up else -9)), (s * 34, y + (10 if up else -14)), (0, y)),
        ]
    )
    d.draw(q, c, 4, (3, 3), hg=5)
    d.ink(
        bez((0, y), (s * 28, y + (-5 if up else 0)), (s * 52, y + (2 if up else -6))),
        2.2,
        color=dark(c, 0.45),
        taper=0.3,
    )


def g_qingtuan(d):
    for s in (-1, 1):
        leaf(d, s, -90, True, "#3f8a3a")
    d.draw(circle(0, -90, 5), "#2f6b2e", 3, None, tex=0)


def g_shoutao(d):
    for s in (-1, 1):
        leaf(d, s, 90, False, "#5fa843")


def g_liulian(d):
    for k in range(13):  # 从左腰一路长到右腰，中间的高、两头的矮
        a = -math.pi / 2 + (k - 6) * 0.335
        v = np.array([math.cos(a), math.sin(a)])
        n = np.array([-v[1], v[0]])
        L = 1.2 - 0.0022 * (k - 6) ** 2 - (0.03 if k % 2 else 0)
        q = np.array([v * 0.9 - n * 0.14, v * L, v * 0.9 + n * 0.14]) * U
        d.draw(q, "#9dbb46", 4, None)
        d.ink(np.array([v * 0.93, v * (L - 0.07)]) * U, 2.2, color="#6a7a24", taper=0.3)


def g_takoyaki(d):
    t = np.linspace(0, 1, 40)
    c = np.stack([0.02 + np.sin(t * 4.4) * 0.2 * t, -0.86 - t * 0.44], 1) * U
    w = (12.0 - t * 8.0)[:, None]
    g = np.gradient(c, axis=0)
    g /= np.hypot(g[:, 0], g[:, 1])[:, None]
    n = np.stack([-g[:, 1], g[:, 0]], 1)
    q = np.vstack([c + n * w, (c - n * w)[::-1]])
    d.draw(q, "#d85a84", 4, None)
    for k in (8, 16, 24):
        d.ink(circle(c[k][0] + 3, c[k][1], 2.6), 1.8, True, "#8a2648")


def g_tangyuan(d):
    d.ink(arc(-34, -50, 15, math.pi * 0.95, math.pi * 1.5), 6, color="#ffffff", a=0.9, taper=0.3)
    d.dot(-20, -66, 3.2, "#ffffff", 0.9)


HATS = dict(
    chef=h_chef,
    flower=h_flower,
    shades=h_shades,
    band=h_band,
    scarf=h_scarf,
    duck=h_duck,
    balloon=h_balloon,
    lid=h_lid,
    ingot=h_ingot,
    lantern=h_lantern,
    cracker=h_cracker,
    scallion=h_scallion,
    tiger=h_tiger,
    crown=h_crown,
    tanghulu=h_tanghulu,
    mill=h_mill,
    horns=h_horns,
    halo=h_halo,
    wok=h_wok,
    qingtuan=g_qingtuan,
    shoutao=g_shoutao,
    liulian=g_liulian,
    takoyaki=g_takoyaki,
    tangyuan=g_tangyuan,
)


def h_bow(d):
    """蝴蝶结"""
    y = TOP - 12
    for s in (-1, 1):
        t = np.array([(s * 5, y + 4), (s * 34, y + 38), (s * 25, y + 40), (s * 15, y + 47)], float)
        d.draw(np.vstack([t, [(0, y + 10)]]), "#d92f45", 4.2, None)
    for s in (-1, 1):
        q = bez(
            (0, y - 5), (s * 26, y - 40), (s * 66, y - 38), (s * 66, y + 2), (s * 62, y + 34),
            (s * 26, y + 28), (0, y + 6), n=60,
        )  # fmt: skip
        d.draw(q, "#ff5468", 5, (5, 6), hg=6)
        for a, b in ((34, -20), (52, -6), (36, 8)):
            d.dot(s * a, y + b, 4, "#ffe9dc")
        d.ink(bez((s * 9, y - 2), (s * 18, y - 8), (s * 26, y - 9)), 3.2, taper=0.4)
    d.draw(rrect(-11, y - 14, 22, 28, 9), "#ff5468", 4.6, (3, 4), hg=5)


def h_paddle(d):
    """球拍，别在脑袋边上"""
    x, y = P((0.4, 0.13))[0]

    def at(q):
        return turn(np.array(q, float), 0.42) + (x, y)

    d.draw(at(rrect(-6.5, -34, 13, 44, 4)), "#e0a25c", 4.4, (3, 3), hg=4)
    d.draw(at(circle(0, -62, 34, 36)), "#e23b2e", 5.2, (8, 8), True, hg=6.5)
    d.draw(
        at(bez((-27, -40), (0, -25), (27, -40), (12, -25), (0, -23), (-12, -25), (-27, -40))),
        "#f0c07a",
        3.8,
        None,
    )
    d.ink(at(bez((-20, -70), (-15, -84), (-2, -88))), 5, color="#ff9c8a", taper=0.35)


def h_cat(d):
    """猫耳朵"""
    for s in (-1, 1):
        o = bez(
            (s * 80, -48),
            (s * 82, -96),
            (s * 72, -134),
            (s * 58, -128),
            (s * 34, -108),
            (s * 15, -87),
            n=50,
        )
        o = np.vstack([o, bez((s * 15, -87), (s * 46, -78), (s * 80, -48), n=20)])
        d.draw(o, "#5a4e62", 5, (4, 5), hg=6)
        d.fill(
            bez(
                (s * 68, -68),
                (s * 70, -96),
                (s * 64, -114),
                (s * 50, -106),
                (s * 38, -92),
                (s * 54, -84),
                (s * 68, -68),
            ),
            "#ffb0c0",
            0.2,
            off=(0, 0),
        )
        for k in range(2):
            d.ink(
                poly((s * (22 + k * 9), -86 + k * 3), (s * (31 + k * 8), -97 + k * 2)),
                2.6,
                color="#8a7c94",
                taper=0.4,
            )


def h_patch(d):
    """创可贴"""

    def at(q):
        return turn(np.array(q, float), -0.42) + (-0.4 * U, -0.56 * U)

    d.draw(at(rrect(-30, -10.5, 60, 21, 10)), "#f7b27e", 4, (3, 3), hg=5)
    d.draw(at(rrect(-10.5, -10, 21, 20, 2)), "#ffe6cc", 2.6, None)
    for k in (-1, 1):
        for j in (-1, 1):
            d.dot(*at([(k * 20, j * 3.6)])[0], 1.7, "#b8703e")
            d.dot(*at([(k * 4, j * 3.6)])[0], 1.5, "#d8a47c")


# 后加的行头，排在最后，免得前头那些跟着重画
HATS2 = dict(bow=h_bow, paddle=h_paddle, cat=h_cat, patch=h_patch)


# ---- 小怪：身子半径 60，三张脸 ----
def mface(d, x, y, f, k=1.0):
    for s in (-1, 1):
        ex, ey = x + s * 19 * k, y - 4 * k
        for q in range(3):
            d.ink(
                poly(
                    (x + s * 33 * k + (q - 1) * 5 * k + 1.5, y + 5 * k),
                    (x + s * 33 * k + (q - 1) * 5 * k - 1.5, y + 13 * k),
                ),
                2.8,
                color="#ff5a5a",
                a=0.7,
                jit=0.3,
            )
        if f == 1:
            d.fill(circle(ex, ey, 11 * k), "#ffffff", 0, off=(0, 0))
            d.ink(circle(ex, ey, 11 * k), 3.6, True, over=False)
            d.dot(ex + s * -1.5, ey + 1, 4.2 * k, INK)
        else:
            d.dot(ex, ey, 6.8 * k, INK)
            d.dot(ex - 2 * k, ey - 3 * k, 2.4 * k, "#ffffff")
            d.ink(poly((ex + s * 9 * k, ey - 15 * k), (ex - s * 8 * k, ey - 9 * k)), 5 * k)
    if f == 2:
        m = bez(
            (x - 13 * k, y + 13 * k),
            (x, y + 9 * k),
            (x + 13 * k, y + 13 * k),
            (x + 9 * k, y + 29 * k),
            (x, y + 32 * k),
            (x - 9 * k, y + 29 * k),
            (x - 13 * k, y + 13 * k),
            n=40,
        )
        d.fill(m, "#a3242f", 0, off=(0, 0))
        d.fill(circle(x, y + 27 * k, 7 * k, 4.4 * k), "#ff8a8a", 0, off=(0, 0))
        d.ink(m, 4 * k, True, jit=0.5)
    elif f == 1:
        d.ink(
            bez(
                (x - 9 * k, y + 24 * k),
                (x - 3 * k, y + 18 * k),
                (x + 3 * k, y + 23 * k),
                (x + 9 * k, y + 18 * k),
            ),
            4.4 * k,
            jit=0.5,
        )
    else:
        d.ink(arc(x, y + 11 * k, 8 * k, 0.3, math.pi - 0.3, n=10), 4.4 * k, jit=0.4)


def mob(kind, f):
    def g(d):
        if kind != "gao":
            for s in (-1, 1):
                d.draw(circle(s * 24, 56, 13, 11), "#c9a888", 4.4, None)
        if kind == "xiao":
            p = bez(
                (-60, 12),
                (-54, -22),
                (-30, -48),
                (0, -62),
                (30, -48),
                (54, -22),
                (60, 12),
                (42, 46),
                (0, 56),
                (-42, 46),
                (-60, 12),
                n=110,
            )
            d.draw(p, "#fdf0dc", 5.6, (12, 11), True, hg=7.5, tex=0.5)
            for i in range(-3, 4):
                d.ink(
                    bez((i * 2, -57), (i * 7, -42), (i * 11, -29)), 3.4, color="#cfa77c", taper=0.3
                )
            d.draw(circle(0, -60, 8), "#fdf0dc", 4, None, tex=0)
            mface(d, 0, 8, f)
        elif kind == "dou":
            p = bez(
                (0, -66),
                (30, -54),
                (41, -26),
                (30, -4),
                (46, 22),
                (32, 56),
                (0, 68),
                (-32, 56),
                (-46, 22),
                (-30, -4),
                (-41, -26),
                (-30, -54),
                (0, -66),
                n=130,
            )
            d.draw(p, "#dfae66", 5.6, (11, 10), True, hg=7.5)
            for i in range(6):
                for j in range(8):
                    x, y = -30 + i * 12, -50 + j * 14
                    if (
                        (i + j) % 2
                        and abs(x) < 36 - abs(y + 26) * 0.1
                        and not (abs(x) < 30 and 0 < y < 48)
                    ):
                        d.ink(arc(x, y, 3.4, 3.4, 6.0, n=6), 2, color="#a06a2c", jit=0.2)
            mface(d, 0, 14, f, 0.9)
            if f == 2:
                q = circle(0, 34, 14, 13)
                d.draw(q, "#e8b872", 4.4, None)
                d.fill(circle(0, 35, 9, 8.5), "#5d2119", 0, off=(0, 0))
        elif kind == "pao":
            p = rrect(-41, -52, 82, 108, 20)
            d.draw(p, "#ea3424", 5.6, (12, 8), True, hg=7)
            for y in (-36, 40):
                d.draw(rrect(-41, y - 7, 82, 13, 3), "#ffc62e", 3.6, (8, 0), hg=5)
            d.ink(bez((2, -54), (6, -72), (22, -74), (28, -62)), 5.4)
            d.spark(30, -60, 9, "#ffd84d", 4)
            mface(d, 0, 2, f, 0.82)
        elif kind == "gao":
            p = rrect(-68, -50, 136, 104, 24)
            d.draw(p, "#fff8ea", 5.8, (12, 12), True, hg=8, tex=0.5)
            d.ink(bez((-58, 34), (0, 38), (58, 34)), 4, color="#d8bfa0")
            for x in (-17, 0, 17):
                d.draw(circle(x, -33, 8.5 if x == 0 else 6), "#e2283a", 3, None, tex=0)
            mface(d, 0, 4, f, 1.1)
        elif kind == "gai":
            p = circle(0, 0, 58)
            d.draw(p, "#cfdfa4", 5.6, (12, 12), True, hg=7.5)
            for i in range(-3, 4):
                d.ink(
                    bez((i * 4, -54), (i * 11, -44), (i * 15, -30)), 3, color="#8fa85a", taper=0.3
                )
            mface(d, 0, 6, f)
        else:
            p = circle(0, 0, 59)
            d.draw(p, "#ffa6c0", 5.6, (12, 12), hg=7.5)
            q = bez(
                (-24, -54),
                (-14, -38),
                (-4, -28),
                (4, -40),
                (16, -34),
                (24, -54),
                (0, -60),
                (-24, -54),
                n=60,
            )
            d.draw(q, "#3a2c40", 4, None)
            d.ink(arc(-30, -26, 15, 3.0, 4.4), 5, color="#ffffff", a=0.9, taper=0.3)
            mface(d, 0, 8, f)

    return g


def plate(d):
    p = circle(0, 0, 65)
    d.fill(p, "#fffaf0", 0.5)
    d.shade(p, 9, 9, base="#caa98a", gap=6.5)
    d.ink(circle(0, 0, 55), 4.4, True, "#3a6fb5")
    d.fill(circle(0, 0, 45), "#efe5d3", 0.6, off=(0, 0))
    d.ink(circle(0, 0, 45), 2.4, True, "#c9ad92")
    d.ink(arc(0, 0, 38, 3.6, 4.6), 4.4, color="#ffffff", taper=0.3)
    d.ink(p, 5, True)


def lid(d):
    p = circle(0, 0, 25, 70)
    d.draw(p, "#aab4be", 5, (7, 10), hg=6)
    d.ink(circle(-5, -3, 15, 52), 3, True, "#dfe6ee")
    d.ink(arc(-6, -8, 17, 2.6, 4.0, 48), 5, color="#ffffff", a=0.9, taper=0.3)
    d.draw(circle(23, 0, 11), "#6a3d2a", 4.4, (3, 3), hg=4)


def ball(d):
    p = circle(0, 0, 134)
    d.draw(p, "#b5663c", 8, (24, 24), hg=9, gap=20)
    for i in range(34):
        a, r = d.g.uniform(0, TAU), 118 * math.sqrt(d.g.random())
        x, y, q = r * math.cos(a), r * math.sin(a), d.g.uniform(5, 13)
        d.fill(circle(x, y, q, q * 0.8), "#8a4526" if i % 2 else "#d8905c", 0.4, off=(0, 0))
        if i % 3 == 0:
            d.ink(arc(x, y, q, 0.4, 3.2), 2.4, color="#6a2f18")
    for i in range(10):
        a, r = i * 2.4, 26 + i * 9
        x, y = r * math.cos(a), r * math.sin(a)
        l = turn(rrect(-11, -5, 22, 10, 4), i) + (x, y)
        d.draw(l, "#7cbc4e", 3, None, tex=0.3)
    d.gleam(p, w=12, inset=0.17)


def coin(d):
    d.draw(circle(0, 3, 61), "#c07a1c", 5, None)
    p = circle(0, 0, 59)
    d.draw(p, "#ffc62e", 4.6, (8, 8), hg=6)
    d.ink(circle(0, 0, 46), 3.4, True, "#c07a1c")
    d.gleam(p, w=5.5, inset=0.14)
    d.fill(rrect(-14, -14, 28, 28, 3), "#7a3c10", 0.5, off=(0, 0))
    d.ink(rrect(-14, -14, 28, 28, 3), 5, True)


# ---- 地图上每关是什么玩法 ----
def i_duel(d):
    for s in (-1, 1):
        q = turn(rrect(-9, -58, 18, 116, 8), s * 0.73)
        d.draw(q, "#ffc95e" if s > 0 else "#e23b2e", 5.4, (5, 3), hg=5.5)
        d.ink(
            turn(poly((-2, -46), (-2, 20)), s * 0.73),
            3,
            color="#fff3c8" if s > 0 else "#ff9a84",
            taper=0.2,
        )


def i_wave(d):
    for x, y, r in ((-29, 16, 27), (29, 16, 27), (0, -18, 31)):
        bun(d, x, y, r, "#fdf0dc")


def i_coop(d):
    for x, c in ((-27, "#fdf0dc"), (27, "#ffc7d0")):
        bun(d, x, 4, 33, c)


def i_friend(d):
    bun(d, -27, 4, 33, "#fdf0dc")
    bun(d, 27, 4, 33, "#a9d8f0")


# 联机：两部手机，各住一个点心，中间一道电波
def i_net(d):
    for x, c, skin in ((-34, "#ff9a3c", "#fdf0dc"), (34, "#4a90c8", "#a9d8f0")):
        d.draw(rrect(x - 25, -34, 50, 86, 11), c, 5.2, (5, 5), hg=5.5)
        d.draw(rrect(x - 17, -24, 34, 60, 4), "#fff8e8", 3.6, None)
        bun(d, x, 10, 15, skin)
    for r in (9, 20):
        d.ink(arc(0, -36, r, math.pi * 1.2, math.pi * 1.8, 16), 5, color="#e23b2e")


def i_cpu(d):
    bun(d, 0, 6, 44, "#ffd27a")
    d.ink(poly((0, -40), (0, -56)), 5)
    d.draw(circle(0, -60, 8), "#e23b2e", 4, None)


def i_serve(d):
    d.draw(circle(0, 28, 57, 15), "#fffaf0", 5.4, (6, 4), hg=5)
    p = np.vstack([arc(0, 20, 41, math.pi, TAU, 44), [[41, 20], [-41, 20]]])
    d.draw(p, "#ffb52e", 5.4, (10, 6), True, hg=6)
    d.draw(circle(0, -29, 8), "#e23b2e", 4.4, None)


def i_ball(d):
    d.draw(circle(0, -14, 28), "#b5663c", 5.2, (6, 6), True, hg=5.5)
    q = np.vstack([arc(0, 4, 50, 0, math.pi, 44), [[-50, 4], [50, 4]]])
    d.draw(q, "#3a7fc4", 5.4, (10, 8), hg=6)
    d.ink(bez((-42, 16), (0, 24), (42, 16)), 3, color="#cfe6ff")
    d.draw(circle(0, 4, 50, 7), "#5a9ad8", 4.4, None)
    d.c.save()
    d.c.clipPath(spath(rrect(-60, -60, 120, 62, 0)), True)
    d.draw(circle(0, -14, 28), "#b5663c", 5.2, (6, 6), True, hg=5.5)
    d.c.restore()
    d.ink(arc(0, 4, 50, 0.1, math.pi - 0.1, 7), 4.4)


def i_boss(d):
    p = poly((-48, 34), (-55, -30), (-24, -4), (0, -48), (24, -4), (55, -30), (48, 34), (0, 40))
    d.draw(p, "#ffc62e", 6, (10, 6), hg=6.5)
    d.ink(bez((-42, 22), (0, 28), (42, 22)), 3.4, color="#b8781c")
    for x, y in ((-55, -33), (0, -51), (55, -33)):
        d.draw(circle(x, y, 7.5), "#ff5a5e", 4, None)
    d.draw(circle(0, 8, 9.5), "#e2283a", 4, (3, 3), hg=4)


# ---- 配料：画在半径 62 的小碟上 ----
R = 62.0


def Q(*p):
    return np.array(p, float) * R


def ballet(d, x, y, r, c):
    d.draw(circle(x * R, y * R, r * R), c, 3.8, (r * 16, r * 16), hg=4.6)
    d.dot((x - 0.32 * r) * R, (y - 0.36 * r) * R, max(2, r * 11), "#ffffff", 0.9)


def a_yeast(d):
    for x, y, r in (
        (-0.26, 0.2, 0.22),
        (0.24, 0.24, 0.27),
        (0, -0.2, 0.32),
        (0.38, -0.18, 0.13),
        (-0.42, -0.14, 0.12),
    ):
        ballet(d, x, y, r, "#f3ddb0")


def a_chili(d):
    d.ink(bez(*Q((-0.32, -0.38), (-0.42, -0.52), (-0.54, -0.56))), 9)
    d.ink(bez(*Q((-0.32, -0.38), (-0.42, -0.52), (-0.54, -0.56))), 4.6, color="#6fae3f")
    p = bez(
        *Q(
            (-0.42, -0.3),
            (-0.2, -0.46),
            (0.14, -0.2),
            (0.38, 0.16),
            (0.56, 0.54),
            (0.12, 0.36),
            (-0.24, 0.06),
            (-0.42, -0.3),
        ),
        n=80,
    )
    d.draw(p, "#ee3322", 4.6, (5, 6), hg=5.5)
    d.ink(bez(*Q((-0.18, -0.26), (0.04, -0.04), (0.2, 0.18))), 4, color="#ffb3a0", taper=0.3)


def a_fire(d):
    p = bez(
        *Q(
            (-0.02, -0.66),
            (0.16, -0.3),
            (0.34, -0.36),
            (0.5, 0.1),
            (0.3, 0.5),
            (0, 0.56),
            (-0.3, 0.5),
            (-0.5, 0.1),
            (-0.32, -0.22),
            (-0.16, -0.12),
            (-0.02, -0.66),
        ),
        n=100,
    )
    d.draw(p, "#ff6a1f", 4.8, (5, 5), hg=5.5)
    q = bez(
        *Q((0.02, -0.14), (0.24, 0.18), (0.14, 0.46), (-0.16, 0.46), (-0.22, 0.18), (0.02, -0.14)),
        n=50,
    )
    d.fill(q, "#ffd23c", 0.4, off=(0, 0))
    d.ink(q, 2.6, True, "#c84a10")


def a_vinegar(d):
    p = Q(
        (-0.12, -0.58),
        (0.12, -0.58),
        (0.13, -0.3),
        (0.34, -0.08),
        (0.34, 0.56),
        (-0.34, 0.56),
        (-0.34, -0.08),
        (-0.13, -0.3),
    )
    d.draw(p, "#5a2a22", 4.6, (7, 4), hg=5.5)
    d.ink(Q((-0.24, 0.0), (-0.24, 0.44)), 3.6, color="#c98a7a", taper=0.3)
    d.draw(rrect(-15, 2, 32, 22, 3), "#ffe3b0", 3, None)
    d.scribble(-9, 5, 20, 16, 2, "#c8452e", 2.4)
    d.draw(rrect(-11, -44, 22, 11, 3), "#e23b2e", 3.8, None)


def a_leaven(d):
    p = bez(
        *Q(
            (-0.5, 0.16),
            (-0.44, -0.2),
            (-0.14, -0.36),
            (0.2, -0.38),
            (0.46, -0.14),
            (0.5, 0.18),
            (0.3, 0.46),
            (-0.1, 0.54),
            (-0.4, 0.42),
            (-0.5, 0.16),
        ),
        n=90,
    )
    d.draw(p, "#e3c596", 4.6, (7, 7), True, hg=5.5)
    for x, y in ((-0.16, 0.02), (0.14, -0.08), (0.02, 0.24), (0.28, 0.2), (-0.26, 0.28)):
        d.fill(circle(x * R, y * R, 4), "#a8814e", 0, off=(0, 0))
        d.ink(arc(x * R, y * R, 4, 3.3, 6.1), 1.8, color="#7a5226")


def a_sugar(d):
    for x, y, a in ((-0.24, 0.18, 0.2), (0.26, 0.22, -0.3), (0.02, -0.24, 0.5)):
        f = turn(rrect(-13, -8, 26, 20, 3), a) + (x * R, y * R)
        t = turn(poly((-13, -8), (-6, -16), (19, -16), (13, -8)), a) + (x * R, y * R)
        s = turn(poly((13, -8), (19, -16), (19, 4), (13, 12)), a) + (x * R, y * R)
        d.draw(f, "#e2f4ff", 3.4, None, tex=0.4)
        d.draw(t, "#ffffff", 3.4, None, tex=0.2)
        d.draw(s, "#b9dcf0", 3.4, None, tex=0.4)
        d.ink(f, 3.4, True)


def a_mint(d):
    for s in (-1, 1):
        q = bez(
            *Q(
                (0, 0.44),
                (s * 0.34, 0.3),
                (s * 0.6, -0.2),
                (s * 0.3, -0.34),
                (s * 0.05, -0.04),
                (0, 0.44),
            ),
            n=60,
        )
        d.draw(q, "#55bf76", 4.2, (4, 5), hg=5)
        d.ink(bez(*Q((s * 0.02, 0.36), (s * 0.24, 0.1), (s * 0.42, -0.16))), 2.6, color="#23693a")
        for k in range(3):
            x, y = s * (0.12 + k * 0.1), 0.24 - k * 0.13
            d.ink(Q((x, y), (x + s * 0.14, y + 0.0)), 1.8, color="#23693a", a=0.8)


def a_haw(d):
    d.ink(Q((-0.54, 0.6), (0.54, -0.6)), 7.4)
    d.ink(Q((-0.52, 0.58), (0.52, -0.58)), 3.4, color="#f0cd8a")
    for k in range(3):
        ballet(d, -0.28 + k * 0.28, 0.3 - k * 0.3, 0.23, "#e2283a")


def a_lard(d):
    d.draw(
        Q((-0.48, -0.12), (0.24, -0.12), (0.24, 0.42), (-0.48, 0.42)),
        "#fff7e6",
        4.2,
        (5, 5),
        hg=5,
        tex=0.4,
    )
    d.draw(
        Q((-0.48, -0.12), (-0.2, -0.38), (0.54, -0.38), (0.24, -0.12)),
        "#ffffff",
        4.2,
        None,
        tex=0.2,
    )
    d.draw(
        Q((0.24, -0.12), (0.54, -0.38), (0.54, 0.16), (0.24, 0.42)), "#ecd9b8", 4.2, None, tex=0.5
    )
    d.face(-0.12 * R, 0.12 * R, 22, "^")


def a_tapioca(d):
    for x, y in (
        (-0.36, -0.28),
        (0.2, -0.22),
        (-0.14, -0.08),
        (-0.32, 0.22),
        (0.36, 0.12),
        (0.04, 0.32),
    ):
        ballet(d, x, y, 0.17, "#6a3d2a")


def a_scallion(d):
    for k in range(6):
        a, r = k * 1.26, 0.36 * R if k else 0
        x, y = r * math.cos(a), r * math.sin(a)
        d.draw(circle(x, y, 11, 10), "#6fbf52", 3.4, None, tex=0.4)
        d.fill(circle(x, y, 5.4), "#f0ffe0", 0, off=(0, 0))
        d.ink(circle(x, y, 5.4), 2, True, "#3f7a2a")


def a_sesame(d):
    for k in range(11):
        a, r = k * 2.4, R * 0.165 * math.sqrt(k)
        q = turn(bez((-8, 0), (-3, -5), (5, -4), (8, 0), (5, 4), (-3, 5), (-8, 0)), k * 1.1) + (
            r * math.cos(a),
            r * math.sin(a),
        )
        d.draw(q, "#ffe9bd", 2.8, None, tex=0.3)


def a_malt(d):
    p = bez(
        *Q(
            (0.02, -0.64),
            (0.22, -0.2),
            (0.4, 0.16),
            (0.24, 0.5),
            (0, 0.56),
            (-0.24, 0.5),
            (-0.4, 0.16),
            (-0.2, -0.2),
            (0.02, -0.64),
        ),
        n=90,
    )
    d.draw(p, "#e8921c", 4.6, (7, 7), hg=5.5)
    d.ink(bez(*Q((-0.2, 0.06), (-0.22, 0.24), (-0.12, 0.38))), 5, color="#fff0c0", taper=0.3)


def a_osmanthus(d):
    for j, (x, y) in enumerate(((-0.24, 0.2), (0.26, 0.16), (0, -0.28))):
        for k in range(4):
            a = k * math.pi / 2 + j * 0.6
            q = turn(bez((1, 0), (7, -7), (17, -4), (17, 4), (7, 7), (1, 0)), a) + (x * R, y * R)
            d.draw(q, "#ffbe2e", 3, None, tex=0.4)
        d.dot(x * R, y * R, 3.4, "#d86a10")


def a_pepper(d):
    d.ink(Q((0, -0.6), (0, -0.3), (-0.2, 0.05)), 4, color="#5a6a24")
    d.ink(Q((0, -0.3), (0.2, 0.08)), 4, color="#5a6a24")
    for x, y in ((-0.27, 0.22), (0.25, 0.26), (0, -0.2)):
        d.draw(circle(x * R, y * R, 14.5), "#b0402c", 3.8, (4, 4), hg=4.6)
        d.ink(arc(x * R + 1, y * R + 2, 7.5, 0.3, 2.6), 4.4)
        d.ink(arc(x * R + 1, y * R + 2, 7.5, 0.3, 2.6), 2, color="#f3d9a4")


def a_shell(d):
    p = bez(
        *Q(
            (0, 0.5),
            (-0.3, 0.42),
            (-0.56, 0.02),
            (-0.36, -0.36),
            (0, -0.48),
            (0.36, -0.36),
            (0.56, 0.02),
            (0.3, 0.42),
            (0, 0.5),
        ),
        n=90,
    )
    d.draw(p, "#ff9fcb", 4.6, (7, 7), hg=5.5)
    for k in (-2, -1, 0, 1, 2):
        d.ink(
            bez(*Q((k * 0.02, 0.42), (k * 0.12, 0.0), (k * 0.17, -0.34 + abs(k) * 0.05))),
            2.8,
            color="#d8568c",
            taper=0.2,
        )
    d.ink(bez(*Q((-0.38, -0.12), (-0.26, -0.28))), 5, color="#ffffff", a=0.9, taper=0.3)


def saucer(d):
    d.fill(circle(0, 5, 65), dark("#caa98a", 0.35), 0.4, off=(0, 0))
    d.ink(circle(0, 5, 65), 4, True)
    p = circle(0, 0, 63)
    d.fill(p, "#fffaf0", 0.4)
    d.shade(p, 7, 7, base="#caa98a", gap=6)
    d.ink(circle(0, 0, 54), 3.4, True, "#3a6fb5")
    d.ink(p, 4.4, True)


ADDS = dict(
    yeast=a_yeast,
    chili=a_chili,
    fire=a_fire,
    vinegar=a_vinegar,
    leaven=a_leaven,
    sugar=a_sugar,
    mint=a_mint,
    haw=a_haw,
    lard=a_lard,
    tapioca=a_tapioca,
    scallion=a_scallion,
    sesame=a_sesame,
    malt=a_malt,
    osmanthus=a_osmanthus,
    pepper=a_pepper,
    shell=a_shell,
)


# ---- 按钮上的图标：画在 100 见方里，线要粗，缩小了也认得 ----
def L(d, *p, w=15, c=INK):
    """圆头的一笔，从头到尾一样粗，边上有一点点手抖。单线的图标都用它，放一起才像一套"""
    a = np.array(p, float) if len(p) < 3 else bez(*p)
    line(d, a, w, c)


def line(d, a, w, c=INK):
    q = skia.Path()
    q.moveTo(*map(float, a[0]))
    for x in a[1:]:
        q.lineTo(*map(float, x))
    k = skia.Paint(
        Style=skia.Paint.kStroke_Style,
        StrokeWidth=w,
        StrokeCap=skia.Paint.kRound_Cap,
        StrokeJoin=skia.Paint.kRound_Join,
    )
    o = skia.Path()
    k.getFillPath(q, o)
    f = d.paint(c)
    f.setPathEffect(  # 先抖再磨圆，不然像剪出来的
        skia.PathEffect.MakeCompose(
            skia.CornerPathEffect.Make(9), skia.DiscretePathEffect.Make(8, 0.55, 7)
        )
    )
    d.c.drawPath(skia.Simplify(o) or o, f)


def k_music(d):
    d.draw(circle(-24, 28, 15, 13), INK, 0, None, tex=0)
    d.draw(circle(28, 18, 15, 13), INK, 0, None, tex=0)
    L(d, (-11, 28), (-11, -34), w=9)
    L(d, (41, 18), (41, -44), w=9)
    d.fill(poly((-15, -36), (45, -48), (45, -28), (-15, -16)), INK, 0, off=(0, 0))


def k_sfx(d):
    d.draw(
        poly((-46, -15), (-24, -16), (4, -42), (4, 42), (-24, 16), (-46, 15)), "#ffb52e", 8, None
    )
    d.ink(arc(8, 0, 20, -0.8, 0.8), 9)
    d.ink(arc(8, 0, 40, -0.8, 0.8), 9)


def k_sfx_off(d):
    d.draw(
        poly((-46, -15), (-24, -16), (4, -42), (4, 42), (-24, 16), (-46, 15)), "#cbb79d", 8, None
    )


def k_full(d):
    for x in (-1, 1):
        for y in (-1, 1):
            L(d, (x * 12, y * 40), (x * 40, y * 40), w=13)
            L(d, (x * 40, y * 12), (x * 40, y * 40), w=13)


def k_unfull(d):
    for x in (-1, 1):
        for y in (-1, 1):
            L(d, (x * 14, y * 42), (x * 14, y * 14), w=13)
            L(d, (x * 42, y * 14), (x * 14, y * 14), w=13)


def k_turn(d):  # 一台斜着的手机，两头各一个转弯的箭头
    d.draw(turn(rrect(-17, -31, 34, 62, 8), 0.7), "#fff6ea", 10, None, tex=0)
    for s in (0, math.pi):
        a = arc(0, 0, 45, s - 1.72, s - 0.32)
        d.ink(a, 9)
        t = a[-1]
        q = turn(poly((-15, -5), (15, -11), (4, 17)), s) + t
        d.draw(q, INK, 3, None, tex=0)


def k_pause(d):
    for x in (-19, 19):
        d.draw(rrect(x - 11, -37, 22, 74, 6), INK, 0, None, tex=0)
        d.ink(rrect(x - 11, -37, 22, 74, 6), 3, True)


def chevron(d, x, s, w=17):
    line(d, poly((x - s * 14, -30), (x + s * 14, 0), (x - s * 14, 30)), w)


def k_left(d):
    chevron(d, -2, -1)


def k_right(d):
    chevron(d, 2, 1)


def k_skip(d):
    chevron(d, -18, 1, 15)
    chevron(d, 20, 1, 15)


# 问号和 i 是一对：一样高，一样粗，点一样大
def k_info(d):
    line(d, poly((0, -38), (0, -37.5)), 23)
    L(d, (0, -8), (0, 40), w=19)


def k_help(d):
    top = arc(0, -23, 24, -math.pi * 1.04, math.pi * 0.2)
    line(d, np.vstack([top, bez(top[-1], (6, 0), (0, 13))[1:]]), 17)
    line(d, poly((0, 38), (0, 38.5)), 23)


def k_gear(d):
    p = []
    for i in range(8):
        a = i * TAU / 8
        for q, r in ((-0.27, 34), (-0.19, 50), (0.19, 50), (0.27, 34)):
            p.append((r * math.cos(a + q), r * math.sin(a + q)))
    d.draw(np.array(p), "#b9c0c8", 7.5, (7, 7), hg=8)
    d.draw(circle(0, 0, 15), "#fff1d6", 7, None, tex=0)


def k_hat(d):
    i_boss(Shift(d, 0.92, (0, 4)))


class Shift:
    """把一样东西缩放着画进来"""

    def __init__(self, d, k, at=(0, 0)):
        self.d, self.k, self.at = d, k, at

    def __getattr__(self, n):
        f = getattr(self.d, n)
        if not callable(f):
            return f

        def g(*a, **q):
            self.d.c.save()
            self.d.c.translate(*self.at)
            self.d.c.scale(self.k, self.k)
            r = f(*a, **q)
            self.d.c.restore()
            return r

        return g


def k_book(d):
    d.draw(rrect(-40, -42, 82, 86, 7), "#e23b2e", 7.5, (6, 6), hg=7)
    d.fill(rrect(-28, -33, 62, 66, 4), "#fff1d6", 0.4, off=(0, 0))
    d.ink(rrect(-28, -33, 62, 66, 4), 4, True)
    d.draw(circle(4, 0, 18, 16), "#ffb52e", 5.6, (4, 4), hg=5)
    L(d, (-34, -40), (-34, 42), w=4)


def k_tale(d):
    p = np.vstack([arc(0, -9, 46, math.pi * 0.62, math.pi * 2.52, 34)])
    p = np.vstack([p, [(4, 24), (-26, 46)]])
    d.draw(p, "#fff6e2", 7.5, (6, 6), hg=7)
    for x in (-20, 0, 20):
        d.dot(x, -8, 6.5, INK)


def k_medal(d):
    for s in (-1, 1):
        q = poly((s * 4, 6), (s * 34, 0), (s * 42, 48), (s * 24, 38), (s * 10, 52))
        d.draw(q, "#e23b2e", 6, (4, 4), hg=6)
    d.draw(circle(0, -14, 36), "#ffb52e", 7, (6, 6), hg=6.5)
    d.draw(star(0, -13, 21, 5, 0.52), "#fff3b8", 4.4, None, tex=0.3)


def k_swap(d):
    for s in (-1, 1):
        y = s * 21
        L(d, (-s * 38, y), (s * 36, y), w=12)
        line(d, poly((s * 20, y - 15), (s * 37, y), (s * 20, y + 15)), 12)


def mouse(k):
    """鼠标：1 亮左键，2 亮右键"""

    def g(d):
        body = rrect(-34, -52, 68, 104, 33)
        d.draw(body, "#fffaf0", 0, (7, 7), hg=6.5)
        d.c.save()
        d.c.clipPath(spath(body), True)
        s = -1 if k == 1 else 1
        d.fill(poly((0, -56), (s * 40, -56), (s * 40, -10), (0, -10)), "#ffb52e", 0.4, off=(0, 0))
        d.c.restore()
        d.ink(body, 7, True)
        d.ink(bez((-33, -10), (0, -6), (33, -10)), 5.4)
        d.ink(poly((0, -50), (0, -9)), 5.4)
        d.draw(rrect(-5.5, -40, 11, 22, 5), "#8b5a48", 4, None, tex=0)

    return g


def stick(d):
    d.draw(circle(0, 0, 50), "#8b7a78", 7, (8, 8), hg=7)
    d.draw(circle(0, 0, 33), "#fffaf0", 6, (6, 6), hg=6)


def k_cross(d):
    d.ink(bez((-44, -40), (0, 2), (44, 42)), 12, color="#d8371f")


def st_on(d):
    p = star(0, 0, 60, 5, 0.54)
    p = np.vstack(
        [
            bez(p[i - 1] * 0.12 + p[i] * 0.88, p[i], p[(i + 1) % 10] * 0.12 + p[i] * 0.88, n=8)
            for i in range(10)
        ]
    )
    d.draw(p, "#ffb52e", 9, (8, 8), hg=7)
    d.ink(bez((-14, -28), (-20, -12), (-34, -10)), 7, color="#fff6d0", taper=0.35)


def st_off(d):
    p = star(0, 0, 60, 5, 0.54)
    p = np.vstack(
        [
            bez(p[i - 1] * 0.12 + p[i] * 0.88, p[i], p[(i + 1) % 10] * 0.12 + p[i] * 0.88, n=8)
            for i in range(10)
        ]
    )
    d.draw(p, "#8b5a48", 9, (8, 8), hg=7)


# ---- 成就牌子的底盘、五种玩法 ----
def b_on(d):
    p = circle(0, 0, 62)
    d.draw(p, "#ffb52e", 7, (6, 6), hg=6)
    q = circle(0, 0, 50)
    d.fill(q, "#fff6e2", 0.6, off=(0, 0))
    d.ink(q, 3.6, True, "#b8781c")
    d.ink(arc(0, 0, 56, 3.5, 4.5), 4, color="#fff3b8", taper=0.3)


def b_off(d):
    p = circle(0, 0, 62)
    d.draw(p, "#7d5a43", 7, (6, 6), hg=6)
    q = circle(0, 0, 50)
    d.fill(q, "#5a3a2c", 0.6, off=(0, 0))
    d.ink(q, 3.6, True, "#40261c")


def blob(d, x, y, r, c, mood="u"):
    d.draw(circle(x, y, r), c, 5, (r * 0.2, r * 0.2), True, hg=5.5)
    d.face(x, y, r, mood)


def kd_0(d):
    blob(d, -19, 8, 20, "#fff6ea")
    blob(d, 20, -4, 25, "#ffb3c7")


def kd_1(d):
    blob(d, -23, 15, 16, "#e2a65c")
    blob(d, 23, 15, 16, "#a9cf7f")
    blob(d, 0, -11, 20, "#f5d879")


def kd_2(d):
    d.draw(circle(0, 12, 42, 19), "#ffffff", 5, (4, 4), hg=5)
    d.ink(circle(0, 11, 33, 13), 2.6, True, "#3a6fb5")
    for x, y in ((-19, 0), (19, 0), (0, -8)):
        blob(d, x, y, 13, "#fff0c8")


def kd_3(d):
    d.draw(circle(0, 0, 31), "#b5663c", 5.4, (6, 6), True, hg=5.5)
    for k in range(6):
        a = k * 1.05 + 0.4
        d.ink(
            turn(poly((-4, 0), (5, 0)), k) + (17 * math.cos(a), 17 * math.sin(a)),
            5,
            color="#7cbc4e",
        )


def kd_4(d):
    blob(d, 0, 12, 27, "#ff9db0")
    s = Shift(d, 0.46, (0, 32))
    h_crown(s)


# ---- 能染色的白团子、蒸屉、心、小圆点、盘子牌子 ----
def white_bun(d):
    d.draw(circle(0, 0, 60), "#ffffff", 6.5, (13, 13), True, hg=8, tex=0.5)


def bun_face(d):
    d.face(0, -4, 60, "u")


def basket(on):
    def g(d):
        a, b, line = ("#dfab62", "#f9e6ba", "#caa163") if on else ("#7d5a43", "#5a3a2c", "#6e4c3a")
        d.draw(circle(0, 8, 104), dark(a, 0.3), 6, None)
        d.draw(circle(0, 0, 104), a, 6, (10, 10), hg=7)
        for k in range(26):
            t = k * TAU / 26
            d.ink(
                poly((90 * math.cos(t), 90 * math.sin(t)), (102 * math.cos(t), 102 * math.sin(t))),
                2.2,
                color=dark(a, 0.35),
                a=0.8,
            )
        q = circle(0, 0, 87)
        d.fill(q, b, 1.0, ang=0, gap=13, off=(0, 0))
        d.c.save()
        d.c.clipPath(spath(q), True)
        for k in range(-6, 7):
            d.ink(poly((k * 14.5, -90), (k * 14.5 + 1, 90)), 3, color=line, a=0.75)
        d.shade(turn(q, math.pi), -10, -10, base="#8a5a3a", gap=7)
        d.c.restore()
        d.ink(q, 5, True)

    return g


def heart(c):
    def g(d):
        p = bez(
            (0, 44),
            (-44, 6),
            (-42, -28),
            (-18, -38),
            (0, -18),
            (18, -38),
            (42, -28),
            (44, 6),
            (0, 44),
            n=100,
        )
        d.draw(p, c, 8, (7, 7), hg=7)
        d.ink(
            bez((-28, -8), (-26, -21), (-16, -25)),
            7,
            color="#ffffff",
            a=0.9 if c == RED else 0.25,
            taper=0.35,
        )

    return g


def pip(c, on):
    def g(d):
        d.draw(circle(0, 0, 44), c, 9, (8, 8), hg=7)
        if on:
            d.ink(arc(0, 0, 26, 3.4, 4.5), 7, color="#ffffff", a=0.9, taper=0.35)

    return g


def nodeplate(c, inner, on=True):
    def g(d):
        d.draw(circle(0, 10, 104, 84), dark(c, 0.35), 6, None)
        d.draw(circle(0, 0, 104, 84), c, 6, (9, 9), hg=7)
        q = circle(0, 0, 80, 64)
        d.fill(q, inner, 0.8, off=(0, 0))
        d.ink(q, 3.6, True, dark(c, 0.35))
        if on:
            d.ink(arc(0, 0, 92, 3.5, 4.4, 73), 6, color="#ffffff", a=0.95, taper=0.3)

    return g


def boomer(k):
    def g(d):
        cs = [
            ["#a3242f"],
            ["#ffb3c7", "#ff7a9c", "#fff0f4", "#e8425f"],
            ["#ffc62e"],
            ["#fffbe8", "#ffe08a"],
            ["#2a2434"],
            ["#ffb52e", "#ff6a3d", "#49b6e8", "#7cc14a", "#ff7ad0", "#b79bff"],
            ["#ffb52e", "#ff6a3d", "#49b6e8", "#7cc14a", "#ff7ad0", "#b79bff"],
        ][k]
        if k in (0, 4):
            p = []
            for i in range(80):
                a = i * TAU / 80
                p.append(
                    (
                        math.cos(a) * (30 + 15 * abs(math.sin(a * 4.5)) ** 0.7),
                        math.sin(a) * (30 + 15 * abs(math.sin(a * 4.5 + 0.4)) ** 0.7),
                    )
                )
            d.draw(np.array(p), cs[0], 5, (6, 6), hg=6)
            for a, r in ((0.5, 54), (2.4, 56), (4.1, 53), (5.5, 55)):
                d.draw(circle(r * math.cos(a), r * math.sin(a), 6.5), cs[0], 3.6, None)
            if k == 4:
                d.draw(rrect(-13, -13, 26, 26, 3), "#d8371f", 0, None)
            else:
                d.ink(bez((-20, -6), (-16, -18), (-4, -22)), 5, color="#ffd0d0", taper=0.35)
            return
        for j in range(8):
            a = j * TAU / 8 + 0.2
            r = 46 if j % 2 else 30
            x, y, c = r * math.cos(a), r * math.sin(a), cs[j % len(cs)]
            if k == 1:
                q = turn(
                    bez((0, -15), (9, -4), (6, 11), (0, 14), (-6, 11), (-9, -4), (0, -15)), a
                ) + (x, y)
                d.draw(q, c, 4, None, tex=0.4)
            elif k == 2:
                if j % 2:
                    coin(Shift(d, 0.26, (x, y)))
            elif k == 3:
                for i in range(3):
                    d.draw(
                        circle(x + 6 * math.cos(i * 2.1 + a), y + 6 * math.sin(i * 2.1 + a), 8),
                        c,
                        3,
                        None,
                        tex=0.3,
                    )
            elif k == 5:
                d.ink(
                    poly(
                        (16 * math.cos(a), 16 * math.sin(a)), (56 * math.cos(a), 56 * math.sin(a))
                    ),
                    10,
                )
                d.ink(
                    poly(
                        (17 * math.cos(a), 17 * math.sin(a)), (55 * math.cos(a), 55 * math.sin(a))
                    ),
                    5,
                    color=c,
                )
            else:
                d.draw(circle(x, y, 13), c, 4, (3, 3), hg=4)
        if k == 2:
            coin(Shift(d, 0.4))

    return g


def lid_side(d):
    """蒸笼盖，侧着看。平口在 y=0"""
    p = np.vstack([arc(0, 0, 194, math.pi, TAU, 186, 90), [[194, 0], [-194, 0]]])
    d.draw(circle(0, -190, 21), "#b5813c", 6, (5, 5), hg=5)
    d.fill(p, "#f2d49a", 1.0, ang=-0.3)
    for k in range(6):
        d.ink(
            arc(0, -4, 194 * (0.18 + k * 0.145), math.pi, TAU, 186 * (0.18 + k * 0.145)),
            4,
            color="#c99a52",
            a=0.9,
        )
    for k in range(-3, 4):
        d.ink(
            bez((k * 52, -6), (k * 42, -110 + abs(k) * 12), (k * 10, -182)),
            3,
            color="#c99a52",
            a=0.7,
        )
    d.shade(p, 18, 10, base="#c99a52", gap=9)
    d.ink(p, 7, True)
    d.draw(rrect(-200, -14, 400, 20, 6), "#d8a85c", 6, (10, 4), hg=6)


def tray(d):
    """蒸笼一层，侧着看"""
    p = rrect(-192, -34, 384, 68, 16)
    d.fill(p, "#e8bd72", 1.0, ang=0, gap=13)
    for k in range(-9, 10):
        d.ink(poly((k * 20, -32), (k * 20 + 1, 32)), 2.4, color="#c08f4a", a=0.6)
    d.draw(rrect(-192, 10, 384, 13, 3), "#c08f4a", 3, None)
    d.shade(p, 14, 8, base="#c08f4a", gap=8)
    d.gleam(p, w=5, inset=0.1)
    d.ink(p, 6.5, True)


def hand(d):
    """指着的手，指尖在原点"""
    p = bez(
        (-17, 6),
        (-14, -14),
        (0, -19),
        (14, -14),
        (18, 6),
        (19, 56),
        (34, 50),
        (50, 60),
        (52, 66),
        (68, 62),
        (82, 74),
        (86, 100),
        (84, 132),
        (66, 160),
        (30, 170),
        (2, 160),
        (-28, 128),
        (-46, 98),
        (-40, 82),
        (-26, 84),
        (-17, 96),
        (-17, 6),
        n=170,
    )
    d.draw(p, "#fff1d6", 7, (10, 9), hg=8)
    for x, y in ((19, 58), (52, 68)):
        d.ink(bez((x, y), (x + 3, y + 14), (x + 1, y + 28)), 5)
    d.ink(arc(0, -2, 9, 3.6, 5.8), 4, color="#e0a080")


def arrowtail(d):
    """气泡的小尾巴"""
    d.draw(poly((-24, -16), (24, -16), (3, 38)), PAPER, 0, None, tex=0.5)
    d.ink(poly((-24, -6), (2, 40)), 6.5)
    d.ink(poly((24, -6), (2, 40)), 6.5)


# ---- 馋猫、炮仗、秤，客人的脾气 ----
def cat(f):
    """馋猫，从正面看。0 溜达 1 吓一跳 2 埋头吃"""

    def g(d):
        tail = bez((44, 34), (84, 40), (92, 2), (70, -16), (62, -34))
        d.ink(tail, 21, taper=0.12)
        d.ink(tail, 12, color="#f2a24a", taper=0.12, over=False)
        for s in (-1, 1):
            d.draw(circle(s * 27, 56, 15, 11), "#fff3dc", 4.4, None)
        body = bez((-52, 20), (-44, 58), (0, 64), (44, 58), (52, 20), (0, 0), (-52, 20), n=80)
        d.draw(body, "#f2a24a", 5.6, (10, 9), True, hg=7)
        up = -10 if f == 1 else 0
        for s in (-1, 1):
            e = poly((s * 55, -14), (s * 50, -70 + up), (s * 13, -46))
            d.draw(e, "#f2a24a", 5.6, None)
            d.fill(poly((s * 47, -26), (s * 45, -54 + up), (s * 25, -42)), "#ffc2cb", 0, off=(0, 0))
        head = circle(0, -4, 61, 50)
        d.draw(head, "#f7ad55", 5.8, (12, 11), True, hg=7.5)
        for x in (-15, 0, 15):  # 脑门上三道
            d.ink(
                bez((x, -50), (x * 0.8, -40), (x * 0.7, -29 - abs(x) * 0.2)),
                5.4,
                color="#b8621e",
                taper=0.35,
            )
        d.fill(circle(0, 18, 25, 18), "#fff3dc", 0.3, off=(0, 0))
        for s in (-1, 1):
            for k in (-1, 1):
                d.ink(poly((s * 34, 12 + k * 5), (s * 74, 8 + k * 13)), 3, taper=0.3)
            x = s * 26
            if f == 0:
                d.fill(circle(x, -8, 13, 12), "#fff8c8", 0, off=(0, 0))
                d.ink(circle(x, -8, 13, 12), 3.8, True, over=False)
                d.fill(circle(x + 2, -8, 4, 9.5), INK, 0, off=(0, 0))
                d.ink(poly((x - 15, -19), (x + 15, -19)), 5.5)
            elif f == 1:
                d.fill(circle(x, -9, 15), "#ffffff", 0, off=(0, 0))
                d.ink(circle(x, -9, 15), 4, True, over=False)
                d.dot(x, -8, 4.4, INK)
            else:
                d.ink(arc(x, -2, 11, math.pi + 0.3, TAU - 0.3, n=12), 5.4, jit=0.4)
        d.fill(poly((-6, 7), (6, 7), (0, 14)), "#e8627a", 0, off=(0, 0))
        if f == 1:
            d.draw(circle(0, 27, 8, 10), "#a3242f", 4, None, tex=0)
        elif f == 2:
            q = bez((-15, 18), (0, 15), (15, 18), (11, 38), (0, 42), (-11, 38), (-15, 18), n=40)
            d.draw(q, "#a3242f", 4, None, tex=0)
            d.fill(circle(0, 36, 8, 5), "#ff8a8a", 0, off=(0, 0))
        else:
            for s in (-1, 1):
                d.ink(bez((0, 15), (s * 2, 24), (s * 13, 22)), 4, jit=0.4)

    return g


def bomb(d):
    """一串大炮仗，顶在头上。捻子的火另画"""
    d.ink(bez((0, -46), (4, -66), (24, -70), (34, -58)), 9)
    d.ink(bez((0, -46), (4, -66), (24, -70), (34, -58)), 4, color="#e8c89a", over=False)
    for x, a in ((-31, -0.24), (31, 0.24), (0, 0.0)):
        p = turn(rrect(-19, -44, 38, 88, 10), a) + (x, 6 + abs(x) * 0.12)
        d.draw(p, "#ea3424", 6, (8, 6), hg=6.5)
        for y in (-31, 31):
            q = turn(rrect(-19, y - 6, 38, 12, 3), a) + (x, 6 + abs(x) * 0.12)
            d.draw(q, "#ffc62e", 3.8, None, tex=0.3)
    p = rrect(-47, -7, 94, 22, 8)
    d.draw(p, "#ffd257", 5, (6, 5), hg=5)
    d.draw(circle(0, 4, 13), "#fff3c4", 4, None, tex=0)
    d.ink(poly((-5, 0), (5, 8)), 3.6, color="#d8371f")
    d.ink(poly((5, 0), (-5, 8)), 3.6, color="#d8371f")


def beam(d):
    """秤杆，转着画，中间是原点"""
    p = np.vstack([bez((-176, -5), (0, -11), (176, -5)), bez((176, 5), (0, 11), (-176, 5))])
    d.draw(p, "#d8973c", 6, (4, 6), hg=6)
    for k in range(-7, 8):
        if k:
            d.dot(k * 22, 0, 2.6, "#7a3c10")
    for s in (-1, 1):
        d.draw(circle(s * 170, 0, 9), "#ffc62e", 5, None, tex=0)
    d.draw(circle(0, 0, 17), "#ffc62e", 5.6, (4, 4), hg=5)
    d.draw(circle(0, 0, 6), "#e23b2e", 3.6, None, tex=0)


def pan(d):
    """秤盘，吊着的那点是原点"""
    for x in (-44, 44):
        d.ink(poly((0, 0), (x, 52)), 4)
    p = np.vstack([arc(0, 52, 54, 0, math.pi, 25), [[-54, 52], [54, 52]]])
    d.draw(p, "#ffc62e", 5.6, (7, 6), hg=5.5)
    d.draw(circle(0, 52, 54, 7), "#ffe08a", 4.4, None, tex=0.3)
    d.draw(circle(0, 0, 6), "#ffe08a", 4, None, tex=0)


def t_rush(d):
    """赶时间：闹钟"""
    for s in (-1, 1):
        d.draw(circle(s * 25, -36, 15, 12), "#ffc62e", 5, None)
        d.ink(poly((s * 22, 34), (s * 32, 48)), 8)
    d.draw(circle(0, 2, 40), "#e23b2e", 6, (6, 6), hg=6)
    d.draw(circle(0, 2, 28), "#fffaf0", 4.4, None, tex=0.3)
    L(d, (0, 4), (0, -16), w=7)
    L(d, (0, 4), (14, 10), w=7)


def t_big(d):
    """胃口大：一大碗堆尖了"""
    for x, y, r in ((-21, -10, 17), (21, -10, 17), (0, -28, 19)):
        d.draw(circle(x, y, r), "#fff1d6", 5, (4, 4), hg=5)
    p = np.vstack([arc(0, 2, 47, 0, math.pi, 42), [[-47, 2], [47, 2]]])
    d.draw(p, "#3a7fc4", 6, (8, 6), hg=6)
    d.ink(bez((-39, 16), (0, 24), (39, 16)), 4, color="#cfe6ff")


def t_picky(d):
    """嘴刁：只要大火炒的"""
    p = bez(
        (0, -52),
        (16, -26),
        (38, -8),
        (38, 22),
        (20, 46),
        (-20, 46),
        (-38, 22),
        (-34, -4),
        (-18, -14),
        (-14, -30),
        (0, -52),
        n=90,
    )
    d.draw(p, "#ff6a2a", 6.5, (7, 6), hg=6)
    d.fill(
        bez((2, -16), (18, 6), (18, 26), (0, 40), (-18, 26), (-16, 6), (2, -16), n=60),
        "#ffd84d",
        0.3,
        off=(0, 0),
    )


def i_scale(d):
    d.draw(poly((-8, 48), (-5, -34), (5, -34), (8, 48)), "#b5813c", 4.6, None)
    d.draw(rrect(-28, 42, 56, 12, 5), "#b5813c", 5, (4, 3), hg=5)
    d.ink(poly((-46, -20), (46, -42)), 10)
    d.ink(poly((-44, -20), (44, -41)), 4.4, color="#ffc62e", over=False)
    for x, y in ((-44, -18), (44, -39)):
        for s in (-1, 1):
            d.ink(poly((x, y), (x + s * 17, y + 28)), 3.4)
        q = np.vstack([arc(x, y + 28, 22, 0, math.pi, 13), [[x - 22, y + 28], [x + 22, y + 28]]])
        d.draw(q, "#ffc62e", 5, (4, 3), hg=5)
    d.draw(circle(-44, 0, 13), "#fff1d6", 4.4, (3, 3), hg=4)
    d.draw(circle(0, -31, 8), "#e23b2e", 4.4, None)


def i_bomb(d):
    bomb(Shift(d, 0.86, (-2, 8)))
    d.spark(27, -43, 13, "#ffd84d", 5)


def i_ring(d):
    d.draw(circle(0, 10, 58, 40), "#d8542a", 5.6, (6, 6), hg=6)
    for s in (-1, 1):
        d.ink(bez((s * 30, 34), (s * 40, 30), (s * 47, 22)), 4, color="#ffb648", taper=0.3)
    d.draw(circle(0, 8, 42, 26), "#8a5426", 5, None)
    d.draw(circle(0, 2, 42, 26), "#efc488", 5, (5, 4), hg=5)
    for y in (-8, 4, 14):
        w = 38 * math.sqrt(max(0.1, 1 - ((y - 2) / 26) ** 2))
        d.ink(poly((-w, y), (w, y)), 2.6, color="#8a5426")
    d.draw(circle(-15, -14, 14), "#fff1d6", 4.6, (3, 3), hg=4)
    d.draw(circle(16, -16, 17), "#ffb3c7", 4.6, (4, 4), hg=4)


def i_rally(d):
    """打来回：一边一个，烫手的面团在当中飞"""
    d.ink(poly((0, 30), (0, 50)), 5, color="#8a5426")
    d.ink(bez((-34, -22), (0, -62), (34, -22)), 4.6, color="#ff8a2e", taper=0.35)
    d.draw(circle(-36, 18, 23), "#fff1d6", 5, (5, 5), hg=5)
    d.draw(circle(36, 18, 23), "#ffb3c7", 5, (5, 5), hg=5)
    for s in (-1, 1):
        for e in (-7, 7):
            d.dot(s * 34 + e, 14, 3.2, "#3a1712")
        d.draw(circle(s * 33, 24, 4.6, 5), "#7a2a22", 2.6, None)
    d.draw(circle(4, -42, 14), "#ffb52e", 5, (4, 4), hg=4)


def kd_5(d):
    i_scale(Shift(d, 0.74, (0, 0)))


def kd_6(d):
    i_bomb(Shift(d, 0.72, (0, 0)))


def kd_7(d):
    i_ring(Shift(d, 0.72, (0, 0)))


def kd_8(d):
    i_rally(Shift(d, 0.74, (0, 4)))


def spiky(r, k, n, seed, lean=0.0):
    """漫画里“砰”的那种尖角：长短不齐"""
    g = np.random.default_rng(seed)
    p = []
    for i in range(n * 2):
        a = i * math.pi / n + g.uniform(-0.07, 0.07) + lean
        q = r * (g.uniform(0.80, 1.0) if i % 2 == 0 else k * g.uniform(0.92, 1.08))
        p.append((math.cos(a) * q, math.sin(a) * q))
    return poly(*p)


def pow_(d):
    d.draw(spiky(150, 0.70, 13, 3), "#ff7a2e", 9, (9, 9), hg=9)
    d.fill(spiky(122, 0.66, 13, 3, 0.03), "#ffc93c", 0.5, off=(0, 0))
    d.fill(spiky(90, 0.66, 11, 8), "#fff3c4", 0.3, off=(0, 0))


def whack(d):
    d.draw(spiky(72, 0.52, 8, 5), "#ffd257", 6.5, (4, 4), hg=6)
    d.fill(spiky(46, 0.52, 8, 5, 0.04), "#fff7dc", 0.3, off=(0, 0))


if __name__ == "__main__":
    item("pow", -164, -164, 164, 164, 1, pow_)
    item("whack", -80, -80, 80, 80, 1, whack)
    item("bun", -76, -76, 76, 76, 1.25, white_bun)
    item("bunface", -76, -76, 76, 76, 1.25, bun_face)
    item("basket1", -116, -116, 116, 124, 1, basket(True))
    item("basket0", -116, -116, 116, 124, 1, basket(False))
    item("heart1", -56, -56, 56, 56, 1, heart(RED))
    item("heart0", -56, -56, 56, 56, 1, heart("#6b3a2c"))
    item("pip1", -56, -56, 56, 56, 1, pip(YOLK, True))
    item("pip0", -56, -56, 56, 56, 1, pip("#6b3a2c", False))
    item("pip2", -56, -56, 56, 56, 1, pip("#cdbb9f", False))
    item("pip3", -56, -56, 56, 56, 1, pip(RED, True))
    item("node1", -116, -100, 116, 108, 1, nodeplate("#fffaf0", "#efe2cc"))
    item("node2", -116, -100, 116, 108, 1, nodeplate("#ffb52e", "#ffd98a"))
    item("node3", -116, -100, 116, 108, 1, nodeplate("#fffaf0", "#ffcfc4"))
    item("node0", -116, -100, 116, 108, 1, nodeplate("#6a4a48", "#543634", False))
    for k in range(7):
        item(f"boom{k}", -72, -72, 72, 72, 1, boomer(k))
    item("lidside", -212, -222, 212, 16, 1, lid_side)
    item("tray", -204, -44, 204, 44, 1, tray)
    item("hand", -60, -36, 104, 184, 1, hand)

ICONS = dict(
    music=k_music,
    sfx=k_sfx,
    sfx_off=k_sfx_off,
    full=k_full,
    unfull=k_unfull,
    turn=k_turn,
    pause=k_pause,
    left=k_left,
    right=k_right,
    skip=k_skip,
    info=k_info,
    gear=k_gear,
    hat=k_hat,
    book=k_book,
    tale=k_tale,
    medal=k_medal,
    swap=k_swap,
    cross=k_cross,
)

if __name__ == "__main__":
    for n, f in ICONS.items():
        item(f"icon_{n}", -64, -64, 64, 64, 1, f)
    for k in (1, 2):
        item(f"mouse{k}", -56, -64, 56, 64, 1, mouse(k))
    item("stick", -60, -60, 60, 60, 1, stick)
    item("star1", -72, -72, 72, 72, 1, st_on)
    item("star0", -72, -72, 72, 72, 1, st_off)
    item("badge1", -72, -72, 72, 72, 1, b_on)
    item("badge0", -72, -72, 72, 72, 1, b_off)
    for k in range(8):
        item(f"kind{k}", -64, -64, 64, 64, 1, globals()[f"kd_{k}"])
    for n, f in HATS.items():
        item(f"hat_{n}", -150, -262, 150, 130, 1, f)
    for k in ("xiao", "dou", "pao", "gao", "gai", "tang"):
        for f in range(3):
            item(f"mob_{k}{f}", -84, -88, 84, 84, 1, mob(k, f))
    for f in range(3):
        item(f"mob_mao{f}", -88, -92, 100, 84, 1, cat(f))
    item("bomb", -70, -84, 70, 70, 1, bomb)
    item("beam", -192, -30, 192, 30, 1, beam)
    item("pan", -66, -14, 66, 92, 1, pan)
    for n, f in dict(rush=t_rush, big=t_big, picky=t_picky).items():
        item(f"taste_{n}", -60, -64, 60, 60, 1, f)
    item("plate", -76, -76, 76, 76, 1, plate)
    item("lid", -50, -80, 50, 80, 1, lid)
    item("ball", -150, -150, 150, 150, 1, ball)
    item("coin", -72, -72, 72, 72, 1, coin)
    nodes = dict(duel=i_duel, wave=i_wave, serve=i_serve, ball=i_ball, boss=i_boss)
    nodes |= dict(
        scale=i_scale,
        bomb=i_bomb,
        ring=i_ring,
        coop=i_coop,
        rally=i_rally,
        friend=i_friend,
        net=i_net,
        cpu=i_cpu,
    )
    for n, f in nodes.items():
        item(f"node_{n}", -72, -72, 72, 72, 1, f)
    item("saucer", -76, -76, 76, 80, 1, saucer)
    for n, f in ADDS.items():
        item(f"add_{n}", -56, -56, 56, 56, 1.25, f)
    item("kind8", -64, -64, 64, 64, 1, kd_8)
    item("icon_help", -64, -64, 64, 64, 1, k_help)
    for n, f in HATS2.items():
        item(f"hat_{n}", -150, -262, 150, 130, 1, f)
    print(sheet.save(f"{sys.argv[1]}/things.webp", "things", ITEMS, 88, 1536))
