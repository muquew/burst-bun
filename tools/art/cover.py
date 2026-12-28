"""图标和分享图：一只胖到快撑爆的包子。

python cover.py          图标进 assets/icon，分享图和两份说明最上面那张进 docs/images
各平台的图标，圆角、留边、分不分层都不一样，全从这里出。
"""

import math
import os

import numpy as np
import skia
from doodle import INK, TAU, TOOTH, YOLK, Pad, _shader, arc, bez, circle, poly, rrect, spath
from logo import cut, fat, holes, moved, text_path
from PIL import Image, ImageDraw

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../..")
CREAM = "#fff9ec"


def rays(d, c, n, half, far=1700, tall=1200):
    """底：两种红，从包子头顶射出去"""
    d.fill(rrect(-50, -50, 1500, tall, 2), "#c9331f", 1.0, gap=34)
    for i in range(n):
        a = TAU * i / n + 0.08
        d.fill(
            poly(
                c,
                (c[0] + far * math.cos(a), c[1] + far * math.sin(a)),
                (c[0] + far * math.cos(a + half), c[1] + far * math.sin(a + half)),
            ),
            "#ee5a2c",
            1.0,
            gap=34,
            off=(0, 0),
        )


def body(h, n=2.7):
    """包子的轮廓：方里带圆"""
    a = np.linspace(0, TAU, 120, endpoint=False)
    c, s = np.cos(a), np.sin(a)
    r = (abs(c) ** n + abs(s) ** n) ** (-1 / n)
    return np.stack([c * r * h, s * r * h * 0.93], 1)


def blob(a, b, r0, r1):
    """一股馅：根上细，头上圆"""
    d = np.array(b, float) - a
    L = np.hypot(*d)
    t = math.atan2(d[1], d[0])
    e = arc(b[0], b[1], r1, t - 2.0, t + 2.0, n=20)
    m = np.array([-d[1], d[0]]) / L
    f = np.array(a) + d * 0.62
    return bez(a - m * r0, f - m * r0 * 0.8, *e, f + m * r0 * 0.8, a + m * r0, n=70)


JETS = (
    (-0.95, 0.54, 0.10),
    (1.0, 0.53, 0.095),
    (-0.46, 0.61, 0.115),
    (0.5, 0.6, 0.11),
    (0.04, 0.68, 0.13),
)
DROPS = ((-1.12, 0.74, 0.06), (-0.7, 0.86, 0.05), (0.76, 0.84, 0.058), (1.16, 0.72, 0.053))
RIP = (
    (-0.30, -0.93),
    (-0.36, -0.88),
    (-0.25, -0.70),
    (-0.15, -0.80),
    (-0.03, -0.58),
    (0.07, -0.76),
    (0.17, -0.66),
    (0.27, -0.82),
    (0.36, -0.88),
    (0.30, -0.95),
    (0.13, -1.0),
    (-0.13, -1.0),
)


def outline(q):
    """一条路径最长的那圈，取成点"""
    best = []
    m = skia.PathMeasure(q, True)
    while True:
        n = int(m.getLength() / 2)
        p = [m.getPosTan(i * m.getLength() / n)[0] for i in range(n)] if n > 8 else []
        if len(p) > len(best):
            best = p
        if not m.nextContour():
            return np.array([(a.x(), a.y()) for a in best])


