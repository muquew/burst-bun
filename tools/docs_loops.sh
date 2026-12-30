#!/bin/bash
# 重做仓库首页那些会动的图：八种炮各一张卡（docs/images/*/shots），中英文各一段主演示（docs/images/*/demo.webp）。改了画面或炮就跑一次
# 要 xvfb、ffmpeg，还有装了 numpy 和 pillow 的 python（写在 PY 里）。没有显卡的四核电脑约八分钟
#   tools/docs_loops.sh [shots] [demo]    不写就都做
set -e
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
film() { # 语言 尺寸 目录 镜头…
  local l=$1 size=$2 to=$tmp/$3
  shift 3
  mkdir -p "$to"
  printf '%s\n' "$@" | xargs -P "$(nproc)" -I{} sh -c "BUN_LANG=$l xvfb-run -a -s '-screen 0 2000x2000x24' \
		godot --rendering-driver opengl3 --audio-driver Dummy --fixed-fps 60 --path . \
		-s tools/film.gd -- $to $size {} >/dev/null 2>&1"
}
for what in ${@:-shots demo}; do
  if [ "$what" = shots ]; then
    film en 480x320 shots plain curl soup triple ding seed snow lob
    ${PY:-python3} tools/docs_cards.py shots "$tmp/shots"
  else
    for l in zh en; do
      # 剪的时候要全部镜头，动图只用其中几段
      film $l 960x540 $l fire burst curl soup ding snow lob catch ult2 rage2 rage5 chain last
      ${PY:-python3} tools/trailer.py "$tmp/$l" submission/web/crazygames/cover-landscape.png "$tmp/$l.mp4" docs/images/$l/demo.webp
    done
  fi
done
ls -la docs/images/*/shots docs/images/*/demo.webp
