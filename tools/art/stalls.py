"""夜市的八个摊子。每个出两张：back 是摊子里头，front 是柜台、货和雨棚，掌柜站在两张中间。
招牌和布帘上的字、“已入伙”的牌子由游戏写。

python stalls.py 输出目录 [第几摊...]
"""

import math
import os
import sys

import numpy as np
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
    light,
    mix,
    poly,
    rrect,
    spath,
    turn,
)

W, H = 720, 530  # 和 street.gd 的 FC 一致，落地点在 (360, 515)
K = 1.3
CLOTH = ["#d8371f", "#2f7a5f", "#e0852a", "#8a5ac8", "#2f8fc0", "#c8a020", "#5a4a68", "#c4202a"]
WOOD = ["#b9713a", "#c98a50", "#a8623a", "#b9727a", "#5f9ab8", "#c79a5a", "#7a5248", "#a83a2c"]


def plank(d, x, y, w, h, c, line=4, knots=1):
    """一块木板，带木纹和钉子"""
    p = rrect(x, y, w, h, 4)
    d.fill(p, c, 1.0, ang=0.02 if w > h else math.pi / 2, gap=11)
    n = max(2, int(min(w, h) / 9))
    for i in range(n):  # 木纹
        t = (i + 0.5 + d.g.uniform(-0.2, 0.2)) / n
        a, b = sorted(d.g.uniform(0.02, 0.98, 2))
        if b - a < 0.25:
            b = min(0.98, a + 0.4)
        if w > h:
            q = bez(
                (x + w * a, y + h * t),
                (x + w * (a + b) / 2, y + h * t + d.g.uniform(-2, 2)),
                (x + w * b, y + h * t),
            )
        else:
            q = bez(
                (x + w * t, y + h * a),
                (x + w * t + d.g.uniform(-2, 2), y + h * (a + b) / 2),
                (x + w * t, y + h * b),
            )
        d.ink(q, 1.8, color=dark(c, 0.5), a=0.55, taper=0.3)
    for _ in range(knots):
        kx, ky = x + w * d.g.uniform(0.15, 0.85), y + h * 0.5
        r = min(w, h) * 0.16
        d.ink(circle(kx, ky, r * 1.5, r, n=16), 1.8, True, dark(c, 0.55), a=0.6)
        d.ink(circle(kx, ky, r * 0.6, r * 0.4, n=10), 1.8, True, dark(c, 0.55), a=0.6)
    d.ink(p, line, True)
    return p


def nail(d, x, y):
    d.dot(x, y, 3.2, INK)
    d.dot(x - 0.8, y - 0.9, 1.1, "#ffe0b0")


def jar(d, x, y, r, kind, c):
    """架子上的小罐子，y 是底"""
    if kind == 0:
        p = rrect(x - r, y - r * 2.1, r * 2, r * 2.1, r * 0.4)
        d.draw(p, c, 3.6, (6, 3), hg=5)
        d.draw(rrect(x - r * 0.8, y - r * 2.6, r * 1.6, r * 0.6, 3), dark(c, 0.3), 3.4, None)
        d.draw(rrect(x - r * 0.72, y - r * 1.5, r * 1.44, r * 0.9, 2), PAPER, 2, None, tex=0.3)
        d.scribble(x - r * 0.45, y - r * 1.4, r * 0.9, r * 0.7, 2, lw=1.8)
    elif kind == 1:
        p = bez(
            (x - r * 0.5, y),
            (x - r, y - r * 0.8),
            (x - r * 0.8, y - r * 1.7),
            (x - r * 0.4, y - r * 2.1),
            (x + r * 0.4, y - r * 2.1),
            (x + r * 0.8, y - r * 1.7),
            (x + r, y - r * 0.8),
            (x + r * 0.5, y),
            n=40,
        )
        d.draw(p, c, 3.6, (5, 3), True, hg=5)
        d.draw(rrect(x - r * 0.55, y - r * 2.5, r * 1.1, r * 0.5, 3), "#b8402c", 3.2, None)
        d.ink(
            bez((x - r * 0.9, y - r * 1.2), (x, y - r * 0.95), (x + r * 0.9, y - r * 1.2)),
            2.2,
            color=light(c, 0.6),
        )
    else:
        p = poly(
            (x - r * 0.7, y),
            (x - r * 0.7, y - r * 1.5),
            (x - r * 0.25, y - r * 2.1),
            (x - r * 0.25, y - r * 2.8),
            (x + r * 0.25, y - r * 2.8),
            (x + r * 0.25, y - r * 2.1),
            (x + r * 0.7, y - r * 1.5),
            (x + r * 0.7, y),
        )
        d.draw(p, c, 3.4, (5, 3), hg=5)
        d.draw(rrect(x - r * 0.62, y - r * 1.25, r * 1.24, r * 0.7, 1), PAPER, 1.8, None, tex=0.3)
        d.dot(x, y - r * 0.9, r * 0.17, RED)


