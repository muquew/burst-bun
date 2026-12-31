#!/bin/bash
# Google Play 的手机截图，中英文各六张，出在 submission/app/google-play/<语言>/screenshots：tools/play_images.sh [语言]
# 英文的第一到第四张和 itch.io 的一样，直接抄过来（那四张由 trailer.sh 出）。绝活那张重拍，提示写的是手指怎么按
# 要 godot、xvfb-run、ffmpeg，还有装了 numpy 和 pillow 的 python（写在 PY 里）。约三分钟
set -e
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export tmp
go() { # 语言 脚本 参数…
  local l=$1
  shift
  BUN_LANG=$l xvfb-run -a -s '-screen 0 2000x2000x24' godot --rendering-driver opengl3 \
    --audio-driver Dummy --fixed-fps 60 --path . -s "$@" >/dev/null 2>&1 || true
}
export -f go
for l in ${1:-zh en}; do
  mkdir -p "$tmp/$l"
  printf '%s\n' "$l tools/capture.gd -- cover $tmp/$l 1920x1080" \
    "$l tools/capture.gd -- ult $tmp/$l 1920x1080 3 hand"
  [ "$l" = en ] || printf '%s\n' "$l tools/film.gd -- $tmp/$l 1920x1080 "{burst,curl,chain,rage5}
done | xargs -P 4 -I{} bash -c 'go {}'
for l in ${1:-zh en}; do
  to=submission/app/google-play/$l/screenshots
  mkdir -p $to
  if [ "$l" = en ]; then
    cp submission/web/itch/screenshots/[1-4]-*.jpg $to
  else
    ${PY:-python3} tools/trailer.py stills "$tmp/$l" $to
  fi
  ${PY:-python3} - "$tmp/$l" $to <<'PY'
import glob, sys
from PIL import Image

tmp, to = sys.argv[1:]
for name, pic in ("ult_*_3_b*.png", "5-ult"), ("cover_market.png", "6-market"):
    im = Image.open(sorted(glob.glob(f"{tmp}/{name}"))[0]).convert("RGB")
    im.resize((1920, 1080), Image.LANCZOS).save(f"{to}/{pic}.jpg", quality=92)
PY
  ls -la $to
done
