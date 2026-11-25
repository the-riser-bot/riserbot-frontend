#!/usr/bin/env bash
# Build and run riserbot-frontend on Linux (Qt 6 + CMake + Ninja).
# Usage: scripts/dev.sh [-n|--no-run] [-c|--clean] [-- app args, e.g. --lang en --page 1]
# Socket backend: run  build/linux/<path>/fake-riserbotd --name /tmp/riserbot-test.sock  in another
# terminal, then  scripts/dev.sh -- --backend socket=/tmp/riserbot-test.sock
set -euo pipefail
src="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
build="$src/build/linux"
run=1
while [[ $# -gt 0 ]]; do
  case "$1" in
    -n|--no-run) run=0; shift ;;
    -c|--clean)  rm -rf "$build"; shift ;;
    --)          shift; break ;;
    *)           break ;;        # 其餘一律交給 app
  esac
done
# Qt 不在系統路徑時，先 export CMAKE_PREFIX_PATH=/path/to/Qt/6.8.3/gcc_64
cmake -S "$src" -B "$build" -G Ninja -DCMAKE_BUILD_TYPE=Debug \
      -DRISERBOT_BUILD_FAKE=ON -DRISERBOT_BUILD_TESTS=ON
cmake --build "$build"
if (( run )); then exec "$build/riserbot-frontend" "$@"; fi