def lamp(d, x, y, r, c, lit=True):
    """小灯笼，y 是正中"""
    if lit:
        d.glow(x, y, r * 3.0, light(c, 0.2), 0.42)
    d.ink(poly((x, y - r * 1.5), (x, y - r * 0.8)), 3)
    p = circle(x, y, r, r * 0.84)
    d.fill(p, c, 0.8, ang=math.pi / 2, gap=9)
    d.fill(circle(x, y, r * 0.55, r * 0.8), light(c, 0.32), 0.3, off=(0, 0))
    d.fill(circle(x, y, r * 0.2, r * 0.78), light(c, 0.68), 0, off=(0, 0))
    for s in (-1, 1):
        d.ink(
            arc(x, y, r * 0.55, -math.pi / 2 * 0.86, math.pi / 2 * 0.86, r * 0.82) * (s, 1)
            + (x - s * x, 0),
            2,
            color=dark(c, 0.55),
            a=0.8,
        )
    d.ink(p, 3.8, True)
    for s in (-1, 1):
        d.draw(
            rrect(x - r * 0.42, y + s * r * 0.84 - r * 0.12, r * 0.84, r * 0.24, 2),
            "#ffcf5a",
            3,
            None,
        )
    for i in (-1, 0, 1):
        d.ink(
            bez(
                (x + i * r * 0.15, y + r),
                (x + i * r * 0.24, y + r * 1.3),
                (x + i * r * 0.2, y + r * 1.6),
            ),
            2.6,
            color="#ffb52e",
        )


def bun(d, x, y, r, c="#fff6e6", mood="u", pleat=True, face=True):
    """小包子，y 是正中"""
    p = bez(
        (x - r, y + r * 0.35),
        (x - r * 0.92, y - r * 0.25),
        (x - r * 0.45, y - r * 0.8),
        (x, y - r * 1.0),
        (x + r * 0.45, y - r * 0.8),
        (x + r * 0.92, y - r * 0.25),
        (x + r, y + r * 0.35),
        (x + r * 0.7, y + r * 0.72),
        (x, y + r * 0.8),
        (x - r * 0.7, y + r * 0.72),
        (x - r, y + r * 0.35),
        n=80,
    )
    d.draw(p, c, max(2.6, r * 0.13), (r * 0.18, r * 0.14), tex=0.5, hg=max(3.6, r * 0.2))
    if pleat:
        for i in (-1, 0, 1):
            d.ink(
                bez(
                    (x + i * r * 0.1, y - r * 0.88),
                    (x + i * r * 0.32, y - r * 0.62),
                    (x + i * r * 0.42, y - r * 0.38),
                ),
                max(1.6, r * 0.075),
                color=dark(c, 0.45),
                taper=0.3,
            )
    if face:
        d.face(x, y + r * 0.12, r * 0.86, mood)


def steamer(d, x, y, w, n, h=33, top="lid"):
    """一摞蒸笼，y 是底"""
    c = "#e3b468"
    for j in range(n):
        yy = y - (j + 1) * h
        if j == n - 1 and top == "buns":
            for q, m in ((-0.58, "u"), (0.58, "u"), (0.0, "^")):
                bun(d, x + q * w * 0.56, yy - (9 if q else 13), w * 0.21, mood=m)
        p = rrect(x - w / 2, yy, w, h - 1, 6)
        d.fill(p, c, 1.0, ang=0.0, gap=8)
        for q in range(int(w / 13)):  # 竹篾的斜纹
            xx = x - w / 2 + 8 + q * 13
            d.ink(poly((xx, yy + 10), (xx + 7, yy + h - 9)), 1.7, color=dark(c, 0.5), a=0.55)
        d.shade(p, 14, 2, base=c, gap=6, w=1.8)
        for q in (6, h - 8):
            d.ink(
                bez((x - w / 2 + 2, yy + q), (x, yy + q + 1.5), (x + w / 2 - 2, yy + q)),
                2.4,
                color=dark(c, 0.55),
            )
        for q in (-0.28, 0.28):
            d.draw(rrect(x + q * w - 5, yy + 2, 10, h - 5, 2), "#f6d596", 2.2, None, tex=0.3)
        d.ink(p, 4.4, True)
    yy = y - n * h
    if top == "lid":
        p = bez(
            (x - w / 2 - 3, yy + 2),
            (x - w * 0.3, yy - 15),
            (x, yy - 20),
            (x + w * 0.3, yy - 15),
            (x + w / 2 + 3, yy + 2),
            n=40,
        )
        p = np.vstack([p, [[x, yy + 6]]])
        d.fill(p, "#f3d08c", 1.0, ang=0.1, gap=8)
        for q in range(-4, 5):
            d.ink(
                bez((x + q * w * 0.105, yy + 2), (x + q * w * 0.06, yy - 17)),
                1.6,
                color=dark(c, 0.5),
                a=0.6,
            )
        d.ink(p, 4.4, True)
        d.ink(arc(x, yy - 19, 11, math.pi, TAU, 10), 5)
        d.ink(arc(x, yy - 19, 11, math.pi, TAU, 10), 2, color="#c98a3a")


