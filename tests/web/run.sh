#!/bin/bash
# 打一份带探头的网页包，在真浏览器里把手机、电脑、两种语言的流程都走一遍。要先装好 playwright
#   tests/web/run.sh           全部
#   tests/web/run.sh lang en   只跑一个流程：流程名 [语言] [宽] [高]
#   tests/web/run.sh net play    只看联机：play、type、shut、door、nap、lost [语言]
#   tests/web/run.sh update      只看发新版时下了什么、存对没有
#   tests/web/run.sh portal itch phone   只看平台版：哪一家 pc 还是 phone [语言]
set -e
export LC_ALL=C.UTF-8 # 不然浏览器不认中文文件名
cd "$(dirname "$0")/../.."
repo=$PWD
box=$PWD/build/web_test
rm -rf "$box"
mkdir -p "$box" build
touch build/.gdignore
git ls-files -co --exclude-standard | while read -r f; do [ -f "$f" ] && printf '%s\n' "$f"; done | tar cf - -T - | tar xf - -C "$box"
[ -d .godot ] && cp -r .godot "$box/"
python3 tests/web/probe.py "$box"
bash "$box/tools/build_web.sh" >/dev/null
python3 "$box/tools/portal.py" >/dev/null
site=$box/build/site
run() { NODE_PATH=${NODE_PATH:-$(npm root -g)} timeout 110 node "$repo/tests/web/flow.js" "$site" "$@"; }
# 联机：哪一段 语言
net() { NODE_PATH=${NODE_PATH:-$(npm root -g)} timeout 110 node "$repo/tests/web/online.js" "$site" "$@"; }
# 平台版：哪一家 电脑还是手机 [语言]
port() { NODE_PATH=${NODE_PATH:-$(npm root -g)} timeout 110 node "$repo/tests/web/portal.js" "$box/build/portal/$1" $([ "$1" = itch ] && echo itch || echo crazy) "${@:2}"; }
# 发新版：没变的不重下
new() { NODE_PATH=${NODE_PATH:-$(npm root -g)} timeout 110 node "$repo/tests/web/update.js" "$site"; }
if [ "$1" = update ]; then
  new
  exit
fi
if [ "$1" = portal ]; then
  port "${2:-crazygames}" "${3:-pc}" "${4:-en}"
  exit
fi
if [ "$1" = net ]; then
  net "${2:-play}" "${3:-zh}"
  exit
fi
if [ -n "$1" ]; then
  run "${3:-390}" "${4:-844}" "$1" "${2:-zh}" "${5:-old}"
  exit
fi
code=0
again=()
# 没过的先记下，等机器空了再单独跑一遍：几个一起跑，偶尔会把慢当成错。两遍都不过才算没过
hold() { # 跑什么，在后台跑的号
  wait "$2" && return
  echo "待定 $1"
  again+=("$1")
}
wave() {
  local ids=() names=()
  while [ $# -gt 0 ]; do
    run $1 &
    ids+=($!)
    names+=("run $1")
    shift
  done
  for i in "${!ids[@]}"; do hold "${names[$i]}" "${ids[$i]}"; done
}
# 一波四个：开多了机器忙不过来，会把慢当成错
wave "390 844 first zh" "844 390 solo en old" "390 844 duo en old" "1280 720 pc zh old"
wave "390 844 lang zh old" "1280 720 pcduo en old" "390 844 pages en old,all" "390 844 move en old"
wave "844 390 lang en old" "844 390 spar zh old" "390 844 solo zh old,swap" "1280 720 pcfull en old" "390 844 pic zh old"
wave "390 844 keep zh old" "844 390 keep en old" "390 844 two zh old" "844 390 two en old"
wave "390 844 rough zh old" "844 390 rough en old" "390 844 games zh old" "1280 720 pcpause zh old"
wave "390 844 turn zh old" "844 390 turn en old" "390 844 thumb en old" "844 390 thumb zh old"
wave "390 664 auto zh old" "360 640 duo zh old" "390 844 late zh old" "844 390 late en old"
wave "390 844 trip zh old" "844 390 trip en old"
wave "390 844 tuck zh old" "844 390 tuck en old" "390 844 tuck en old,swap" "1280 720 pctuck zh old"
wave "390 844 stick zh old" "844 390 stick en old,swap" "390 844 stick en old,swap" "844 390 stick zh old"
wave "390 844 cook zh old" "1280 720 pccook en old" "390 844 keys en old" "844 390 keys zh old"
wave "390 844 nofull zh old" "844 390 nofull en old" "1280 720 pctab zh old" "1280 720 pctab en old"
ids=()
names=()
page() { NODE_PATH=${NODE_PATH:-$(npm root -g)} timeout 110 node tests/web/link.js; }
page || again+=(page)
new || again+=(new)
for a in "play zh" "type en" "shut zh" "door zh" "nap zh" "lost en"; do net $a || again+=("net $a"); done
for a in "itch pc en" "itch phone zh" "crazygames pc zh" "crazygames phone en"; do
  port $a &
  ids+=($!)
  names+=("port $a")
done
for i in "${!ids[@]}"; do hold "${names[$i]}" "${ids[$i]}"; done
for a in "${again[@]}"; do
  echo "再来一遍 $a"
  $a || {
    echo "两遍都没过 $a"
    code=1
  }
done
[ $code = 0 ] && echo "网页全过" || echo "网页有没过的"
exit $code
