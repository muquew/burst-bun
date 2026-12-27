"""夜市的街：远处两排房子（循环着挪）、石板路（循环着挪）、月亮。

python street.py 输出目录
"""

import math
import os
import sys

import numpy as np
from doodle import TAU, Pad, arc, bez, circle, dark, light, mix, poly, rrect


def loop(d, w, x0, x1, fn):
    """画在接缝上的东西两头各画一遍，随机数回到原位，两遍一模一样"""
    st = d.g.bit_generator.state
    for k in (0, -w, w):
        if x1 + k < -10 or x0 + k > w + 10:
            continue
        d.g.bit_generator.state = st
        d.c.save()
        d.c.translate(k, 0)
        fn()
        d.c.restore()


def house(d, x, y, w, h, c, near):
    """一栋翘檐小楼，y 是地面"""
    ln = dark(c, 0.62)
    top = y - h
    body = rrect(x + 16, top, w - 32, h + 14, 2)
    d.fill(body, c, 1.0, ang=math.pi / 2, gap=20)
    d.shade(body, 26, 0, base=c, gap=9, w=2.4, a=0.45)
    # 窗
    n = int((w - 56) / 46)
    m = int((h - 26) / 58)
    ox = x + w / 2 - n * 23 + 10
    for i in range(n):
        for j in range(m):
            wx, wy = ox + i * 46, top + 30 + j * 58
            lit = d.g.random() < 0.6
            p = rrect(wx, wy, 27, 33, 3 if j else 12)
            if lit:
                if near:
                    d.glow(wx + 13, wy + 16, 34, "#ffb04a", 0.28)
                d.fill(p, "#ffc45e" if near else "#d98a4e", 0.6, gap=9)
                if d.g.random() < 0.2 and near:  # 窗里有人
                    d.fill(circle(wx + 13, wy + 27, 9, 10), dark("#b56a3a", 0.35), 0, off=(0, 0))
            else:
                d.fill(p, dark(c, 0.4), 0.8, gap=9)
            d.ink(poly((wx + 13, wy + 2), (wx + 14, wy + 31)), 2.2, color=ln)
            d.ink(poly((wx + 2, wy + 15), (wx + 25, wy + 16)), 2.2, color=ln)
            d.ink(p, 3, True, ln)
    d.ink(body, 4, True, ln)
    for t in range(2 if w > 230 else 1):  # 屋檐
        ry, rw, cx = top - t * 62, w * (1 - t * 0.30), x + w / 2
        if t:
            b = rrect(cx - rw * 0.36, ry + 2, rw * 0.72, 60, 2)
            d.fill(b, c, 1.0, ang=math.pi / 2)
            for k in range(3):
                q = rrect(cx - 38 + k * 28, ry + 22, 19, 24, 2)
                d.fill(q, "#ffc45e" if near and k != 1 else dark(c, 0.4), 0.6, gap=8)
                d.ink(q, 2.6, True, ln)
            d.ink(b, 4, True, ln)
        u = np.linspace(-1, 1, 40)
        low = np.stack([cx + u * rw * 0.61, ry - np.abs(u) ** 3 * 30 + 14], 1)
        up = np.array([[cx + rw * 0.30, ry - 40], [cx - rw * 0.30, ry - 40]])
        rf = mix(c, "#2a0c2a", 0.42)
        p = np.vstack([low, up])
        d.fill(p, rf, 1.0, ang=math.pi / 2, gap=16)
        for k in range(-6, 7):  # 瓦垄
            d.ink(
                bez(
                    (cx + k * rw * 0.047, ry - 38),
                    (cx + k * rw * 0.07, ry - 14),
                    (cx + k * rw * 0.092, ry + 11 - abs(k / 6.6) ** 3 * 28),
                ),
                2.2,
                color=ln,
                a=0.75,
            )
        d.ink(low + (0, -9), 2.2, color=light(c, 0.12), a=0.6)
        d.ink(p, 4, True, ln)
        d.draw(rrect(cx - rw * 0.32, ry - 50, rw * 0.64, 12, 5), rf, 3.6, None, line=ln)
        for s in (-1, 1):
            d.ink(arc(cx + s * rw * 0.62, ry - 22, 6, 0, TAU * 0.8, n=12), 3, color=ln)


