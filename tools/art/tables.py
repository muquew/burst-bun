"""九张台面和九块桌布，从正上方看。台面图比场地每边多出 PAD，桌布是能拼接的一小块。

python tables.py 输出目录 [第几张...]
"""

import math
import os
import sys

import numpy as np
import skia
from doodle import (
    INK,
    TAU,
    Pad,
    arc,
    bez,
    circle,
    dark,
    light,
    poly,
    resample,
    rrect,
    spath,
    star,
    turn,
)

FW, FH, PAD = 1600, 900, 74
HW, HH, R = 806, 456, 54  # 台面到这儿，再往外 40 是边框
K = 1.1


def top(i):
    return Pad(FW + PAD * 2, FH + PAD * 2, K, (FW / 2 + PAD, FH / 2 + PAD), seed=30 + i)


def ring_of(o, r=None):
    return rrect(-HW - o, -HH - o, (HW + o) * 2, (HH + o) * 2, R + o)


def rim_path(o0, o1):
    return skia.Op(spath(ring_of(o1)), spath(ring_of(o0)), skia.PathOp.kDifference_PathOp)


def inner_shadow(d, color="#3a1410", a=0.42):
    """边框压在台面上的影子：左上两条，排线"""
    q = skia.Op(spath(ring_of(0)), spath(ring_of(0) + (22, 26)), skia.PathOp.kDifference_PathOp)
    d.c.save()
    d.c.clipPath(q, True)
    d.c.drawPaint(d.paint(color, a * 0.55))
    d.c.restore()
    d.hatch(q, ang=-0.75, gap=8, w=2.6, color=color, a=a)


def t0(d):
    """蒸笼：竹编的底，垫一张笼屉纸，竹圈包边"""
    c = d.c
    c.save()
    c.clipPath(spath(ring_of(6)), True)
    d.fill(ring_of(8), "#8a5a2a", 0.5)
    s = 50.0
    cols = ["#eec98a", "#e6bb76", "#f3d49a", "#e9c281"]
    for j in range(-10, 11):
        for i in range(-17, 18):
            hz = (i + j) % 2 == 0
            x, y = i * s, j * s
            col = cols[int(d.g.integers(0, 4))]
            if hz:
                p = rrect(x - s * 0.60, y - s * 0.43, s * 1.20, s * 0.86, 7)
            else:
                p = rrect(x - s * 0.43, y - s * 0.60, s * 0.86, s * 1.20, 7)
                col = dark(col, 0.10)
            d.fill(p, col, 0.8, ang=0.0 if hz else math.pi / 2, gap=9, off=(0, 0))
            e = dark(col, 0.42)
            for t in (-0.2, 0.08, 0.26):  # 竹丝
                t += d.g.uniform(-0.05, 0.05)
                a, b = d.g.uniform(-0.48, -0.2), d.g.uniform(0.15, 0.48)
                l = np.array([(a * s, t * s), (b * s, t * s)])
                d.ink((l if hz else l[:, ::-1]) + (x, y), 1.7, color=e, a=0.5, taper=0.3)
            for sg in (-1, 1):  # 压到底下去的两头，暗一点
                q = (
                    poly(
                        (sg * 0.60, -0.43), (sg * 0.44, -0.43), (sg * 0.44, 0.43), (sg * 0.60, 0.43)
                    )
                    * s
                )
                q = (q if hz else q[:, ::-1]) + (x, y)
                c.drawPath(spath(q), d.paint("#5a3212", 0.20))
            d.ink(p, 2.6, True, "#7a4a22", over=False)
    c.restore()
    # 笼屉纸
    a = np.linspace(0, TAU, 220, endpoint=False)
    w = 1 + 0.007 * np.sin(a * 11) + 0.004 * np.sin(a * 27 + 1)
    p = np.stack([622 * w * np.cos(a), 386 * w * np.sin(a)], 1)
    c.drawPath(spath(p + (7, 10)), d.paint("#5a3212", 0.32, blur=3))
    d.fill(p, "#fbeed4", 0.55, ang=-0.4, gap=26, off=(0, 0))
    e = "#d9b98c"
    for _ in range(26):  # 纸上的皱
        t, r = d.g.uniform(0, TAU), d.g.uniform(0.25, 0.92)
        x, y = 622 * r * math.cos(t), 386 * r * math.sin(t)
        L, u = d.g.uniform(24, 90), d.g.uniform(0, TAU)
        d.ink(
            bez(
                (x, y),
                (x + L * 0.5 * math.cos(u) + 6, y + L * 0.5 * math.sin(u)),
                (x + L * math.cos(u), y + L * math.sin(u)),
            ),
            2.4,
            color=e,
            a=0.55,
            taper=0.4,
        )
    for j in range(-3, 4):  # 透气的小眼
        for i in range(-5, 6):
            x, y = i * 112 + (56 if j % 2 else 0), j * 100
            if (x / 622) ** 2 + (y / 386) ** 2 < 0.8:
                d.fill(circle(x, y, 7), "#ecd0a0", 0, off=(0, 0))
                d.ink(circle(x, y, 7), 2, True, "#cfa468", a=0.9)
    d.ink(p * 0.965, 2.2, True, e, a=0.9)
    d.ink(p, 4, True, "#8a5a30")
    inner_shadow(d)
    # 竹圈
    q = rim_path(0, 40)
    d.fill(q, "#d99a4c", 1.1, ang=-0.7, gap=16)
    for o, w, col in (
        (9, 2.2, "#a8692c"),
        (15, 1.6, "#b87a38"),
        (27, 2.4, "#a8692c"),
        (20, 3.4, "#f3cd8a"),
    ):
        d.ink(ring_of(o), w, True, col, a=0.8)
    lo = skia.Op(q, spath(ring_of(40) + (-9, -11)), skia.PathOp.kDifference_PathOp)
    d.hatch(lo, ang=-0.75, gap=7, w=2.4, color="#6a3a14", a=0.6)
    rim(d)
    for x, y, v in [(x, s_ * (HH + 20), 0) for s_ in (-1, 1) for x in (-560, -190, 190, 560)] + [
        (s_ * (HW + 20), y, 1) for s_ in (-1, 1) for y in (-215, 215)
    ]:
        for k in (-1, 0, 1):  # 藤条扎三道
            g = rrect(-8, -25, 16, 50, 7) + (k * 17, 0)
            g = (g if not v else g[:, ::-1]) + (x, y)
            d.draw(g, "#f6dca6", 3.2, (4, 3), hg=5, tex=0.4)


