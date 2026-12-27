#!/bin/bash
# 打 Windows 和安卓包。安卓要先设好签名：
#   export GODOT_ANDROID_KEYSTORE_RELEASE_PATH=钥匙文件 GODOT_ANDROID_KEYSTORE_RELEASE_USER=burstbun GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD=密码
# 每次发新版，把 export_presets.cfg 里的 version/code 加一，不然手机上装不了更新
set -e
cd "$(dirname "$0")/.."
mkdir -p build/win build/android
touch build/.gdignore
godot --headless --path . --import >/dev/null 2>&1
godot --headless --path . --export-release Windows build/win/burst-bun.exe 2>&1 | grep -E "ERROR|rror:|WARN" || true
godot --headless --path . --export-release Android build/android/burst-bun.apk 2>&1 | grep -E "ERROR|rror:|WARN" || true
(cd build/win && python3 -c "import zipfile; z=zipfile.ZipFile('burst-bun-windows.zip','w',zipfile.ZIP_DEFLATED,compresslevel=9); z.write('burst-bun.exe'); [z.write('../../' + p, 'licenses/' + p.split('/')[-1]) for p in ['LICENSE', 'engine/GODOT_LICENSE.txt', 'engine/GODOT_COPYRIGHT.txt', 'assets/fonts/OFL-kuaile.txt', 'assets/fonts/OFL-lilita.txt']]")
ls -la build/win build/android
