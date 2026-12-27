"""小零件图集：碗碟、围观的小点心、火焰圈、灯笼……拼成一张图。

python bits.py 输出目录
"""

import math
import sys

import numpy as np
import sheet
import skia
from doodle import INK, RED, TAU, Pad, arc, bez, circle, dark, light, poly, rrect, spath, star, turn
from stalls import lamp

ITEMS = []  # (名字, 画布, 原点, 倍数)


def item(name, w, h, k, fn, at=None, seed=None):
    """w、h 是点数，原点默认在正中"""
    at = at or (w / 2, h / 2)
    d = Pad(w, h, k, at, seed=seed or (len(ITEMS) + 11))
    fn(d)
    ITEMS.append((name, d, at, k))


# ---- 桌上的，从正上方看，都按半径 100 画 ----
def shell(d, r, c="#fffaf0", band="#2f62b0"):
    p = circle(0, 0, r)
    d.fill(p, c, 0.6, ang=0.5, gap=18)
    d.shade(p, r * 0.13, r * 0.13, base="#caa98a", gap=7, w=2.4)
    d.ink(circle(0, 0, r * 0.90), 4.2, True, band)
    d.ink(circle(0, 0, r * 0.835), 1.8, True, band, a=0.8)
    n = 16
    for i in range(n):  # 碗边一圈小花样
        a = TAU * i / n
        x, y = r * 0.955 * math.cos(a), r * 0.955 * math.sin(a)
        d.ink(arc(x, y, r * 0.03, a, a + math.pi, n=6), 1.8, color=band, a=0.7, jit=0.3)
    d.ink(p, 6.5, True)


def soup(liquid, bits, c="#fffaf0", band="#2f62b0"):
    def f(d):
        shell(d, 100, c, band)
        p = circle(0, 0, 77)
        d.fill(p, liquid, 0.9, gap=20)
        q = skia.Op(spath(p), spath(p + (11, 13)), skia.PathOp.kDifference_PathOp)
        d.hatch(q, ang=-0.75, gap=7, w=2.4, color=dark(liquid, 0.75), a=0.6)
        d.ink(p, 4.4, True)
        bits(d)
        d.ink(arc(0, 0, 66, 3.5, 4.35), 5, color="#ffffff", a=0.75, taper=0.3)

    return f


def b_buns(d):
    for i in range(5):
        a = i * TAU / 5 + 0.3
        x, y = 40 * math.cos(a), 38 * math.sin(a) + 3
        d.draw(circle(x, y, 21), "#fff7ea", 3.8, (5, 5), hg=5, tex=0.4)
        d.gleam(circle(x, y, 21), w=3)
    d.draw(circle(0, 2, 21), "#ffd3da", 3.8, (5, 5), hg=5, tex=0.4)
    d.face(0, 0, 17, "u")
    green(d, 10, 60)


def green(d, n, R, c="#5fae3a"):
    for _ in range(n):
        a, r = d.g.uniform(0, TAU), R * math.sqrt(d.g.uniform(0.1, 1))
        x, y = r * math.cos(a), r * math.sin(a)
        d.fill(circle(x, y, 6, n=12), c, 0, off=(0, 0))
        d.dot(x, y, 2.2, light(c, 0.7))
        d.ink(circle(x, y, 6, n=12), 2, True)


def b_noodle(d):
    p = circle(0, 0, 74)
    d.c.save()
    d.c.clipPath(spath(p), True)
    for i in range(15):
        y = -60 + i * 8.5
        d.ink(
            np.stack(
                [np.linspace(-70, 60, 40), y + 7 * np.sin(np.linspace(0, 9, 40) + i * 0.5)], 1
            ),
            6,
            color="#8a4a1c",
            a=0.75,
        )
        d.ink(
            np.stack(
                [np.linspace(-70, 60, 40), y + 7 * np.sin(np.linspace(0, 9, 40) + i * 0.5)], 1
            ),
            3.6,
            color="#ffe08a",
        )
    d.c.restore()
    d.draw(circle(30, -24, 25, 22), "#fffaf0", 3.8, (4, 4), hg=5, tex=0.3)
    d.draw(circle(32, -23, 12), "#ffa62e", 3, None, tex=0.3)
    d.gleam(circle(32, -23, 12), w=2.6)
    for i in range(3):
        p = turn(rrect(-52 + i * 17, 6 - i * 3, 32, 40, 9), -0.3, (-36 + i * 17, 26))
        d.draw(p, "#e08a6a", 3.6, None, tex=0.6)
        d.ink(bez((-46 + i * 17, 20), (-36 + i * 17, 17), (-28 + i * 17, 22)), 3, color="#ffd9c4")
    green(d, 7, 48)


