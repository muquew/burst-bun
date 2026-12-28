# 游戏平台用的包，一家一个压缩包，传上去就能玩：先跑 tools/build_web.sh，再跑 python3 tools/portal.py
# 跟自己网站上的是同一个游戏，不一样的有四处：
#   作者页不放二维码、分享和 GitHub，复制的战绩不带网址（平台不许带人离开），见 scripts/main.gd 的 host
#   大文件先压好，不管平台给不给压缩，都是九兆就能开玩。itch.io 会让浏览器先解一遍，见 tools/unzip.js
#   带上许可全文，不装后台脚本
#   CrazyGames 那份接了它的 SDK：进度跟着账号走，见 tools/crazy.js
import gzip
import os
import re
import shutil
import sys
import zipfile

import licenses

ROOT = licenses.ROOT
SITE, WEB, OUT = (os.path.join(ROOT, "build", d) for d in ("site", "web", "portal"))
HOSTS = {"itch": "itch", "crazygames": "crazy"}  # 压缩包叫什么：游戏里怎么认

version = re.search(
    r'config/version="(.+?)"',
    open(os.path.join(ROOT, "project.godot"), encoding="utf8").read(),
)[1]
page = open(os.path.join(SITE, "index.html"), encoding="utf8").read()


def swap(s, a, b):
    if s.count(a) != 1:
        sys.exit("portal: index.html 里找不到：" + a)
    return s.replace(a, b)


def code(f, name):  # 工具脚本里等号后面那一段
    s = open(os.path.join(ROOT, "tools", f), encoding="utf8").read()
    return s.split(f"const {name} = ", 1)[1].rstrip().rstrip(";")


page = swap(page, "UNZIP = null", "UNZIP = " + code("unzip.js", "UNZIP"))
page = re.sub(r'\s*<meta\s+name="claude:search".*?/>', "", page, flags=re.S)

shutil.rmtree(OUT, ignore_errors=True)
base = os.path.join(OUT, "base")
os.makedirs(base)
for n in ["index.js", "index.audio.worklet.js", "index.audio.position.worklet.js", "icon.png"]:
    shutil.copy(os.path.join(SITE, n), base)
for a, b in [("index.wasm", "wasm.bin"), ("index.pck", "pack.bin"), ("more.pck", "more.bin")]:
    z = gzip.compress(open(os.path.join(WEB, a), "rb").read(), 9, mtime=0)
    open(os.path.join(base, b), "wb").write(z)
licenses.write(os.path.join(base, "licenses.txt"))

for name, host in HOSTS.items():
    d = os.path.join(OUT, name)
    shutil.copytree(base, d)
    s = swap(page, "const HOST = ''", f"const HOST = '{host}'")
    if host == "crazy":
        s = swap(s, "HELLO = null", "HELLO = " + code("crazy.js", "HELLO"))
    open(os.path.join(d, "index.html"), "w", encoding="utf8").write(s)
    z = os.path.join(OUT, f"burst-bun-{version}-{name}.zip")
    with zipfile.ZipFile(z, "w", zipfile.ZIP_DEFLATED, compresslevel=9) as f:
        for n in sorted(os.listdir(d)):  # index.html 要在最外面一层
            f.write(os.path.join(d, n), n)
    first = sum(
        os.path.getsize(os.path.join(d, n))
        for n in os.listdir(d)
        if n not in ("more.bin", "licenses.txt")
    )
    print(
        f"{z[len(ROOT) + 1 :]}  {os.path.getsize(z) / 1e6:.1f} MB，下 {first / 1e6:.1f} MB 就能开玩"
    )
shutil.rmtree(base)