def rim(d, w=5.5):
    d.ink(ring_of(0), w, True)
    d.ink(ring_of(40), w + 1.5, True)


def cloth0(d, s):
    """红桌布：祥云、铜钱和小包子的暗花"""
    c = "#b3261c"
    d.fill(rrect(-40, -40, s + 80, s + 80, 0), c, 0, off=(0, 0))
    e, l = "#8f1712", "#cf4030"
    from stalls import cloud

    def at(x, y, fn):
        st = d.g.bit_generator.state
        for a in (-s, 0, s):
            for b in (-s, 0, s):
                if -130 < x + a < s + 130 and -130 < y + b < s + 130:
                    d.g.bit_generator.state = st
                    d.c.save()
                    d.c.translate(x + a, y + b)
                    fn()
                    d.c.restore()

    h = s / 2
    for x, y in ((0, 0), (h, h)):

        def coin():
            d.ink(circle(0, 0, 47), 4.2, True, e)
            d.ink(circle(0, 0, 38), 2.4, True, e)
            d.ink(rrect(-12, -12, 24, 24, 2), 3.4, True, e)
            for k in range(4):
                d.ink(turn(bez((18, -9), (27, 0), (18, 9)), k * math.pi / 2), 3, color=e, taper=0.3)

        at(x, y, coin)
    for x, y, sg in ((h, 0, 1), (0, h, -1)):
        at(
            x,
            y,
            lambda sg=sg: (
                cloud(d, 8 * sg, -14, 19, e, sg, 4),
                cloud(d, 26 * sg, 20, 13, e, sg, 3.4),
            ),
        )
    for x, y in ((h / 2, h / 2), (h * 1.5, h / 2), (h / 2, h * 1.5), (h * 1.5, h * 1.5)):
        at(
            x,
            y,
            lambda: [
                d.ink(
                    turn(bez((5, 0), (13, -6), (22, 0), (13, 6), (5, 0)), k * math.pi / 2 + 0.78),
                    3,
                    color=l,
                    a=0.75,
                )
                for k in range(4)
            ],
        )
    p = skia.Paint(Shader=d.tooth_tile(s), BlendMode=skia.BlendMode.kMultiply)
    d.c.drawRect(skia.Rect.MakeWH(s, s), p)


def bed(d, color, tex=0.8, ang=-0.4, gap=26):
    d.fill(ring_of(8), color, tex, ang, gap, off=(0, 0))


def frame(d, c, hi=None, tex=1.0, lines=(9, 27)):
    """边框的底：涂色、两道纹、右下排线"""
    q = rim_path(0, 40)
    d.fill(q, c, tex, ang=-0.7, gap=16)
    for o in lines:
        d.ink(ring_of(o), 2.2, True, dark(c, 0.35), a=0.75)
    d.ink(ring_of(17), 3.6, True, hi or light(c, 0.4), a=0.9)
    lo = skia.Op(q, spath(ring_of(40) + (-9, -11)), skia.PathOp.kDifference_PathOp)
    d.hatch(lo, ang=-0.75, gap=7, w=2.4, color=dark(c, 0.6), a=0.6)


def clip(d, o=6):
    d.c.save()
    d.c.clipPath(spath(ring_of(o)), True)


def spots(d, n, near, tries=4000, keep=None):
    """撒点，互相隔开 near"""
    out = []
    for _ in range(tries):
        x, y = d.g.uniform(-HW + 60, HW - 60), d.g.uniform(-HH + 60, HH - 60)
        if keep and not keep(x, y):
            continue
        if all((x - a) ** 2 + (y - b) ** 2 > near**2 for a, b in out):
            out.append((x, y))
            if len(out) >= n:
                break
    return out


def t1(d):
    """案板：一条条木头、刀印、撒了面粉"""
    clip(d)
    bed(d, "#c98c4c")
    y = -HH - 8
    k = 0
    while y < HH + 8:
        h = d.g.uniform(88, 128)
        c = ["#e3ab68", "#dba05c", "#ebb878", "#e0a662"][k % 4]
        p = rrect(-HW - 8, y, HW * 2 + 16, h, 3)
        d.fill(p, c, 1.0, ang=0.0, gap=15, off=(0, 0))
        e = dark(c, 0.36)
        for _ in range(13):
            x, yy, L = d.g.uniform(-HW, HW), y + d.g.uniform(0.1, 0.9) * h, d.g.uniform(110, 420)
            b = d.g.uniform(-7, 7)
            d.ink(
                bez((x, yy), (x + L * 0.4, yy + b), (x + L, yy + b * 0.2)),
                2.1,
                color=e,
                a=0.45,
                taper=0.3,
            )
        if d.g.random() < 0.75:  # 木节
            x, yy = d.g.uniform(-HW + 120, HW - 120), y + h * 0.5
            for r in (7, 14, 22):
                d.ink(circle(x, yy, r * 1.7, r), 2.2, True, e, a=0.65)
            d.dot(x, yy, 4.5, e)
        d.ink(poly((-HW - 8, y + h), (HW + 8, y + h)), 3.6, color="#8a5226")
        y += h
        k += 1
    for _ in range(26):  # 刀印
        x, y, L, a = (
            d.g.uniform(-640, 640),
            d.g.uniform(-350, 350),
            d.g.uniform(50, 150),
            d.g.uniform(-0.5, 0.5),
        )
        l = turn(poly((x, y), (x + L, y)), a, (x, y))
        d.ink(l, 3.2, color="#9a6230", a=0.75, taper=0.35)
        d.ink(l + (1.5, 2.6), 1.7, color="#ffe3b4", a=0.8, taper=0.35)
    for x, y in spots(d, 7, 330):  # 面粉
        n = 11
        r = d.g.uniform(62, 118)
        a = np.linspace(0, TAU, n, endpoint=False)
        q = r * d.g.uniform(0.68, 1.2, n)
        p = np.stack([x + q * 1.3 * np.cos(a), y + q * 0.8 * np.sin(a)], 1)
        p = bez(*p, p[0], n=90)
        d.c.drawPath(spath(p), d.paint("#fffaf0", 0.42))
        d.c.drawPath(spath(p.mean(0) + (p - p.mean(0)) * 0.72), d.paint("#fffaf0", 0.5))
        for _ in range(26):
            u, v = d.g.uniform(0, TAU), r * d.g.uniform(0.9, 1.7)
            d.dot(
                x + v * 1.25 * math.cos(u),
                y + v * 0.85 * math.sin(u),
                d.g.uniform(1.6, 5),
                "#fffaf0",
                0.8,
            )
    d.c.restore()
    inner_shadow(d)
    frame(d, "#a5672f")
    rim(d)
    for x, y in (
        (-HW - 18, -HH - 18),
        (HW + 18, -HH - 18),
        (-HW - 18, HH + 18),
        (HW + 18, HH + 18),
    ):
        x, y = x * 0.988, y * 0.98
        d.draw(circle(x, y, 13), "#ffcf5a", 4, (4, 4), hg=5)
        d.ink(poly((x - 6, y - 4), (x + 6, y + 4)), 3)


