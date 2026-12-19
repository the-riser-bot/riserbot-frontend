#!/usr/bin/env bash
# Deploy the UI to the Pi: build there (default) or cross-compile on the PC (--cross), then run it or hand it to gdbserver. (Slint version; not yet verified on real hardware)
# Usage: scripts/deploy.sh [--cross] [--sync-sysroot] [--no-build] [--run | --debug] [-- app args]
#   --cross:         cross-compile on the PC (x86_64 -> aarch64) and copy only the binary to the Pi; the Pi does not need the sources or a compiler
#   --sync-sysroot:  with --cross: refresh the sysroot (copy of the Pi's /usr/include and /usr/lib) before building.
#                    Done automatically when the sysroot does not exist yet.
#   --no-build:      skip syncing/building (and, with --cross, skip the copy of the binary too)
#   --run:   start riserbot-frontend full screen on the Pi with the Slint linuxkms backend (connects to /tmp/frontend.sock by default,
#            the socket of the backend's deploy.sh --debug/--run)
#   --debug: start gdbserver on the Pi (port GDB_PORT, default 2345), rsync the binary with symbols to the PC, and wait for VS Code "Pi: riserbot-frontend" (F5)
#   PI_HOST (default riserbot.local)  PI_USER (default pi)  PI_DIR (default riserbot-frontend; relative = under the Pi's ~, or an absolute path)
#   SLINT_DIR: path of the prebuilt Slint SDK. Native build: the SDK on the Pi (aarch64); without it Slint is built from source on the Pi (needs Rust, very slow the first time).
#              --cross: the arm64 SDK on the PC (default ~/.local/share/riserbot/slint-sdk/<version>/arm64, installed by riserbot/scripts/setup-dev.sh --sdk-arch arm64)
#   RB_SYSROOT: --cross sysroot directory (default build/sysroot)   CROSS_BUILD_DIR (default build/aarch64)
#   BUILD_TYPE (default Debug)  UI_BACKEND (default socket=/tmp/frontend.sock)  UI_ENV (extra environment variables)
# Prerequisites: run setup-pi.sh from riserbot-device once; fetch this repo's submodules first (git submodule update --init).
#   --cross also needs on the PC: cmake, ninja, rsync, and  sudo apt install g++-aarch64-linux-gnu
# Flow (stops at the first failing step; each step prints ==> [n/4]):
#   native:  1/4 create the directory on the Pi -> 2/4 rsync the sources -> 3/4 cmake/ninja on the Pi (linuxkms + software renderer)
#   --cross: 1/4 create the directory on the Pi (+ sysroot) -> 2/4 cmake/ninja on the PC with the aarch64 toolchain
#            -> 3/4 rsync the binary, libslint_cpp.so and licenses/ to the Pi
#   both:    -> 4/4 --run: start;  --debug: gdbserver;  neither: deploy only
#   --no-build skips steps 2 and 3 (and prints Skipped)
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
# Resolve the Pi-side directory to ONE absolute path (PI_DIR may be relative to the Pi's $HOME, absolute, or ~/...), so that mkdir,
# rsync, the exe path and gdbserver all agree. Without this "~/$dir" and "$dir/" pointed to different places for absolute values.
pi_home="$(ssh "$target" 'printf %s "$HOME"')" || { echo "cannot ssh to $target" >&2; exit 1; }
case "$dir" in
  "~") dir="$pi_home" ;; "~/"*) dir="$pi_home/${dir#\~/}" ;; /*) ;; *) dir="$pi_home/$dir" ;;
esac
dir="${dir%/}"
type="${BUILD_TYPE:-Debug}"; port="${GDB_PORT:-2345}"
build=1; run=0; debug=0; cross=0; sync_sysroot=0; app_args=()
while [ $# -gt 0 ]; do
  case "$1" in
    --no-build) build=0 ;; --run) run=1 ;; --debug) debug=1 ;;
    --cross) cross=1 ;; --sync-sysroot) sync_sysroot=1 ;;
    --) shift; app_args=("$@"); break ;;
    *) echo "unknown: $1" >&2; exit 2 ;;
  esac
  shift
done
[ $sync_sysroot = 0 ] || [ $cross = 1 ] || { echo "--sync-sysroot only makes sense with --cross" >&2; exit 2; }
backend="${UI_BACKEND:-socket=/tmp/frontend.sock}"
env="SLINT_BACKEND=linuxkms ${UI_ENV:-}"
exe="$dir/build/linux/riserbot-frontend"
if [ $cross = 1 ]; then env="LD_LIBRARY_PATH=$dir/build/linux $env"; fi   # libslint_cpp.so is copied next to the binary
args="--backend $backend ${app_args[*]:-}"

# Cross build settings
cross_dir="${CROSS_BUILD_DIR:-$src/build/aarch64}"
sysroot="${RB_SYSROOT:-$src/build/sysroot}"
slint_version="${RISERBOT_SLINT_VERSION:-1.18.1}"
sdk="${SLINT_DIR:-${RISERBOT_SDK_DIR:-$HOME/.local/share/riserbot/slint-sdk}/$slint_version/arm64}"

# Copy the parts of the Pi that linking needs: headers and shared libraries. Links that point outside the copied tree
# (absolute symlinks such as /usr/lib/aarch64-linux-gnu/libm.so -> /lib/...) are replaced by the files they point to.
sync_sysroot_from_pi() {
  echo "Copying the sysroot from $target to $sysroot (a few hundred MB the first time)"
  mkdir -p "$sysroot/usr"
  rsync -a --delete --copy-unsafe-links "$target:/usr/include" "$sysroot/usr/"
  mkdir -p "$sysroot/usr/lib"
  rsync -a --delete --copy-unsafe-links "$target:/usr/lib/aarch64-linux-gnu" "$sysroot/usr/lib/"
  # Merged-usr layout: /lib and /lib64 are links into /usr
  ln -sfn usr/lib "$sysroot/lib"
  [ -e "$sysroot/lib64" ] || ln -sfn usr/lib "$sysroot/lib64"
}

step() { echo "==> [$1/4] $2"; }
step 1 "Preparing $dir on the Pi"
ssh "$target" "mkdir -p '$dir'"
if [ $cross = 1 ] && [ $build = 1 ] && { [ $sync_sysroot = 1 ] || [ ! -d "$sysroot/usr/lib/aarch64-linux-gnu" ]; }; then
  sync_sysroot_from_pi
fi

if [ $build = 1 ] && [ $cross = 0 ]; then
  step 2 "Syncing sources to the Pi"
  # external/ is a submodule and must be copied too; git data and .claude are not needed on the Pi
  rsync -a --delete --exclude build/ --exclude .git --exclude .claude "$src/" "$target:$dir/"
  step 3 "Building on the Pi"
  ssh -t "$target" "cd '$dir' && cmake -S . -B build/linux -G Ninja -DCMAKE_BUILD_TYPE=$type -DCMAKE_CXX_FLAGS=-g \
      -DSLINT_FEATURE_BACKEND_LINUXKMS=ON -DSLINT_FEATURE_RENDERER_SOFTWARE=ON \${SLINT_DIR:+-DCMAKE_PREFIX_PATH=\$SLINT_DIR} && cmake --build build/linux --target riserbot-frontend"
elif [ $build = 1 ]; then
  step 2 "Cross-compiling riserbot-frontend on the PC (aarch64, $type)"
  command -v aarch64-linux-gnu-g++ >/dev/null || { echo "missing: sudo apt install g++-aarch64-linux-gnu" >&2; exit 1; }
  [ -f "$sdk/lib/cmake/Slint/SlintConfig.cmake" ] || {
    echo "missing: arm64 Slint SDK in $sdk" >&2
    echo "  install it with: riserbot/scripts/setup-dev.sh --sdk-arch arm64 --skip-build   (or set SLINT_DIR)" >&2
    exit 1; }
  # RB_REPO_DIR: where the licence texts live on the Pi (copied in step 3)
  cmake -S "$src" -B "$cross_dir" -G Ninja -DCMAKE_BUILD_TYPE="$type" -DCMAKE_CXX_FLAGS=-g \
        -DCMAKE_TOOLCHAIN_FILE="$src/cmake/aarch64-linux.cmake" -DRB_SYSROOT="$sysroot" \
        -DCMAKE_PREFIX_PATH="$sdk" -DRB_REPO_DIR="$dir"
  cmake --build "$cross_dir" --target riserbot-frontend
  file "$cross_dir/riserbot-frontend"
  step 3 "Copying the binary to the Pi"
  ssh "$target" "mkdir -p '$dir/build/linux' '$dir/licenses'"
  rsync -av --progress "$cross_dir/riserbot-frontend" "$sdk/lib/"libslint_cpp.so* "$target:$dir/build/linux/"
  rsync -a --delete "$src/licenses/" "$target:$dir/licenses/"
  # Keep the binary with symbols where VS Code expects it (see --debug)
  mkdir -p "$src/build/pi"; cp -f "$cross_dir/riserbot-frontend" "$src/build/pi/"
else
  step 2 "Skipped sync (--no-build)"; step 3 "Skipped build (--no-build)"
fi

if [ $run = 1 ]; then
  step 4 "Running riserbot-frontend on the Pi"
  ssh -t "$target" "cd '$dir' && $env $exe $args"
elif [ $debug = 1 ]; then
  step 4 "Starting gdbserver on the Pi"
  mkdir -p "$src/build/pi"
  [ $cross = 1 ] || rsync -av "$target:$dir/build/linux/riserbot-frontend" "$src/build/pi/"
  echo "gdbserver on $PI_HOST:$port - press F5 in VS Code (Pi: riserbot-frontend). Ctrl+C to stop."
  ssh -t "$target" "command -v gdbserver >/dev/null || { echo 'Pi: run setup-pi.sh from riserbot-device' >&2; exit 1; }; cd '$dir' && $env gdbserver :$port $exe $args"
else
  step 4 "Done (deployed only; add --run or --debug to start)"
fi
