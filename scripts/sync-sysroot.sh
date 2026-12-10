#!/usr/bin/env bash
# 從 Pi 把 Qt 與系統的標頭、函式庫複製到 PC，供 deploy.sh --cross 交叉編譯使用。
# Usage: scripts/sync-sysroot.sh        PI_HOST (default riserbot.local)  PI_USER (default pi)  RB_SYSROOT (default ~/sysroot-pi)
# 前置：Pi 已跑過 riserbot-backend 的 scripts/setup-pi.sh（Qt dev 套件）；PC 已裝 clang、lld。
# Pi 的 Qt 或 dev 套件更新後要重跑一次。
# 流程（任一步失敗就停止）：
#   ┌───────────────────────┐  連不上   ┌──────────────┐
#   │ 1. ssh 連線測試          ├─────────▶│ 印出錯誤後結束   │
#   └───────────┬───────────┘          └──────────────┘
#               ▼
#   ┌───────────────────────┐
#   │ 2. rsync /usr/include   │（排除 python、firmware、modules、systemd）
#   │    與 /usr/lib 到 sysroot │
#   └───────────┬───────────┘
#               ▼
#   ┌───────────────────────┐
#   │ 3. 建立 /lib -> usr/lib  │（Pi OS 是 merged-usr）
#   └───────────┬───────────┘
#               ▼
#   ┌───────────────────────┐
#   │ 4. 絕對 symlink 改相對    │（編譯器才不會跑到 PC 自己的 /usr）
#   └───────────┬───────────┘
#               ▼
#        印出 sysroot 路徑與下一步指令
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
root="${RB_SYSROOT:-$HOME/sysroot-pi}"
target="$PI_USER@$PI_HOST"
step() { echo "==> [$1/4] $2"; }

step 1 "Checking ssh connection"
ssh "$target" true || { echo "ssh to $target failed" >&2; exit 1; }
step 2 "Copying /usr/include and /usr/lib from the Pi"
mkdir -p "$root/usr"
for d in include lib; do
  rsync -a --delete --exclude 'python3*' --exclude firmware --exclude 'modules' --exclude 'systemd' \
        "$target:/usr/$d/" "$root/usr/$d/"
done
step 3 "Linking /lib"
# Raspberry Pi OS 是 merged-usr：/lib 其實是 usr/lib
ln -sfn usr/lib "$root/lib"

step 4 "Making symlinks relative"
# 絕對 symlink（例如 libfoo.so -> /usr/lib/...）改成相對，編譯器才不會跑到 PC 自己的 /usr
find "$root/usr" -type l | while read -r l; do
  t=$(readlink "$l")
  case "$t" in /*) ln -sfnr "$root$t" "$l" ;; esac
done
echo "sysroot ready: $root"
echo "next: PI_HOST=$PI_HOST PI_USER=$PI_USER RB_SYSROOT=$root scripts/deploy.sh --cross --run"
