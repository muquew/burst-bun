"""涂鸦笔：线有粗细、会抖，颜色像马克笔涂的，影子用排线。

单位就是游戏里的点，画的时候再乘倍数，所以线条粗细到哪儿都一样。
"""

import math

import numpy as np
import skia

INK = "#3a1712"
PAPER = "#fff1d6"
YOLK = "#ffb52e"
RED = "#d8371f"
TAU = math.tau


def rgb(h):
    h = h.lstrip("#")
    return [int(h[i : i + 2], 16) for i in (0, 2, 4)]


def mix(a, b, t):
    a, b = rgb(a), rgb(b)
    return "#%02x%02x%02x" % tuple(round(x + (y - x) * t) for x, y in zip(a, b))


def dark(c, t=0.25):
    return mix(c, "#3a0f14", t)


def light(c, t=0.3):
    return mix(c, "#fffbe8", t)


# ---- 形状：都是一圈点 ----
def circle(x, y, r, ry=None, n=None):
    ry = r if ry is None else ry
    n = n or max(24, int(TAU * max(r, ry) / 5))
    a = np.linspace(0, TAU, n, endpoint=False) - 2.2
    return np.stack([x + r * np.cos(a), y + ry * np.sin(a)], 1)


def arc(x, y, r, a0, a1, ry=None, n=None):
    ry = r if ry is None else ry
    n = n or max(6, int(abs(a1 - a0) * max(r, ry) / 5))
    a = np.linspace(a0, a1, n)
    return np.stack([x + r * np.cos(a), y + ry * np.sin(a)], 1)


def poly(*p):
    return np.array(p, float)


def rrect(x, y, w, h, r=8):
    r = min(r, w / 2, h / 2)
    out = []
    for cx, cy, a in (
        (x + r, y + r, math.pi),
        (x + w - r, y + r, 1.5 * math.pi),
        (x + w - r, y + h - r, 0),
        (x + r, y + h - r, 0.5 * math.pi),
    ):
        out.append(arc(cx, cy, r, a, a + math.pi / 2, n=5 if r > 2 else 2))
    return np.concatenate(out)


def star(x, y, r, n=5, k=0.5, turn=-math.pi / 2):
    a = turn + np.arange(n * 2) * math.pi / n
    q = np.where(np.arange(n * 2) % 2 == 0, r, r * k)
    return np.stack([x + q * np.cos(a), y + q * np.sin(a)], 1)