def back(i):
    d = Pad(W, H, K, (360, 515), seed=20 + i)
    c = WOOD[i]
    wall = dark(c, 0.42)
    d.fill(rrect(-262, -372, 524, 346, 6), wall, 0.8, ang=math.pi / 2)
    for j in range(9):
        x = -262 + j * 58.2
        q = rrect(x, -372, 58.2, 346, 2)
        d.fill(q, mix(wall, dark(c, 0.3), d.g.random()), 0.9, ang=math.pi / 2, gap=12)
        for _ in range(3):
            xx, a = x + d.g.uniform(10, 48), d.g.uniform(-350, -120)
            d.ink(
                bez((xx, a), (xx + d.g.uniform(-3, 3), a + 40), (xx, a + d.g.uniform(60, 110))),
                1.8,
                color=dark(wall, 0.5),
                a=0.6,
                taper=0.3,
            )
        d.ink(poly((x, -372), (x + 1, -30)), 3, color=dark(wall, 0.6))
    # 檐下暗，越往上越密的排线
    d.hatch(
        rrect(-262, -372, 524, 346, 2),
        rrect(-262, -372, 524, 62, 1),
        ang=0.9,
        gap=6,
        w=2.4,
        color="#20090c",
        a=0.5,
    )
    d.glow(0, -200, 260, "#ffb45a", 0.36, 190)
    for s in (-1, 1):
        plank(d, s * 268 - 13, -384, 26, 384, c, 5)
    # 架子
    plank(d, -256, -262, 512, 13, light(c, 0.1), 4, 0)
    x = -232
    cs = [CLOTH[i], "#f0dcb8", "#ffcf7a", "#c8573a", "#7fae8a", "#8fb8d8"]
    while x < 236:
        r = d.g.uniform(12, 16.5)
        if abs(x) > 84:
            jar(d, x, -263, r, int(d.g.integers(0, 3)), cs[int(d.g.integers(0, 6))])
        x += r * 2 + d.g.uniform(5, 14)
    # 墙上的菜牌
    for s in (-1, 1):
        for j in range(2):
            x = s * (96 + j * 44)
            a = d.g.uniform(-0.05, 0.05)
            p = turn(rrect(x - 14, -246, 28, 62, 2), a, (x, -246))
            d.draw(p, "#ffe9b8" if j else "#ffd27a", 3, (4, 4), hg=5, tex=0.6)
            nail(d, x, -241)
            for q in range(4):
                yy = -230 + q * 12
                d.ink(poly((x - 6, yy), (x + 6, yy + 1)), 2.6, color="#a83224")
                d.ink(poly((x, yy - 4), (x + d.g.uniform(-3, 3), yy + 5)), 2.2, color="#a83224")
    return d


def awning(d, c):
    n = 10
    cols = [c, "#fff1d6"]
    for j in range(n):
        x0 = -270 + j * 54.0
        a, b = (x0, -430), (x0 + 54, -430)
        e = ((x0 + 54) * 1.16, -340)
        col = cols[j % 2]
        mx = (x0 + 27) * 1.16
        q = np.vstack([[a], [b], [e], arc(mx, -340, 31.3, 0, math.pi, 34)])
        d.fill(q, col, 1.0, ang=math.pi / 2 - x0 * 0.0008, gap=13, off=(0, 0))
        for k in range(2):  # 布的褶子
            t = d.g.uniform(0.25, 0.75)
            xa = x0 + 54 * t
            d.ink(
                bez(
                    (xa * 1.02, -418 + d.g.uniform(0, 12)),
                    (xa * 1.07 + 1, -390),
                    (xa * 1.12, -360 + d.g.uniform(-8, 6)),
                ),
                1.9,
                color=dark(col, 0.45),
                a=0.55,
                taper=0.35,
            )
        d.ink(
            arc(mx, -340, 23.5, 0.35, math.pi - 0.35, 25),
            2,
            color=dark(col, 0.45),
            a=0.7,
            taper=0.3,
        )
    # 顶上落一片光，檐口下面压一道影子
    whole = poly((-270, -430), (270, -430), (313, -340), (-313, -340))
    d.hatch(
        whole,
        poly((-300, -366), (300, -366), (320, -338), (-320, -338)),
        ang=-0.6,
        gap=7,
        w=2,
        color="#5a1a16",
        a=0.28,
    )
    for j in range(1, n):
        x0 = -270 + j * 54.0
        d.ink(poly((x0, -429), (x0 * 1.16, -340)), 3)
    for j in range(n):
        mx = (-270 + j * 54.0 + 27) * 1.16
        d.ink(arc(mx, -340, 31.3, 0.0, math.pi, 34), 5)
    d.ink(poly((-313, -340), (-270, -431), (270, -431), (313, -340)), 6)
    d.ink(poly((-313, -341), (313, -340)), 3.4)


def sign(d):
    p = rrect(-160, -500, 320, 88, 16)
    d.fill(p, "#7a1f1a", 1.2, ang=0.03, gap=14)
    for k in range(6):
        y = -490 + k * 14
        a = d.g.uniform(-140, 40)
        d.ink(
            bez((a, y), (a + 50, y + 2), (a + d.g.uniform(70, 110), y)),
            1.8,
            color="#4a0f10",
            a=0.6,
            taper=0.3,
        )
    d.ink(rrect(-147, -488, 294, 64, 8), 3.4, True, "#f0b03a")
    d.ink(rrect(-141, -482, 282, 52, 5), 1.8, True, "#f0b03a", a=0.7)
    for sx in (-1, 1):  # 四角的回纹
        for sy in (-1, 1):
            x, y = sx * 136, -456 + sy * 21
            d.ink(
                poly(
                    (x, y),
                    (x - sx * 14, y),
                    (x - sx * 14, y - sy * 9),
                    (x - sx * 6, y - sy * 9),
                    (x - sx * 6, y - sy * 4),
                ),
                2.4,
                color="#ffd06a",
            )
    d.ink(p, 5.5, True)
    for s in (-1, 1):
        d.draw(circle(s * 160, -456, 11), "#ffcf5a", 4, (4, 4), hg=5)
        d.ink(bez((s * 164, -446), (s * 170, -432), (s * 164, -420)), 3, color="#ffb52e")