def bun(d, x, y, size):
    c = d.c
    c.save()
    c.translate(x, y)
    h = 200.0  # 照 200 画，再放大，线的抖法才和游戏里一样
    c.scale(size / h, size / h)
    d.tooth = _shader(TOOTH * 0.45, 0.62 * h / size)  # 白面上的纸纹淡一点，不然像发霉
    w = h * 0.06
    top = np.array([0, -0.55]) * h

    def way(a):
        return np.array([math.sin(a), -math.cos(a)])

    for a, l, r in DROPS:
        p, q = top + way(a) * l * h, top + way(a) * (l - 0.15) * h
        t = way(a)
        m = np.array([-t[1], t[0]])
        e = arc(p[0], p[1], r * h, a - math.pi / 2 - 1.9, a - math.pi / 2 + 1.9, n=16)
        d.draw(np.vstack([[q], e]), YOLK, w * 0.8, (h * 0.02, h * 0.02), hg=7)
    b = body(h)
    d.fill(b, "#fff8e8", 0.8, gap=30, off=(0, 0))
    d.shade(b, h * 0.15, h * 0.13, base="#d9a070", gap=h * 0.032, w=h * 0.0085)
    # 左上一道高光
    q = body(h * 0.84)
    d.ink(q[62:78], h * 0.05, color="#ffffff", a=0.95, taper=0.35)
    d.dot(q[81][0], q[81][1], h * 0.022, "#ffffff")
    d.ink(b, w, True)
    # 几股馅连着口子，合成一整块再勾边
    q = spath(np.array(RIP) * h)
    for a, l, r in JETS:
        j = blob(top - (0, 0.3 * h), top + way(a) * l * h, 0.12 * h, r * h * 1.1)
        q = skia.Op(q, spath(j), skia.PathOp.kUnion_PathOp)
    q = outline(q)
    d.draw(q, YOLK, h * 0.052, (h * 0.03, h * 0.026), hg=6)
    for a, l, r in JETS:
        g = top + way(a) * l * h + np.array([-0.03, -0.035]) * h
        d.fill(circle(g[0], g[1], r * 0.42 * h, r * 0.27 * h), "#fff3c4", 0, off=(0, 0))
    for k in (
        (-0.52, -0.80, -0.70, -0.60),
        (0.52, -0.80, 0.70, -0.60),
        (-0.44, -0.70, -0.53, -0.52),
        (0.44, -0.72, 0.53, -0.54),
    ):
        d.ink(np.array([k[:2], k[2:]]) * h, h * 0.028, color="#b06a48", a=0.9)
    for s in (-1, 1):
        for i in range(4):
            X = (s * 0.66 + (i - 1.5) * 0.078) * h
            d.ink(
                poly((X + 0.025 * h, 0.23 * h), (X - 0.025 * h, 0.38 * h)),
                h * 0.032,
                color="#ff7a72",
                a=0.85,
            )
        ex, ey = s * 0.315 * h, -0.04 * h
        d.draw(
            circle(ex, ey, 0.25 * h),
            "#ffffff",
            h * 0.042,
            (h * 0.03, h * 0.03),
            tex=0.25,
            hg=h * 0.03,
        )
        d.dot(ex + 0.02 * h, ey - 0.06 * h, 0.1 * h, INK)
        d.dot(ex - 0.025 * h, ey - 0.1 * h, 0.035 * h, "#ffffff")
        d.ink(
            poly((ex - s * 0.13 * h, ey - 0.385 * h), (ex + s * 0.13 * h, ey - 0.305 * h)),
            h * 0.066,
        )
    m = rrect(-0.29 * h, 0.31 * h, 0.58 * h, 0.23 * h, 0.105 * h)
    d.draw(m, "#ffffff", h * 0.042, (h * 0.02, h * 0.025), tex=0.25, hg=h * 0.03)
    d.ink(poly((-0.28 * h, 0.425 * h), (0.28 * h, 0.425 * h)), h * 0.028)
    for i in (-1, 0, 1):
        d.ink(poly((i * 0.14 * h, 0.32 * h), (i * 0.14 * h, 0.53 * h)), h * 0.028)
    c.restore()


