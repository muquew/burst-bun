# 查说明文档：python3 tools/check_docs.py。有问题就列出来，并以 1 退出
# 查什么：链接、锚点、图片、提到的文件在不在，中英文两份的章节和命令一不一样，数字和游戏对不对得上，首页的图有没有没人用的
import glob
import os
import re
import sys

os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
bad = []


def read(p):
    return open(p, encoding="utf8").read()


docs = {
    p: read(p)
    for p in sorted(sum((glob.glob(d + "*.md") for d in ("", "docs/", "server/", ".github/")), []))
}


def bare(s):
    return re.sub(r"^( *)```.*?^ *```", "", s, flags=re.S | re.M)  # 去掉代码块


def heads(s):
    return re.findall(r"^(#+) (.+)$", bare(s), re.M)


def slug(t):
    return re.sub(r"[^\w\- ]", "", re.sub(r"\[([^\]]*)\](\([^)]*\))?", r"\1", t).lower()).replace(
        " ", "-"
    )  # GitHub 给标题起锚点的办法


for p, s in docs.items():
    here = os.path.dirname(p)
    links = re.findall(r"\]\(([^)\s]+)\)", bare(s))
    for link in links + re.findall(r'(?:src|href)="([^"]+)"', bare(s)):
        if re.match(r"https?:", link):
            continue
        to, _, at = link.partition("#")
        q = os.path.normpath(os.path.join(here, to)) if to else p
        if not os.path.exists(q):
            bad.append(f"{p}：链接 {link} 打不开")
        elif at and at not in [slug(t) for _, t in heads(read(q))]:
            bad.append(f"{p}：{q} 里没有 #{at} 这一节")
    if p.startswith("CHANGELOG"):
        continue  # 旧版本提到的文件可以已经不在了
    for f in set(
        re.findall(
            r"(?:\./)?\b((?:assets|docs|engine|lang|scripts|shaders|tests|tools)/[\w./-]*)", s
        )
    ):
        if not os.path.exists(f):
            bad.append(f"{p}：没有 {f}")

for p in docs:  # 每份文档都有两种语言
    if p.endswith(".zh.md") or p.startswith(".github"):
        continue
    z = p[:-3] + ".zh.md"
    if z not in docs:
        bad.append(f"{p} 没有中文版")
        continue
    a, b = docs[p], docs[z]
    if [h for h, _ in heads(a)] != [h for h, _ in heads(b)]:
        bad.append(f"{p} 和 {z} 的章节不一样")
    if re.findall(r"^ *```bash\n(.*?)^ *```", a, re.S | re.M) != re.findall(
        r"^ *```bash\n(.*?)^ *```", b, re.S | re.M
    ):
        bad.append(f"{p} 和 {z} 里的命令不一样")
    if a.count("\n|") != b.count("\n|"):
        bad.append(f"{p} 和 {z} 的表格行数不一样")

used = "".join(docs.values()) + read("tools/pages_site.py")
for f in glob.glob("docs/images/**/*.*", recursive=True):  # 换下来的图别留着
    if os.path.relpath(f, "docs") not in used:
        bad.append(f"{f}：没有哪份文档用它")

# 数字从代码里数出来，再看首页和手册是不是这么写的
data, feats = read("scripts/rules/data.gd"), read("scripts/rules/feats.gd")


def part(name):
    return re.search(r"^static var %s: Array = \[\n(.*?)^\]" % name, data, re.S | re.M)[1]


n = {
    "stages": len(re.findall(r'\bt = "', part("street"))),
    "stalls": len(re.findall(r"\bnodes =", part("street"))),
    "kinds": len(set(re.findall(r'\bt = "(\w+)"', part("street")))),
    "hats": len(re.findall(r'hat = "\w+"', part("feats"))),
    "feats": len(re.findall(r"\bid = ", feats)),
    "groups": len(set(re.findall(r"\bg = (\d+)", feats))),
    "snacks": len(re.findall(r"\bid = ", part("chars"))),
    "duo": len(re.search(r"const DUO := \[(.*?)\]", read("scripts/main.gd"))[1].split(",")),
}
en = ["zero", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten"]
digit = "零一二三四五六七八九"


def cn(k):
    return (
        digit[k]
        if k < 10
        else ("" if k < 20 else digit[k // 10]) + "十" + (digit[k % 10] if k % 10 else "")
    )


def word(k):
    return en[k] if k <= 10 else str(k)


caps = [
    x
    for x in re.search(r"const CAPS := \[(.*?)\]", read("scripts/main.gd"))[1].split(", ")
    if x != "0"
]
for p, want in {
    "README.md": [
        f"{word(n['snacks'])} snacks, {word(n['snacks'])} kinds of shot",
        f"{word(n['stalls'])} stalls, {word(n['stages'])} stages",
        f"{word(n['duo'])} modes",
    ],
    "README.zh.md": [
        f"{cn(n['snacks'])}个点心，{cn(n['snacks'])}种炮",
        f"{cn(n['stalls'])}个摊、{cn(n['stages'])}关",
        f"{cn(n['duo'])}种玩法",
    ],
    "docs/manual.md": [
        f"{word(n['stalls'])} stalls, {word(n['stages'])} stages",
        f"{word(n['kinds'])} kinds of stage",
        f"{word(n['hats'])} hats",
        f"{word(n['feats'])} feats in {word(n['groups'])} groups",
        f"{word(n['snacks'])} snacks, {word(n['snacks'])} specials",
        ", ".join(caps),
    ],
    "docs/manual.zh.md": [
        f"{cn(n['stalls'])}个摊、{cn(n['stages'])}关",
        f"{cn(n['kinds'])}种关",
        f"{cn(n['hats'])}样靠战绩解锁的行头",
        f"{cn(n['groups'])}组{cn(n['feats'])}个",
        f"{cn(n['snacks'])}个角色{cn(n['snacks'])}样",
        "、".join(caps),
    ],
}.items():
    for w in want:
        if w.lower() not in docs[p].lower():
            bad.append(f"{p}：照代码该写“{w}”，没找到")

# 上架填的字：数字对得上，几家网页平台的简介和操作一字不差。只有联机例外：CrazyGames 和安卓版没放，不许写
ONLINE = "online with a friend, "
told = {}
for p in sorted(glob.glob("submission/*/*/README.md")):
    if (ONLINE in read(p)) == ("crazygames" in p or "/app/" in p):
        bad.append(f"{p}：联机这句该有的没有，或者不该有的有了")
    if "/web/" in p:
        parts = re.findall(r"^```\n(.*?)^```", read(p), re.S | re.M)
        told[p] = [t.replace(ONLINE, "") for t in parts]
    for w in [
        f"{word(n['snacks'])} dim sum snacks",
        f"{n['stages']} stages, {word(n['stalls'])} bosses",
    ]:
        if w.lower() not in read(p).lower():
            bad.append(f"{p}：照代码该写“{w}”，没找到")
first = next(iter(told))
for p, parts in told.items():
    for a, b in zip(told[first], parts):
        if a.strip() not in b and b.strip() not in a:
            bad.append(f"{p} 和 {first} 的简介或操作不一样")
v, day = (re.search(rf'config/{k}="(.*?)"', read("project.godot"))[1] for k in ("version", "date"))
for p in ["CHANGELOG.md", "CHANGELOG.zh.md"]:
    if f"## [{v}] - {day}" not in docs[p]:
        bad.append(f"{p}：没有现在这一版 {v}（{day}）")

print("\n".join(bad) if bad else f"没问题：{len(docs)} 份文档")
sys.exit(bool(bad))