def scroll(d, x, y, s, a, c, w=3.6):
    """一枝缠枝：一道弯、几个卷、几片叶"""
    d.c.save()
    d.c.translate(x, y)
    d.c.rotate(math.degrees(a))
    d.ink(
        bez((-88 * s, 14 * s), (-40 * s, -24 * s), (0, 4 * s), (44 * s, 26 * s), (88 * s, -10 * s)),
        w,
        color=c,
        taper=0.12,
    )
    for px, py, r, f in ((-46, -6, 19, -1), (34, 24, 19, 1), (84, -10, 13, -1)):
        t = np.linspace(0, 1, 36)
        q = t * 7.2 * f + 1.2
        d.ink(
            np.stack(
                [
                    px * s + r * s * (1 - t * 0.85) * np.cos(q),
                    (py + f * 13) * s + r * s * (1 - t * 0.85) * np.sin(q),
                ],
                1,
            ),
            w * 0.8,
            color=c,
        )
    for px, py, b in ((-68, 4, -0.9), (-14, 0, 0.8), (10, 6, -0.8), (62, 14, 0.6)):
        l = turn(bez((0, 0), (9, -9), (24, 0), (9, 9), (0, 0)) * s, b) + (px * s, py * s)
        d.fill(l, c, 0.4, off=(0, 0))
    d.c.restore()


def t2(d):
    """团圆桌：白瓷盘面，青花"""
    b, m = "#2b57a8", "#6f94d0"
    clip(d)
    bed(d, "#fbf7ee", 0.5)
    for o, w in ((-22, 6), (-34, 2.6), (-74, 2.6), (-84, 5)):
        d.ink(ring_of(o, max(8, R + o)), w, True, b)

    # 边上一圈回纹
    def key(x, y, a):
        p = np.array([(-15, 12), (-15, -12), (13, -12), (13, 7), (-6, 7), (-6, -3), (4, -3)], float)
        d.ink(turn(p, a) + (x, y), 3, color=b, jit=0.5)

    for i in range(38):
        x = (i - 18.5) * 39.5
        key(x, -HH + 54, 0)
        key(-x, HH - 54, math.pi)
    for i in range(20):
        y = (i - 9.5) * 39.5
        key(HW - 54, y, math.pi / 2)
        key(-HW + 54, -y, -math.pi / 2)
    for sx in (-1, 1):
        for sy in (-1, 1):
            scroll(d, sx * 560, sy * 215, 1.55, sx * sy * 0.5 + (math.pi if sx > 0 else 0), m)
            scroll(d, sx * 250, sy * 316, 1.0, 0.05 * sx + (math.pi if sy > 0 else 0), m, 3)
        # 两边各一条大鱼

        def q(*p, sx=sx):
            return np.array(p, float) * (sx, 1) * 1.15 + (sx * 520, 0)

        f = bez(
            *q(
                (-84, 0),
                (-44, -40),
                (22, -34),
                (62, -2),
                (104, -40),
                (94, 0),
                (108, 40),
                (62, 4),
                (22, 32),
                (-44, 36),
                (-84, 0),
            ),
            n=110,
        )
        d.fill(f, "#b9cdea", 0.8)
        d.shade(f, 8, 9, base=b, gap=7)
        for j in range(4):
            for i in range(3):
                x, y = -26 + j * 20 + (i % 2) * 10, (i - 1) * 16
                d.ink(
                    arc(*q((x, y))[0], 11, -1.3 if sx > 0 else 1.84, 1.3 if sx > 0 else 4.44),
                    2.4,
                    color=b,
                )
        d.ink(
            arc(*q((-52, 0))[0], 26, -1.0 if sx > 0 else 2.14, 1.0 if sx > 0 else 4.14), 3, color=b
        )
        d.dot(*q((-62, -8))[0], 5, b)
        d.ink(f, 5, True, b)
    d.ink(circle(0, 0, 306), 3, True, b)
    d.ink(circle(0, 0, 318), 6, True, b)
    d.fill(circle(0, 0, 292), "#d8cdbd", 0.6, off=(0, 0))
    d.hatch(circle(0, 0, 292), ang=-0.75, gap=9, w=2.6, color="#8a6a5a", a=0.55)
    d.ink(circle(0, 0, 292), 4, True, "#5a3a34")
    d.c.restore()
    inner_shadow(d, "#2a2a5a", 0.3)
    frame(d, "#9c2a1f", "#ffb87a")
    rim(d)


