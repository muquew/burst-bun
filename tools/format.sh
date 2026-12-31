#!/bin/bash
# 给所有代码排版：tools/format.sh。加 --check 只查不改，有不合规矩的就以 1 退出
# 工具：pip install "gdtoolkit==4.*" ruff shfmt-py，还有 npm 的 prettier。没装的跳过，并说一声
cd "$(dirname "$0")/.."
check=
[ "$1" = --check ] && check=1
code=0
skip=()
run() { # 工具 查的参数 改的参数 文件…
  local tool=$1 look=$2 fix=$3 out
  shift 3
  if ! command -v "$tool" >/dev/null; then
    skip+=("$tool")
  elif [ -z "$check" ]; then
    "$tool" $fix "$@"
  elif ! out=$("$tool" $look "$@" 2>&1); then
    echo "没过 $tool"
    echo "$out" | head -20
    code=1
  fi
}
files() { git ls-files -co --exclude-standard "$@"; }
run gdformat --check "" $(files '*.gd')
run gdlint "" "" $(files '*.gd')
run ruff "format --check" format $(files '*.py')
run ruff check "check --fix" $(files '*.py')
run shfmt "-i 2 -ci -d" "-i 2 -ci -w" $(files '*.sh')
run prettier --check --write $(files '*.js' tools/shell.html tools/privacy.html)
[ ${#skip[@]} = 0 ] || echo "没装 $(printf '%s\n' "${skip[@]}" | sort -u | paste -sd' ')，这几样的格式没查"
[ -n "$check" ] && [ $code = 0 ] && echo "没问题：代码格式"
exit $code
