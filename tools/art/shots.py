"""八个点心的炮：飞着的样子、身后拖的、打中时炸开的。都朝右飞，原点是球心，半径 30。

python shots.py 输出目录
"""

import math
import sys

import numpy as np
import sheet
from doodle import INK, TAU, Pad, arc, bez, circle, poly, spath, star, turn

R = 30.0


def egg(k=1.12, r=R):
    """飞着的面团：前头圆，后头略尖"""
    t = np.linspace(0, TAU, 44, endpoint=False)
    x = np.cos(t)
    y = np.sin(t)
    x = np.where(x < 0, x * k, x)
    y = y * (1 - 0.10 * np.clip(-np.cos(t), 0, 1))
    return np.stack([x * r, y * r * 0.97], 1)


def wind(d, x, w, ys, c="#ffffff", a=0.75, lw=4.0):
    for i, (y, l) in enumerate(ys):
        d.ink(poly((x - l, y), (x - l * 0.4, y), (x, y)), lw, color=c, a=a, taper=0.45, jit=0.5)


def puff(d, x, y, r, c="#fffaf0", a=1.0, line=True):
    q = []
    n = 6
    for k in range(n):
        b = k * TAU / n + 0.3
        q.append(
            arc(
                x + r * 0.55 * math.cos(b),
                y + r * 0.55 * math.sin(b),
                r * 0.55,
                b - 1.25,
                b + 1.25,
                n=7,
            )
        )
    p = np.concatenate(q)
    d.c.drawPath(spath(p), d.paint(c, a))
    if line:
        d.ink(p, 2.6, True, a=min(1, a + 0.1), jit=0.4)


# ---- 白团子：糯米团，头上一点红 ----
def tuanzi(d):
    p = egg(1.1)
    d.draw(p, "#fff8ec", 4.4, (7, 7), tex=0.5, hg=5)
    d.c.save()
    d.c.clipPath(spath(p), True)
    d.dot(9, -13, 8.5, "#d8371f")
    d.c.restore()
    d.gleam(p, w=4, inset=0.3)


def tuanzi_t(d):
    for x, y, r, a in ((-50, 6, 12, 1), (-75, -9, 9, 0.95), (-96, 5, 6.5, 0.85)):
        puff(d, x, y, r, a=a)
    wind(d, -46, 0, [(-20, 34), (22, 28)])


def tuanzi_h(d):
    for k in range(9):
        b = k * TAU / 9 + 0.2
        puff(d, 34 * math.cos(b), 34 * math.sin(b), 9 + 3 * (k % 2), a=1)
    for k in range(6):
        b = k * TAU / 6
        d.draw(circle(18 * math.cos(b), 18 * math.sin(b), 5.2), "#a3242f", 2.6, None, tex=0)


# ---- 汤圆：滑溜溜一滴，破口淌着黑芝麻 ----
def tangyuan(d):
    """整颗圆滚滚，后脑勺破了个口，芝麻从那儿淌出去"""
    for y, l, w in ((-9, 34, 5.5), (2, 46, 7.5), (12, 30, 5)):
        q = bez(
            (-R * 0.6, y - w),
            (-R - l * 0.5, y - w * 0.8),
            (-R - l, y * 0.6),
            (-R - l * 0.5, y + w * 0.8),
            (-R * 0.6, y + w),
            n=30,
        )
        d.draw(q, "#2b2430", 3.6, None, tex=0.3)
    p = circle(0, 0, R)
    d.draw(p, "#ff9fbb", 4.4, (6, 7), tex=0.6, hg=5)
    d.c.save()
    d.c.clipPath(spath(circle(0, 0, R - 1)), True)
    c = bez(
        (-R * 1.2, -R * 0.75),
        (-R * 0.55, -R * 0.5),
        (-R * 0.72, -R * 0.12),
        (-R * 0.34, R * 0.08),
        (-R * 0.66, R * 0.3),
        (-R * 0.45, R * 0.62),
        (-R * 1.2, R * 0.8),
        n=40,
    )
    d.fill(c, "#2b2430", 0.3)
    d.ink(c, 3)
    d.c.restore()
    d.ink(p, 4.4, True)
    d.ink(arc(4, 0, R * 0.62, 4.3, 5.5), 5, color="#ffffff", a=0.9, taper=0.35)
    d.dot(20, -6, 2.4, "#ffffff")