def fruit(d, x, y, r, k, wash):
    """冻在冰里的水果，盖一层淡蓝"""
    if k == 0:  # 橙子片
        d.fill(circle(x, y, r), "#ff9a2e", 0.5)
        d.fill(circle(x, y, r * 0.8), "#ffd27a", 0.3, off=(0, 0))
        for i in range(8):
            a = i * TAU / 8 + 0.2
            q = np.array([(0.12, 0), (0.7, -0.24), (0.74, 0), (0.7, 0.24)]) * r
            d.fill(turn(q, a) + (x, y), "#ffab3e", 0.3, off=(0, 0))
        d.ink(circle(x, y, r), 4.4, True, "#8a4a1c")
    elif k == 1:  # 草莓
        p = bez(
            (x, y + r),
            (x - r * 0.9, y),
            (x - r * 0.6, y - r * 0.75),
            (x, y - r * 0.6),
            (x + r * 0.6, y - r * 0.75),
            (x + r * 0.9, y),
            (x, y + r),
            n=60,
        )
        d.draw(p, "#ee4458", 4.4, (6, 6), hg=6, line="#7a2030")
        for i in range(9):
            d.dot(x + r * d.g.uniform(-0.5, 0.5), y + r * d.g.uniform(-0.4, 0.5), 2.4, "#ffe08a")
        for s in (-1, 0, 1):
            d.draw(
                turn(bez((0, 0), (8, -7), (20, 0), (8, 7), (0, 0)), -math.pi / 2 + s * 0.95)
                + (x, y - r * 0.55),
                "#6fb84a",
                3,
                None,
                line="#3a5a24",
            )
    elif k == 2:  # 葡萄
        for i, (a, b) in enumerate(
            ((-0.5, -0.4), (0.2, -0.55), (0.65, 0), (-0.05, 0.1), (-0.6, 0.35), (0.3, 0.6))
        ):
            q = circle(x + a * r, y + b * r, r * 0.42)
            d.draw(q, "#8a5ac8", 3.6, (4, 4), hg=5, line="#3a2258")
            d.dot(x + a * r - 4, y + b * r - 5, 2.8, "#ffffff", 0.9)
    elif k == 3:  # 猕猴桃
        d.fill(circle(x, y, r, r * 0.9), "#8fc94a", 0.6)
        d.fill(circle(x, y, r * 0.32), "#f4f8d0", 0.2, off=(0, 0))
        for i in range(13):
            a = i * TAU / 13
            d.ink(
                poly(
                    (x + r * 0.4 * math.cos(a), y + r * 0.4 * math.sin(a)),
                    (x + r * 0.52 * math.cos(a), y + r * 0.52 * math.sin(a)),
                ),
                3.4,
                color="#2f3a1c",
            )
        d.ink(circle(x, y, r, r * 0.9), 5, True, "#7a5a2c")
    else:  # 樱桃
        for s in (-1, 1):
            d.ink(
                bez(
                    (x + s * r * 0.5, y + r * 0.2),
                    (x + s * r * 0.2, y - r * 0.6),
                    (x + r * 0.2, y - r * 1.1),
                ),
                3.4,
                color="#4a6a2a",
            )
            q = circle(x + s * r * 0.5, y + r * 0.45, r * 0.46)
            d.draw(q, "#d8283c", 4, (5, 5), True, hg=5, line="#6a1626")
    d.c.drawCircle(x, y, r * 1.35, d.paint(wash, 0.5))  # 冻得深一点，别当成能捡的


def t3(d):
    """冰粉：一大块冰，里头冻着水果"""
    clip(d)
    bed(d, "#c6ecfa", 1.0, -0.6, 60)
    for _ in range(16):  # 冰的大面，亮一块暗一块
        x, y, r = d.g.uniform(-HW, HW), d.g.uniform(-HH, HH), d.g.uniform(120, 300)
        a = np.sort(d.g.uniform(0, TAU, 5))
        p = np.stack([x + r * np.cos(a), y + r * 0.7 * np.sin(a)], 1)
        d.c.drawPath(spath(p), d.paint("#ffffff" if d.g.random() < 0.65 else "#8fd0ec", 0.2))
    at = spots(d, 15, 235)
    for i, (x, y) in enumerate(at):
        fruit(d, x, y, d.g.uniform(33, 43), i % 5, "#c6ecfa")
    for _ in range(15):  # 裂纹
        x, y, a = d.g.uniform(-HW, HW), d.g.uniform(-HH, HH), d.g.uniform(0, TAU)
        p = [(x, y)]
        for _ in range(4):
            a += d.g.uniform(-0.8, 0.8)
            L = d.g.uniform(28, 74)
            p.append((p[-1][0] + L * math.cos(a), p[-1][1] + L * math.sin(a)))
        d.ink(np.array(p), 3, color="#6fb8da", a=0.8, taper=0.3)
        d.ink(np.array(p) + (2, 3), 2, color="#ffffff", a=0.9, taper=0.3)
    for _ in range(30):  # 气泡
        x, y, r = d.g.uniform(-HW, HW), d.g.uniform(-HH, HH), d.g.uniform(4, 11)
        d.ink(circle(x, y, r), 2, True, "#7cc2e0")
        d.dot(x - r * 0.3, y - r * 0.3, 1.8, "#ffffff")
    for _ in range(10):
        x, y, L = d.g.uniform(-700, 600), d.g.uniform(-380, 380), d.g.uniform(60, 150)
        for k in (0, 1):
            d.ink(
                poly(
                    (x + k * 16, y), (x + k * 16 + L * 0.5 * (1 - k * 0.4), y - L * (1 - k * 0.4))
                ),
                6 - k * 2,
                color="#ffffff",
                a=0.75,
                taper=0.25,
            )
    d.c.restore()
    inner_shadow(d, "#1f5a80", 0.32)
    frame(d, "#f3fbff", "#7fc4e4", 0.6)
    for i in range(24):  # 碗边的小蓝花
        x = (i - 11.5) * 66
        for y in (-HH - 20, HH + 20):
            for k in range(5):
                a = k * TAU / 5
                d.dot(x + 6 * math.cos(a), y + 6 * math.sin(a), 3.6, "#3a8fd0")
    rim(d)


BELT = ((-342, -126), (126, 342))


def t4(d):
    """回转带：浅色木台，两条带子的槽"""
    clip(d)
    bed(d, "#dcb27a")
    k = 0
    for y0, y1 in ((-HH - 8, BELT[0][0]), (BELT[0][1], 0), (0, BELT[1][0]), (BELT[1][1], HH + 8)):
        x = -HW - 8 - 170 * (k % 2)
        while x < HW:
            w = d.g.uniform(280, 420)
            c = ["#ecc88e", "#e4bc80", "#f1d29c"][int(d.g.integers(0, 3))]
            p = rrect(x, y0, w, y1 - y0, 3)
            d.fill(p, c, 1.0, ang=0.0, gap=13, off=(0, 0))
            for _ in range(5):
                xx, yy, L = (
                    x + d.g.uniform(0.05, 0.5) * w,
                    d.g.uniform(y0 + 10, y1 - 10),
                    d.g.uniform(60, 180),
                )
                d.ink(
                    bez((xx, yy), (xx + L / 2, yy + d.g.uniform(-4, 4)), (xx + L, yy)),
                    1.9,
                    color=dark(c, 0.36),
                    a=0.5,
                    taper=0.3,
                )
            d.ink(p, 3, True, "#8a5a30")
            x += w
        k += 1
    for y0, y1 in BELT:
        d.fill(
            rrect(-HW - 20, y0 - 15, HW * 2 + 40, y1 - y0 + 30, 0),
            "#a8b4be",
            0.9,
            ang=0,
            gap=9,
            off=(0, 0),
        )
        d.fill(rrect(-HW - 20, y0, HW * 2 + 40, y1 - y0, 0), "#39434d", 0.8, ang=0, off=(0, 0))
        for y in (y0 - 15, y0, y1, y1 + 15):
            d.ink(poly((-HW - 10, y), (HW + 10, y)), 4.4)
        for i in range(17):
            for y in (y0 - 7.5, y1 + 7.5):
                d.dot((i - 8) * 98, y, 3.4, "#4a545e")
        d.hatch(
            rrect(-HW - 20, y1 + 15, HW * 2 + 40, 13, 0),
            ang=-0.75,
            gap=7,
            w=2.2,
            color="#6a3a1c",
            a=0.6,
        )
    d.c.restore()
    inner_shadow(d)
    frame(d, "#4a545e", "#93a2b0")
    for i in range(13):
        for y in (-HH - 20, HH + 20):
            d.draw(circle((i - 6) * 122, y, 6.5), "#c9d3dc", 2.8, None, tex=0)
    rim(d)


