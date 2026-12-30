"""仓库首页的卡片，上面是画面，下面两行字，中英文各一套，写进 docs/images/zh 和 en

python tools/docs_cards.py shots <录像目录>            八种炮，会动，录像由 tools/docs_loops.sh 录好
python tools/docs_cards.py modes <截图目录> [语言…]    四种玩法，截图由 tools/docs_images.sh 拍好
"""

import json
import os
import subprocess
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
FPS = 20
INK, PAPER, SOFT = (58, 23, 18), (255, 246, 226), (142, 82, 58)
SHOTS = (
    ("plain", "tuanzi", "白团子", "又快又直", "Bun", "Fast and straight"),
    ("curl", "tangyuan", "汤圆", "拐着弯绕过木桩", "Tangyuan", "Curves around posts"),
    ("soup", "baozi", "肉包", "溅你一身汤", "Big Bao", "Splashes hot soup"),
    ("triple", "takoyaki", "章鱼烧", "一炮三颗", "Takoyaki", "Three at once"),
    ("ding", "qingtuan", "青团", "弹一次墙，亮一次", "Qingtuan", "Brighter every bounce"),
    ("seed", "maqiu", "麻球", "一碰就崩芝麻", "Sesame Ball", "Bursts into sesame"),
    ("snow", "liulian", "榴莲酥", "越滚越大", "Durian Puff", "Snowballs as it rolls"),
    ("lob", "shoutao", "大寿桃", "从天上砸下来", "Grand Peach", "Drops from the sky"),
)
MODES = (
    (
        "market",
        "夜市",
        "八个摊、四十关，一个故事",
        "Night Market",
        "Eight stalls, 40 stages, one story",
    ),
    ("feast", "流水席", "赢一桌，挑一样配料", "Endless Feast", "Win a table, pick a topping"),
    ("versus4", "切磋", "七种玩法，挤一块屏幕", "Versus", "Seven modes on one screen"),
    ("online", "联机", "发个链接，朋友就进来", "Online", "Send a link and fight"),
)


def clip(path, first, last, w, h):
    """剪出一段，一秒 20 帧，裁成卡片上那块的大小"""
    how = f"trim=start_frame={first}:end_frame={last},setpts=PTS-STARTPTS,fps={FPS},"
    how += f"scale={w}:{h}:force_original_aspect_ratio=increase:flags=lanczos,crop={w}:{h}"
    raw = subprocess.run(
        ["ffmpeg", "-v", "error", "-i", path, "-vf", how, "-f", "rawvideo"]
        + ["-pix_fmt", "rgb24", "-"],
        capture_output=True,
        check=True,
    ).stdout
    return np.frombuffer(raw, np.uint8).reshape(-1, h, w, 3)


def smooth(size, box, r):
    """圆角的蒙版，放大四倍画再缩回来"""
    m = Image.new("L", (size[0] * 4, size[1] * 4), 0)
    ImageDraw.Draw(m).rounded_rectangle([v * 4 for v in box], r * 4, fill=255)
    return m.resize(size, Image.LANCZOS)


class Card:
    """w 多宽，h 是画面那块多高，z 是字和边放大多少"""

    def __init__(self, w, h, z, lang, name, note):
        e = round(9 * z)
        self.at, self.pic = (e, e), (w - e * 2, h)
        size = (w, round(e * 2 + h + 100 * z))
        im = Image.new("RGBA", size, (*INK, 0))
        im.paste((*INK, 255), (0, 0), smooth(size, (0, 0, w - 1, size[1] - 1), 30 * z))
        inner = (e, e, w - e - 1, size[1] - e - round(5 * z))
        im.paste((*PAPER, 255), (0, 0), smooth(size, inner, 21 * z))
        self.hole = smooth(size, (e, e, w - e - 1, e + h + 40 * z), 21 * z)
        self.hole.paste(0, (0, e + h, *size))
        d = ImageDraw.Draw(im)
        ttf = "tools/fonts/kuaile-full.ttf" if lang == "zh" else "assets/fonts/lilita.ttf"
        for text, color, big, y in ((name, INK, 42, 32), (note, SOFT, 30, 73)):
            font = ImageFont.truetype(f"{ROOT}/{ttf}", round(big * z))
            d.text((w / 2, e + h + y * z), text, color, font, "mm")
        self.base, self.line = im, (e, e + h - round(4 * z), w - e, e + h + round(3 * z))

    def put(self, pic):
        im, top = self.base.copy(), Image.new("RGBA", self.base.size)
        top.paste(pic, self.at)
        im.paste(top, (0, 0), self.hole)
        im.paste((*INK, 255), self.line)
        return im


def shots(where):
    for shot, who, *words in SHOTS:
        log = json.load(open(f"{where}/{shot}.json"))
        a, b = (next(e["f"] for e in log if e.get("k") == k) for k in ("shoot", "hit"))
        for lang, name, note in (("zh", *words[:2]), ("en", *words[2:])):
            card = Card(400, 254, 1, lang, name, note)
            os.makedirs(f"{ROOT}/docs/images/{lang}/shots", exist_ok=True)
            to = f"{ROOT}/docs/images/{lang}/shots/{who}.webp"
            w, h = card.base.size
            pipe = subprocess.Popen(
                ["ffmpeg", "-y", "-v", "error", "-f", "rawvideo", "-pix_fmt", "rgba"]
                + ["-s", f"{w}x{h}", "-r", str(FPS), "-i", "-", "-c:v", "libwebp_anim"]
                + ["-pix_fmt", "yuva420p", "-loop", "0", "-q:v", "62", "-compression_level", "6"]
                + ["-preset", "drawing", to],
                stdin=subprocess.PIPE,
            )
            for p in clip(f"{where}/{shot}.mkv", a - 9, b + 30, *card.pic):
                pipe.stdin.write(card.put(Image.fromarray(p)).tobytes())
            pipe.stdin.close()
            assert pipe.wait() == 0


def modes(where, *langs):
    for lang in langs or ("zh", "en"):
        for shot, *words in MODES:
            card = Card(880, 480, 1.7, lang, *(words[:2] if lang == "zh" else words[2:]))
            pic = Image.open(f"{where}/{lang}/{shot}.png").convert("RGB")
            to = f"{ROOT}/docs/images/{lang}/{shot.rstrip('4')}.webp"
            card.put(pic.resize(card.pic, Image.LANCZOS)).save(to, quality=88, method=6)


{"shots": shots, "modes": modes}[sys.argv[1]](*sys.argv[2:])