def cat(d, x, y, c="#4a3a4a", s=1.0, flip=1):
    """趴在棚顶上的猫"""

    def q(*p):
        return np.array(p, float) * (s * flip, s) + (x, y)

    d.ink(bez(*q((38, -8), (58, -12), (62, -30), (52, -40))), 9 * s)
    d.ink(bez(*q((38, -8), (58, -12), (62, -30), (52, -40))), 4.6 * s, color=c)
    d.draw(bez(*q((-34, 0), (-30, -20), (0, -27), (34, -20), (42, 0)), n=40), c, 4, None)
    h = np.vstack(
        [
            q((-52, -14), (-54, -42), (-42, -34), (-24, -34), (-12, -44), (-12, -16)),
            bez(*q((-12, -16), (-20, -4), (-44, -4), (-52, -14))),
        ]
    )
    d.draw(h, c, 4, None)
    for k in (-1, 1):
        d.ink(
            arc(x + flip * s * (-32 + k * 9), y - 22 * s, 4.5 * s, 0.1, math.pi - 0.1),
            2.6,
            color="#ffe9b8",
            jit=0.3,
        )
    d.ink(poly(*q((-34, -16), (-32, -14), (-30, -16))), 2.4, color="#ff9a9a", jit=0.2)
    for k in (-1, 1):
        d.ink(poly(*q((-32 + k * 16, -17), (-32 + k * 28, -19 + k))), 1.4, color="#ffe9b8", jit=0.3)


def counter(d, i):
    c = WOOD[i]
    d.fill(rrect(-280, -128, 560, 128, 8), c, 1, ang=0.0)
    for j in range(4):
        plank(
            d, -278, -127 + j * 31.5, 556, 32, mix(c, light(c, 0.2), d.g.random()), 3.4, int(j % 2)
        )
    for x in (-262, 262):
        for j in range(4):
            nail(d, x, -111 + j * 31.5)
    d.hatch(
        rrect(-280, -128, 560, 128, 8),
        rrect(-280, -128, 560, 20, 1),
        ang=-0.7,
        gap=6,
        w=2.2,
        color="#3a1010",
        a=0.5,
    )
    d.ink(rrect(-280, -128, 560, 127, 8), 5.5, True)
    # 布帘
    k = CLOTH[i]
    p = np.vstack(
        [
            bez((-190, -118), (0, -114), (190, -118)),
            bez((190, -118), (184, -70), (177, -26)),
            bez((177, -26), (118, -14), (60, -20), (0, -8), (-60, -20), (-118, -14), (-177, -26)),
            bez((-177, -26), (-184, -70), (-190, -118)),
        ]
    )
    d.fill(p, k, 1.1, ang=1.45, gap=15)
    for x in (-150, -104, 108, 152):  # 垂下来的褶子
        d.ink(bez((x, -112), (x + 3, -80), (x - 1, -46)), 2.2, color=dark(k, 0.5), a=0.7, taper=0.3)
    for t, w in ((14, 4.6), (24, 2)):
        d.ink(
            bez(
                (-176, -26 - t),
                (-118, -14 - t),
                (-60, -20 - t),
                (0, -8 - t),
                (60, -20 - t),
                (118, -14 - t),
                (176, -26 - t),
            ),
            w,
            color=YOLK,
        )
    for s in (-1, 1):  # 两边画朵云
        cloud(d, s * 146, -80, 15, light(k, 0.45), s)
    d.shade(p, 8, 2, base=k, gap=7)
    d.ink(p, 5, True)
    for j in range(9):  # 穗子
        x = -160 + j * 40
        y = -16 - 6 * math.cos(j * 1.57)
        d.ink(poly((x, y), (x - 1, y + 13)), 4.4, color=INK)
        d.ink(poly((x, y + 1), (x - 1, y + 11)), 2.4, color="#ffcf5a")
    plank(d, -300, -148, 600, 28, light(c, 0.22), 5.5, 2)
    d.hatch(
        rrect(-300, -148, 600, 28, 4),
        rrect(-300, -130, 600, 10, 1),
        ang=-0.7,
        gap=6,
        w=2,
        color="#4a1c10",
        a=0.5,
    )


def cloud(d, x, y, r, c, s=1, w=2.6):
    """祥云：一个卷加两道尾巴"""
    t = np.linspace(0, 1, 40)
    a = t * 8.2 - 1.2
    d.ink(
        np.stack([x + s * r * (1 - t * 0.85) * np.cos(a), y + r * (1 - t * 0.85) * np.sin(a)], 1),
        w,
        color=c,
    )
    d.ink(
        bez(
            (x + s * r * 0.4, y - r * 0.95),
            (x - s * r * 0.8, y - r * 1.0),
            (x - s * r * 2.0, y - r * 0.2),
        ),
        w,
        color=c,
        taper=0.25,
    )
    d.ink(
        bez((x, y + r), (x - s * r * 1.1, y + r * 0.9), (x - s * r * 2.3, y + r * 0.5)),
        w,
        color=c,
        taper=0.25,
    )


