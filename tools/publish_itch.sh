#!/bin/bash
# 把这一版传到 itch.io。tools/publish_web.sh 发布完会接着跑它，没传成要重来时才单跑
# 打好的包推到 itch 分支，GitHub 上的任务（.github/workflows/itch.yml）看到了就往 itch.io 传
# itch 分支和 gh-pages 一样，只放打包结果，每次整个换掉，不留历史
set -e
cd "$(dirname "$0")/.."
test -f build/site/index.wasm
python3 tools/portal.py >/dev/null
v=$(sed -n 's/^config\/version="\(.*\)"/\1/p' project.godot)
url=$(git remote get-url origin)
d=$(mktemp -d)
mkdir -p "$d/.github/workflows"
cp .github/workflows/itch.yml "$d/.github/workflows/"
cp -r build/portal/itch "$d/game"
echo "$v" >"$d/version.txt"
git -C "$d" init -q -b itch
git -C "$d" add -A
git -C "$d" -c user.name="$(git config user.name)" -c user.email="$(git config user.email)" commit -q -m "itch.io 版 $v $(git rev-parse --short HEAD)"
sha=$(git -C "$d" rev-parse HEAD)
git -C "$d" push -q -f "$url" itch
rm -rf "$d"
repo=$(sed -E 's#.*github\.com[:/]##; s#\.git$##' <<<"$url")
echo "推上去了，GitHub 正在往 itch.io 传：https://github.com/$repo/actions/workflows/itch.yml"
command -v gh >/dev/null || exit 0
ask() { gh api "repos/$repo/actions/$1" --jq "$2" 2>/dev/null || true; }
for _ in $(seq 18); do
  sleep 5
  read -r id state end <<<"$(ask "runs?branch=itch&per_page=5" ".workflow_runs[] | select(.head_sha == \"$sha\") | \"\(.id) \(.status) \(.conclusion)\"")"
  [ "$state" = completed ] && break
done
if [ "$state" != completed ]; then
  echo "还没传完，过会儿去上面那个网址看"
elif [ "$end" != success ]; then
  echo "没传成（$end），去上面那个网址看是哪一步"
  exit 1
elif [ "$(ask "runs/$id/jobs" '.jobs[0].steps[] | select(.name == "Upload") | .conclusion')" = skipped ]; then
  echo "密钥还没存，这回没有传。存哪儿写在 submission/web/itch/README.md"
else
  echo "itch.io 上已经是 $v 了"
fi