def b_peanut(d):
    for i in range(24):
        a, r = d.g.uniform(0, TAU), 62 * math.sqrt(d.g.random())
        x, y, t = r * math.cos(a), r * math.sin(a), d.g.uniform(0, 3)
        p = turn(circle(x, y, 13, 9, n=18), t, (x, y))
        d.draw(p, ["#e0a35c", "#d8914a", "#ecb670"][i % 3], 3, (3, 3), hg=4, tex=0.4)
        d.ink(turn(poly((x - 7, y), (x + 7, y + 1)), t, (x, y)), 1.7, color="#8a4a1c", a=0.7)


def b_none(d):
    d.spark(28, 26, 9, "#d8a08a", 2.6, 0.6)


def b_tea(d):
    p = turn(bez((-24, 0), (0, -10), (24, 0), (0, 10), (-24, 0)), 0.6)
    d.draw(p, "#5f8f3a", 3, None, tex=0.4)
    d.ink(turn(poly((-22, 0), (22, 0)), 0.6), 1.8, color="#d8f0a8")


def plate(what, band):
    def f(d):
        shell(d, 100, band=band)
        d.ink(circle(0, 0, 70), 2, True, "#c9ad92", a=0.7)
        what(d)

    return f


def p_buns(d):
    for i in range(5):
        a = i * TAU / 5 - math.pi / 2
        top_bun(d, 45 * math.cos(a), 45 * math.sin(a), 29)
    top_bun(d, 0, 0, 30, True)


def top_bun(d, x, y, r, red=False):
    """包子的头顶：褶子朝中间收"""
    p = circle(x, y, r)
    d.draw(p, "#fff7ea", 4.2, (r * 0.2, r * 0.2), hg=5.5, tex=0.4)
    for k in range(9):
        a = k * TAU / 9
        q = [
            (x + r * t * math.cos(a + (1 - t) * 0.9), y + r * t * math.sin(a + (1 - t) * 0.9))
            for t in (0.2, 0.45, 0.72)
        ]
        d.ink(bez(*q), 2.4, color="#b98a5e", taper=0.3)
    if red:
        d.draw(circle(x, y, r * 0.2), "#e23b2e", 2.4, None, tex=0)
    else:
        d.ink(arc(x, y, r * 0.14, 0, 5), 2.6, color="#8a5a34")


def chop(d):
    """一双筷子，横着，搁在筷架上"""
    for s, dy in ((-1, -13), (1, 11)):
        a = 0.03 * s
        p = turn(
            poly((-176, dy - 8), (170, dy - 5), (178, dy), (170, dy + 5), (-176, dy + 8)),
            a,
            (170, 0),
        )
        d.draw(p, "#cf3a2a", 4.4, None, ang=0.02, gap=7)
        t = turn(
            poly((-176, dy - 8), (-96, dy - 7.2), (-96, dy + 7.2), (-176, dy + 8)), a, (170, 0)
        )
        d.draw(t, "#ffcf5a", 4, None, tex=0.6)
        for q in (-120, -138):
            l = turn(poly((q, dy - 7), (q, dy + 7)), a, (170, 0))
            d.ink(l, 3, color=RED)
        d.ink(
            turn(poly((-84, dy - 3), (120, dy - 2)), a, (170, 0)),
            2.6,
            color="#ff8a74",
            a=0.9,
            taper=0.2,
        )


def pot(d):
    c = "#b0492f"
    d.ink(bez((62, 40), (104, 66), (118, 40), (92, 14)), 21)
    d.ink(bez((62, 40), (104, 66), (118, 40), (92, 14)), 12, color=c)
    d.draw(poly((-62, -46), (-112, -88), (-122, -76), (-108, -62), (-82, -20)), c, 6, None)
    p = circle(0, 0, 90)
    d.draw(p, c, 7, (15, 15), hg=8)
    d.ink(circle(0, 0, 74), 2.4, True, "#ffcf9a", a=0.6)
    q = circle(0, 0, 50)
    d.draw(q, light(c, 0.14), 5, (8, 8), hg=7)
    d.draw(circle(0, 0, 15), "#ffcf5a", 5, (4, 4), hg=5)
    for k in range(8):
        a = k * TAU / 8
        d.ink(
            arc(33 * math.cos(a), 33 * math.sin(a), 6, a - 1.5, a + 1.5, n=8),
            2.4,
            color="#ffd9a8",
            a=0.8,
        )
    d.gleam(p, w=7, inset=0.13)


# ---- 围观的小点心：八种皮，五种表情 ----
SKIN = ["#fff6ea", "#ffb3c7", "#f6dfb8", "#a9cf7f", "#e2a65c", "#f5d879", "#ffc2b8", "#e8e3ff"]


