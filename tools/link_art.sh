#!/bin/bash
# 联机测试页（server/page）用的图和字体：街景、标题字、八个点心的三种表情，都从游戏里导出来，画风才一样。改了画或者 text.js 里的字就重跑一次
#   tools/link_art.sh         全部
#   tools/link_art.sh font    只重做字体
set -eo pipefail
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
one() {
  mkdir -p "$tmp/$1"
  BUN_LANG=$1 timeout 80 xvfb-run -a -s "-screen 0 1700x1700x24" godot --rendering-driver opengl3 --audio-driver Dummy --fixed-fps 60 --path . -s tools/capture.gd -- link "$tmp/$1" "$2" >/dev/null 2>&1 || true
}
if [ "$1" != font ]; then
  one zh 1600x900 &
  one en 1600x900 &
  wait
  one zh 820x1500 &
  one en 820x1500 &
  wait
fi
python3 tools/link_art.py "$tmp" "$1"
