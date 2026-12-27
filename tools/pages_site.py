# 给要发布的那份网站加上版本号、后台缓存和“装到桌面”：python3 tools/pages_site.py <网站目录>
# 每个大文件的网址都带上内容的指纹：换了新版，网址就变，绝不会新旧混着用；没换，就直接用存好的
import hashlib
import html
import json
import os
import re
import sys

from PIL import Image

d = sys.argv[1]


def f(n):
    return os.path.join(d, n)


big = ["index.js", "index.wasm", "pack.txt", "more.txt"]
v = hashlib.md5(b"".join(open(f(n), "rb").read() for n in big + ["index.html"])).hexdigest()[:10]
q = "?v=" + v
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
swap('<script src="index.js">', f'<script src="index.js{q}">')
swap("const Q = ''", f"const Q = '{q}'")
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
here = os.path.join(os.path.dirname(__file__), "..")
open(f("licenses.txt"), "w", encoding="utf8").write(
    "\n\n".join(
        open(os.path.join(here, p), encoding="utf8").read()
        for p in [
            "LICENSE",
            "engine/GODOT_LICENSE.txt",
            "engine/GODOT_COPYRIGHT.txt",
            "assets/fonts/OFL-kuaile.txt",
            "assets/fonts/OFL-lilita.txt",
        ]
    )
)  # 游戏自己的许可，加上引擎和字体的
pic("docs/images/share.png").convert("RGB").save(f("cover.jpg"), quality=90)  # 发链接时的预览图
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
    + [n + q for n in big]
)
open(f("sw.js"), "w").write(
    """// 后台缓存。网页本身有网就拿最新的，三秒拿不到、或者网站出错，就用存好的；带版本号的大文件存一次就够
const V = 'bun-%s', FILES = %s;
// 换新版时，页面自己也正在下这几个大文件，旧的后台脚本会替它存进来；先等一会儿，别下两遍
const have = async (c, u) => { let h = await c.match(u); for (let i = 0; !h && i < 40 && self.registration.active && u.includes('?v='); i++) { await new Promise(f => setTimeout(f, 500)); h = await c.match(u); } return h; };
self.addEventListener('install', e => e.waitUntil(caches.open(V).then(c => Promise.all(FILES.map(u => have(c, u).then(h => h || fetch(new Request(u, { cache: u.includes('?v=') ? 'default' : 'no-cache' })).then(r => { if (!r.ok) throw new Error(u); return c.put(u, r); }))))).then(() => self.skipWaiting())));
self.addEventListener('activate', e => e.waitUntil(caches.keys().then(k => Promise.all(k.filter(n => n.startsWith('bun-') && n !== V).map(n => caches.delete(n)))).then(() => self.clients.claim())));
self.addEventListener('fetch', e => {
  const q = e.request; if (q.method !== 'GET' || !q.url.startsWith(self.registration.scope)) return;
  const kept = () => caches.open(V).then(c => c.match(q.mode === 'navigate' ? './' : q));
  if (q.mode !== 'navigate') {
    const get = () => fetch(q).then(r => { // 页面要的是新版的大文件：递给它的同时替新版存一份
      const v = new URL(q.url).searchParams.get('v'); if (r.ok && v) { const k = r.clone(); e.waitUntil(caches.open('bun-' + v).then(c => c.put(q, k)).catch(() => {})); } return r; });
    // 页面说存着的信不过：先去网上拿，拿到就把存的换掉；拿不到再用存的
    const doubt = q.cache === 'no-cache' || q.cache === 'reload';
    e.respondWith(doubt ? get().then(r => r.ok ? r : kept().then(k => k || r), err => kept().then(k => { if (k) return k; throw err; })) : kept().then(r => r || get())); return; }
  e.respondWith(new Promise((ok, no) => { const t = setTimeout(() => kept().then(r => r && ok(r)), 3000); fetch(q.url, { cache: 'no-cache' }).then(r => { clearTimeout(t); r.ok ? ok(r) : kept().then(k => ok(k || r)); }, err => { clearTimeout(t); kept().then(r => r ? ok(r) : no(err)); }); }));
});
"""
    % (v, json.dumps(files))
)
print("版本", v)