def t5(d):
    """果冻布丁：粉的，奶油点，裱花边"""
    clip(d)
    bed(d, "#ffc2cb", 0.9, -0.5, 44)
    for j in range(-5, 6):
        for i in range(-8, 9):
            x, y = i * 112 + (56 if j % 2 else 0), j * 98
            if (i * 7 + j * 5) % 6 == 0:  # 夹着小草莓和星星糖
                if (i + j) % 2:
                    fruit(d, x, y, 27, 1, "#ffc2cb")
                else:
                    d.draw(star(x, y, 27, 5, 0.52), "#ffe28a", 4, (5, 5), hg=5, line="#a8683a")
                continue
            p = circle(x, y, 31, 30)
            d.fill(p, "#fff1ea", 0.4, off=(0, 0))
            d.shade(p, 6, 6, base="#f09aa8", gap=6, w=2)
            d.ink(p, 2.8, True, "#e58a9a")
    for _ in range(80):
        x, y, a = d.g.uniform(-HW, HW), d.g.uniform(-HH, HH), d.g.uniform(0, 3.14)
        if min(abs((x % 112) - 56), 56) > 6:
            d.ink(
                turn(poly((x - 6, y), (x + 6, y)), a, (x, y)),
                4.4,
                color=["#ff7a94", "#8fd8c0", "#ffd05a", "#b79aea"][int(d.g.integers(0, 4))],
            )
    d.c.restore()
    inner_shadow(d, "#a83a54", 0.34)
    d.fill(rim_path(0, 40), "#f7dcc4", 0.6)
    rim(d)
    p = ring_of(20)  # 裱花一坨挨一坨
    q, t = resample(p, 2.0, True)
    m = 68
    for k in range(m):
        x, y = q[int(len(q) * k / m) % len(q)]
        c = "#fffaf0" if k % 2 else "#ffe6e0"
        b = circle(x, y, 31)
        d.draw(b, c, 4.2, (7, 7), hg=6, tex=0.4)
        a = np.linspace(0, 1, 30)
        d.ink(
            np.stack(
                [x + 19 * (1 - a) * np.cos(a * 8 + k), y + 19 * (1 - a) * np.sin(a * 8 + k)], 1
            ),
            2.6,
            color="#d8a890",
        )


def t6(d):
    """铁板：四个火眼，刮痕，油点"""
    clip(d)
    bed(d, "#5c5c68", 1.2, 0.0, 30)
    for _ in range(120):
        x, y, L = d.g.uniform(-HW, HW), d.g.uniform(-HH, HH), d.g.uniform(50, 260)
        d.ink(
            bez((x, y), (x + L / 2, y + d.g.uniform(-3, 3)), (x + L, y)),
            2,
            color="#83838f" if d.g.random() < 0.5 else "#42424c",
            a=0.55,
            taper=0.35,
        )
    for sx in (-1, 1):
        for sy in (-1, 1):
            x, y = sx * 300, sy * 180
            d.glow(x, y, 190, "#ff7a2e", 0.35)
            d.fill(circle(x, y, 138), "#33333d", 0.9, off=(0, 0))
            for r, w in ((112, 11), (80, 10), (48, 9)):
                d.ink(circle(x, y, r), w + 5, True, "#1c1a22")
                d.ink(circle(x, y, r), w, True, "#74747f")
                d.ink(arc(x, y, r, 3.5, 4.6), w * 0.4, color="#b8b8c4", taper=0.3)
            for k in range(12):
                a = k * TAU / 12
                c, s = math.cos(a), math.sin(a)
                f = turn(
                    bez((-9, 0), (-8, -13), (2, -30), (9, -12), (9, 0), (-9, 0)), a + math.pi / 2
                ) + (x + 125 * c, y + 125 * s)
                d.draw(f, "#ff8a2a", 3, None, tex=0.3)
            d.ink(circle(x, y, 138), 6, True, "#1c1a22")
            d.fill(circle(x, y, 26), "#ff9a3a", 0.4, off=(0, 0))
            d.fill(circle(x, y, 14), "#ffe08a", 0.2, off=(0, 0))
            d.ink(circle(x, y, 26), 4.4, True, "#1c1a22")
    for _ in range(26):  # 油花
        x, y, r = d.g.uniform(-HW + 40, HW - 40), d.g.uniform(-HH + 40, HH - 40), d.g.uniform(6, 17)
        if min(math.hypot(x - sx * 300, y - sy * 180) for sx in (-1, 1) for sy in (-1, 1)) > 165:
            d.fill(circle(x, y, r, r * 0.8), "#c98a3a", 0.3, off=(0, 0))
            d.ink(circle(x, y, r, r * 0.8), 2.4, True, "#3a2a24")
            d.dot(x - r * 0.3, y - r * 0.3, r * 0.2, "#fff0c0")
    d.c.restore()
    inner_shadow(d, "#120c14", 0.5)
    frame(d, "#a3a6b0", "#e2e6ee")
    for i in range(15):
        for y in (-HH - 20, HH + 20):
            x = (i - 7) * 106
            d.draw(circle(x, y, 8), "#d8dce4", 3.2, (3, 3), hg=4, tex=0)
            d.ink(poly((x - 4, y - 3), (x + 4, y + 3)), 2.4)
    rim(d)


def medal(d, x, y, r, g):
    """团花"""
    d.ink(circle(x, y, r), 5, True, g)
    d.ink(circle(x, y, r * 0.88), 2.2, True, g)
    for k in range(8):
        a = k * TAU / 8
        p = turn(
            bez(
                (r * 0.2, 0), (r * 0.42, -r * 0.2), (r * 0.76, 0), (r * 0.42, r * 0.2), (r * 0.2, 0)
            ),
            a,
        ) + (x, y)
        d.fill(p, "#e8622e" if k % 2 else "#d8901f", 0.6, off=(0, 0))
        d.ink(p, 3.2, True, g)
    d.fill(circle(x, y, r * 0.2), g, 0.4, off=(0, 0))
    d.ink(circle(x, y, r * 0.2), 3, True, "#7a1a14")


