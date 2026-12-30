"""仓库首页的横幅和按钮，中英文各一套，写进 docs/images/zh 和 en；发链接时的预览图是 docs/images/share.jpg，也传到了 GitHub 的 Social preview，那边不收 1 MB 以上的。

python readme.py

包子和大字的画法在 cover.py，炮在 shots.py，八个点心用联机测试页那张（tools/link_art.sh 从游戏里导出来的）。
"""

import math

import numpy as np
import shots
from cover import CREAM, INK, ROOT, TAU, YOLK, bun, image, rays, word
from doodle import Pad, arc, circle
from logo import text_path
from PIL import Image, ImageOps

OUT = f"{ROOT}/docs/images"
K = 1.5  # 横幅照 1280 宽画，存成 1920
KINDS = (
    shots.tuanzi,
    shots.tangyuan,
    shots.baozi,
    shots.tako,
    lambda d: shots.qingtuan(d, 2),
    shots.maqiu,
    shots.liulian,
    shots.shoutao,
)
TAILS = {0: shots.tuanzi_t, 2: shots.baozi_t, 3: shots.tako_t, 5: shots.maqiu_t, 6: shots.liulian_t}
# 站在哪、多大；炮飞到哪、朝哪、多大。左边四个，右边四个
STAND = (
    (0, (58, 456, 41), (124, 352, -22, 0.78)),
    (1, (156, 474, 41), (226, 384, -16, 0.86)),
    (6, (258, 458, 43), (322, 338, -10, 0.98)),
    (2, (362, 474, 43), (414, 382, -14, 0.9)),
    (7, (918, 474, 43), (862, 372, -160, 0.92)),
    (4, (1022, 458, 41), (954, 340, -168, 0.98)),
    (3, (1124, 474, 41), (1054, 384, -164, 0.94)),
    (5, (1222, 456, 41), (1152, 350, -158, 0.8)),
)


def snack(i, r, flip):
    """游戏里导出来的点心，张着嘴的那种表情"""
    a = Image.open(f"{ROOT}/server/page/art/snacks.webp").convert("RGBA")
    a = a.crop((i * 240, 240, i * 240 + 240, 480))
    a = ImageOps.mirror(a) if flip else a
    n = round(240 * r * K / 74)
    return a.resize((n, n), Image.LANCZOS)


def banner(lang):
    """lang 空着就是预览图：高一截，两种名字都写"""
    h = 520 if lang else 640
    down = h - 520
    d = Pad(1280, h, K, seed=11)
    rays(d, (640, 150 + down * 0.6), 22, TAU / 44, far=1900)
    d.fill(circle(640, 640 + down, 900, 190, n=90), "#8f1f17", 0.6, gap=30, off=(0, 0))
    for k, _, (x, y, a, z) in STAND:
        c = d.c
        c.save()
        c.translate(x, y + down)
        c.rotate(a)
        c.scale(z, -z if x > 640 else z)  # 朝左飞的翻个身，不然光和影子都倒了
        if k in TAILS:
            TAILS[k](d)
        KINDS[k](d)
        c.restore()
    if lang == "en":
        word(d, "BURST", "lilita.ttf", (246, 150), 150, CREAM, -0.06)
        word(d, "BUN", "lilita.ttf", (1040, 150), 190, YOLK, 0.05)
    else:
        word(d, "撑", "kuaile.ttf", (232, 144), 236, CREAM, -0.08)
        word(d, "爆", "kuaile.ttf", (1048, 144), 244, YOLK, 0.07)
    if not lang:
        word(d, "BURST", "lilita.ttf", (232, 338), 84, CREAM, -0.05)
        word(d, "BUN", "lilita.ttf", (1048, 338), 96, YOLK, 0.05)
    bun(d, 640, 334 + down * 0.7, 192 + down * 0.1)
    im = image(d)
    for k, (x, y, r), _ in STAND:
        a = snack(k, r, x > 640)
        im.alpha_composite(a, (round(x * K - a.width / 2), round((y + down) * K - a.height / 2)))
    im = im.convert("RGB")
    if lang:
        im.save(f"{OUT}/{lang}/banner.webp", quality=90, method=6)
    else:
        im.resize((1280, 640), Image.LANCZOS).save(f"{OUT}/share.jpg", quality=92)


def soft(x, y, w, h, r):
    """圆角够圆的框"""
    q = math.pi / 2
    at = (
        (x + w - r, y + r, -q),
        (x + w - r, y + h - r, 0),
        (x + r, y + h - r, q),
        (x + r, y + r, 2 * q),
    )
    return np.concatenate([arc(X, Y, r, a, a + q, n=16) for X, Y, a in at])


def button(lang, name, text, color, w):
    """厚边的按钮，和游戏里的一个样子。透明底，浅色深色的页面都能放"""
    d = Pad(w, 96, 2, seed=len(text) + w)
    d.fill(soft(3, 3, w - 6, 90, 30), INK, 0, off=(0, 0))
    d.draw(soft(10, 10, w - 20, 68, 23), color, 0.01, (6, 8), hg=6)
    p, _ = text_path(text, "kuaile.ttf" if any(ord(c) > 255 for c in text) else "lilita.ttf")
    b = p.getBounds()
    z = 36 / b.height() if lang == "en" else 40 / b.height()
    c = d.c
    c.save()
    c.translate(w / 2 - b.centerX() * z, 44 - b.centerY() * z)
    c.scale(z, z)
    c.drawPath(p, d.paint(INK))
    c.restore()
    image(d).save(f"{OUT}/{lang}/{name}.png", optimize=True)


if __name__ == "__main__":
    for lang, play in (("en", "Play Now"), ("zh", "点开就玩")):
        banner(lang)
        button(lang, "play", play, YOLK, 300)
        button(lang, "itch", "itch.io", CREAM, 210)
    banner("")
