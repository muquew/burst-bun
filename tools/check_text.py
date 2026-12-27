# 查 lang/text.txt：python3 tools/check_text.py。有问题就列出来，并以 1 退出
# 查什么：漏译、重复的键、占位符对不上、代码要用却没有的键、没人用的键、字体里没有的字、代码里漏网的中文
import glob
import os
import re
import sys

from fontTools.ttLib import TTFont

root = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
bad = []


def say(s):
    bad.append(s)


codes, rows = None, {}
for n, line in enumerate(open(root + "/lang/text.txt", encoding="utf8").read().split("\n"), 1):
    if not line or line[0] == "#":
        continue
    k, *a = line.split("|")
    if codes is None:
        codes = a
        continue
    if k in rows:
        say(f"第 {n} 行：{k} 前面已经有了")
    if len(a) != len(codes):
        say(f"第 {n} 行：{k} 该有 {len(codes)} 种语言，写了 {len(a)} 种")
    rows[k] = a
    for c, t in zip(codes, a):
        if not t.strip():
            say(f"第 {n} 行：{k} 缺 {c}")
        if t != t.strip():
            say(f"第 {n} 行：{k} 的 {c} 头尾有多余的空格")
    slots = [re.findall(r"%(?:\.\d+)?[a-z%]", t) for t in a]
    if any(s != slots[0] for s in slots):
        say(f"第 {n} 行：{k} 的占位符对不上 {slots}")

# 代码里提到的键：完整的直接对；"rule." + x、"group.%d" 这种拼出来的，按样子去对
used, shapes = set(), []
code = {
    p: open(p, encoding="utf8").read()
    for p in sorted(glob.glob(root + "/scripts/**/*.gd", recursive=True))
}
heads = {k.split(".")[0] for k in rows}
for p, s in code.items():
    for n, line in enumerate(s.split("\n"), 1):
        line = re.sub(r"#(?![0-9a-fA-F]{6}).*$", "", line)
        line = re.sub(r"Lang\.glyphs\([^)]*\)", "", line)
        for q in re.findall(r'"((?:[^"\\]|\\.)*)"', line):
            if (
                re.search("[\u4e00-\u9fff]", q)
                and not (q == "撑爆" or q == "爆" or q == "语言 Language")
                and "push_error" not in line
            ):
                say(f"{os.path.basename(p)}:{n} 代码里有没进表的字：{q}")
            if not re.fullmatch(r"[a-z_]+\.[\w.%]*", q) or q.split(".")[0] not in heads:
                continue
            if q in rows:
                used.add(q)
            elif q.endswith(".") or "%" in q:
                shapes.append(
                    re.compile(
                        re.sub(r"%[ds]", r"[\\w]+", q.replace(".", r"\."))
                        + (r"[\w.]+" if q.endswith(".") else r"(\.\w+)?")
                    )
                )
            elif not q.endswith((".gd", ".txt", ".ttf", ".wav")) and re.search(
                r'Lang\.(t|has)\([^)]*"' + re.escape(q), line
            ):
                say(f"{os.path.basename(p)}:{n} 用了 {q}，表里没有")
words = set(
    re.findall(r"\w+", " ".join(code.values()))
)  # 拼出来的键，后半截也得在代码里出现过才算有人用
for k in rows:
    if (
        k not in used
        and not k.startswith("web.")
        and not any(
            r.fullmatch(k) and all(w in words or w.isdigit() for w in k.split(".")[1:])
            for r in shapes
        )
    ):
        say(f"{k} 没人用")
shell = open(root + "/tools/shell.html", encoding="utf8").read()
for k in rows:
    if k.startswith("web.") and f"'{k[4:]}'" not in shell:
        say(f"{k} 没人用")

full = set(TTFont(root + "/tools/fonts/kuaile-full.ttf").getBestCmap()) | set(
    TTFont(root + "/assets/fonts/lilita.ttf").getBestCmap()
)
miss = {
    c
    for k, a in rows.items()
    if not k.startswith("web.")
    for t in a
    for c in t.replace("\\n", "")
    if ord(c) not in full
}
if miss:
    say("字体里没有这些字：" + "".join(sorted(miss)))

print("\n".join(bad) if bad else f"没问题：{len(rows)} 条，{len(codes)} 种语言")
sys.exit(1 if bad else 0)
