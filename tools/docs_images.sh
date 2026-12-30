#!/bin/bash
# 重拍仓库首页那四张玩法卡片，中英文各一套，放进 docs/images；英文的另拍两张大的，给 itch.io 当截图（另外四张由 trailer.sh 出）
# 改了界面或文案就跑一次，要 xvfb 和 Pillow。会动的图见 docs_loops.sh，横幅和按钮见 art/readme.py
#   tools/docs_images.sh [语言]
set -e
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
shot() { # 语言 尺寸 场景 参数…
  local l=$1 size=$2 s=$3
  shift 3
  mkdir -p "$tmp/$l"
  BUN_LANG=$l timeout 110 xvfb-run -a -s "-screen 0 2000x1200x24" godot --rendering-driver opengl3 --audio-driver Dummy --fixed-fps 60 --path . -s tools/capture.gd -- "$s" "$tmp/$l" "$size" "$@" >/dev/null 2>&1 || true
}
export -f shot
export tmp
for l in ${1:-zh en}; do
  echo "$l 1600x900 modes"
  [ "$l" = en ] && printf '%s\n' "en 1920x1080 cover" "en 1920x1080 ult 3"
done | xargs -P 4 -I{} bash -c 'shot {}'
# 滚锅连拍了六张，第五张正好打中
python3 tools/docs_cards.py modes "$tmp" ${1:-zh en}
python3 - "$tmp" ${1:-zh en} <<'PY'
import glob, sys
from PIL import Image
tmp, *langs = sys.argv[1:]


def save(name, to, size, quality):
    got = sorted(glob.glob(f'{tmp}/{name}'))
    if not got:
        return print('没拍到', to)
    Image.open(got[0]).convert('RGB').resize(size, Image.LANCZOS).save(to, quality=quality)


if 'en' in langs:  # 名字前面是次序
    save('en/ult_*_3_b*.png', 'submission/web/itch/screenshots/5-ult.jpg', (1920, 1080), 92)
    save('en/cover_market.png', 'submission/web/itch/screenshots/6-market.jpg', (1920, 1080), 92)
PY
ls -la docs/images/*/*.webp
