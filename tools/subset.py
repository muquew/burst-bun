# 中文字体瘦身：只留游戏里真用到的字。改了 lang/text.txt 就重跑一次（tools/build_web.sh 会自己跑）。
import glob
import os
import re

from fontTools import subset
from fontTools.ttLib import TTFont

root = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
full = root + "/tools/fonts/kuaile-full.ttf"
out = root + "/assets/fonts/kuaile.ttf"
txt = "".join(
    t for t in open(root + "/lang/text.txt", encoding="utf8") if not t.startswith("web.")
)  # 网页外壳用的是系统字体
txt += "".join(
    open(f, encoding="utf8").read() for f in glob.glob(root + "/scripts/**/*.gd", recursive=True)
)
txt = "".join(
    re.sub(r"#(?![0-9a-fA-F]{6}).*$", "", t) for t in txt.splitlines(True)
)  # 注释里的字不算
need = set(c for c in txt if 126 < ord(c) < 0x10000) | set(map(chr, range(32, 127)))
have = set(map(chr, TTFont(full).getBestCmap()))
miss = need - have
print("字数", len(need), "缺字", "".join(sorted(miss)) or "无")
o = subset.Options()
o.layout_features = []
o.hinting = False
f = subset.load_font(full, o)
s = subset.Subsetter(o)
s.populate(text="".join(need & have))
s.subset(f)
subset.save_font(f, out, o)
print(os.path.getsize(out), "字节")
