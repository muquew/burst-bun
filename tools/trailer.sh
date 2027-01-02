#!/bin/bash
# 从头录一遍再剪好：tools/trailer.sh [横 竖]，不写就两样都做。片子出在 build/trailer，不进仓库
# 中文版只有横的：BUN_LANG=zh tools/trailer.sh 横，出来的名字多个 -zh
# 要 godot、xvfb-run、ffmpeg，还有装了 numpy 和 pillow 的 python（写在 PY 里）。没有显卡的四核电脑约十分钟
set -e
cd "$(dirname "$0")/.."
out=build/trailer
mkdir -p $out
touch build/.gdignore
shots="fire burst curl soup ding snow lob catch ult2 rage2 rage5 chain last"
for way in ${@:-横 竖}; do
  case $way in
    横) size=1920x1080 cover=landscape ;;
    竖) size=1080x1620 cover=portrait ;;
    *)
      echo "只有横和竖"; exit 1
      ;;
  esac
  face=submission/web/crazygames/cover-$cover.png name=$cover
  if [ "$BUN_LANG" = zh ]; then
    face=submission/video/zh/cover.png name=$cover-zh
  fi
  raw=$out/raw-$name
  rm -rf $raw
  mkdir -p $raw
  printf '%s\n' $shots | xargs -P "$(nproc)" -I{} sh -c "xvfb-run -a -s '-screen 0 2000x2000x24' \
		godot --rendering-driver opengl3 --audio-driver Dummy --fixed-fps 60 --path . \
		-s tools/film.gd -- $raw $size {} 2>&1 | head -c 200000 > $raw/{}.txt"
  ${PY:-python3} tools/trailer.py $raw $face $out/burst-bun-$name.mp4
done
