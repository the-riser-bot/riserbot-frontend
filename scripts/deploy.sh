#!/usr/bin/env bash
# 把 UI 原始碼同步到 Pi、在 Pi 上建置，並可直接執行或交給 gdbserver 除錯。（Slint 版；尚未在實機驗證）
# Usage: scripts/deploy.sh [--no-build] [--run | --debug] [-- app args]
#   --run:   在 Pi 上用 Slint 的 linuxkms 後端全螢幕啟動 riserbot-frontend（預設連 /tmp/frontend.sock，即後端 deploy.sh --debug/--run 的 socket）
#   --debug: 在 Pi 啟動 gdbserver（port GDB_PORT，預設 2345），把帶符號的執行檔 rsync 回 PC，等 VS Code「Pi: riserbot-frontend」(F5)
#   PI_HOST (default riserbot.local)  PI_USER (default pi)  PI_DIR (default riserbot-frontend，位於 ~ 下)
#   SLINT_DIR: Pi 上預編的 Slint SDK 路徑（aarch64）；不給就在 Pi 上從原始碼編 Slint（要 Rust，第一次很久）
#   BUILD_TYPE (default Debug)  UI_BACKEND (default socket=/tmp/frontend.sock)  UI_ENV（額外環境變數）
# 前置：先跑一次 riserbot-device 的 setup-pi.sh；本 repo 的 submodule 要先抓好（git submodule update --init）。
# 流程（任一步失敗就停止；執行時每步會印 ==> [n/4]）：
#   1/4 建立 Pi 上的目錄 -> 2/4 rsync 原始碼 -> 3/4 Pi 上 cmake/ninja 建置（linuxkms + software renderer）
#   -> 4/4 --run：啟動；--debug：gdbserver；都沒給：只部署
#   --no-build 會跳過 2、3 步（並印出 Skipped）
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
ask PI_HOST "Pi host/IP" riserbot.local; ask PI_USER "Pi user" pi
target="$PI_USER@$PI_HOST"; dir="${PI_DIR:-riserbot-frontend}"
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
env="SLINT_BACKEND=linuxkms ${UI_ENV:-}"
exe="~/$dir/build/linux/riserbot-frontend"
args="--backend $backend ${app_args[*]:-}"

step() { echo "==> [$1/4] $2"; }
step 1 "Preparing ~/$dir on the Pi"
ssh "$target" "mkdir -p ~/$dir"
if [ $build = 1 ]; then
  step 2 "Syncing sources to the Pi"
  # external/ 是 submodule，要一起傳；git 資料與 .claude 在 Pi 上用不到
  rsync -a --delete --exclude build/ --exclude .git --exclude .claude "$src/" "$target:$dir/"
  step 3 "Building on the Pi"
  ssh -t "$target" "cd ~/$dir && cmake -S . -B build/linux -G Ninja -DCMAKE_BUILD_TYPE=$type -DCMAKE_CXX_FLAGS=-g \
      -DSLINT_FEATURE_BACKEND_LINUXKMS=ON -DSLINT_FEATURE_RENDERER_SOFTWARE=ON \${SLINT_DIR:+-DCMAKE_PREFIX_PATH=\$SLINT_DIR} && cmake --build build/linux --target riserbot-frontend"
else
  step 2 "Skipped sync (--no-build)"; step 3 "Skipped build (--no-build)"
fi

if [ $run = 1 ]; then
  step 4 "Running riserbot-frontend on the Pi"
  ssh -t "$target" "cd ~/$dir && $env $exe $args"
elif [ $debug = 1 ]; then
  step 4 "Starting gdbserver on the Pi"
  mkdir -p "$src/build/pi"
  rsync -av "$target:$dir/build/linux/riserbot-frontend" "$src/build/pi/"
  echo "gdbserver on $PI_HOST:$port - press F5 in VS Code (Pi: riserbot-frontend). Ctrl+C to stop."
  ssh -t "$target" "command -v gdbserver >/dev/null || { echo 'Pi: run setup-pi.sh from riserbot-device' >&2; exit 1; }; cd ~/$dir && $env gdbserver :$port $exe $args"
else
  step 4 "Done (deployed only; add --run or --debug to start)"
fi