def folk(i, f):
    def g(d):
        c, r = SKIN[i], 40
        p = (
            circle(0, 0, r)
            if i % 3 != 2
            else bez(
                (-r, 8),
                (-r * 0.9, -14),
                (-r * 0.5, -r * 0.84),
                (0, -r * 1.06),
                (r * 0.5, -r * 0.84),
                (r * 0.9, -14),
                (r, 8),
                (r * 0.72, r * 0.78),
                (0, r * 0.95),
                (-r * 0.72, r * 0.78),
                (-r, 8),
                n=70,
            )
        )
        d.draw(p, c, 5.4, (9, 9), hg=6, tex=0.6)
        d.gleam(p, w=4.4, inset=0.2)
        if i % 3 == 0:
            d.draw(circle(0, -r * 0.86, 7), "#e23b2e", 3, None, tex=0)
        elif i % 3 == 2:
            for k in (-1, 0, 1):
                d.ink(
                    bez(
                        (k * r * 0.08, -r * 0.94),
                        (k * r * 0.26, -r * 0.72),
                        (k * r * 0.32, -r * 0.5),
                    ),
                    3,
                    color=dark(c, 0.45),
                    taper=0.3,
                )
        else:
            d.ink(bez((-3, -r), (-1, -r - 9), (8, -r - 13)), 4)
            q = bez((6, -r - 12), (16, -r - 21), (24, -r - 12), (14, -r - 7), (6, -r - 12))
            d.draw(q, "#7fc04a", 3, None, tex=0)
        x = (f - 1) * 8 if f < 3 else 0
        for s in (-1, 1):
            if f >= 3:
                d.ink(arc(x + s * 13, 1, 5.6, math.pi * 1.08, math.pi * 1.92, n=8), 3.8, jit=0.4)
            else:
                d.dot(x + s * 13, -1, 4.6, INK)
            for k in (-1, 0, 1):
                d.ink(
                    poly((x + s * 23 + k * 3.6 + 1.2, 6), (x + s * 23 + k * 3.6 - 1.2, 11)),
                    1.9,
                    color="#ff6f6f",
                    a=0.8,
                    jit=0.2,
                )
        if f == 4:
            m = bez((x - 8, 8), (x, 9), (x + 8, 8), (x + 5, 17), (x, 19), (x - 5, 17), (x - 8, 8))
            d.fill(m, "#a3242f", 0, off=(0, 0))
            d.ink(m, 3, True, jit=0.4)
        else:
            d.ink(arc(x, 5, 5, 0.3, math.pi - 0.3, n=8), 3.4, jit=0.3)

    return g


# ---- 绝活满了：脚下一圈涂鸦火苗，三帧轮着换 ----
def flame(d, h, w, bend, c0="#ff7a1c", c1="#ffc83a", line=INK, lw=4.4):
    """一朵火苗，根在 (0,0)，朝上"""

    def shape(k):
        H, B = h * k, bend * k
        return bez(
            (-w * k, 0),
            (-w * 0.95 * k, -H * 0.34),
            (-w * 0.25 * k + B * 0.3, -H * 0.62),
            (B, -H),
            (w * 0.42 * k + B * 0.4, -H * 0.55),
            (w * 1.0 * k, -H * 0.3),
            (w * k, 0),
            (0, w * 0.55 * k),
            (-w * k, 0),
            n=60,
        )

    d.fill(shape(1), c0, 0.7, ang=1.5, gap=9, off=(0, 0))
    d.fill(shape(0.56), c1, 0.3, ang=1.5, gap=9, off=(0, 0))
    d.ink(shape(1), lw, True, line)


def aura(k):
    def f(d):
        n = 13
        d.glow(0, 0, 172, "#ff9a2e", 0.55)
        order = list(range(n))
        for i in order:
            a = TAU * (i + k * 0.37) / n
            h = 46 + 20 * math.sin(i * 2.4 + k * 2.1) + (10 if i % 2 else 0)
            b = 11 * math.sin(i * 1.7 + k * 2.6)
            d.c.save()
            d.c.rotate(math.degrees(a) + 90)
            d.c.translate(0, -99)
            flame(d, h, 20, b)
            d.c.restore()
        d.c.save()
        hole = skia.Paint(AntiAlias=True, BlendMode=skia.BlendMode.kClear)
        d.c.drawCircle(0, 0, 92, hole)
        d.c.restore()
        d.glow(0, 0, 94, "#ffb04a", 0.8)

    return f


