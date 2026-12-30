# 网页的游戏包拆成两份：python3 tools/split_pack.py <网页包目录>
# 头一份够看标题、学打、打第一摊，下完就开门；其余的写进 more.pck，开门后在后台接着下（见 tools/shell.html 的 more 和 scripts/base/bits.gd 的 late）
# more.pck 是两个包首尾相接：前一半是台面和摊子，下到那儿就能用；后一半是曲子，慢慢来。前一半多长，记在网页的 art.pck 里
import os
import re
import struct
import sys

ART = re.compile(r"assets/art/(top[1-8]|cloth[1-8]|stall[3-7]|disc|raft|belt)\.webp$")
TUNE = re.compile(
    r"(assets/music/|\.godot/imported/)(menu|fight_hot|fight2|fight2_hot|boss|boss_hot|wave|wave_hot|story|party)\.ogg"
)
# 只有改了画、换了声音才会变的。排在头一份包的前头，单独存成 base.pck；程序、文案和字体每次更新都变，另存成 code.pck。
# 这样平常更新只用重下后一份。页面收齐了再拼回一整个包
STEADY = re.compile(r"\.webp$|\.(oggvorbisstr|sample|ctex)$")
DROP = re.compile(r"assets/icon/icon\.png$")  # 网页的图标在网页里，引擎用不上

d = sys.argv[1]
data = open(os.path.join(d, "index.pck"), "rb").read()
magic, version = struct.unpack_from("<II", data, 0)
flags, base, at = struct.unpack_from("<IQQ", data, 20)
if magic != 0x43504447 or version not in (3, 4) or flags & 1:
    sys.exit("split_pack: 游戏包的格式变了")
n = struct.unpack_from("<I", data, at)[0]
at += 4
parts = {"index.pck": [], "art.pck": [], "tune.pck": []}
for _ in range(n):
    size = struct.unpack_from("<I", data, at)[0]
    raw = data[at + 4 : at + 4 + size]
    at += 4 + size
    ofs, size = struct.unpack_from("<QQ", data, at)
    tail = data[at + 16 : at + 36]  # md5 和标记，原样照抄
    at += 36
    path = raw.rstrip(b"\0").decode()
    if DROP.search(path):
        continue
    parts[
        "art.pck" if ART.search(path) else "tune.pck" if TUNE.search(path) else "index.pck"
    ].append((raw, data[base + ofs : base + ofs + size], tail))

page = os.path.join(d, "index.html")
s = open(page, encoding="utf8").read()
sizes = {}
packs = {}
parts["index.pck"].sort(key=lambda q: not STEADY.search(q[0].rstrip(b"\0").decode()))
for name, files in parts.items():
    if not files:
        sys.exit("split_pack: 没有要放进 %s 的文件" % name)
    out = bytearray(data[:base])
    index = bytearray(struct.pack("<I", len(files)))
    for raw, body, tail in files:
        out += bytes(-len(out) % 32)
        if name == "index.pck" and STEADY.search(raw.rstrip(b"\0").decode()):
            cut = len(out) + len(body)
        index += struct.pack("<I", len(raw)) + raw
        index += struct.pack("<QQ", len(out) - base, len(body)) + tail
        out += body
    out += bytes(-len(out) % 32)
    struct.pack_into("<Q", out, 32, len(out))
    out += index
    packs[name] = out
    sizes[name] = len(out)
    print(name, len(files), "个文件", len(out))
whole = packs["index.pck"]
open(os.path.join(d, "index.pck"), "wb").write(whole)
open(os.path.join(d, "base.pck"), "wb").write(whole[base:cut])
open(os.path.join(d, "code.pck"), "wb").write(
    whole[:base] + whole[cut:]
)  # 包头里记着目录在哪，跟着它走
sizes["base.pck"] = cut - base
open(os.path.join(d, "more.pck"), "wb").write(packs["art.pck"] + packs["tune.pck"])
sizes["more.pck"] = sizes["art.pck"] + sizes.pop("tune.pck")
s, k = re.subn(r'"index\.pck":\d+', ",".join('"%s":%d' % q for q in sizes.items()), s)
if k != 1:
    sys.exit("split_pack: index.html 里找不到游戏包的大小")
open(page, "w", encoding="utf8").write(s)