def skyline(path, near):
    W, H = 1500, 470
    d = Pad(W, H, 0.9, seed=5 + near)
    c = "#3a1740" if near else "#56234e"
    x = 0
    g = np.random.default_rng(3 + near)
    ws = []
    while x < W - 120:
        w = min(g.uniform(210, 340), W - x)
        if W - x - w < 160:
            w = W - x
        ws.append((x, w))
        x += w
    order = sorted(range(len(ws)), key=lambda k: g.random())
    for k in order:
        x, w = ws[k]
        h = g.uniform(120, 230) * (1.0 if near else 1.35)
        cc = mix(c, ["#5a2348", "#2c1236", "#4a2030"][k % 3], g.uniform(0, 0.4))
        x -= 14
        w += 28
        loop(d, W, x - 40, x + w + 40, lambda: house(d, x, H, w, h, cc, near))
    d.save(path, 86)


def pave(path):
    """石板路，一块 960 宽，越近的砖越高"""
    W, H = 960, 620
    d = Pad(W, H, 0.9, seed=9)
    base = "#8d4a34"
    d.fill(rrect(-20, -20, W + 40, H + 40, 0), "#451c1e", 0.6, off=(0, 0))
    y, r = 6, 0
    while y < H:
        rh = 32 + r * 12
        ws = d.g.uniform(0.75, 1.3, 8)
        ws *= W / ws.sum()
        xs = list(zip(np.cumsum(ws) - ws - 50.0 * (r % 2), ws))
        for x, w in xs:
            c = mix(
                base, ["#a45c40", "#7a3c30", "#9a5038", "#84463a"][int(d.g.integers(0, 4))], 0.8
            )
            c = mix(c, "#2c1018", min(0.72, y / H * 0.95))

            def one(x=x, w=w, c=c, y=y, rh=rh):
                p = rrect(x + 3, y + 3, w - 5, rh - 5, 9)
                d.fill(p, c, 1.0, ang=0.05, gap=16)
                d.shade(p, 7, 7, base=c, gap=7, w=2)
                d.ink(
                    poly((x + 14, y + 9), (x + w * 0.4, y + 8)),
                    2.6,
                    color=light(c, 0.3),
                    a=0.5,
                    taper=0.3,
                )
                e = d.g.random()
                if e < 0.28:
                    a, b = x + w * d.g.uniform(0.3, 0.7), y + rh * 0.3
                    d.ink(
                        poly((a, b), (a + 9, b + 8), (a + 4, b + 15), (a + 14, b + 23)),
                        2,
                        color=dark(c, 0.7),
                        a=0.8,
                        taper=0.3,
                    )
                elif e < 0.5:
                    for q in range(3):
                        d.dot(
                            x + w * d.g.uniform(0.2, 0.8),
                            y + rh * d.g.uniform(0.35, 0.8),
                            2,
                            dark(c, 0.6),
                            0.7,
                        )
                d.ink(p, 3.6, True, "#35121a")

            loop(d, W, x, x + w, one)
        y += rh
        r += 1
    d.save(path, 84)


def moon(path):
    d = Pad(260, 260, 1.3, (130, 130), seed=4)
    d.glow(0, 0, 128, "#ffd98a", 0.5)
    p = circle(0, 0, 66)
    d.fill(p, "#ffe7a6", 1.1, gap=17)
    for x, y, r in ((-34, -30, 11), (30, 34, 15), (40, -20, 7), (-14, 44, 6)):
        d.fill(circle(x, y, r), "#f3cd7e", 0.5, off=(0, 0))
        d.ink(arc(x, y, r, 2.4, 5.6), 2.4, color="#c98f3e")
    d.shade(p, 13, 11, base="#e8b45a", gap=8, w=2.4)
    d.face(-4, 0, 42, "^", ink="#7a4a20")
    d.ink(p, 4.6, True, "#5a2a1a")
    d.save(path)


if __name__ == "__main__":
    out = sys.argv[1]
    os.makedirs(out, exist_ok=True)
    skyline(f"{out}/roof_far.webp", 0)
    skyline(f"{out}/roof_near.webp", 1)
    pave(f"{out}/pave.webp")
    moon(f"{out}/moon.webp")