def bulbs(d):
    x = np.linspace(-290, 290, 60)
    y = -312 + 9 * np.cos(x * 0.045)
    d.ink(np.stack([x, y], 1), 2.4, jit=0.3)
    for j in range(11):
        xx = -275 + j * 55
        yy = -312 + 9 * math.cos(xx * 0.045)
        c = ["#ffd84d", "#ff8a5a", "#8fe3b0", "#8fd0ff"][j % 4]
        d.glow(xx, yy + 11, 22, c, 0.5)
        d.draw(circle(xx, yy + 11, 7.5, 9, n=18), c, 2.8, None, tex=0)
        d.dot(xx - 2, yy + 8, 2, "#ffffff")


def tilt(d, x, y, a, fn):
    d.c.save()
    d.c.translate(x, y)
    d.c.rotate(math.degrees(a))
    fn()
    d.c.restore()


def cleaver(d):
    """菜刀，刀背朝上"""
    p = poly((-46, -32), (40, -34), (44, 22), (-30, 26), (-46, 10))
    d.draw(p, "#cfd9e2", 4.4, (6, 7), hg=6, ang=0.4)
    d.ink(poly((-34, 14), (36, 11)), 2.4, color="#8fa0ae")
    d.gleam(p, w=4, inset=0.3)
    d.draw(circle(30, -20, 5), "#5a6672", 2.6, None, tex=0)
    d.draw(rrect(40, -29, 46, 17, 8), "#8a4a2a", 4, (3, 4), hg=5)
    for k in (54, 70):
        d.dot(k, -21, 2.6, "#ffcf7a")


def jelly(d, x, y, r, c, top, face=False):
    """一杯冰粉，y 是杯底"""
    p = poly((x - r * 0.72, y), (x - r, y - r * 1.7), (x + r, y - r * 1.7), (x + r * 0.72, y))
    d.fill(p, "#eafcff", 0.2, off=(0, 0))
    q = np.vstack(
        [
            poly(
                (x + r * 0.88, y - r * 1.05),
                (x + r * 0.70, y - 2),
                (x - r * 0.70, y - 2),
                (x - r * 0.88, y - r * 1.05),
            ),
            bez(
                (x - r * 0.88, y - r * 1.05),
                (x - r * 0.4, y - r * 1.25),
                (x, y - r * 1.08),
                (x + r * 0.45, y - r * 1.25),
                (x + r * 0.88, y - r * 1.05),
            ),
        ]
    )
    d.fill(q, c, 1.0, gap=10)
    d.shade(q, r * 0.3, r * 0.1, base=c, gap=5, w=1.8)
    for k in range(5):
        d.dot(
            x + r * d.g.uniform(-0.55, 0.55),
            y - r * d.g.uniform(0.2, 0.9),
            r * 0.07,
            light(c, 0.7),
            0.9,
        )
    if face:
        d.face(x, y - r * 0.62, r * 0.8, "^")
    d.ink(
        bez((x - r * 0.72, y - r * 1.45), (x - r * 0.62, y - r * 0.8), (x - r * 0.55, y - r * 0.3)),
        3.4,
        color="#ffffff",
        a=0.9,
        taper=0.3,
    )
    d.ink(p, 4, True)
    if top == "ice":
        m = bez(
            (x - r * 0.95, y - r * 1.7),
            (x - r * 0.7, y - r * 2.4),
            (x, y - r * 2.7),
            (x + r * 0.7, y - r * 2.4),
            (x + r * 0.95, y - r * 1.7),
            n=40,
        )
        d.draw(m, "#f4fdff", 4, (6, 5), hg=5, tex=0.4)
        for k in range(6):
            d.dot(
                x + r * d.g.uniform(-0.6, 0.6),
                y - r * d.g.uniform(1.8, 2.4),
                r * 0.1,
                ["#e8486a", "#ffc62e", "#6fc04a"][k % 3],
            )
    d.draw(
        circle(x + r * 0.15, y - r * (1.86 if top != "ice" else 2.78), r * 0.24),
        "#e23b2e",
        3,
        (2, 3),
        hg=4,
        tex=0,
    )
    d.ink(
        bez(
            (x + r * 0.15, y - r * (2.05 if top != "ice" else 2.95)),
            (x + r * 0.3, y - r * (2.3 if top != "ice" else 3.2)),
            (x + r * 0.55, y - r * (2.35 if top != "ice" else 3.25)),
        ),
        2.4,
        color="#4a6a2a",
    )


def sushi(d, x, y, kind):
    """小碟上的寿司"""
    c = ["#e8486a", "#ffc62e", "#6fc04a"][kind % 3]
    d.draw(circle(x, y - 5, 39, 9), c, 3.8, (6, 3), hg=4)
    d.ink(arc(x, y - 6, 30, math.pi * 1.1, math.pi * 1.9, 4.5), 1.8, color=light(c, 0.6))
    if kind % 3 == 2:  # 卷
        p = rrect(x - 21, y - 38, 42, 32, 8)
        d.draw(p, "#2f4a3a", 3.8, (5, 4), hg=5)
        d.draw(circle(x, y - 37, 20, 8), "#fffaf0", 3.2, None, tex=0.3)
        for k, q in ((-6, "#ff7a4a"), (4, "#6fc04a"), (0, "#ffc62e")):
            d.dot(x + k, y - 37 + (k % 3), 3.4, q)
        return
    p = rrect(x - 25, y - 31, 50, 24, 10)
    d.draw(p, "#fffaf0", 3.6, (5, 4), hg=5, tex=0.4)
    for k in range(5):
        d.ink(poly((x - 17 + k * 8, y - 14), (x - 13 + k * 8, y - 16)), 1.6, color="#c9b394")
    t = "#ff7f50" if kind % 3 == 0 else "#f6c945"
    q = bez(
        (x - 29, y - 24),
        (x - 24, y - 41),
        (x, y - 45),
        (x + 25, y - 41),
        (x + 30, y - 24),
        (x + 20, y - 28),
        (x, y - 30),
        (x - 18, y - 27),
        (x - 29, y - 24),
        n=50,
    )
    d.draw(q, t, 3.6, (4, 3), hg=5)
    if kind % 3 == 0:
        for k in (-14, 0, 13):
            d.ink(
                bez((x + k - 4, y - 41), (x + k + 1, y - 35), (x + k - 2, y - 29)),
                2.4,
                color="#ffd9bf",
            )
    else:
        d.fill(rrect(x - 5, y - 45, 10, 38, 1), "#2f4a3a", 0.4, off=(0, 0))
        d.ink(rrect(x - 5, y - 45, 10, 38, 1), 2, True)


