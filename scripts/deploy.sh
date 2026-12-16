#!/usr/bin/env bash
# 把 UI 原始碼同步到 Pi、在 Pi 上建置，並可直接執行或交給 gdbserver 除錯。
# Usage: scripts/deploy.sh [--no-build] [--cross] [--run | --debug] [-- app args]
#   --cross: 改在 PC 交叉編譯（aarch64），只把執行檔 rsync 到 Pi；需先跑 scripts/sync-sysroot.sh。預設仍是在 Pi 上原生建置
#   --run:   在 Pi 上用 eglfs 啟動 riserbot-frontend（預設連 /tmp/frontend.sock，即後端 deploy.sh --debug/--run 的 socket）
#   --debug: 在 Pi 啟動 gdbserver（port GDB_PORT，預設 2345），把帶符號的執行檔 rsync 回 PC，等 VS Code「Pi: riserbot-frontend」(F5)
#   PI_HOST (default riserbot.local)  PI_USER (default pi)  PI_DIR (default riserbot-frontend，位於 ~ 下)
#   RB_SYSROOT (default ~/sysroot-pi)  RB_HOST_QT（--cross 用的 PC 端 Qt，default ~/Qt/6.8.3/gcc_64，版本最好與 Pi 的 6.8.2 相同）
#   BUILD_TYPE (default Debug)  UI_BACKEND (default socket=/tmp/frontend.sock)  UI_ENV（額外環境變數，例如 QT_QPA_EGLFS_DEBUG=1）
# 前置：先跑一次 riserbot-device 的 setup-pi.sh；本 repo 的 submodule 要先抓好（git submodule update --init）。
# 流程（任一步失敗就停止；執行時每步會印 ==> [n/5]）：
#   ┌───────────────────────┐
#   │ 1/5 建立 Pi 上的目錄      │
#   └───────────┬───────────┘
#       預設（原生）  │      --cross
#         ┌─────────┴─────────┐
#         ▼                   ▼
#   ┌───────────────┐  ┌────────────────────┐
#   │ 2/5 rsync 原始碼 │  │ 2/5 檢查 sysroot 與    │
#   │     到 Pi       │  │     host Qt         │
#   │ 3/5 Pi 上 cmake │  │ 3/5 PC 用 toolchain  │
#   │     /ninja 建置 │  │     交叉編譯          │
#   │ 4/5 （不用複製）  │  │ 4/5 rsync 執行檔與字型 │
#   └───────┬───────┘  └─────────┬──────────┘
#           └─────────┬──────────┘
#                     ▼
#   ┌─────────────────────────────────────────────┐
#   │ 5/5 --run：Pi 用 eglfs 啟動                    │
#   │     --debug：build/pi 放帶符號執行檔，Pi 啟動 gdbserver │
#   │     都沒給：只部署                               │
#   └─────────────────────────────────────────────┘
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
build=1; cross=0; run=0; debug=0; app_args=()
while [ $# -gt 0 ]; do
  case "$1" in
    --no-build) build=0 ;; --cross) cross=1 ;; --run) run=1 ;; --debug) debug=1 ;;
    --) shift; app_args=("$@"); break ;;
    *) echo "unknown: $1" >&2; exit 2 ;;
  esac
  shift
done
backend="${UI_BACKEND:-socket=/tmp/frontend.sock}"
env="QT_QPA_EGLFS_HIDECURSOR=1 QT_QPA_PLATFORM=eglfs ${UI_ENV:-}"
exe="~/$dir/build/riserbot-frontend"
args="--backend $backend ${app_args[*]:-}"

