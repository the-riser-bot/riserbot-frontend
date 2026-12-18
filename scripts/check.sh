#!/usr/bin/env bash
# Smoke check of the UI on PC (mock backend): unit tests, the headless UI check, and screenshots of every page,
# screen, settings section and dialog in both languages (build/shots/). Fails on a crash or an empty screenshot.
#   scripts/check.sh        everything            scripts/check.sh -q   tests and home only
# Build first:  scripts/dev.sh -n        Exit code 0 = pass.
# Flow (each step prints ==> [n/3]): 1 ctest (unit tests + ui_check) -> 2 screenshot matrix -> 3 result
set -uo pipefail
. "$(dirname "${BASH_SOURCE[0]}")/_ui.sh"
quick=0
while getopts "q" o; do case $o in q) quick=1 ;; *) exit 2 ;; esac; done
[[ -x "$exe" ]] || { echo "Not built: $exe  (run scripts/dev.sh -n)" >&2; exit 1; }
failures=()
step() { echo "==> [$1/3] $2"; }

step 1 "Unit tests and UI check (ctest)"
ctest --test-dir "$(dirname "$exe")" --output-on-failure || failures+=("ctest failed")

shotdir="$src/build/shots"; rm -rf "$shotdir"; mkdir -p "$shotdir"
tmp=$(mktemp -d)
shot() {   # shot <name> <app args...>
  local name=$1; shift
  echo '{}' > "$tmp/s.json"
  echo "  . $name"
  "$exe" --settings "$tmp/s.json" "$@" --snapshot "$shotdir/$name.png" >"$shotdir/$name.log" 2>&1 || failures+=("$name: exit code $?")
  [[ -s "$shotdir/$name.png" ]] || failures+=("$name: no screenshot")
}
step 2 "Screenshots"
for lang in en zh_TW; do
  shot "home-$lang" --lang "$lang"
  (( quick )) && continue
  for s in weather calendar settings pomodoro debuglog pc apps modules others; do shot "$s-$lang" --screen "$s" --lang "$lang"; done
  for n in 0 1 2 3 4 5 6 7; do shot "settings$n-$lang" --screen settings --section "$n" --lang "$lang"; done
  for d in power confirm password; do shot "dialog-$d-$lang" --dialog "$d" --lang "$lang"; done
  shot "quick-$lang" --quick --lang "$lang"
done
rm -rf "$tmp"

step 3 "Result"
if (( ${#failures[@]} )); then printf 'FAIL: %s\n' "${failures[@]}"; exit 1; fi
echo "ok"
