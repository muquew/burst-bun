#!/bin/bash
# 跑全部自动测试（不含浏览器，那个在 tests/web/run.sh）。有一条没过，就以 1 退出
# 机器慢可以 LIMIT=200，每个场景最多跑这么多秒
# FPS=144 SWAP=1 换个帧率、中英文对调再跑一遍：哪条测试或者哪段游戏写死了 60 帧、写死了语言，一换就露馅
cd "$(dirname "$0")/.."
[ -d .godot ] || godot --headless --path . --import >/dev/null 2>&1
code=0
out=$(mktemp -d)
tools/format.sh --check || code=1
python3 tools/check_text.py || code=1
python3 tools/check_docs.py || code=1
if command -v node >/dev/null; then
  node --test server/rooms.test.js >/dev/null && echo "没问题：牵线的规矩" || {
    echo "没过 server/rooms.test.js"
    code=1
  }
fi
play() { # 名字 语言 场景 参数…
  local n=$1 l=$2 t=$SECONDS
  [ -z "$SWAP" ] || l=$([ "$l" = zh ] && echo en || echo zh)
  shift 2
  BUN_LANG=$l timeout "${LIMIT:-75}" godot --headless --fixed-fps "${FPS:-60}" --path . -s tests/play.gd -- "$@" >"$out/$n" 2>&1
  local r=$?
  # 脚本报错时 Godot 不一定以 1 退出，所以再从输出里找一遍
  if [ $r != 0 ] || grep -q "没过\|SCRIPT ERROR\|卡住\|打不完" "$out/$n"; then
    echo "没过 $n（$l）"
    grep "没过\|SCRIPT ERROR\|卡住\|打不完" "$out/$n" | head -8
    return 1
  fi
  echo "过   $n（$l） $((SECONDS - t)) 秒"
}
export -f play
export out FPS LIMIT SWAP
# 四个名额轮流占，费时的先上。机器核多可以 JOBS=8
printf '%s\n' "abuse zh abuse" "text zh text" "street zh street .5 0 1" "learn en learn" "feats en feats" "fury zh fury" "versus zh versus" "games zh games" "run en run .5 1 0 3" "nav en nav" "hands zh hands" "cut zh cut" "net zh net" "wake zh wake" "pair zh pair" "save zh save" "secret zh secret" "gold zh gold" "rules zh rules" "hints zh hints" "learn_key zh learn key" "learn_pad en learn pad" | xargs -P "${JOBS:-4}" -I{} bash -c 'play {}' || code=1
rm -rf "$out"
[ $code = 0 ] && echo "全过" || echo "有没过的"
exit $code