def t7(d):
    """万寿宴：大红地毯，金线团花"""
    from stalls import cloud

    g = "#f5bf52"
    clip(d)
    bed(d, "#c4281e", 1.1, 0.0, 12)
    for j in range(-1, 2):
        for i in range(-3, 4):
            x, y = i * 226, j * 236
            medal(d, x, y, 78, g)
    for j in range(-1, 1):
        for i in range(-3, 3):
            x, y = i * 226 + 113, j * 236 + 118
            for s in (-1, 1):
                cloud(d, x + s * 11, y, 15, g, s, 3)
            for s in (-1, 1):
                p = poly(
                    (x, y + s * 30), (x + 11, y + s * 42), (x, y + s * 54), (x - 11, y + s * 42)
                )
                d.draw(p, g, 3, None, line="#7a1a14", tex=0.4)
    for o, w in ((-20, 6), (-30, 2.4), (-62, 2.4), (-70, 5)):
        d.ink(ring_of(o, max(8, R + o)), w, True, g)
    q, t = resample(ring_of(-46, 12), 2.0, True)
    m = 96
    for k in range(m):
        x, y = q[int(len(q) * k / m)]
        if k % 2:
            d.dot(x, y, 5, g)
        else:
            d.ink(
                rrect(x - 8, y - 8, 16, 16, 2) @ np.array([[0.7, 0.7], [-0.7, 0.7]])
                + (x - 0.7 * x + 0.7 * y, y - 0.7 * x - 0.7 * y),
                3,
                True,
                g,
            )
    d.c.restore()
    inner_shadow(d, "#3a0808", 0.44)
    frame(d, "#e2a63a", "#fff0b8")
    rim(d)
    for x, y, v in [(x, s_ * (HH + 20), 0) for s_ in (-1, 1) for x in (-600, -300, 0, 300, 600)] + [
        (s_ * (HW + 20), y, 1) for s_ in (-1, 1) for y in (-200, 200)
    ]:
        d.draw(circle(x, y, 17), "#e23b2e", 4.4, (5, 5), True, hg=5)


def t8(d):
    """滚锅：一大锅红汤，铁锅沿。锅盖另画，见 raft"""
    clip(d)
    bed(d, "#d8542a", 1.0, -0.3, 34)
    for r, c in ((640, "#e0632f"), (470, "#e8733a")):  # 中间翻滚得亮一点
        d.fill(circle(0, 0, r, r * 0.62), c, 0.6, off=(0, 0))
    for k in range(46):  # 汤面的波纹
        x, y, w = (
            d.g.uniform(-HW + 40, HW - 40),
            d.g.uniform(-HH + 40, HH - 40),
            d.g.uniform(50, 150),
        )
        s = 1 if k % 2 else -1
        d.ink(
            bez((x - w, y), (x - w / 2, y - 16 * s), (x, y), (x + w / 2, y + 16 * s), (x + w, y)),
            4.4,
            color="#f49a5a" if k % 3 else "#a83418",
            a=0.75,
            taper=0.3,
        )
    for x, y in spots(d, 30, 120):  # 油花
        r = d.g.uniform(12, 32)
        d.fill(circle(x, y, r, r * 0.8), "#ffb648", 0.4, off=(0, 0))
        d.ink(circle(x, y, r, r * 0.8), 3, True, "#a83418")
        d.ink(arc(x, y, r * 0.62, 3.3, 4.8, r * 0.48), 3, color="#fff0c0", taper=0.3)
    for k, (x, y) in enumerate(spots(d, 34, 105)):  # 葱花、辣椒、香菇
        a = d.g.uniform(0, 6)
        if k % 3 == 0:
            d.draw(circle(x, y, 15, 13), "#8cc85a", 3.6, None, tex=0.3)
            d.ink(circle(x, y, 7, 6), 3, True, "#4a7a2c")
        elif k % 3 == 1:
            p = turn(bez((-26, 0), (-6, -13), (26, -4), (30, 0), (10, 10), (-26, 0)), a) + (x, y)
            d.draw(p, "#b01c14", 3.6, (3, 3), hg=5)
        else:
            d.draw(circle(x, y, 24, 22), "#8a5a3a", 4, (5, 5), hg=5)
            for t in range(3):
                q = turn(poly((-13, 0), (13, 0)), t * math.pi / 3 + a) + (x, y)
                d.ink(q, 4.4, color="#e8c89a", taper=0.2)
    d.c.restore()
    inner_shadow(d, "#4a0e08", 0.5)
    frame(d, "#4c4c58", "#9a9aa8")
    for s in (-1, 1):  # 锅耳朵那两截铆钉
        for y in (-120, -60, 0, 60, 120):
            d.draw(circle(s * (HW + 20), y, 9), "#a8a8b4", 3.4, (3, 3), hg=4, tex=0)
    rim(d)


# ---- 桌布 ----
def tile_at(d, s, x, y, fn, far=140):
    """画在接缝上的，隔壁那块也画一遍"""
    st = d.g.bit_generator.state
    for a in (-s, 0, s):
        for b in (-s, 0, s):
            if -far < x + a < s + far and -far < y + b < s + far:
                d.g.bit_generator.state = st
                d.c.save()
                d.c.translate(x + a, y + b)
                fn()
                d.c.restore()


def tooth(d, s):
    d.c.drawRect(
        skia.Rect.MakeWH(s, s),
        skia.Paint(Shader=d.tooth_tile(s), BlendMode=skia.BlendMode.kMultiply),
    )


def flat(d, s, c):
    d.c.drawPaint(d.paint(c))