def tangyuan_h(d):
    t = np.linspace(0, TAU, 60, endpoint=False)
    r = 27 + 10 * np.sin(t * 7 + 0.5) + 5 * np.sin(t * 3)
    d.draw(np.stack([r * np.cos(t), r * np.sin(t) * 0.92], 1), "#2b2430", 4, None, tex=0.3)
    d.ink(arc(0, 0, 18, 3.4, 4.7), 4, color="#a797b0", taper=0.4)
    for x, y, r in ((46, -20, 5), (-44, 22, 6), (30, 40, 4.5), (-30, -40, 4)):
        d.draw(circle(x, y, r), "#2b2430", 2.6, None, tex=0)


# ---- 肉包：带褶的大包子 ----
def baozi(d):
    s = R * 1.28
    p = bez(
        (s, 6),
        (s * 0.86, -s * 0.5),
        (s * 0.4, -s * 0.8),
        (s * 0.12, -s * 1.06),
        (-s * 0.12, -s * 1.06),
        (-s * 0.4, -s * 0.8),
        (-s * 0.86, -s * 0.5),
        (-s, 6),
        (-s * 0.7, s * 0.72),
        (0, s * 0.86),
        (s * 0.7, s * 0.72),
        (s, 6),
        n=70,
    )[:-1]
    d.draw(p, "#f8e3bd", 4.8, (8, 9), tex=0.7, hg=5.5)
    for x0, x1 in ((-0.62, -0.09), (-0.3, -0.04), (0.02, 0.0), (0.34, 0.05), (0.66, 0.1)):
        d.ink(
            bez(
                (s * x0, -s * 0.28 + abs(x0) * 7),
                (s * (x0 * 0.72 + x1 * 0.2), -s * 0.6),
                (s * x1, -s * 0.94),
            ),
            3.4,
            taper=0.3,
            jit=0.5,
        )
    d.dot(s * 0.02, -s * 1.0, 4.2, "#d8691c")
    d.gleam(p, w=4.4, inset=0.3)


def baozi_t(d):
    lines = []
    for y, l, o in ((-24, 62, 0), (0, 78, 14), (24, 58, 4)):
        x = -48 - o * 0.4
        lines.append(bez((x, y), (x - l * 0.3, y - 9), (x - l * 0.62, y + 8), (x - l, y - 3)))
    for w, c, a in ((13, "#a8623a", 0.75), (7.5, "#ffffff", 1)):  # 白布上也得看得见
        for q in lines:
            d.ink(q, w, color=c, a=a, taper=0.5, jit=0)


def baozi_h(d):
    t = np.linspace(0, TAU, 72, endpoint=False)
    r = 40 + 9 * np.abs(np.sin(t * 5.5)) ** 0.6 * np.sign(np.sin(t * 5.5))
    d.draw(np.stack([r * 1.12 * np.cos(t), r * 0.78 * np.sin(t)], 1), "#e8892c", 4, None, tex=0.8)
    d.draw(circle(0, 0, 29, 18), "#ffc766", 0, None, tex=0.5)
    for x, y in ((-14, -4), (9, 5), (16, -7), (-4, 9)):
        d.draw(circle(x, y, 4.6, 3.6), "#7cb342", 2, None, tex=0)
    for s in (-1, 1):
        for y in (-15, 14):
            d.ink(poly((s * 58, y), (s * 74, y * 1.25)), 5, color="#ffffff", taper=0.3)


# ---- 章鱼烧：三颗，酱汁、沙拉酱、青海苔 ----
def tako(d, r=21.0):
    p = circle(0, 0, r)
    d.draw(p, "#d98a3d", 4.0, (5, 6), tex=0.9, hg=4.4)
    d.c.save()
    d.c.clipPath(spath(circle(0, 0, r - 1.4)), True)
    s = bez(
        (-r * 1.1, -r * 0.2),
        (-r * 0.55, r * 0.16),
        (-r * 0.12, -r * 0.05),
        (r * 0.36, r * 0.3),
        (r * 1.1, -r * 0.1),
        (r * 0.8, -r * 1.2),
        (-r * 0.8, -r * 1.2),
        n=50,
    )
    d.fill(s, "#7a2f1c", 0.5)
    z = (
        np.array(
            [
                [-0.75, -0.62],
                [-0.42, -0.2],
                [-0.12, -0.78],
                [0.18, -0.12],
                [0.44, -0.7],
                [0.74, -0.14],
            ]
        )
        * r
    )
    d.ink(bez(*z, n=40), 4.2, color="#fff3c4", jit=0.4)
    d.c.restore()
    for x, y in ((-0.5, 0.3), (0.05, 0.52), (0.5, 0.42), (-0.2, 0.02)):
        d.dot(x * r, y * r, 2.1, "#3f7a2c")
    d.ink(p, 4.0, True)


