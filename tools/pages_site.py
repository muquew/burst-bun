# 给要发布的那份网站加上版本号、后台缓存和“装到桌面”：python3 tools/pages_site.py <网站目录>
# 每个大文件的网址都带上自己内容的指纹：内容变了网址就变，绝不会新旧混着用；没变就直接用存好的，更新时只下变了的
import hashlib
import html
import json
import os
import re
import shutil
import sys

import licenses
from PIL import Image

d = sys.argv[1]


def f(n):
    return os.path.join(d, n)


big = ["index.js", "index.wasm", "pack.txt", "base.txt", "more.txt"]
v = hashlib.md5(b"".join(open(f(n), "rb").read() for n in big + ["index.html"])).hexdigest()[:10]
q = {n: "?v=" + hashlib.sha256(open(f(n), "rb").read()).hexdigest()[:10] for n in big}
s = open(f("index.html")).read()


def swap(a, b):
    global s
    if s.count(a) != 1:
        sys.exit("pages_site: index.html 里找不到：" + a)
    s = s.replace(a, b)


rows = [
    line.split("|")
    for line in open(os.path.join(os.path.dirname(__file__), "../lang/text.txt"), encoding="utf8")
    .read()
    .splitlines()
    if line and line[0] != "#"
]
codes = rows[0][1:]
say = {r[0]: [t or r[1 + codes.index("en")] for t in r[1:]] for r in rows}  # 没翻的用英文
home = re.search(
    r'const SITE := "(.+?)"',
    open(
        os.path.join(os.path.dirname(__file__), "../scripts/rules/data.gd"), encoding="utf8"
    ).read(),
)[1]
name = "撑爆 Burst Bun"
about = html.escape(
    " ".join(x for x in say["title.sub"] if x)
)  # 预览卡片不知道看的人用什么语言，几种都写上
swap('<script src="index.js">', f'<script src="index.js{q["index.js"]}">')
swap("const Q = {}", f"const Q = {json.dumps(q)}")
swap(
    "<!--pages-->",
    f"""<link rel="manifest" id="app" href="app.en.webmanifest">
<link rel="apple-touch-icon" href="icon180.png">
<meta name="mobile-web-app-capable" content="yes">
<meta name="apple-mobile-web-app-capable" content="yes">
<meta name="apple-mobile-web-app-status-bar-style" content="black">
<meta name="description" content="{about}">
<link rel="canonical" href="{home}">
<meta property="og:type" content="website">
<meta property="og:url" content="{home}">
<meta property="og:title" content="{name}">
<meta property="og:description" content="{about}">
<meta property="og:image" content="{home}cover.jpg">
<meta property="og:image:width" content="1280">
<meta property="og:image:height" content="640">
<meta property="og:image:alt" content="{name}">
<meta name="twitter:card" content="summary_large_image">""",
)
open(f("index.html"), "w").write(s)


def pic(n):
    return Image.open(os.path.join(os.path.dirname(__file__), "..", n))


for to, src, z in [
    ("icon192", "icon", 192),
    ("icon512", "icon", 512),
    ("icon180", "full", 180),
    ("mask512", "mask", 512),
]:  # 180 是苹果桌面用的，mask 留了边，随安卓桌面裁成什么形状
    pic(f"assets/icon/{src}.png").convert("RGB" if src != "icon" else "RGBA").resize(
        (z, z), Image.LANCZOS
    ).save(f(to + ".png"), optimize=True)
licenses.write(f("licenses.txt"))
# 隐私政策。商店要一个打得开的网址，游戏里的作者页也连过来。改了内容，把日期一起改掉
with open(os.path.join(os.path.dirname(__file__), "privacy.html"), encoding="utf8") as src:
    open(f("privacy.html"), "w", encoding="utf8").write(src.read())
shutil.copy(
    os.path.join(os.path.dirname(__file__), "../docs/images/share.jpg"), f("cover.jpg")
)  # 发链接时的预览图
for i, c in enumerate(codes):  # 每种语言一份“装到桌面”的说明，页面按正在用的语言挑
    json.dump(
        {
            "name": say["title.name"][i],
            "short_name": say["title.name"][i],
            "description": say["title.sub"][i],
            "lang": c,
            "start_url": "./",
            "scope": "./",
            "display": "fullscreen",
            "background_color": "#c7331f",
            "theme_color": "#c7331f",
            "icons": [
                {"src": f"icon{z}.png", "sizes": f"{z}x{z}", "type": "image/png", "purpose": "any"}
                for z in (192, 512)
            ]
            + [
                {
                    "src": "mask512.png",
                    "sizes": "512x512",
                    "type": "image/png",
                    "purpose": "maskable",
                }
            ],
        },
        open(f(f"app.{c}.webmanifest"), "w"),
        ensure_ascii=False,
    )
files = (
    [
        "./",
        "icon.png",
        "icon192.png",
        "icon512.png",
        "icon180.png",
        "mask512.png",
        "index.audio.worklet.js",
        "index.audio.position.worklet.js",
    ]
    + [f"app.{c}.webmanifest" for c in codes]
    + [n + q[n] for n in big]
)
sw = open(os.path.join(os.path.dirname(__file__), "sw.js"), encoding="utf8").read()
for a, b in [
    ("const V = ''", f"const V = 'bun-{v}'"),
    ("FILES = []", f"FILES = {json.dumps(files)}"),
]:
    if sw.count(a) != 1:
        sys.exit("pages_site: sw.js 里找不到：" + a)
    sw = sw.replace(a, b)
open(f("sw.js"), "w", encoding="utf8").write(sw)
print("版本", v)
