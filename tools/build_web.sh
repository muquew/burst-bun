#!/bin/bash
# 打网页包：结果在 build/site，整个文件夹就是能上线的站点
set -eo pipefail
cd "$(dirname "$0")/.."
mkdir -p build/web build/site
touch build/.gdignore # 别让 Godot 把打包结果又当素材导入
python3 tools/subset.py
godot --headless --path . --import >/dev/null 2>&1
godot --headless --path . --export-release Web build/web/index.html 2>&1 | grep -E "ERROR|rror:" || true
python3 tools/tune_web.py build/web
python3 tools/split_pack.py build/web
cp build/web/{index.html,index.js,index.wasm,index.audio.worklet.js,index.audio.position.worklet.js} build/site/
base64 -w 0 build/web/base.pck >build/site/base.txt
base64 -w 0 build/web/code.pck >build/site/pack.txt
base64 -w 0 build/web/more.pck >build/site/more.txt
python3 -c "from PIL import Image; Image.open('assets/icon/icon.png').resize((192, 192), Image.LANCZOS).save('build/site/icon.png', optimize=True)"
ls -la build/site
