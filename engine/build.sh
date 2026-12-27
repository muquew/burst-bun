#!/bin/bash
# 编一个瘦身的网页版引擎：只留《撑爆》用得到的部分，下载量比官方的小四成多，脚本也快一点。
# 用法：engine/build.sh [放源码的目录]。四核电脑编译约五分钟，第一次还要下载源码和编译工具。结果写到 engine/web_release.zip，tools/build_web.sh 会自动用它。
# 什么时候要重编：换 Godot 版本，或者游戏里用上了 profile.json 里关掉的类（网页版会报“找不到这个类”，编辑器里不会）。
set -e
here=$(cd "$(dirname "$0")" && pwd)
W=${1:-$here/../build/engine}
mkdir -p "$W"
cd "$W"
pip3 show scons zstandard >/dev/null 2>&1 || pip3 install scons zstandard
if [ ! -d src ]; then
  curl -L https://github.com/godotengine/godot/archive/refs/tags/4.8-stable.tar.gz | tar xz
  mv godot-4.8-stable src
fi
# direct：直接往屏幕上画时，引擎会把画面画倒，剪裁的框也不对。main.gd 里开了直接画，所以要补上
# members：脚本读写别的对象身上的变量，引擎每次都要查两遍表。记住上回查到的位置，对局里每帧能省一成左右
# start：开机时少编一大半用不着的着色器，也不去解那张大图标，开门快大半秒
# letters：页面上每冒出一个新字，引擎就把整张字表重传一遍显卡，一页字要传上百遍。攒到画之前一次传完
for k in direct members start letters; do
  if patch -d src -p1 -R --dry-run -sf <"$here/$k.patch" >/dev/null; then continue; fi # 打过了
  patch -d src -p1 -N <"$here/$k.patch"
done
if [ ! -d emsdk ]; then git clone --depth 1 https://github.com/emscripten-core/emsdk.git; fi
if [ ! -f emsdk/.emscripten ]; then
  emsdk/emsdk install 6.0.12
  emsdk/emsdk activate 6.0.12
fi
source emsdk/emsdk_env.sh
cd src
export GODOT_VERSION_STATUS=stable
scons platform=web target=template_release production=yes threads=no optimize=speed scu_build=yes \
  disable_3d=yes disable_advanced_gui=yes disable_physics_2d=yes disable_physics_3d=yes disable_navigation_2d=yes disable_navigation_3d=yes disable_xr=yes \
  modules_enabled_by_default=no module_gdscript_enabled=yes module_text_server_fb_enabled=yes module_freetype_enabled=yes module_ogg_enabled=yes module_vorbis_enabled=yes module_webp_enabled=yes \
  build_profile="$here/profile.json" brotli=no minizip=no accesskit=no -j"$(nproc)"
cp bin/godot.web.template_release.wasm32.nothreads.zip "$here/web_release.zip"
ls -la "$here/web_release.zip"
