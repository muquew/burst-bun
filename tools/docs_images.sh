#!/bin/bash
# 重拍说明文档里的配图，两种语言各六张，放进 docs/images/；英文的另存两张大的，给 itch.io 当截图（另外四张由 trailer.sh 出）。改了界面或文案就跑一次，要 xvfb 和 Pillow
#   tools/docs_images.sh [语言]
set -e
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
size=1920x1080
shot() {
  local l=$1
  shift
  mkdir -p "$tmp/$l"
  BUN_LANG=$l timeout 110 xvfb-run -a -s "-screen 0 2000x1200x24" godot --rendering-driver opengl3 --audio-driver Dummy --fixed-fps 60 --path . -s tools/capture.gd -- "$1" "$tmp/$l" $size "${@:2}" >/dev/null 2>&1 || true
}
export -f shot
export tmp size
for l in ${1:-zh en}; do for s in cover "wall" "ult 3" "boom 5" "chain"; do echo "$l $s"; done; done | xargs -P 4 -I{} bash -c 'shot {}'
python3 - "$tmp" ${1:-zh en} <<'PY'
import sys, os
from PIL import Image
tmp, *langs = sys.argv[1:]
want = {'title': 'cover_title', 'market': 'cover_market', 'ult': 'ult_1920x1080_3_b', 'wave': 'chain_1920x1080', 'feats': 'wall_1920x1080_1', 'boom': 'boom_1920x1080_5c'}
store = {'ult': '5-ult', 'market': '6-market'}  # 上架用的，名字前面是次序
for l in langs:
    os.makedirs(f'docs/images/{l}', exist_ok=True)
    for to, name in want.items():
        got = [f for f in os.listdir(f'{tmp}/{l}') if f.startswith(name)]
        if not got:
            print('没拍到', l, to)
            continue
        im = Image.open(f'{tmp}/{l}/{sorted(got)[0]}').convert('RGB')
        im.resize((1280, 720), Image.LANCZOS).save(f'docs/images/{l}/{to}.jpg', quality=86)
        if l == 'en' and to in store:
            os.makedirs('submission/web/itch/screenshots', exist_ok=True)
            im.save(f'submission/web/itch/screenshots/{store[to]}.jpg', quality=92)
PY
rm -rf "$tmp"
ls -la docs/images/*
