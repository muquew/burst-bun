"""掌柜发飙时冒出来的东西：章鱼腿、桌面的破洞、糯米坨、榴莲刺、长寿面、冒火的青筋。

python fury.py 输出目录
"""

import math
import sys

import numpy as np
import sheet
from doodle import INK, TAU, Pad, bez, circle, poly, turn

ITEMS = []


def item(name, x0, y0, x1, y1, k, fn):
    """画布从 (x0, y0) 到 (x1, y1)，原点在 (0, 0)"""
    d = Pad(x1 - x0, y1 - y0, k, (-x0, -y0), seed=len(ITEMS) + 901)
    fn(d)
    ITEMS.append((name, d))


def leg(s):
    """一条章鱼腿，从 (0, 0) 往上长，尖儿往 s 那边卷"""

    def g(d):
        t = np.linspace(0, 1, 90)
        a = -math.pi / 2 + s * (np.sin(t * 2.6) * -0.42 + np.clip(t - 0.5, 0, 1) ** 1.5 * 11.5)
        step = 236 / 90 * (1 - 0.35 * t)
        c = np.stack([np.cumsum(np.cos(a) * step), np.cumsum(np.sin(a) * step)], 1)
        c[:, 0] -= c[0, 0]
        w = (41 * (1 - t) ** 0.72 + 6)[:, None]
        n = np.stack([-np.sin(a), np.cos(a)], 1)
        foot = np.array([(-40, 8), (-20, 15), (0, 17), (20, 15), (40, 8)])  # 根上圆一点，好插在洞里
        q = np.vstack([c - n * w, (c + n * w)[::-1], foot[:: 1 if n[0][0] < 0 else -1]])
        d.draw(q, "#e0608a", 6, (13, 5), hg=8)
        for k in range(5, 74, 9):  # 吸盘
            r = float(w[k][0])
            at = c[k] - n[k] * r * 0.46 * s
            d.draw(circle(at[0], at[1], r * 0.36, r * 0.32), "#ffc2d2", 3, None, tex=0)
            d.dot(at[0], at[1], r * 0.12, "#a3355e")
        d.ink((c + n * w * 0.52 * s)[8:44], 5, color="#ffffff", a=0.75, taper=0.4)

    return g


def hole(d):
    """桌面被顶破一个口子"""
    g = np.random.default_rng(5)
    a = np.linspace(0, TAU, 19)[:-1]
    r = np.where(np.arange(18) % 2, 74, 56) + g.uniform(-7, 7, 18)
    p = np.stack([np.cos(a) * r, np.sin(a) * r * 0.72], 1)
    d.draw(p, "#c98a4a", 5, None)
    q = circle(0, 2, 50, 34)
    d.draw(q, "#3a1712", 4, None, tex=0)
    for k in range(9):
        b = TAU * k / 9 + 0.2
        v = np.array([math.cos(b), math.sin(b) * 0.72])
        d.ink(np.array([v * 74, v * (92 + 12 * (k % 3))]), 4, taper=0.4)


def goo(k):
    """摊在桌上的一坨糯米，中间 125 左右"""

    def g(d):
        r = np.random.default_rng(k + 11)
        a = np.linspace(0, TAU, 25)[:-1]
        w = 119 + 9 * np.sin(a * (6 + k) + k * 2) + r.uniform(-5, 5, 24)
        p = np.stack([np.cos(a) * w, np.sin(a) * w * 0.9], 1)
        p = bez(*p, p[0], n=200)
        d.draw(p, "#8dbd57", 6, (12, 13), hg=9)
        d.fill(p * 0.72 + (-6, -8), "#a6d070", 0.6, off=(0, 0))
        for _ in range(9):  # 米粒
            b, m = r.uniform(0, TAU), r.uniform(15, 82)
            v = (math.cos(b) * m, math.sin(b) * m * 0.85)
            d.draw(turn(circle(v[0], v[1], 10, 5), r.uniform(0, 3), v), "#f0f7d8", 2.6, None, tex=0)
        for x, y, z in ((-46, -52, 26), (-14, -68, 12)):
            d.ink(
                bez((x - z, y + z * 0.35), (x, y - z * 0.2), (x + z, y - z * 0.4)),
                7,
                color="#ffffff",
                a=0.85,
                taper=0.35,
            )
        for b in (0.5, 2.5, 4.2):  # 甩出来的点子
            v = np.array([math.cos(b + k), math.sin(b + k) * 0.9]) * 136
            d.draw(circle(v[0], v[1], 11, 9), "#8dbd57", 4, None, tex=0)

    return g