def mono(d, x, y, h):
    """手机按壁纸配色的那种：只有白和空"""
    c = d.c
    c.save()
    c.translate(x, y)
    W, K = d.paint("#ffffff"), d.paint("#000000")
    top = np.array([0, -0.55]) * h
    for a, l, r in JETS + DROPS:
        t = np.array([math.sin(a), -math.cos(a)])
        p = top + t * l * h
        if (a, l, r) in DROPS:
            q = p - t * 0.09 * h
            e = arc(p[0], p[1], r * h, a - math.pi / 2 - 1.9, a - math.pi / 2 + 1.9, n=16)
            c.drawPath(spath(np.vstack([[q - t * 0.05 * h], e])), W)
        else:
            c.drawPath(spath(blob(top, p, 0.13 * h, r * h * 1.08)), W)
    c.drawPath(spath(body(h)), W)
    d.ink(np.array(RIP[1:9]) * h, h * 0.07, color="#000000", jit=0)
    for s in (-1, 1):
        ex, ey = s * 0.315 * h, -0.04 * h
        c.drawCircle(ex, ey, 0.21 * h, K)
        c.drawCircle(ex + 0.02 * h, ey - 0.06 * h, 0.1 * h, W)
        d.ink(
            poly((ex - s * 0.12 * h, ey - 0.375 * h), (ex + s * 0.12 * h, ey - 0.305 * h)),
            h * 0.075,
            color="#000000",
            jit=0,
        )
    c.drawPath(spath(rrect(-0.27 * h, 0.32 * h, 0.54 * h, 0.2 * h, 0.1 * h)), K)
    d.ink(poly((-0.27 * h, 0.42 * h), (0.27 * h, 0.42 * h)), h * 0.034, color="#ffffff", jit=0)
    for i in (-1, 0, 1):
        d.ink(
            poly((i * 0.14 * h, 0.32 * h), (i * 0.14 * h, 0.52 * h)),
            h * 0.034,
            color="#ffffff",
            jit=0,
        )
    c.restore()


def image(d):
    a = d.s.makeImageSnapshot().toarray(
        colorType=skia.kRGBA_8888_ColorType, alphaType=skia.kUnpremul_AlphaType
    )
    return Image.fromarray(a, "RGBA")


def icon(name, px, half=490, at=(512, 640), corner=0.0, bg=True, top=True, flat=False):
    d = Pad(1024, 1024, 2, bg="#000000" if flat else None, seed=7)
    if bg:
        rays(d, (at[0], at[1] - half * 0.8), 16, TAU / 32)
    if top:
        (mono if flat else bun)(d, *at, half)
    im = image(d)
    if flat:  # 黑的地方镂空
        g = im.convert("L")
        im = Image.new("RGBA", im.size, (255, 255, 255, 0))
        im.putalpha(g)
    if corner:
        m = Image.new("L", im.size, 0)
        ImageDraw.Draw(m).rounded_rectangle((0, 0, 2047, 2047), corner * 2048, fill=255)
        im.putalpha(m)
    im.resize((px, px), Image.LANCZOS).save(f"{ROOT}/assets/icon/{name}.png", optimize=True)


def word(d, s, ttf, at, z, color, rot=0.0):
    """标题字，跟游戏里的一样；小字就只勾个边"""
    p, _ = text_path(s, ttf)
    k = z / 260
    c = d.c
    c.save()
    c.translate(*at)
    c.rotate(math.degrees(rot))
    c.scale(k, k)
    c.drawPath(moved(fat(p, 58, 5), 0, 15), d.paint(INK))
    c.drawPath(fat(p, 58, 5), d.paint(INK))
    if z > 80:
        c.drawPath(fat(p, 14, 8, 1.0), d.paint("#fffaf0"))
        c.drawPath(holes(p), d.paint(INK))
        d.fill(p, color, 1.2, ang=-0.5, gap=19)
        lo = cut(p, moved(p, -5, -6))
        if lo and not lo.isEmpty():
            d.hatch(lo, base=color, gap=7.5, w=2.4, a=0.5)
    else:
        c.drawPath(p, d.paint(color))
    c.restore()


def ball(d, x, y, r):
    d.draw(circle(x, y, r), CREAM, max(5, r * 0.2), (r * 0.26, r * 0.26), hg=6)
    d.dot(x - r * 0.34, y - r * 0.38, r * 0.17, "#ffffff")