def tako_t(d):
    for y, L in ((-7, 30), (8, 22)):
        d.ink(poly((-26 - L, y), (-26, y)), 4, color="#7a2f1c", a=0.85, taper=0.45, jit=0.6)
    d.draw(circle(-62, 1, 3.6), "#7a2f1c", 2, None, tex=0)


def tako_h(d):
    t = np.linspace(0, TAU, 80, endpoint=False)
    r = 31 + 8 * np.sin(t * 6 + 0.4) + 4 * np.sin(t * 4)
    d.draw(np.stack([r * np.cos(t), r * np.sin(t)], 1), "#7a2f1c", 4, None, tex=0.5)
    z = np.array([[-24, -7], [-14, 8], [-5, -10], [5, 9], [14, -9], [24, 6]])
    d.ink(bez(*z, n=50), 5.4, color="#fff3c4", jit=0.4)
    for x, y in ((-12, -16), (4, 18), (16, 14), (-20, 10), (10, -17)):
        d.dot(x, y, 2.8, "#5c9a3c")
    for x, y, r in ((48, -14, 5), (-47, 17, 5.5), (-28, -42, 4.5), (32, 38, 4.5)):
        d.draw(circle(x, y, r), "#7a2f1c", 2.6, None, tex=0)


# ---- 青团：弹一次，里头的蛋黄亮一圈 ----
def qingtuan(d, hot=0):
    p = circle(0, 0, R)
    if hot:
        d.glow(0, 0, R * (1.5 + 0.35 * hot), "#ffb01f", 0.5 + 0.2 * hot)
        d.ink(circle(0, 0, R + 9), 3.6 + hot, True, "#ffd24a", 0.9)
        if hot > 1:
            d.ink(circle(0, 0, R + 18), 3.4, True, "#ffd24a", 0.6)
    d.draw(p, "#74a848", 4.4, (7, 7), tex=0.9, hg=5)
    if hot:  # 皮绷开了，里头的蛋黄透出来
        d.c.save()
        d.c.clipPath(spath(circle(0, 0, R - 2)), True)
        cr = [
            [(2, 2), (11, -8), (9, -17), (20, -30)],
            [(2, 2), (14, 9), (22, 6), (34, 14)],
            [(2, 2), (-5, 12), (0, 20), (-7, 34)],
            [(2, 2), (-12, 1), (-19, 8), (-34, 6)],
            [(2, 2), (-6, -8), (-4, -18), (-14, -32)],
        ][: 3 if hot == 1 else 5]
        for w, c in (
            (9 + hot * 1.6, INK),
            (5 + hot * 1.6, "#ffab1f"),
            (1.4 + hot * 0.8, "#fff3b0"),
        ):
            for q in cr:
                d.ink(poly(*q), w, color=c, jit=0.4)
        d.c.restore()
        d.ink(p, 4.4, True)
    leaf = bez((-6, -R + 3), (-25, -R - 10), (-39, -R + 2), (-22, -R + 9), (-6, -R + 3), n=30)
    d.draw(leaf, "#3f7a35", 3.4, None, tex=0.6)
    d.ink(bez((-10, -R + 3), (-22, -R - 1), (-33, -R + 1)), 2, color="#a7cf7a", taper=0.4)
    d.gleam(p, w=4.2, inset=0.24, at=0.1)


