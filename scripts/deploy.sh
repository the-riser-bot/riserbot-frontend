#!/usr/bin/env bash
# 把 UI 原始碼同步到 Pi、在 Pi 上建置，並可直接執行或交給 gdbserver 除錯。
# Usage: scripts/deploy.sh [--no-build] [--run | --debug] [-- app args]
#   --run:   在 Pi 上用 eglfs 啟動 riserbot-frontend（預設連 /tmp/frontend.sock，即後端 deploy.sh --debug/--run 的 socket）
#   --debug: 在 Pi 啟動 gdbserver（port GDB_PORT，預設 2345），把帶符號的執行檔 rsync 回 PC，等 VS Code「Pi: riserbot-frontend」(F5)
#   PI_HOST (default riserbot.local)  PI_USER (default pi)  PI_DIR (default riserbot-frontend，位於 ~ 下)
#   BUILD_TYPE (default Debug)  UI_BACKEND (default socket=/tmp/frontend.sock)  UI_ENV（額外環境變數，例如 QT_QPA_EGLFS_DEBUG=1）
# 前置：先跑一次 device/scripts/setup-pi.sh。
# 流程：
#   rsync 原始碼(排除 build) -> Pi 上 cmake/ninja 增量建置 -> [--debug: 取回執行檔] -> --run / gdbserver
set -euo pipefail
src="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ask() { # ask <var> <prompt> <default>
  local v="${!1:-}"
  if [ -z "$v" ]; then
    if [ -t 0 ]; then read -r -p "$2 [$3]: " v; fi
    v="${v:-$3}"
  fi
  printf -v "$1" '%s' "$v"
}
ask PI_HOST "Pi host/IP" riserbot.local; ask PI_USER "Pi user" pi; ask PI_DIR "Pi dir (under ~)" riserbot-frontend
target="$PI_USER@$PI_HOST"; dir="$PI_DIR"
type="${BUILD_TYPE:-Debug}"; port="${GDB_PORT:-2345}"
build=1; run=0; debug=0; app_args=()
while [ $# -gt 0 ]; do
  case "$1" in
    --no-build) build=0 ;; --run) run=1 ;; --debug) debug=1 ;;
    --) shift; app_args=("$@"); break ;;
    *) echo "unknown: $1" >&2; exit 2 ;;
  esac
  shift
done
backend="${UI_BACKEND:-socket=/tmp/frontend.sock}"
env="QT_QPA_PLATFORM=eglfs ${UI_ENV:-}"
exe="~/$dir/build/riserbot-frontend"
args="--backend $backend ${app_args[*]:-}"

ssh "$target" "mkdir -p ~/$dir"
if [ $build = 1 ]; then
  rsync -a --delete --exclude build/ --exclude '*.user' "$src/" "$target:$dir/"
  ssh -t "$target" "cd ~/$dir && cmake -S . -B build -G Ninja -DCMAKE_BUILD_TYPE=$type -DCMAKE_CXX_FLAGS=-g && cmake --build build --target riserbot-frontend"
fi

if [ $run = 1 ]; then
  ssh -t "$target" "cd ~/$dir && $env $exe $args"
elif [ $debug = 1 ]; then
  mkdir -p "$src/build/pi"
  rsync -av "$target:$dir/build/riserbot-frontend" "$src/build/pi/"
  echo "gdbserver on $PI_HOST:$port - press F5 in VS Code (Pi: riserbot-frontend). Ctrl+C to stop."
  ssh -t "$target" "command -v gdbserver >/dev/null || { echo 'Pi: run device/scripts/setup-pi.sh' >&2; exit 1; }; cd ~/$dir && $env gdbserver :$port $exe $args"
fi
