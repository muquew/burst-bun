#!/bin/bash
# 把 build/site 发布到网上：先跑 tools/build_web.sh，再跑这个
# itch.io 那份接着传，见 tools/publish_itch.sh。这回不想动它就 ITCH=0 tools/publish_web.sh
# 推到 gh-pages 分支，Cloudflare Pages（bun.muquew.com）和 GitHub Pages 看到了都会自己更新
# gh-pages 分支只放打包结果，每次整个换掉，不留历史，免得仓库越来越大
set -e
cd "$(dirname "$0")/.."
test -f build/site/index.wasm
# 每发布一次都要换版本号：玩家报上来的版本号，得说得清是哪一份
v=$(sed -n 's/^config\/version="\(.*\)"/\1/p' project.godot)
git fetch -q origin gh-pages
used=$(git log -1 --format=%s FETCH_HEAD)
if git fetch -q --depth 1 origin builds 2>/dev/null; then # 发过又退回去的，号也不能再用
  used+=" $(git log -1 --format=%s FETCH_HEAD) "
fi
if grep -qF " $v " <<<"$used"; then
  echo "$v 已经发过了。先改 project.godot 里的 config/version 和 config/date，写好更新记录，再打包发布"
  exit 1
fi
url=$(git remote get-url origin)
d=$(mktemp -d)
cp -r build/site/. "$d"
touch "$d/.nojekyll"
python3 tools/pages_site.py "$d"
git -C "$d" init -q -b gh-pages
git -C "$d" add -A
git -C "$d" -c user.name="$(git config user.name)" -c user.email="$(git config user.email)" commit -q -m "网页版 $v $(git rev-parse --short HEAD)"
git -C "$d" push -f "$url" gh-pages
python3 tools/portal.py >/dev/null
tools/keep_build.sh "$d" build/portal/itch
rm -rf "$d"
[ "$ITCH" = 0 ] || tools/publish_itch.sh
# 说明文档里的图是拍下来的，不会自己跟着变
n=$(git log --format=%h "$(git log -1 --format=%h -- docs/images)..HEAD" -- scripts/stage scripts/pages shaders assets/art | wc -l)
[ "$n" = 0 ] || echo "仓库首页的图拍完以后，画面又改过 $n 回。看一眼旧没旧，旧了就重拍：tools/docs_images.sh 和 tools/docs_loops.sh"