def dish(d, x, y, w, c="#fffaf0", band="#c8452e"):
    """侧着看的盘子，y 是桌面"""
    p = bez(
        (x - w, y - 17),
        (x - w * 0.7, y - 4),
        (x - w * 0.3, y),
        (x + w * 0.3, y),
        (x + w * 0.7, y - 4),
        (x + w, y - 17),
        n=40,
    )
    d.draw(p, c, 4, (8, 3), hg=5, tex=0.4)
    d.ink(bez((x - w * 0.82, y - 10), (x, y - 5), (x + w * 0.82, y - 10)), 2.6, color=band)
    d.draw(circle(x, y - 17, w, 8), light(c, 0.3), 4, None, tex=0.3)


def flames(d, x, y, w, h, n=3):
    for k in range(n):
        u = (k - (n - 1) / 2) * w / n
        hh = h * (1 - 0.22 * abs(k - (n - 1) / 2)) * d.g.uniform(0.9, 1.1)
        for s, c in ((1, "#ff7a1c"), (0.58, "#ffc83a")):
            r = w / n * 0.72 * s
            b = d.g.uniform(-6, 6)
            p = bez(
                (x + u - r, y),
                (x + u - r * 0.9, y - hh * s * 0.4),
                (x + u + b * 0.4 - r * 0.2, y - hh * s * 0.65),
                (x + u + b, y - hh * s),
                (x + u + r * 0.5, y - hh * s * 0.55),
                (x + u + r * 0.95, y - hh * s * 0.3),
                (x + u + r, y),
                n=40,
            )
            d.fill(p, c, 0.5, ang=1.5, gap=8, off=(0, 0))
            if s == 1:
                d.ink(p, 3.6, True)


def peach(d, x, y, r, face=False):
    p = bez(
        (x, y - r * 1.12),
        (x + r * 0.55, y - r * 0.82),
        (x + r, y - r * 0.1),
        (x + r * 0.72, y + r * 0.68),
        (x, y + r * 0.84),
        (x - r * 0.72, y + r * 0.68),
        (x - r, y - r * 0.1),
        (x - r * 0.55, y - r * 0.82),
        (x, y - r * 1.12),
        n=70,
    )
    d.fill(p, "#fff0e2", 0.4)
    d.c.save()
    d.c.clipPath(spath(p), True)
    d.glow(x, y - r * 1.0, r * 1.5, "#ff5a74", 0.95)
    d.c.restore()
    d.shade(p, r * 0.2, r * 0.18, base="#e8a08a", gap=max(3.4, r * 0.2), w=1.8)
    d.ink(
        bez((x + 1, y - r * 1.05), (x - r * 0.16, y - r * 0.6), (x - r * 0.05, y - r * 0.15)),
        2.4,
        color="#c43a50",
        taper=0.3,
    )
    if face:
        d.face(x, y + r * 0.22, r * 0.8, "u")
    d.ink(p, max(2.6, r * 0.13), True)
    for s in (-1, 1):
        q = bez(
            (x, y + r * 0.80),
            (x + s * r * 0.4, y + r * 0.42),
            (x + s * r * 0.95, y + r * 0.55),
            (x + s * r * 0.6, y + r * 0.95),
            (x, y + r * 0.80),
            n=30,
        )
        d.draw(q, "#6fae3f", max(2, r * 0.09), None, tex=0.4)


