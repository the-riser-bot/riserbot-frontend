#!/usr/bin/env bash
# Build and run riserbot-frontend on Linux (Qt 6 + CMake + Ninja).
# Usage: scripts/dev.sh [-n|--no-run] [-c|--clean] [-- app args, e.g. --lang en --page 1]
# Socket backend: run  build/linux/<path>/fake-riserbotd --name /tmp/riserbot-test.sock  in another
# terminal, then  scripts/dev.sh -- --backend socket=/tmp/riserbot-test.sock
# 流程（執行時每步會印 ==> [n/3]）：
#   [-c 先刪 build/linux] -> 1/3 cmake 設定 -> 2/3 ninja 建置 -> 3/3 啟動 app（-n 則只印 Done）
set -euo pipefail
src="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
build="$src/build/linux"
run=1
step() { echo "==> [$1/3] $2"; }
while [[ $# -gt 0 ]]; do
  case "$1" in
    -n|--no-run) run=0; shift ;;
    -c|--clean)  echo "==> cleaning $build"; rm -rf "$build"; shift ;;
    --)          shift; break ;;
    *)           break ;;        # 其餘一律交給 app
  esac
done
# Qt 不在系統路徑時，先 export CMAKE_PREFIX_PATH=/path/to/Qt/6.8.3/gcc_64
step 1 "Configuring (cmake)"
cmake -S "$src" -B "$build" -G Ninja -DCMAKE_BUILD_TYPE=Debug \
      -DRISERBOT_BUILD_FAKE=ON -DRISERBOT_BUILD_TESTS=ON
step 2 "Building (ninja)"
cmake --build "$build"
if (( run )); then step 3 "Running riserbot-frontend"; exec "$build/riserbot-frontend" "$@"; fi
step 3 "Done (built only, -n)"