def blob(d):
    """还在天上飞的那一坨"""
    p = bez(
        (-34, 6), (-28, -30), (6, -40), (36, -20), (38, 14), (10, 38), (-24, 32), (-34, 6), n=90
    )
    d.draw(p, "#8dbd57", 5.4, (9, 9), True)
    d.dot(12, 6, 4.4, "#f0f7d8")
    d.dot(-8, 16, 4, "#f0f7d8")


def spike(d):
    """一块榴莲壳：一圈尖刺，身子 40"""
    n = 11
    p = []
    for k in range(n * 2):
        a = TAU * k / (n * 2)
        r = 53 if k % 2 == 0 else 31
        p.append((math.cos(a) * r, math.sin(a) * r))
    d.draw(poly(*p), "#a9b94c", 5.4, (9, 9), hg=6.5)
    for k in range(6):
        a = TAU * k / 6 + 0.3
        v = np.array([math.cos(a), math.sin(a)]) * 17
        m = np.array([-v[1], v[0]]) * 0.5
        d.draw(np.array([v - m, v * 1.9, v + m]), "#c3d163", 3.4, None, tex=0)
    d.draw(poly((-11, 9), (0, -20), (11, 9)), "#d6e07c", 3.6, None, tex=0)


def noodle(d):
    """一大把长寿面，横着的，两头散开。中间可以裁短"""
    g = np.random.default_rng(3)
    L = 780
    rows = []
    for k in range(7):
        x = np.linspace(8 + g.uniform(0, 26), L - 8 - g.uniform(0, 26), 300)
        y = (k - 3) * 8.6 + np.sin(x * g.uniform(0.03, 0.05) + g.uniform(0, 6)) * 5
        e = np.clip(1 - np.minimum(x - 8, L - 8 - x) / 60, 0, 1) ** 2
        y = y * (1 + e * 0.35) + np.sin(x * 0.11 + k) * 7 * e  # 两头翘着
        rows.append(np.stack([x, y], 1))
    for k in (0, 6, 2, 4, 1, 5, 3):
        d.ink(rows[k], 18, color=INK, jit=0.4)
        d.ink(rows[k], 9.6, color=("#ffe59a", "#f7cf6a")[k % 2], jit=0.4)
        d.ink(rows[k][4:-4] - (0, 2.2), 2.2, color="#ffffff", a=0.6, jit=0.4)
    for x in range(70, L - 60, 74):  # 撒点葱花
        y = float(g.uniform(-18, 18))
        d.draw(circle(x + float(g.uniform(-20, 20)), y, 6.5, 5), "#7dbb4a", 3, None, tex=0)


def vein(d):
    """气出来的青筋"""
    for k in range(4):
        a = TAU * k / 4 + math.pi / 4
        c, s = math.cos(a), math.sin(a)
        q = bez((9, 34), (11, 11), (34, 9))
        q = np.stack([q[:, 0] * c - q[:, 1] * s, q[:, 0] * s + q[:, 1] * c], 1)
        q = np.asarray(turn(q, -math.pi / 4))
        d.ink(q, 17, color=INK)
        d.ink(q, 9.5, color="#ff4a2e")


def swirl(d):
    """撞晕了，头上转的圈"""
    t = np.linspace(0, 1, 60)
    a = t * 14
    q = np.stack([np.cos(a) * 27 * t, np.sin(a) * 27 * t], 1)
    d.ink(q, 11, color=INK)
    d.ink(q, 5.4, color="#ffd84d")


if __name__ == "__main__":
    item("leg0", -110, -260, 110, 20, 1, leg(1))
    item("leg1", -110, -260, 110, 20, 1, leg(-1))
    item("hole", -120, -90, 120, 90, 1, hole)
    item("goo0", -160, -150, 160, 150, 1, goo(0))
    item("goo1", -160, -150, 160, 150, 1, goo(1))
    item("blob", -50, -50, 50, 50, 1, blob)
    item("spike", -64, -64, 64, 64, 1, spike)
    item("noodle", -8, -40, 788, 44, 1, noodle)
    item("vein", -50, -50, 50, 50, 1, vein)
    item("swirl", -40, -40, 40, 40, 1, swirl)
    print(sheet.save(f"{sys.argv[1]}/fury.webp", "fury", ITEMS, 88, 804))