def cloth1(d, s):
    """厨房的绿瓷砖"""
    flat(d, s, "#dfe8dc")
    n, u = 3, s / 3
    for j in range(n):
        for i in range(n):
            x, y = i * u, j * u
            c = ["#2f8f7c", "#27806f", "#389a86", "#2b8876"][(i * 3 + j * 2) % 4]
            p = rrect(x + 5, y + 5, u - 10, u - 10, 9)
            d.fill(p, c, 1.0, ang=0.8, gap=17, off=(0, 0))
            d.shade(p, 9, 9, base=c, gap=8)
            d.ink(
                poly((x + 18, y + 17), (x + u * 0.42, y + 16)),
                4.4,
                color=light(c, 0.5),
                a=0.85,
                taper=0.3,
            )
            if (i + j * 2) % 3 == 0:
                for k in range(4):
                    a = k * math.pi / 2 + math.pi / 4
                    d.ink(
                        turn(bez((4, 0), (17, -11), (34, 0), (17, 11), (4, 0)), a)
                        + (x + u / 2, y + u / 2),
                        3.4,
                        color="#d6efe0",
                        a=0.9,
                    )
            d.ink(p, 3.8, True, "#174a42")
    tooth(d, s)


def slant(d, s, cols, n=4, line=None, w=0):
    """斜条纹"""
    u = s / n
    for k in range(-n, n * 2):
        c = cols[k % len(cols)]
        p = poly((k * u, 0), (k * u + u, 0), (k * u + u - s, s), (k * u - s, s))
        for a in (0, s):
            d.c.drawPath(spath(p + (a, 0)), d.paint(c))
    if line:
        for k in range(n * 2 + 1):
            d.ink(poly((k * u + 20, -20), (k * u - s - 20, s + 20)), w, color=line, jit=0, a=0.8)


def cloth2(d, s):
    slant(d, s, ["#6a1420", "#7d1c28"], 4, "#4a0c16", 3.4)
    for x, y in ((s / 4, s / 8), (s * 3 / 4, s * 5 / 8)):
        tile_at(
            d,
            s,
            x,
            y,
            lambda: [
                d.ink(
                    turn(bez((6, 0), (17, -9), (30, 0), (17, 9), (6, 0)), k * TAU / 5),
                    3,
                    color="#b34a4a",
                )
                for k in range(5)
            ],
        )
    tooth(d, s)


def cloth3(d, s):
    """黄格子"""
    flat(d, s, "#ffe38f")
    u = s / 6
    for k in range(3):
        for r in (rrect(k * 2 * u, 0, u, s, 0), rrect(0, k * 2 * u, s, u, 0)):
            d.c.drawPath(spath(r), d.paint("#f5a81c", 0.5))
    for k in range(6):
        d.ink(poly((k * u, -9), (k * u, s + 9)), 2.6, color="#d8851a", a=0.6, jit=0)
        d.ink(poly((-9, k * u), (s + 9, k * u)), 2.6, color="#d8851a", a=0.6, jit=0)
    for k in range(3):
        for j in range(3):
            d.hatch(
                rrect(k * 2 * u, j * 2 * u, u, u, 0), ang=-0.75, gap=8, w=2, color="#c46a10", a=0.5
            )
    tooth(d, s)


def cloth4(d, s):
    """深色木地板"""
    n, u = 4, s / 4
    for k in range(n):
        c = ["#5a2c1c", "#4e2517", "#643322", "#55291a"][k]
        d.c.drawPath(spath(rrect(k * u, 0, u, s, 0)), d.paint(c))
        for _ in range(8):
            x, y, L = k * u + d.g.uniform(8, u - 8), d.g.uniform(0, s), d.g.uniform(60, 180)
            tile_at(
                d,
                s,
                x,
                y,
                lambda: d.ink(
                    bez((0, 0), (3, L / 2), (0, L)), 2.2, color=dark(c, 0.45), a=0.8, taper=0.3
                ),
                200,
            )
        y = s * ((k * 0.37 + 0.15) % 1)
        d.ink(poly((k * u, y), (k * u + u, y + 1)), 3.4, color="#2c120c")
        for a in (-13, 13):
            for q in (12, u - 12):
                tile_at(d, s, k * u + q, y + a, lambda: d.dot(0, 0, 3.2, "#2c120c"), 20)
        for x in (k * u, s if k == 0 else -99):
            d.ink(poly((x, -12), (x, s + 12)), 4.4, color="#2c120c", jit=0)
    tooth(d, s)


def cloth5(d, s):
    slant(d, s, ["#5cc4aa", "#7ad6bd"], 4, "#3f9f88", 3)
    for x, y in ((s * 3 / 8, 0), (s * 7 / 8, s / 2)):
        tile_at(
            d,
            s,
            x,
            y,
            lambda: d.draw(star(0, 0, 20, 5, 0.5), "#fff3c4", 3.4, None, line="#3f9f88", tex=0),
        )
    tooth(d, s)


def cloth6(d, s):
    """砖"""
    flat(d, s, "#f0d4ae")
    rows, u = 6, s / 6
    for j in range(rows):
        for i in range(2):
            x = i * s / 2 - (s / 4 if j % 2 else 0)
            c = ["#d9682f", "#c95a28", "#e2763a", "#cf6430", "#bd5226"][(i * 2 + j * 3) % 5]

            def one(c=c):
                p = rrect(4, 4, s / 2 - 8, u - 8, 6)
                d.fill(p, c, 1.0, ang=0.05, gap=14, off=(0, 0))
                d.shade(p, 8, 7, base=c, gap=7)
                d.ink(poly((14, 13), (s * 0.16, 12)), 3.2, color=light(c, 0.4), a=0.7, taper=0.3)
                d.ink(p, 3.4, True, "#6a2a14")

            tile_at(d, s, x, j * u, one, s)
    tooth(d, s)


def cloth7(d, s):
    flat(d, s, "#5c1014")
    u = s / 8
    for k in range(4):
        d.c.drawPath(spath(rrect(k * 2 * u, 0, u, s, 0)), d.paint("#741820"))
        for q in (0, u):
            for x in ((k * 2 * u + q), s if k == 0 and q == 0 else -99):
                d.ink(poly((x, -12), (x, s + 12)), 2.6, color="#c98a34", a=0.65, jit=0)
        for j in range(4):
            x, y = k * 2 * u + u * 1.5, (j + 0.5 * (k % 2)) * s / 4 + 20
            tile_at(
                d,
                s,
                x,
                y,
                lambda: d.draw(
                    poly((0, -15), (9, 0), (0, 15), (-9, 0)),
                    "#d8983a",
                    2.6,
                    None,
                    line="#3a080c",
                    tex=0,
                ),
                40,
            )
    tooth(d, s)


def cloth8(d, s):
    """灶台的小方砖"""
    flat(d, s, "#8a4a34")
    n = 4
    w = s / n
    for j in range(n):
        for i in range(n):
            c = ["#c8775a", "#bd6b50", "#d28467"][(i * 2 + j * 3 + i * j) % 3]
            p = rrect(i * w + 5, j * w + 5, w - 10, w - 10, 7)
            d.fill(p, c, 0.9, off=(0, 0))
            d.shade(p, 6, 6, base="#7a3422", gap=6, w=2)
            d.ink(p, 3.4, True, "#5a2418")
    tooth(d, s)