def goods(d, i):
    y = -148
    if i == 0:
        steamer(d, -180, y, 136, 3, top="buns")
        steamer(d, 186, y, 132, 2)
        d.draw(circle(92, y - 7, 30, 9), "#fffaf0", 3.6, (4, 3), hg=5, tex=0.3)
        bun(d, 92, y - 25, 21, mood="^")
        for x, q in ((-214, 128), (-178, 150), (-146, 124)):
            d.steam(x, y - q, 46, w=4.6)
    elif i == 1:  # 案板铺：砧板、菜刀、面团、擀面杖
        plank(d, -270, y - 17, 182, 19, "#e3b06a", 4.4, 1)
        tilt(d, -196, y - 47, 0.10, lambda: cleaver(d))
        for x, r in ((-120, 17), (-246, 0)):
            if r:
                d.draw(
                    circle(x, y - 17 - r * 0.8, r, r * 0.86),
                    "#fff3dc",
                    3.4,
                    (4, 4),
                    hg=4.5,
                    tex=0.4,
                )
        for k in range(5):
            x = -258 + k * 13
            d.ink(poly((x, y - 18), (x + 5, y - 25)), 5, color="#6fae3f")
        plank(d, 88, y - 17, 178, 19, "#e3b06a", 4.4, 1)
        bun(d, 122, y - 38, 26)
        bun(d, 232, y - 38, 26, mood="o")
        bun(d, 177, y - 41, 30, mood="^")
        bun(d, 150, y - 82, 24, mood="u")
        bun(d, 204, y - 82, 24, mood="u")
    elif i == 2:  # 团圆桌：两盘子菜和酒
        for s in (-1, 1):
            x = s * 178
            dish(d, x, y, 84, band="#e0852a")
            if s < 0:
                for k in range(4):
                    d.draw(circle(x - 48 + k * 32, y - 33, 19), "#b5642a", 3.6, (5, 5), hg=4.5)
                    d.ink(
                        bez(
                            (x - 60 + k * 32, y - 43),
                            (x - 48 + k * 32, y - 38),
                            (x - 37 + k * 32, y - 44),
                        ),
                        4,
                        color="#4a1f12",
                    )
                    d.ink(
                        bez(
                            (x - 60 + k * 32, y - 36),
                            (x - 48 + k * 32, y - 41),
                            (x - 37 + k * 32, y - 36),
                        ),
                        2.4,
                        color="#fff0c8",
                    )
                    d.ink(poly((x - 46 + k * 32, y - 50), (x - 42 + k * 32, y - 72)), 3)
            else:  # 一条鱼
                f = bez(
                    (x - 62, y - 34),
                    (x - 30, y - 60),
                    (x + 18, y - 56),
                    (x + 44, y - 36),
                    (x + 70, y - 60),
                    (x + 66, y - 24),
                    (x + 44, y - 32),
                    (x + 10, y - 20),
                    (x - 34, y - 20),
                    (x - 62, y - 34),
                    n=70,
                )
                d.draw(f, "#e8743a", 4.4, (6, 7), hg=5.5)
                for k in range(4):
                    d.ink(arc(x - 14 + k * 14, y - 38, 7, -1.2, 1.2), 2.2, color="#8a2f16")
                d.ink(arc(x - 38, y - 38, 13, -1.1, 1.1), 2.6, color="#8a2f16")
                d.dot(x - 48, y - 40, 4.6, "#ffffff")
                d.dot(x - 49, y - 40, 2.6, INK)
                for k in range(5):
                    d.ink(
                        poly((x - 50 + k * 24, y - 62 - k % 2 * 4), (x - 40 + k * 24, y - 67)),
                        4,
                        color="#6fae3f",
                    )
        p = bez((78, y), (74, y - 26), (88, y - 40), (90, y - 60), n=20)
        q = np.vstack(
            [
                p,
                (188 - p[::-1, 0:1] * 1.0).repeat(1, 1) * 0
                + np.stack([190 - p[::-1, 0], p[::-1, 1]], 1),
            ]
        )
        d.draw(q, "#2f7a5f", 3.8, (5, 3), True, hg=5)
        d.draw(rrect(86, y - 68, 19, 12, 3), "#d8371f", 3.2, None)
    elif i == 3:  # 冰粉
        cs = ["#8a5ac8", "#ff7aa8", "#58c09a", "#ffb84a"]
        for s in (-1, 1):
            for j, dx in enumerate((-62, 62, 0)):
                jelly(
                    d,
                    s * 182 + dx,
                    y - (0 if j < 2 else 0),
                    27 if j < 2 else 33,
                    cs[(j + (s > 0) * 2) % 4],
                    "ice" if j == 2 else "cherry",
                    j == 2,
                )
    elif i == 4:  # 八宝冰碗
        for s in (-1, 1):
            x = s * 180
            m = bez(
                (x - 62, y - 48),
                (x - 50, y - 92),
                (x - 20, y - 120),
                (x + 4, y - 128),
                (x + 30, y - 112),
                (x + 52, y - 86),
                (x + 62, y - 48),
                n=60,
            )
            d.draw(m, "#e6f7ff", 4.6, (12, 10), True, hg=6, tex=0.5)
            for k in range(11):
                u, v = d.g.uniform(-1, 1), d.g.uniform(0, 1)
                px, py = x + u * 44 * (1 - v * 0.55), y - 58 - v * 50
                c = ["#ff5a7a", "#ffc62e", "#6fc04a", "#b5202a", "#8a5ac8"][k % 5]
                d.draw(circle(px, py, 7, n=16), c, 2.4, None, tex=0)
                d.dot(px - 2, py - 2, 1.8, "#ffffff", 0.9)
            d.ink(
                bez((x - 30, y - 62), (x - 14, y - 84), (x + 6, y - 78), (x + 26, y - 96)),
                5,
                color="#c8452e",
                a=0.85,
            )
            b = np.vstack(
                [
                    bez((x - 72, y - 50), (x - 60, y - 14), (x - 28, y - 4)),
                    bez((x + 28, y - 4), (x + 60, y - 14), (x + 72, y - 50)),
                ]
            )
            d.draw(b, "#3a8fd0", 4.8, (14, 6), hg=6.5)
            d.ink(bez((x - 66, y - 40), (x, y - 30), (x + 66, y - 40)), 3, color="#cfeaff")
            for k in range(5):
                d.ink(circle(x - 40 + k * 20, y - 20 + abs(k - 2) * -2.5, 5), 2, True, "#cfeaff")
            d.draw(rrect(x - 30, y - 7, 60, 8, 3), "#2f74ac", 3.6, None)
            if s > 0:
                d.draw(
                    poly((x + 40, y - 128), (x + 46, y - 124), (x + 22, y - 84), (x + 16, y - 88)),
                    "#f0c25a",
                    3,
                    None,
                )
    elif i == 5:  # 回转带
        plank(d, -282, y - 20, 564, 21, "#78828c", 4.4, 0)
        for k in range(14):
            d.ink(poly((-262 + k * 40, y - 16), (-256 + k * 40, y - 5)), 2.4, color="#4a525a")
        for k in range(6):
            x = -240 + k * 96
            if abs(x) > 60:
                sushi(d, x, y - 20, k)
    elif i == 6:  # 灶台
        for s in (-1, 1):
            flames(d, s * 178, y + 2, 120, 58, 5)
        x = -178
        p = np.vstack(
            [
                bez(
                    (x - 74, y - 56),
                    (x - 56, y - 22),
                    (x, y - 12),
                    (x + 56, y - 22),
                    (x + 74, y - 56),
                )
            ]
        )
        d.draw(p, "#4a4a56", 5, (12, 6), hg=6)
        d.ink(
            bez((x - 52, y - 42), (x - 34, y - 27), (x - 12, y - 22)), 4, color="#9a9aac", taper=0.3
        )
        d.ink(bez((x - 72, y - 56), (x - 96, y - 74), (x - 104, y - 78)), 12)
        d.ink(bez((x - 74, y - 57), (x - 96, y - 74), (x - 103, y - 77)), 5.6, color="#a85a2c")
        for k in range(12):
            u, v = d.g.uniform(-1, 1), d.g.uniform(0, 1)
            px, py = x + u * 52 * (1 - v * 0.3), y - 58 - v * 24
            c = ["#ffc62e", "#e8743a", "#6fae3f", "#fff3dc"][k % 4]
            d.draw(
                turn(rrect(px - 9, py - 6, 18, 11, 4), d.g.uniform(-0.8, 0.8), (px, py)),
                c,
                2.6,
                None,
                tex=0.3,
            )
        d.draw(circle(x, y - 56, 74, 6), "#5e5e6c", 4.2, None)
        for k in range(8):
            px = x - 46 + k * 13
            py = y - 64 - 9 * math.sin(k * 0.5) - (k % 2) * 7
            c = ["#ffc62e", "#6fae3f", "#e8743a", "#fff3dc"][k % 4]
            d.draw(turn(rrect(px - 10, py - 7, 20, 13, 5), k * 0.9, (px, py)), c, 3, None, tex=0.3)
        d.steam(x - 24, y - 92, 40)
        d.steam(x + 20, y - 92, 46)
        x = 178  # 一口炖锅
        b = rrect(x - 58, y - 66, 116, 56, 14)
        d.draw(b, "#b0492f", 5, (14, 8), hg=6)
        for s in (-1, 1):
            d.ink(arc(x + s * 58, y - 46, 11, -1.5 if s > 0 else 1.6, 1.5 if s > 0 else 4.7), 6)
        d.ink(bez((x - 48, y - 40), (x, y - 34), (x + 48, y - 40)), 3, color="#ffcf9a")
        l = bez(
            (x - 62, y - 66),
            (x - 40, y - 84),
            (x, y - 90),
            (x + 40, y - 84),
            (x + 62, y - 66),
            n=40,
        )
        d.draw(l, "#c65a3a", 4.6, (9, 5), hg=6)
        d.draw(circle(x, y - 93, 8), "#ffcf5a", 3.6, None)
        d.face(x, y - 29, 30, "^")
        d.steam(x - 46, y - 84, 42)
        d.steam(x + 48, y - 84, 38)
    else:  # 寿桃塔
        for s in (-1, 1):
            x = s * 180
            dish(d, x, y, 88, band="#e8a83a")
            for px, py, r in (
                (-50, -36, 25),
                (50, -36, 25),
                (0, -38, 27),
                (-26, -76, 24),
                (26, -76, 24),
                (0, -114, 24),
            ):
                peach(d, x + px, y + py, r, py == -38 or py == -114)
            d.ink(poly((x, y - 141), (x, y - 160)), 3)
            d.draw(poly((x + 1, y - 164), (x + 26, y - 155), (x + 1, y - 146)), "#ffcf5a", 3, None)


def front(i):
    d = Pad(W, H, K, (360, 515), seed=50 + i)
    counter(d, i)
    goods(d, i)
    bulbs(d)
    awning(d, CLOTH[i])
    for s in (-1, 1):
        lamp(d, s * 322, -268, 23, "#ff5a34" if i != 7 else "#ffb02e")
        d.ink(poly((s * 313, -338), (s * 322, -302)), 2.6)
    sign(d)
    if i == 0:
        cat(d, 236, -430, "#5a4650", 0.86)
    elif i == 3:
        cat(d, -226, -430, "#f0c088", 0.8, -1)
    elif i == 6:
        cat(d, 232, -430, "#2c2230", 0.86)
    return d


if __name__ == "__main__":
    import sheet

    out = sys.argv[1]
    os.makedirs(out, exist_ok=True)
    for i in [int(a) for a in sys.argv[2:]] or range(8):
        sheet.save(
            f"{out}/stall{i}.webp", f"stall{i}", [("back", back(i)), ("front", front(i))], 86
        )
