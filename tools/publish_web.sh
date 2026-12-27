#!/bin/bash
# 把 build/site 发布到网上：先跑 tools/build_web.sh，再跑这个
# 推到 gh-pages 分支，Cloudflare Pages（bun.muquew.com）和 GitHub Pages 看到了都会自己更新
# gh-pages 分支只放打包结果，每次整个换掉，不留历史，免得仓库越来越大
set -e
cd "$(dirname "$0")/.."
test -f build/site/index.wasm
url=$(git remote get-url origin)
d=$(mktemp -d)
cp -r build/site/. "$d"
touch "$d/.nojekyll"
python3 tools/pages_site.py "$d"
git -C "$d" init -q -b gh-pages
git -C "$d" add -A
git -C "$d" -c user.name="$(git config user.name)" -c user.email="$(git config user.email)" commit -q -m "网页版 $(git rev-parse --short HEAD)"
git -C "$d" push -f "$url" gh-pages
rm -rf "$d"
