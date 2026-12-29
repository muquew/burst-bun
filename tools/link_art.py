# 把 tools/link_art.sh 截下来的图裁好、压小，再给测试页切两份只含用到的字的字体
import os
import re
import sys

from fontTools import subset
from PIL import Image

root = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
page = root + "/server/page"
art = page + "/art"
tmp = sys.argv[1]
os.makedirs(art, exist_ok=True)

if sys.argv[2:] != ["font"] and sys.argv[2:3] != ["font"]:
    for lang in ["zh", "en"]:
        for w, name in [(1600, "wide"), (820, "tall")]:
            im = Image.open(f"{tmp}/{lang}/back_{w}.png").convert("RGB")
            im.save(f"{art}/{name}_{lang}.webp", quality=72, method=6)
        im = Image.open(f"{tmp}/{lang}/glass_{lang}.png").convert("RGBA").crop((0, 740, 1920, 1200))
        im = im.crop(im.getbbox())
        im.thumbnail((640, 640), Image.LANCZOS)
        im.save(f"{art}/logo_{lang}.webp", quality=86, method=6)
    im = Image.open(f"{tmp}/zh/glass_zh.png").convert("RGBA").crop((0, 10, 1920, 730))
    im.save(f"{art}/snacks.webp", quality=84, method=6)  # 一行八个角色，三行是平时、高兴、难过
    Image.open(root + "/assets/icon/icon.png").resize((96, 96), Image.LANCZOS).save(
        f"{art}/icon.png", optimize=True
    )

words = "".join(open(f"{page}/{f}", encoding="utf8").read() for f in ["text.js", "index.html"])
han = set(re.findall(r"[^\x00-\x7f]", words))
for src, out, keep in [
    ("tools/fonts/kuaile-full.ttf", "kuaile", han | set(map(chr, range(32, 127)))),
    ("assets/fonts/lilita.ttf", "lilita", set(map(chr, range(32, 127)))),
]:
    o = subset.Options(flavor="woff2", layout_features=[], hinting=False)
    f = subset.load_font(f"{root}/{src}", o)
    have = set(map(chr, f.getBestCmap()))
    if out == "kuaile" and han - have - set("…—“”"):
        print("字体里没有这些字，会用系统字体：", "".join(sorted(han - have)))
    s = subset.Subsetter(o)
    s.populate(text="".join(keep & have))
    s.subset(f)
    subset.save_font(f, f"{art}/{out}.woff2", o)
for n in sorted(os.listdir(art)):
    print(f"{os.path.getsize(f'{art}/{n}') / 1024:6.1f} KB  {n}")