def qingtuan_h(d):
    """流心蛋黄炸开"""
    d.glow(0, 0, 70, "#ffb01f", 0.85)
    d.ink(circle(0, 0, 54), 4.4, True, "#ffd24a", 0.95)
    t = np.linspace(0, TAU, 80, endpoint=False)
    r = 32 + 7 * np.sin(t * 7) + 4 * np.sin(t * 3 + 1)
    d.draw(np.stack([r * np.cos(t), r * np.sin(t)], 1), "#ff9d1a", 4, None, tex=0.5)
    d.draw(circle(-1, 0, 17), "#ffe07a", 0, None, tex=0)
    for x, y, q in ((47, -24, 5), (-46, 20, 5.5), (-24, -46, 4.5), (22, 47, 5)):
        d.draw(circle(x, y, q), "#ff9d1a", 2.6, None, tex=0)
    for a in (0.5, 2.6, 4.4):
        d.draw(turn(arc(0, 0, 40, -0.17, 0.17), a) * 1.0, "#74a848", 7, None, tex=0, line="#5c8a38")


# ---- 麻球：浑身芝麻 ----
def seeds(d, pts, l=5.6, w=4.4, line=1.8):
    for x, y, a in pts:
        q = turn(
            np.stack(
                [
                    l * np.cos(np.linspace(0, TAU, 12, endpoint=False)),
                    w * 0.62 * np.sin(np.linspace(0, TAU, 12, endpoint=False)),
                ],
                1,
            ),
            a,
        ) + (x, y)
        d.draw(q, "#fff2cf", line, None, tex=0, jit=0.2)


def maqiu(d):
    p = circle(0, 0, R)
    d.draw(p, "#e0a04c", 4.4, (7, 7), tex=1.0, hg=5)
    g = np.random.default_rng(5)
    got = []
    for _ in range(4000):
        a, r = g.uniform(0, TAU), R * 0.84 * math.sqrt(g.random())
        x, y = r * math.cos(a), r * math.sin(a)
        if all((x - u) ** 2 + (y - v) ** 2 > 9.6**2 for u, v, _ in got):
            got.append((x, y, g.uniform(0, math.pi)))
    seeds(d, got)


def maqiu_t(d):
    g = np.random.default_rng(8)
    seeds(
        d,
        [
            (-44 - k * 13 + g.uniform(-3, 3), g.uniform(-17, 17) * (1 - k * 0.07), g.uniform(0, 3))
            for k in range(6)
        ],
        6.2,
        5,
    )
    wind(d, -40, 0, [(-22, 30), (23, 36)])


def maqiu_h(d):
    d.draw(star(0, 0, 26, 9, 0.68), "#e0a04c", 4, None, tex=0.8)
    for r, n, o in ((40, 9, 0), (57, 9, 0.35)):
        seeds(
            d,
            [
                (
                    r * math.cos(k * TAU / n + o),
                    r * math.sin(k * TAU / n + o) * 0.95,
                    k * TAU / n + o,
                )
                for k in range(n)
            ],
            7.2,
            5.6,
            2.2,
        )


# ---- 榴莲酥：狼牙球，沿路粘上小面团 ----
def liulian(d):
    n = 11
    q = []
    for k in range(n):
        a = k * TAU / n
        b = TAU / n
        q += [
            (R * 0.98 * math.cos(a - b * 0.5), R * 0.98 * math.sin(a - b * 0.5)),
            (R * 1.52 * math.cos(a), R * 1.52 * math.sin(a)),
        ]
    p = np.array(q)
    d.draw(p, "#a9bd3e", 4.2, (6, 6), tex=0.8, hg=5)
    c = circle(0, 0, R * 0.86)
    d.draw(c, "#f0cf52", 3.4, (6, 6), tex=0.8, hg=5)
    for k in range(5):
        a = k * TAU / 5 - 0.5
        x, y = R * 0.46 * math.cos(a), R * 0.46 * math.sin(a)
        d.draw(poly((x - 5, y + 4), (x + 1, y - 6), (x + 6, y + 4)), "#a9bd3e", 2.4, None, tex=0)


def liulian_t(d):
    for y, L, x in ((-20, 46, -52), (2, 62, -56), (24, 40, -50)):
        n = 26
        t = np.linspace(0, 1, n)
        d.ink(
            np.stack([x - t * L, y + np.sin(t * 9 + y) * 6.5], 1),
            5.4,
            color="#d9e36a",
            a=0.95,
            taper=0.4,
        )


