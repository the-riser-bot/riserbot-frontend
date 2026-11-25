#!/usr/bin/env bash
# 一次性設定 Pi 上的 UI 建置環境：用 ssh 安裝編譯器、Qt 6 開發套件、gdbserver，並檢查 eglfs 需要的群組。
# Usage: scripts/setup-pi.sh        PI_HOST (default riserbot.local; prompted when unset)  PI_USER (default pi)
# 流程：
#   取得 host/user -> ssh 連線測試 -> apt 安裝開發套件 -> 檢查 video/render/input 群組 -> 印出下一步
set -euo pipefail
ask() { # ask <var> <prompt> <default>
  local v="${!1:-}"
  if [ -z "$v" ]; then
    if [ -t 0 ]; then read -r -p "$2 [$3]: " v; fi
    v="${v:-$3}"
  fi
  printf -v "$1" '%s' "$v"
}
ask PI_HOST "Pi host/IP" riserbot.local; ask PI_USER "Pi user" pi
target="$PI_USER@$PI_HOST"

# 套件名稱依 Debian 13 trixie（Qt 6.8）；執行環境套件已在開發映像內，這裡只補編譯用的
pkgs="build-essential cmake ninja-build qt6-base-dev qt6-base-dev-tools qt6-declarative-dev qt6-declarative-dev-tools qt6-tools-dev qt6-tools-dev-tools qt6-l10n-tools gdbserver rsync"

ssh "$target" true || { echo "ssh to $target failed" >&2; exit 1; }
ssh -t "$target" "sudo apt-get update && sudo apt-get install -y $pkgs"

# eglfs 直接開 /dev/dri 與 /dev/input，使用者要在這些群組內（改完群組需重新登入 ssh）
missing=$(ssh "$target" 'for g in video render input; do id -nG | tr " " "\n" | grep -qx $g || printf "%s " $g; done')
if [ -n "$missing" ]; then
  echo "user $PI_USER is not in: $missing"
  echo "fix: ssh -t $target 'sudo usermod -aG ${missing// /,} $PI_USER'  then log in again"
fi

ssh "$target" 'cmake --version | head -1; qmake6 -query QT_VERSION 2>/dev/null || ls /usr/lib/aarch64-linux-gnu/cmake | grep -m1 Qt6Quick'
echo "next: PI_HOST=$PI_HOST scripts/deploy.sh --run"
