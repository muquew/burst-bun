#!/bin/bash
# 打 Windows 和安卓包，不写就两样都打；play 是给 Google Play 的 AAB：tools/build_apps.sh [apps|play]
# play 要 Godot 的安卓构建模板（导出模板里的 android_source.zip）和安卓 SDK，头一回会下一堆东西，约五分钟
# 安卓要先设好签名：
#   export GODOT_ANDROID_KEYSTORE_RELEASE_PATH=钥匙文件 GODOT_ANDROID_KEYSTORE_RELEASE_USER=burstbun GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD=密码
# 版本号只在 project.godot 里改。安卓还要一个只增不减的整数，照版本号算：1.3.0 就是 10300
set -e
cd "$(dirname "$0")/.."
mkdir -p build/win build/android
touch build/.gdignore
code=$(sed -n 's/^config\/version="\([0-9]*\)\.\([0-9]*\)\.\([0-9]*\)"/\1 \2 \3/p' project.godot | awk '{print $1 * 10000 + $2 * 100 + $3}')
test -n "$code"
keep=$(mktemp)
cp export_presets.cfg "$keep"
trap 'cp "$keep" export_presets.cfg; rm -rf "$keep" android' EXIT # 只在打包时填进去，打完还原。android 是临时展开的构建模板
sed -i "s/^version\/code=.*/version\/code=$code/" export_presets.cfg
godot --headless --path . --import >/dev/null 2>&1
if [ "${1:-apps}" = play ]; then
  sed -i "s/^gradle_build\/use_gradle_build=.*/gradle_build\/use_gradle_build=true/;s/^gradle_build\/export_format=.*/gradle_build\/export_format=1/" export_presets.cfg
  out=build/android/burst-bun.aab
  rm -f $out
  godot --headless --path . --install-android-build-template --export-release Android $out 2>&1 | grep -E "ERROR|rror:|FAIL" | grep -v "shutdown_adb" || true
  ls -la $out
  exit
fi
godot --headless --path . --export-release Windows build/win/burst-bun.exe 2>&1 | grep -E "ERROR|rror:|WARN" || true
godot --headless --path . --export-release Android build/android/burst-bun.apk 2>&1 | grep -E "ERROR|rror:|WARN" || true
(cd build/win && python3 -c "import zipfile; z=zipfile.ZipFile('burst-bun-windows.zip','w',zipfile.ZIP_DEFLATED,compresslevel=9); z.write('burst-bun.exe'); [z.write('../../' + p, 'licenses/' + p.split('/')[-1]) for p in ['LICENSE', 'engine/GODOT_LICENSE.txt', 'engine/GODOT_COPYRIGHT.txt', 'assets/fonts/OFL-kuaile.txt', 'assets/fonts/OFL-lilita.txt']]")
ls -la build/win build/android
