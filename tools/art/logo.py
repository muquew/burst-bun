"""标题大字：撑、爆、BURST、BUN。字还是游戏里的字体，墨边、排线、高光是画上去的。

python logo.py 输出目录
"""

import os
import sys

import sheet
import skia
from doodle import INK, Pad, dark

FONTS = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/fonts")
Z = 260.0  # 和 scripts/pages/logo.gd 的字号一样


def text_path(s, ttf):
    f = skia.Font(skia.Typeface.MakeFromFile(os.path.join(FONTS, ttf)), Z)
    out, x = skia.Path(), 0.0
    for g, w in zip(f.textToGlyphs(s), f.getWidths(f.textToGlyphs(s))):
        p = f.getPath(g)
        if p:
            out.addPath(p, x, 0)
        x += w
    m = skia.Matrix.Translate(-x / 2, Z * 0.36)
    out.transform(m)
    return skia.Simplify(out) or out, x


def fat(p, w, seed=1, rough=1.6):
    """沿着边长出去一圈，边微微抖"""
    q = skia.Paint(
        Style=skia.Paint.kStrokeAndFill_Style, StrokeWidth=w, StrokeJoin=skia.Paint.kRound_Join
    )
    if rough:
        q.setPathEffect(skia.DiscretePathEffect.Make(26, rough, seed))
    out = skia.Path()
    q.getFillPath(p, out)
    return skia.Simplify(out) or out


def moved(p, dx, dy):
    q = skia.Path(p)
    q.offset(dx, dy)
    return q


def holes(p):
    """字肚子里的洞，比如 B 里那两个"""
    out = skia.Path()
    m = skia.PathMeasure(p, True)
    while True:
        q = skia.Path()
        if m.getSegment(0, m.getLength(), q, True):
            q.close()
            out = skia.Op(out, q, skia.PathOp.kUnion_PathOp) or out
        if not m.nextContour():
            return cut(out, p)


def cut(a, b):
    return skia.Op(a, b, skia.PathOp.kDifference_PathOp)


def word(s, ttf, c):
    thin = 0.62 if ttf[0] == "k" else 1.0  # 中文笔画细，影子和高光也收窄
    p, w = text_path(s, ttf)

    def g(d):
        d.c.drawPath(moved(fat(p, Z * 0.2, 5), 0, 15), d.paint(INK))
        d.c.drawPath(fat(p, Z * 0.2, 5), d.paint(INK))
        d.c.drawPath(fat(p, Z * 0.062, 8, 1.0), d.paint("#fffaf0"))
        d.c.drawPath(holes(p), d.paint(INK))  # 洞里留黑，不然只剩一个小黑点
        d.fill(p, c, 1.2, ang=-0.5, gap=19)
        lo = cut(p, moved(p, -8 * thin, -9 * thin))  # 右下边排线
        if lo and not lo.isEmpty():
            d.c.save()
            d.c.clipPath(lo, True)
            d.c.drawPaint(d.paint(dark(c, 0.6), 0.2))
            d.c.restore()
            d.hatch(lo, base=c, gap=7.5, w=2.4, a=0.55)
        hi = cut(p, moved(p, 5 * thin, 6 * thin))  # 左上边一道亮
        if hi and not hi.isEmpty():
            d.c.drawPath(hi, d.paint("#ffffff", 0.55))

    return g, w


if __name__ == "__main__":
    items = []
    for name, s, ttf, c in (
        ("zh0", "撑", "kuaile.ttf", "#fff8ea"),
        ("zh1", "爆", "kuaile.ttf", "#ffb52e"),
        ("en0", "BURST", "lilita.ttf", "#fff8ea"),
        ("en1", "BUN", "lilita.ttf", "#ffb52e"),
    ):
        g, w = word(s, ttf, c)
        d = Pad(w + 90, Z * 1.5, 1.25, (w / 2 + 45, Z * 0.75), seed=len(items) + 71)
        g(d)
        items.append((name, d))
    print(sheet.save(f"{sys.argv[1]}/logo.webp", "logo", items, 88))