def liulian_h(d):
    d.draw(star(0, 0, 52, 11, 0.5), "#a9bd3e", 4, None, tex=0.7)
    d.draw(star(0, 0, 32, 11, 0.6, 0.3), "#ffe25c", 0, None, tex=0.4)
    for x, y, r in ((52, -26, 8), (-50, 28, 9), (-36, -44, 7), (40, 42, 7)):
        d.draw(circle(x, y, r), "#fff3d8", 3, (2, 2), tex=0, hg=3.6)


# ---- 大寿桃：高高抛起来 ----
def shoutao(d):
    s = R * 1.12
    p = bez(
        (0, -s * 1.16),
        (s * 0.5, -s * 0.74),
        (s * 0.98, -s * 0.1),
        (s * 0.74, s * 0.72),
        (0, s * 0.96),
        (-s * 0.74, s * 0.72),
        (-s * 0.98, -s * 0.1),
        (-s * 0.5, -s * 0.74),
        (0, -s * 1.16),
        n=80,
    )[:-1]
    for k in (-1, 1):
        leaf = bez(
            (k * 4, s * 0.8),
            (k * s * 0.7, s * 0.66),
            (k * s * 1.24, s * 0.98),
            (k * s * 0.62, s * 1.24),
            (k * 4, s * 0.8),
            n=30,
        )
        d.draw(leaf, "#5fae3a", 3.6, None, tex=0.6)
        d.ink(
            bez((k * 10, s * 0.88), (k * s * 0.6, s * 0.94), (k * s * 1.0, s * 0.98)),
            2,
            color="#2f6a24",
            taper=0.4,
        )
    d.fill(p, "#ffe0cf", 0.6)
    d.c.save()
    d.c.clipPath(spath(p), True)
    for k, (r, a) in enumerate(((s * 1.25, 0.35), (s * 0.95, 0.45), (s * 0.62, 0.6))):
        d.c.drawCircle(0, -s * 1.05, r, d.paint("#ff6f8d", a, blur=6))
    d.c.restore()
    d.shade(p, 7, 7, base="#ff9f9f", gap=5, w=1.6)
    d.ink(bez((-1, -s * 1.02), (-7, -s * 0.3), (-3, s * 0.42)), 3, color="#c8385a", taper=0.4)
    d.ink(p, 4.6, True)
    d.gleam(p, w=4.4, inset=0.3)


def shoutao_h(d):
    """花瓣炸开，外头一圈震波"""
    d.ink(circle(0, 4, 66, 50), 5, True, "#ffffff", 0.9)
    d.draw(star(0, 2, 24, 8, 0.7), "#fff0c8", 3.6, None, tex=0.3)
    for k in range(8):
        b = k * TAU / 8 + 0.2
        q = bez((27, 0), (36, -9), (50, -7), (57, 0), (50, 7), (36, 9), (27, 0), n=30)
        q = turn(q, b + (0.25 if k % 2 else -0.1)) * (1, 0.86)
        d.draw(q, "#ff8fa8" if k % 2 else "#ffc2cb", 3.4, None, tex=0.5)


# ---- 榴莲沿路粘上的小面团、单独一粒芝麻 ----
def lump(d):
    d.draw(circle(0, 0, 11), "#fff3d8", 3.4, (2.5, 3), tex=0.3, hg=3.6)


def grain(d):
    seeds(d, [(0, 0, 0)], 13, 10.5, 3.6)


if __name__ == "__main__":
    items = []

    def item(name, r, fn, *a):
        d = Pad(r * 2, r * 2, 1.6, (r, r), seed=len(items) + 1201)
        fn(d, *a)
        items.append((name, d))

    for k, f in enumerate((tuanzi, tangyuan, baozi, tako, qingtuan, maqiu, liulian, shoutao)):
        item(str(k), 90, f)
    item("4a", 90, qingtuan, 1)
    item("4b", 90, qingtuan, 2)
    item("lump", 20, lump)
    item("grain", 24, grain)
    for k, f in ((0, tuanzi_t), (2, baozi_t), (3, tako_t), (5, maqiu_t), (6, liulian_t)):
        item(f"tail{k}", 150, f)
    bursts = (tuanzi_h, tangyuan_h, baozi_h, tako_h, qingtuan_h, maqiu_h, liulian_h, shoutao_h)
    for k, f in enumerate(bursts):
        item(f"hit{k}", 90, f)
    print(sheet.save(f"{sys.argv[1]}/shots.webp", "shots", items, 88, 1000))
