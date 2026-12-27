# 网页的游戏包拆成两份：python3 tools/split_pack.py <网页包目录>
# 头一份够看标题、学打、打第一摊，下完就开门；其余的写进 more.pck，开门后在后台接着下（见 tools/shell.html 的 more 和 scripts/base/bits.gd 的 late）
import os
import re
import struct
import sys

LATER = re.compile(
    r"assets/art/(top[1-8]|cloth[1-8]|stall[3-7]|arenas|disc|raft|belt)\.webp$"
    r"|(assets/music/|\.godot/imported/)(menu|fight_hot|fight2|fight2_hot|boss|boss_hot|wave|wave_hot|story|party)\.ogg"
)
DROP = re.compile(r"assets/icon/icon\.png$")  # 网页的图标在网页里，引擎用不上

d = sys.argv[1]
data = open(os.path.join(d, "index.pck"), "rb").read()
magic, version = struct.unpack_from("<II", data, 0)
flags, base, at = struct.unpack_from("<IQQ", data, 20)
if magic != 0x43504447 or version not in (3, 4) or flags & 1:
    sys.exit("split_pack: 游戏包的格式变了")
n = struct.unpack_from("<I", data, at)[0]
at += 4
parts = {"index.pck": [], "more.pck": []}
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
    parts["more.pck" if LATER.search(path) else "index.pck"].append(
        (raw, data[base + ofs : base + ofs + size], tail)
    )

page = os.path.join(d, "index.html")
s = open(page, encoding="utf8").read()
sizes = []
for name, files in parts.items():
    if not files:
        sys.exit("split_pack: 没有要放进 %s 的文件" % name)
    out = bytearray(data[:base])
    index = bytearray(struct.pack("<I", len(files)))
    for raw, body, tail in files:
        out += bytes(-len(out) % 32)
        index += struct.pack("<I", len(raw)) + raw
        index += struct.pack("<QQ", len(out) - base, len(body)) + tail
        out += body
    out += bytes(-len(out) % 32)
    struct.pack_into("<Q", out, 32, len(out))
    out += index
    open(os.path.join(d, name), "wb").write(out)
    sizes.append('"%s":%d' % (name, len(out)))
    print(name, len(files), "个文件", len(out))
s, k = re.subn(r'"index\.pck":\d+', ",".join(sizes), s)
if k != 1:
    sys.exit("split_pack: index.html 里找不到游戏包的大小")
open(page, "w", encoding="utf8").write(s)