def thin(d, x, y, r):
    """正在开炮的那只，瘦"""
    for s in (-1, 1):
        d.draw(circle(x + s * 0.42 * r, y + 0.96 * r, 0.22 * r, 0.13 * r), "#e8c9a4", 5, None)
    p = circle(x, y, r, r * 1.06)
    d.draw(p, CREAM, 7, (r * 0.2, r * 0.18), hg=7)
    d.gleam(p, w=6)
    for s in (-1, 1):
        ex, ey = x + (0.24 + s * 0.31) * r, y - 0.1 * r
        q = circle(ex, ey, 0.13 * r, 0.19 * r)
        d.fill(q, INK, 0, off=(0, 0))
        d.dot(ex + 0.02 * r, ey - 0.08 * r, 0.055 * r, "#ffffff")
        d.ink(poly((ex - s * 0.13 * r, ey - 0.24 * r), (ex + s * 0.15 * r, ey - 0.38 * r)), 6)
        for i in range(3):
            X = x + (0.24 + s * 0.6 + (i - 1) * 0.09) * r
            d.ink(poly((X + 2, y + 0.16 * r), (X - 2, y + 0.3 * r)), 3.4, color="#ff7a72", a=0.9)
    d.draw(circle(x + 0.28 * r, y + 0.36 * r, 0.14 * r, 0.16 * r), "#c4323c", 5, None)


def card(file, lang):
    d = Pad(1280, 640, 2, seed=11)
    big = (952, 420)
    rays(d, (big[0], big[1] - 230), 18, TAU / 36)
    bun(d, *big, 292)
    k = ((246, 536, 15), (322, 512, 21), (410, 494, 27), (512, 482, 34), (622, 480, 41))
    for x, y, r in k:  # 一炮比一炮近、一炮比一炮大
        for i in range(3):
            X, Y = x - r * 1.5 - i * 3, y + (i - 1) * r * 0.62
            d.ink(poly((X, Y), (X - r * (0.7 + i % 2 * 0.5), Y)), 5, color="#ffe6b4", a=0.9)
    for x, y, r in k:
        ball(d, x, y, r)
    thin(d, 142, 532, 62)
    if lang == "en":
        word(d, "BURST", "lilita.ttf", (330, 130), 176, CREAM, -0.05)
        word(d, "BUN", "lilita.ttf", (356, 290), 196, YOLK, 0.04)
        word(d, "Stuff them till they burst", "lilita.ttf", (330, 420), 44, CREAM)
    else:
        z, y = (230, 172) if lang == "zh" else (204, 150)
        word(d, "撑", "kuaile.ttf", (330 - z * 0.5, y), z, CREAM, -0.07)
        word(d, "爆", "kuaile.ttf", (330 + z * 0.5, y), z * 1.08, YOLK, 0.07)
        if lang == "zh":
            word(d, "子弹是你身上的肉", "kuaile.ttf", (330, 346), 50, CREAM)
            word(d, "喂胖他，撑爆他", "kuaile.ttf", (330, 416), 50, CREAM)
        else:
            word(d, "BURST BUN", "lilita.ttf", (330, 318), 88, CREAM)
            word(d, "喂胖他，撑爆他", "kuaile.ttf", (330, 410), 44, CREAM)
    im = image(d).convert("RGB").resize((1280, 640), Image.LANCZOS)
    im.save(f"{ROOT}/docs/images/{file}", optimize=True)


if __name__ == "__main__":
    icon("icon", 512, corner=0.2)  # Windows、浏览器标签、安卓 7
    icon("full", 512)  # 苹果桌面，圆角由系统切
    icon("mask", 512, 385, (512, 600))  # 装到安卓桌面的网页，四周会被裁成各种形状
    icon("fore", 432, 292, (512, 566), bg=False)  # 安卓 8 起分两层，只看得见中间三分之二
    icon("back", 432, 292, (512, 566), top=False)
    icon("mono", 432, 292, (512, 566), bg=False, flat=True)  # 安卓 13 的单色主题图标
    card("share.png", "")
    card("zh/banner.png", "zh")
    card("en/banner.png", "en")