# ---- 台面上的：木桩、抢丸子的两只大碗、果冻墩子 ----
def post(d):
    for r, y in ((64, 8), (62, 4)):
        d.fill(circle(0, y, r), "#6a3a1c", 0.6, off=(0, 0))
    d.ink(circle(0, 8, 63), 5, True)
    p = circle(0, -5, 59)
    d.fill(p, "#e6b57c", 1.0, gap=13)
    for r in (13, 25, 37, 48):
        a = np.linspace(0, TAU, 50, endpoint=False)
        w = r * (1 + 0.05 * np.sin(a * 3 + r))
        d.ink(np.stack([w * np.cos(a) - 3, w * np.sin(a) * 0.96 - 7], 1), 2.8, True, "#b07340")
    d.ink(poly((4, -8), (30, -26), (52, -30)), 2.6, color="#8a5226", taper=0.3)
    d.shade(p, 10, 10, base="#b07340", gap=6.5)
    d.gleam(p, w=5, inset=0.14)
    d.ink(p, 5, True)


def goal(c):
    def f(d):
        p = circle(0, 0, 176)
        d.fill(p, c, 1.0, gap=20)
        d.shade(p, 14, 14, base=c, gap=8)
        for k in range(20):
            a = k * TAU / 20
            d.ink(
                arc(163 * math.cos(a), 163 * math.sin(a), 7, a + 1.7, a + 4.6, n=8),
                3.4,
                color="#fff6e0",
            )
        d.ink(p, 7, True)
        q = circle(0, 0, 149)
        d.fill(q, "#fffaf0", 0.6, gap=20)
        d.ink(circle(0, 0, 142), 2.6, True, c)
        d.ink(q, 4.4, True)
        q = circle(0, 0, 132)
        d.fill(q, "#6a3d2a", 1.0, gap=22)
        d.hatch(
            skia.Op(spath(q), spath(q + (22, 26)), skia.PathOp.kDifference_PathOp),
            ang=-0.75,
            gap=8,
            w=3,
            color="#2a100c",
            a=0.7,
        )
        d.ink(star(0, 6, 46, 5, 0.52), 4.4, True, "#8f5a40")
        d.ink(q, 5, True)

    return f


def jelly(c):
    """一碰就弹的果冻墩子"""

    def f(d):
        a = np.linspace(0, TAU, 160, endpoint=False)
        r = 60 * (1 + 0.055 * np.cos(a * 8))
        p = np.stack([r * np.cos(a), r * np.sin(a)], 1)
        d.fill(p, c, 0.8, gap=13)
        d.shade(p, 11, 11, base=c, gap=6.5)
        d.fill(circle(-2, -3, 34), light(c, 0.32), 0.4, off=(0, 0))
        d.ink(circle(-2, -3, 34), 2.6, True, light(c, 0.62))
        d.gleam(p, w=6.5, inset=0.2)
        d.face(-2, -4, 34, "^")
        d.ink(p, 5.6, True)

    return f


def build():
    item("bowl0", 224, 224, 1, soup("#c4622a", b_buns))
    item("noodle", 224, 224, 1, soup("#c4702e", b_noodle, "#fff3dc", "#c8452e"))
    item("nuts", 224, 224, 0.75, soup("#f0d2a0", b_peanut, "#e9f0ea", "#4f8f6a"))
    item("sauce", 224, 224, 0.62, soup("#4a1f1a", b_none))
    item("tea", 224, 224, 0.62, soup("#bcc65a", b_tea, "#f2f6ec", "#4f8f6a"))
    item("buns", 224, 224, 1, plate(p_buns, "#c8452e"))
    item("post", 144, 150, 1.1, post, (72, 72))
    item("goal0", 380, 380, 0.8, goal("#ffb52e"))
    item("goal1", 380, 380, 0.8, goal("#e2452e"))
    item("jelly0", 144, 144, 1.1, jelly("#ff5f86"))
    item("jelly1", 144, 144, 1.1, jelly("#ffa62b"))
    item("chop", 372, 60, 1, chop)
    item("pot", 260, 230, 1, pot, (130, 112))
    for f in range(5):
        for i in range(8):
            item(f"folk{i}{f}", 104, 118, 1, folk(i, f), (50, 66), seed=100 + i)
    for k in range(3):
        item(f"aura{k}", 372, 372, 1, aura(k), seed=200 + k)
    for i, c in enumerate(("#ff5a34", "#ffb02e")):
        item(f"lamp{i}", 130, 196, 1.2, lambda d, c=c: lamp(d, 0, 0, 44, c, lit=False), (65, 76))


if __name__ == "__main__":
    build()
    print(
        sheet.save(f"{sys.argv[1]}/bits.webp", "bits", [(n, d) for n, d, at, k in ITEMS], 88, 1536)
    )
