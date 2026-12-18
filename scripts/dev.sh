#!/usr/bin/env bash
# Build and run riserbot-frontend on Linux (C++ + Slint + CMake + Ninja), mock backend by default.
# Usage: scripts/dev.sh [-n|--no-run] [-c|--clean] [-- app args, e.g. --lang zh_TW --screen weather]
# Slint SDK: export SLINT_DIR=/path/to/slint-sdk (a prebuilt 1.18.x package); without it Slint is built from source (needs Rust).
# Socket backend: scripts/dev.sh -- --backend socket=/run/riserbot/frontend.sock   (needs riserbotd from riserbot-backend)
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
step 1 "Configuring (cmake)"
cmake -S "$src" -B "$build" -G Ninja -DCMAKE_BUILD_TYPE=Release ${SLINT_DIR:+-DCMAKE_PREFIX_PATH="$SLINT_DIR"}
step 2 "Building (ninja)"
cmake --build "$build"
if (( run )); then step 3 "Running riserbot-frontend"; exec "$build/riserbot-frontend" "$@"; fi
step 3 "Done (built only, -n)"