step() { echo "==> [$1/5] $2"; }
step 1 "Preparing ~/$dir on the Pi"
ssh "$target" "mkdir -p ~/$dir/build"
cross_out="$src/build/cross"
if [ $cross = 1 ]; then
  sysroot="${RB_SYSROOT:-$HOME/sysroot-pi}"; host_qt="${RB_HOST_QT:-$HOME/Qt/6.8.3/gcc_64}"
  export RB_SYSROOT="$sysroot"   # the toolchain file's try_compile only sees the env var, not -D
  step 2 "Checking sysroot and host Qt (cross build)"
  [ -d "$sysroot/usr/include" ] || { echo "no sysroot at $sysroot: run scripts/sync-sysroot.sh" >&2; exit 1; }
  [ -d "$host_qt" ] || { echo "no host Qt at $host_qt: set RB_HOST_QT" >&2; exit 1; }
  if [ $build = 1 ]; then
    step 3 "Cross-compiling on the PC"
    command -v clang++ >/dev/null && command -v ld.lld >/dev/null || { echo "missing: sudo apt install clang lld" >&2; exit 1; }
    cmake -S "$src" -B "$cross_out" -G Ninja -DCMAKE_BUILD_TYPE="$type" -DCMAKE_CXX_FLAGS=-g \
          -DCMAKE_TOOLCHAIN_FILE="$src/cmake/aarch64-linux.cmake" -DRB_SYSROOT="$sysroot" \
          -DQT_HOST_PATH="$host_qt" -DQT_HOST_PATH_CMAKE_DIR="$host_qt/lib/cmake"
    cmake --build "$cross_out" --target riserbot-frontend
  else
    step 3 "Skipped build (--no-build)"
  fi
  step 4 "Copying the executable to the Pi"
  file "$cross_out/riserbot-frontend"
  # 字型（含圖示用的 Material Symbols）執行時從 <執行檔目錄>/fonts 載入，交叉編譯的 build 目錄不在 Pi 上，要一併傳
  rsync -av "$cross_out/riserbot-frontend" "$target:$dir/build/"
  rsync -av --delete "$src/fonts/" "$src/external/ui-common/fonts/" "$target:$dir/build/fonts/"
elif [ $build = 1 ]; then
  step 2 "Syncing sources to the Pi"
  # external/ 是 submodule，要一起傳；git 資料與 .claude 在 Pi 上用不到
  rsync -a --delete --exclude build/ --exclude '*.user' --exclude .git --exclude .claude "$src/" "$target:$dir/"
  step 3 "Building on the Pi"
  # Pi 上沒有 .git，commit id 在 PC 上取好傳過去（拿不到就是空字串 -> unknown）
  commit="$(git -C "$src" describe --always --dirty --abbrev=7 --exclude='*' 2>/dev/null || true)"
  ssh -t "$target" "cd ~/$dir && cmake -S . -B build -G Ninja -DCMAKE_BUILD_TYPE=$type -DRISERBOT_COMMIT=$commit -DCMAKE_CXX_FLAGS=-g && cmake --build build --target riserbot-frontend"
  step 4 "Nothing to copy (built on the Pi)"
else
  step 2 "Skipped sync (--no-build)"; step 3 "Skipped build (--no-build)"; step 4 "Nothing to copy"
fi

if [ $run = 1 ]; then
  step 5 "Running riserbot-frontend on the Pi"
  ssh -t "$target" "cd ~/$dir && $env $exe $args"
elif [ $debug = 1 ]; then
  step 5 "Starting gdbserver on the Pi"
  mkdir -p "$src/build/pi"
  if [ $cross = 1 ]; then cp "$cross_out/riserbot-frontend" "$src/build/pi/"
  else rsync -av "$target:$dir/build/riserbot-frontend" "$src/build/pi/"; fi
  echo "gdbserver on $PI_HOST:$port - press F5 in VS Code (Pi: riserbot-frontend). Ctrl+C to stop."
  ssh -t "$target" "command -v gdbserver >/dev/null || { echo 'Pi: run setup-pi.sh from riserbot-device' >&2; exit 1; }; cd ~/$dir && $env gdbserver :$port $exe $args"
fi
if [ $run = 0 ] && [ $debug = 0 ]; then step 5 "Done (deployed only; add --run or --debug to start)"; fi
