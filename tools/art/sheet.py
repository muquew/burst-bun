"""把几张画裁掉空边、拼到一张图上，位置记进 atlas.json，再写成 scripts/base/bits_map.gd。"""

import json
import os

import numpy as np
import skia
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ATLAS = os.path.join(HERE, "atlas.json")
MAP = os.path.join(HERE, "../../scripts/base/bits_map.gd")


def crop(d):
    """一张画 -> 像素、原点（像素）、一点几个像素"""
    a = d.s.makeImageSnapshot().toarray(
        colorType=skia.kRGBA_8888_ColorType, alphaType=skia.kUnpremul_AlphaType
    )
    m = d.c.getTotalMatrix()
    o = (m.getTranslateX(), m.getTranslateY())
    ys, xs = np.where(a[..., 3] > 3)
    x0, y0, x1, y1 = xs.min(), ys.min(), xs.max() + 1, ys.max() + 1
    return a[y0:y1, x0:x1], (o[0] - x0, o[1] - y0), d.k


def save(path, page, items, quality=88, width=0):
    """items: [(名字, 画)]。名字前面自动加 page_，bits 这张除外"""
    got = [(n if page == "bits" else f"{page}_{n}", *crop(d)) for n, d in items]
    got.sort(key=lambda q: -q[1].shape[0])
    width = width or max(q[1].shape[1] for q in got) + 4
    x = y = 2
    row = 0
    at = {}
    for n, a, o, k in got:
        h, w = a.shape[:2]
        if x + w + 2 > width and x > 2:
            x, y, row = 2, y + row + 4, 0
        at[n] = (x, y, w, h, round(o[0] / k, 2), round(o[1] / k, 2), k)
        x += w + 4
        row = max(row, h)
    im = np.zeros(((y + row + 5) // 4 * 4, (width + 3) // 4 * 4, 4), np.uint8)
    for n, a, o, k in got:
        x, y = at[n][:2]
        im[y : y + a.shape[0], x : x + a.shape[1]] = a
    Image.fromarray(im, "RGBA").save(path, quality=quality, method=6, alpha_quality=90)
    note(page, at)
    return im.shape


def note(page, at):
    j = json.load(open(ATLAS)) if os.path.exists(ATLAS) else {}
    j[page] = at
    json.dump(j, open(ATLAS, "w"), indent=0, sort_keys=True)
    with open(MAP, "w", encoding="utf8") as f:
        f.write(
            "class_name BitsMap\n# tools/art 里的脚本生成的，别手改。名字: [哪张图, 图上的位置, 原点（点数）, 一点几个像素]\nconst AT := {\n"
        )
        for p in sorted(j):
            for n in sorted(j[p]):
                x, y, w, h, ox, oy, k = j[p][n]
                f.write(
                    f'\t"{n}": ["{p}", Rect2({x}, {y}, {w}, {h}), Vector2({ox:g}, {oy:g}), {float(k)}],\n'
                )
        f.write("}\n")