def bez(*p, n=24):
    """经过控制点的顺滑曲线"""
    p = np.array(p, float)
    if len(p) == 2:
        t = np.linspace(0, 1, 8)[:, None]
        return p[0] * (1 - t) + p[1] * t
    q = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]])
    out = []
    m = max(4, n // (len(p) - 1))
    for i in range(1, len(q) - 2):
        t = np.linspace(0, 1, m, endpoint=False)[:, None]
        a, b, c, d = q[i - 1], q[i], q[i + 1], q[i + 2]
        out.append(
            0.5
            * (
                2 * b
                + (c - a) * t
                + (2 * a - 5 * b + 4 * c - d) * t**2
                + (3 * b - 3 * c + d - a) * t**3
            )
        )
    return np.vstack([*out, p[-1:]])


def turn(pts, a, at=(0, 0)):
    c, s = math.cos(a), math.sin(a)
    q = np.asarray(pts, float) - at
    return np.stack([q[:, 0] * c - q[:, 1] * s, q[:, 0] * s + q[:, 1] * c], 1) + at


def resample(p, step, closed):
    p = np.asarray(p, float)
    if closed:
        p = np.vstack([p, p[:1]])
    d = np.hypot(*np.diff(p, axis=0).T)
    keep = np.concatenate([[True], d > 1e-6])
    p, d = p[keep], d[d > 1e-6]
    s = np.concatenate([[0], np.cumsum(d)])
    n = max(3, int(s[-1] / step) + 1)
    t = np.linspace(0, s[-1], n)
    return np.stack([np.interp(t, s, p[:, 0]), np.interp(t, s, p[:, 1])], 1), t


def spath(p, closed=True):
    q = skia.Path()
    q.moveTo(float(p[0][0]), float(p[0][1]))
    for x, y in p[1:]:
        q.lineTo(float(x), float(y))
    if closed:
        q.close()
    return q


def _grain(seed, beta, size=512):
    """能无缝拼接的颗粒，0 到 1"""
    g = np.random.default_rng(seed)
    f = np.fft.fft2(g.standard_normal((size, size)))
    k = np.hypot(np.fft.fftfreq(size)[:, None], np.fft.fftfreq(size)[None]) * size
    k[0, 0] = 1
    a = np.real(np.fft.ifft2(f * k**-beta * np.exp(-((k / 170) ** 2))))
    a = (a - a.mean()) / a.std()
    return np.clip(0.5 + a * 0.22, 0, 1)


def _shader(a, s):
    v = [np.clip((1 - a * k) * 255, 0, 255).astype(np.uint8) for k in (0.55, 0.9, 1.0)]
    im = skia.Image.fromarray(
        np.dstack([*v, np.full_like(v[0], 255)]).copy(), colorType=skia.kRGBA_8888_ColorType
    )
    return im.makeShader(
        skia.TileMode.kRepeat,
        skia.TileMode.kRepeat,
        skia.SamplingOptions(skia.FilterMode.kLinear),
        skia.Matrix.Scale(s, s),
    )


TOOTH = np.clip(
    0.10 * np.clip((_grain(3, 0.35) - 0.55) * 2.6, 0, 1) + 0.09 * _grain(9, 1.3) - 0.045, 0, 1
)  # 纸的毛糙，深的地方偏暖


class Pad:
    """一张纸"""

    def __init__(self, w, h, scale=1.0, origin=(0, 0), bg=None, seed=1):
        self.w, self.h, self.k = w, h, scale
        self.s = skia.Surface(round(w * scale), round(h * scale))
        self.c = self.s.getCanvas()
        self.c.clear(skia.Color(*rgb(bg)) if bg else skia.ColorTRANSPARENT)
        self.c.scale(scale, scale)
        self.c.translate(*origin)
        self.g = np.random.default_rng(seed)
        self.tooth = _shader(TOOTH, 0.62)

    def tooth_tile(self, s):
        """和 s 见方的一块正好对得上缝的纸纹"""
        return _shader(TOOTH, s / 512)

    def save(self, path, quality=88):
        im = self.s.makeImageSnapshot()
        if path.endswith(".png"):
            im.save(path, skia.kPNG)
        else:
            from PIL import Image

            a = im.toarray(colorType=skia.kRGBA_8888_ColorType, alphaType=skia.kUnpremul_AlphaType)
            i = Image.fromarray(a, "RGBA")
            if a[..., 3].min() == 255:
                i = i.convert("RGB")
            i.save(path, quality=quality, method=6, alpha_quality=90)

    def paint(self, color, a=1.0, mode=None, blur=0):
        p = skia.Paint(AntiAlias=True, Color=skia.Color(*rgb(color), round(255 * a)))
        if mode:
            p.setBlendMode(mode)
        if blur:
            p.setMaskFilter(skia.MaskFilter.MakeBlur(skia.kNormal_BlurStyle, blur))
        return p

    def noise(self, t, wave):
        """沿着线慢慢变的随机数，-1 到 1"""
        n = int(t[-1] / wave) + 4
        v = self.g.uniform(-1, 1, n)
        x = t / wave + self.g.random()
        i = x.astype(int)
        f = x - i
        f = f * f * (3 - 2 * f)
        return v[i] * (1 - f) + v[i + 1] * f

    # ---- 线 ----
    def ink(self, pts, w=5, closed=False, color=INK, a=1.0, jit=1.0, taper=0.0, over=True):
        """一笔。closed 的话收笔会稍稍过头，像手画的"""
        p, t = resample(pts, 3.2, closed)
        L = t[-1]
        if closed and over and L > 60:
            k = int(min(16, L * 0.05) / 3.2)
            p = np.vstack([p, p[1 : k + 1]])
            t = np.linspace(0, L * len(p) / (len(p) - k), len(p))
        d = np.gradient(p, axis=0)
        d /= np.maximum(np.hypot(d[:, 0], d[:, 1]), 1e-6)[:, None]
        n = np.stack([-d[:, 1], d[:, 0]], 1)
        amp = jit * min(1.5, 0.25 + w * 0.2, L * 0.03)
        p = p + n * (self.noise(t, 46) * amp + self.noise(t, 15) * amp * 0.28)[:, None]
        u = t / t[-1]
        hw = w * 0.5 * (1 + 0.24 * self.noise(t, 38) + 0.08 * self.noise(t, 9))
        if taper or not closed:
            e = max(taper, 0.0) or min(0.5, w * 1.1 / max(t[-1], 1))
            hw = hw * np.clip(np.minimum(u, 1 - u) / e, 0, 1) ** 0.6
            hw = np.maximum(hw, w * (0.06 if taper else 0.22))
        elif over and L > 60:
            hw = hw * np.clip(np.minimum(u, 1 - u) / 0.03, 0.35, 1)
        q = skia.Path()
        l, r = p + n * hw[:, None], p - n * hw[:, None]
        q.addPath(spath(np.vstack([l, r[::-1]])))
        q.addCircle(float(p[0][0]), float(p[0][1]), float(hw[0]), skia.PathDirection.kCCW)
        q.addCircle(float(p[-1][0]), float(p[-1][1]), float(hw[-1]), skia.PathDirection.kCCW)
        q.setFillType(skia.PathFillType.kWinding)
        self.c.drawPath(q, self.paint(color, a))

    # ---- 色块 ----
    def fill(self, pts, color, tex=1.0, ang=-0.6, gap=15, off=(1.0, 1.4)):
        """马克笔平涂：一道一道的，接缝处深一点，跟线对不太齐"""
        q = spath(np.asarray(pts, float) + off) if not isinstance(pts, skia.Path) else pts
        c = self.c
        c.save()
        c.clipPath(q, True)
        c.drawPaint(self.paint(color))
        b = q.getBounds()
        if tex > 0:
            cx, cy = b.centerX(), b.centerY()
            R = math.hypot(b.width(), b.height()) / 2 + gap
            ca, sa = math.cos(ang), math.sin(ang)
            y = -R + self.g.uniform(0, gap)
            tone = (
                mix(color, "#8a3a14", 0.5) if sum(rgb(color)) > 560 else dark(color, 0.55)
            )  # 浅色别发灰
            while y < R:
                w = gap * self.g.uniform(0.9, 1.35)
                k = self.g.uniform(-0.03, 0.03)
                p = self.paint(tone, 0.075 * tex * self.g.uniform(0.5, 1.4))
                p.setStyle(skia.Paint.kStroke_Style)
                p.setStrokeWidth(w)
                c.drawLine(
                    cx - R * ca - (y - R * k) * sa,
                    cy - R * sa + (y - R * k) * ca,
                    cx + R * ca - (y + R * k) * sa,
                    cy + R * sa + (y + R * k) * ca,
                    p,
                )
                y += w * self.g.uniform(0.72, 0.98)
            p = self.paint(tone, 0.13 * tex)  # 边上颜色积一圈
            p.setStyle(skia.Paint.kStroke_Style)
            p.setStrokeWidth(9)
            c.drawPath(q, p)
        p = skia.Paint(Shader=self.tooth, BlendMode=skia.BlendMode.kMultiply)
        c.drawRect(b, p)
        c.restore()

    def hatch(self, pts, region=None, ang=-0.75, gap=7.5, w=2.2, color=None, a=0.5, base="#8a5a3a"):
        """在 pts 里面，region 那一块上排线"""
        c = self.c
        q = spath(pts) if not isinstance(pts, skia.Path) else pts
        if region is not None:
            q = skia.Op(
                q,
                spath(region) if not isinstance(region, skia.Path) else region,
                skia.PathOp.kIntersect_PathOp,
            )
            if q is None or q.isEmpty():
                return
        b = q.getBounds()
        c.save()
        c.clipPath(q, True)
        cx, cy = b.centerX(), b.centerY()
        R = math.hypot(b.width(), b.height()) / 2 + gap
        ca, sa = math.cos(ang), math.sin(ang)
        y = -R
        while y < R:
            l = np.array(
                [
                    [cx - R * ca - y * sa, cy - R * sa + y * ca],
                    [cx + R * ca - y * sa, cy + R * sa + y * ca],
                ]
            )
            self.ink(l, w, color=color or dark(base, 0.6), a=a, jit=1.2)
            y += gap * self.g.uniform(0.8, 1.2)
        c.restore()

    def shade(self, pts, dx=10, dy=10, color=None, base="#8a5a3a", **k):
        """右下那一牙影子，排线画的"""
        p = np.asarray(pts, float)
        cut = skia.Op(spath(p), spath(p - (dx, dy)), skia.PathOp.kDifference_PathOp)
        if cut and not cut.isEmpty():
            c = self.c
            c.save()
            c.clipPath(cut, True)
            c.drawPaint(self.paint(color or dark(base, 0.6), 0.16))
            c.restore()
            self.hatch(cut, color=color, base=base, **k)

    def draw(
        self,
        pts,
        color,
        w=5,
        sh=(9, 9),
        shine=False,
        tex=1.0,
        ang=-0.6,
        gap=15,
        hg=7.5,
        jit=1.0,
        line=INK,
    ):
        """最常用的一套：涂色、排线影子、勾边"""
        self.fill(pts, color, tex, ang, gap)
        if sh:
            self.shade(pts, sh[0], sh[1], base=color, gap=hg, w=max(1.4, min(2.4, hg * 0.3)))
        if shine:
            self.gleam(pts)
        if w:
            self.ink(pts, w, True, line, jit=jit)

    def gleam(self, pts, a=0.85, at=0.13, L=0.13, w=4.5, inset=0.24):
        """左上角一道白，画在离边不远的里面"""
        p, t = resample(pts, 3, True)
        m = p.mean(0)
        ang = np.arctan2(p[:, 1] - m[1], p[:, 0] - m[0])
        d = np.abs((ang + 2.35 + math.pi) % TAU - math.pi)
        i = int(np.argmin(d))
        n = len(p)
        k = max(2, int(n * L / 2))
        q = p[[j % n for j in range(i - k, i + k)]]
        q = m + (q - m) * (1 - inset)
        self.ink(q, w, color="#ffffff", a=a, taper=0.35)
        e = m + (p[(i + k + max(2, int(n * 0.035))) % n] - m) * (1 - inset)
        self.c.drawCircle(float(e[0]), float(e[1]), w * 0.42, self.paint("#ffffff", a))

    def glow(self, x, y, r, color, a=0.5, ry=None):
        c = rgb(color)
        g = skia.GradientShader.MakeRadial(
            (0, 0),
            1,
            [skia.Color(*c, round(255 * a)), skia.Color(*c, round(110 * a)), skia.Color(*c, 0)],
            [0, 0.45, 1],
        )
        self.c.save()
        self.c.translate(x, y)
        self.c.scale(r, ry or r)
        self.c.drawCircle(0, 0, 1, skia.Paint(AntiAlias=True, Shader=g))
        self.c.restore()

    # ---- 小零碎 ----
    def dot(self, x, y, r, color, a=1.0):
        p = circle(x, y, r, n=14) + self.g.uniform(-0.08, 0.08, (14, 2)) * r
        self.c.drawPath(spath(bez(*p, p[0], n=60)), self.paint(color, a))

    def scribble(self, x, y, w, h, n, color=INK, lw=2.4, a=1.0):
        """假装是字的几道"""
        for i in range(n):
            yy = y + h * (i + 0.5) / n
            m = int(self.g.integers(3, 6))
            xs = np.linspace(x, x + w * self.g.uniform(0.6, 1), m * 2)
            ys = yy + np.where(np.arange(m * 2) % 2, 1, -1) * h / n * 0.26 * self.g.uniform(
                0.4, 1, m * 2
            )
            self.ink(np.stack([xs, ys], 1), lw, color=color, a=a, jit=0.6)

    def face(self, x, y, r, mood="u", ink=INK, blush=True):
        """小豆眼"""
        for s in (-1, 1):
            if mood == "^":
                self.ink(
                    arc(
                        x + s * r * 0.34, y + r * 0.02, r * 0.15, math.pi * 1.1, math.pi * 1.9, n=8
                    ),
                    r * 0.1,
                    color=ink,
                    jit=0.4,
                )
            else:
                self.dot(x + s * r * 0.34, y, r * 0.105, ink)
            if blush:
                for k in range(3):
                    self.ink(
                        poly(
                            (x + s * r * 0.6 + (k - 1) * r * 0.09 + r * 0.03, y + r * 0.13),
                            (x + s * r * 0.6 + (k - 1) * r * 0.09 - r * 0.03, y + r * 0.25),
                        ),
                        max(1.2, r * 0.05),
                        color="#ff6f6f",
                        a=0.8,
                        jit=0.3,
                    )
        if mood == "o":
            self.dot(x, y + r * 0.22, r * 0.1, "#a3242f")
        else:
            self.ink(
                arc(x, y + r * 0.1, r * 0.13, 0.3, math.pi - 0.3, n=8),
                r * 0.085,
                color=ink,
                jit=0.4,
            )

    def spark(self, x, y, r, color="#fff6d8", w=3, a=1.0):
        """四角小星光"""
        for ang, k in ((0, 1), (math.pi / 2, 1), (math.pi / 4, 0.5), (-math.pi / 4, 0.5)):
            d = np.array([math.cos(ang), math.sin(ang)]) * r * k
            self.ink(
                np.array([(x, y) - d, (x, y), (x, y) + d]),
                w * (1 if k == 1 else 0.7),
                color=color,
                a=a,
                taper=0.45,
                jit=0.4,
            )

    def steam(self, x, y, h, color="#fff6e8", w=5, a=0.75):
        """一缕热气"""
        t = np.linspace(0, 1, 30)
        self.ink(
            np.stack([x + np.sin(t * 7.5) * h * 0.11 * (0.4 + t), y - t * h], 1),
            w,
            color=color,
            a=a,
            taper=0.4,
        )