def raft(path):
    """滚锅里浮着的木锅盖。会缩，所以木纹都朝一个方向，边画得粗"""
    d = Pad(900, 900, 1.0, (450, 450), seed=64)
    p = circle(0, 0, 432, n=220)
    d.fill(circle(10, 16, 434, n=220), "#7a2410", 0, off=(0, 0))
    d.c.save()
    d.c.clipPath(spath(p), True)
    d.fill(p, "#e6b87a", 0.9, ang=0.0, off=(0, 0))
    for k in range(9):
        y = -432 + k * 96
        q = rrect(-440, y, 880, 96, 3)
        c = ["#efc488", "#e2b070", "#e9bc7c", "#f3cc94"][int(d.g.integers(0, 4))]
        d.fill(q, c, 1.0, ang=0.0, gap=14, off=(0, 0))
        for _ in range(9):
            x, yy, L = d.g.uniform(-420, 260), d.g.uniform(y + 10, y + 86), d.g.uniform(70, 240)
            d.ink(
                bez((x, yy), (x + L / 2, yy + d.g.uniform(-5, 5)), (x + L, yy)),
                2.2,
                color="#a8713a",
                a=0.6,
                taper=0.3,
            )
        if k % 3 == 1:
            x, yy = d.g.uniform(-240, 240), y + 48
            for r in (20, 12, 5):
                d.ink(circle(x, yy, r * 1.5, r), 2.6, True, "#a8713a", a=0.8)
        d.ink(poly((-440, y), (440, y)), 4.4, color="#8a5426")
    d.shade(p, 26, 30, base="#8a4a1c", gap=10, w=3)
    d.c.restore()
    for r, w, c in ((432, 8, INK), (404, 5, "#8a5426"), (418, 12, "#c98a4a")):
        d.ink(circle(0, 0, r, n=220), w, True, c)
    d.ink(circle(0, 0, 432, n=220), 9, True)
    d.ink(circle(0, 0, 92), 5, True, "#a8492a", a=0.85)
    d.ink(circle(0, 0, 80), 2.6, True, "#a8492a", a=0.85)
    for k in range(4):
        q = turn(bez((14, 0), (36, -22), (66, 0), (36, 22), (14, 0)), k * TAU / 4 + 0.4)
        d.ink(q, 4, True, "#a8492a", a=0.85)
    d.save(path, 82)


# ---- 会动的两样 ----
def disc(path):
    """转盘，绕着圆心转，所以光影画得均匀"""
    d = Pad(560, 560, 1.1, (280, 280), seed=61)
    g = "#ffcb58"
    p = circle(0, 0, 270)
    d.fill(p, "#cf3322", 1.0, gap=22, off=(0, 0))
    for k in range(12):
        a = k * TAU / 12
        w = np.vstack([[0, 0], arc(0, 0, 256, a, a + TAU / 24, n=12)])
        d.c.drawPath(spath(w), d.paint("#a8221a", 0.75))
    for k in range(8):  # 一圈祥云花瓣
        a = k * TAU / 8
        q = turn(
            bez((132, 0), (170, -52), (226, -34), (244, 0), (226, 34), (170, 52), (132, 0), n=60), a
        )
        d.fill(q, "#e8622e", 0.7, off=(0, 0))
        d.ink(q, 4.4, True, g)
        t = np.linspace(0, 1, 34)
        s = t * 8
        d.ink(
            turn(
                np.stack(
                    [192 + 25 * (1 - t * 0.85) * np.cos(s), 25 * (1 - t * 0.85) * np.sin(s)], 1
                ),
                a,
            ),
            3.4,
            color=g,
        )
    for r, w in ((259, 8), (122, 6), (110, 2.6)):
        d.ink(circle(0, 0, r), w, True, g)
    d.fill(circle(0, 0, 104), "#a8221a", 0.8, off=(0, 0))
    for k in range(6):
        q = turn(bez((22, 0), (50, -26), (92, 0), (50, 26), (22, 0)), k * TAU / 6)
        d.draw(q, "#ffb23e", 3.6, None, line="#7a1a14", tex=0.5)
    d.draw(circle(0, 0, 22), g, 4.4, None, line="#7a1a14")
    d.ink(circle(0, 0, 269), 6.5, True)
    d.save(path, 84)


def belt(path):
    """履带的一截，480 宽，左右接得上"""
    s, h = 480, 216
    d = Pad(s, h, 1.0, seed=62)
    d.c.drawPaint(d.paint("#39434d"))
    for k in range(8):
        d.c.drawPath(spath(rrect(k * 60, 0, 30, h, 0)), d.paint("#424e59"))
    for k in range(9):
        d.ink(poly((k * 60, -12), (k * 60, h + 12)), 3.2, color="#232a31", jit=0)
    for k in range(4):
        x = k * 120 + 32
        p = poly(
            (x, 34), (x + 26, 34), (x + 62, h / 2), (x + 26, h - 34), (x, h - 34), (x + 36, h / 2)
        )
        d.draw(p, "#f5b93c", 4.4, (6, 6), hg=6, line="#1c2228", tex=0.8)
    for y in (0, h):
        d.ink(poly((-12, y), (s + 12, y)), 9, color="#1c2228", jit=0)
    d.save(path, 84)


TOPS = [t0, t1, t2, t3, t4, t5, t6, t7, t8]
CLOTHS = [cloth0, cloth1, cloth2, cloth3, cloth4, cloth5, cloth6, cloth7, cloth8]
SIDE = [340, 480, 400, 330, 440, 360, 400, 360, 320]  # 桌布一块多大，stage.gd 里也有一份

if __name__ == "__main__":
    out = sys.argv[1]
    os.makedirs(out, exist_ok=True)
    disc(f"{out}/disc.webp")
    belt(f"{out}/belt.webp")
    raft(f"{out}/raft.webp")
    for i in [int(a) for a in sys.argv[2:]] or range(9):
        d = top(i)
        TOPS[i](d)
        d.save(f"{out}/top{i}.webp", 78)
        d = Pad(SIDE[i], SIDE[i], 1.0, seed=70 + i)
        CLOTHS[i](d, SIDE[i])
        d.save(f"{out}/cloth{i}.webp", 86)
