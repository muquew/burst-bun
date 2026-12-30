#!/bin/bash
# 把刚发布的这一版存进 builds 分支，留着万一要退回：tools/keep_build.sh <网站目录> <itch 版目录> [版本号]
# 每版一个文件夹，只留最近五版，不留历史。没变的文件几版共用一份，多存一版只多一两兆
# 退回去用 .github/workflows/rollback.yml，步骤写在 docs/releasing.md
set -e
site=$(realpath "$1")
itch=$(realpath "$2")
cd "$(dirname "$0")/.."
v=${3:-$(sed -n 's/^config\/version="\(.*\)"/\1/p' project.godot)}
test -f "$site/index.wasm" && test -f "$itch/index.html"
url=$(git remote get-url origin)
who=(-c user.name="$(git config user.name)" -c user.email="$(git config user.email)")
d=$(mktemp -d)
if git ls-remote --exit-code -q --heads "$url" builds >/dev/null; then
  git clone -q --depth 1 -b builds "$url" "$d"
else
  git init -q -b builds "$d"
fi
cd "$d"
rm -rf "$v"
mkdir "$v"
cp -r "$site" "$v/site"
cp -r "$itch" "$v/itch"
rm -rf "$v/site/.git"
for old in $(ls -d [0-9]*/ | sort -V | head -n -5); do rm -rf "$old"; done
echo "Ready-made builds of the last few versions, kept for going back. See docs/releasing.md on main." >README.md
git checkout -q --orphan fresh
git add -A
git "${who[@]}" commit -q -m "留着 $(ls -d [0-9]*/ | sort -V | tr -d / | paste -sd' ')"
git push -q -f "$url" fresh:builds 2>&1 | grep -v negotiation || true
echo "$(git log -1 --format=%s)"
cd /
rm -rf "$d"
