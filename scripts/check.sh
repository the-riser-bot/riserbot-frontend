#!/usr/bin/env bash
# Smoke check for the Pi UI on PC (mock backend): launches the built riserbot-frontend over a matrix of
# pages / themes / languages / accents / dialogs / window sizes, saves screenshots to
# build/shots/, and fails on any crash or QML warning in the output.
#   scripts/check.sh            full matrix
#   scripts/check.sh -q         home + settings, dark/light, zh_TW only
#   scripts/check.sh -l         also fail on hard-coded colours in qml (outside qml/theme)
# Build first:  scripts/dev.sh -n        Exit code 0 = pass.
# Flow (each phase prints ==> [n/6]; each screenshot prints one "  . name" line):
#   1 pages x themes x languages
#   2 app screens + settings sections      (full only; -q prints Skipped)
#   3 dialogs, Wi-Fi, offline/LAN, accents (full only; -q prints Skipped)
#   4 home clock fonts / edge times
#   5 lint of qml                          (-l only)
#   6 QML unit tests (qmltestrunner)
#   -> any crash / QML warning / lint hit is collected; print FAIL lines and exit 1, else "ok"
set -uo pipefail
. "$(dirname "${BASH_SOURCE[0]}")/_qt.sh"
quick=0 lint=0
while getopts "ql" o; do case $o in q) quick=1 ;; l) lint=1 ;; *) exit 2 ;; esac; done
[[ -x "$exe" ]] || { echo "Not built: $exe  (run scripts/dev.sh -n)" >&2; exit 1; }

step() { echo "==> [$1/6] $2"; }
shotdir="$src/build/shots"
rm -rf "$shotdir"; mkdir -p "$shotdir"

# Unit tests for the pure-JS helpers (Qt Quick Test); skipped when qmltestrunner is not found.
qtr=$(command -v qmltestrunner6 || true)
[[ -z "$qtr" && -n "${CMAKE_PREFIX_PATH:-}" && -x "${CMAKE_PREFIX_PATH%%:*}/bin/qmltestrunner" ]] && qtr="${CMAKE_PREFIX_PATH%%:*}/bin/qmltestrunner"
bad='TypeError|ReferenceError|is not a type|Binding loop|Cannot assign|unavailable|qrc:/.*(Warning|Error)|font failed|unknown screen'
failures=()
count=0

shot() {   # shot <name> <app args...>
  local name=$1; shift
  local out="$shotdir/$name.png" code
  echo "  . $name"
  "$exe" --screenshot "$out" "$@" >"$out.log" 2>"$out.err"; code=$?
  # A debug build can crash at startup now and then; retry a crash (signal) once and note it.
  if (( code > 128 )); then
    echo "note: $name crashed (exit $code), retrying once"
    "$exe" --screenshot "$out" "$@" >"$out.log" 2>"$out.err"; code=$?
  fi
  count=$((count + 1))
  (( code != 0 )) && failures+=("$name: exit code $code")
  [[ -f "$out" ]] || failures+=("$name: no screenshot")
  while IFS= read -r line; do
    failures+=("$name: $line")
  done < <(cat "$out.log" "$out.err" | grep -E "$bad" || true)
}

if (( quick )); then langs=(zh_TW); pages=(0 4); else langs=(zh_TW en); pages=(0 1 2 3 4); fi
step 1 "Pages"
for mode in dark light; do
  for lang in "${langs[@]}"; do
    for pg in "${pages[@]}"; do
      shot "p$pg-$mode-$lang" --page "$pg" --theme "$mode" --lang "$lang"
    done
  done
done

if (( ! quick )); then
  step 2 "App screens and settings sections"
  for mode in dark light; do
    for lang in zh_TW en; do
      for s in weather calendar settings pomodoro; do
        shot "screen-$s-$mode-$lang" --screen "$s" --theme "$mode" --lang "$lang"
      done
    done
    shot "screen-weather-$mode-1280x720" --screen weather --theme "$mode" --size 1280x720
    for sec in 0 1 2 3 4 5 6 7; do
      shot "screen-settings$sec-$mode" --screen settings --section "$sec" --theme "$mode"
    done
  done
  step 3 "Dialogs, Wi-Fi, offline/LAN, accents"
  for d in 1 2; do   # picker / confirm over an App screen (they must be drawn above it)
    shot "screen-settings-dialog$d" --screen settings --section 4 --dialog "$d"
  done
  for mode in dark light; do   # Wi-Fi password entry over the network page
    for lang in zh_TW en; do
      shot "wifi-password-$mode-$lang" --screen settings --section 0 --dialog 4 --theme "$mode" --lang "$lang"
    done
  done
  shot "home-offline" --page 0 --offline
  shot "network-offline" --screen settings --section 0 --offline
  shot "network-lan" --screen settings --section 0 --lan
  for mode in dark light; do
    for accent in red orange yellow green blue indigo violet white black; do
      shot "accent-$accent-$mode" --page 0 --theme "$mode" --accent "$accent" --lang en
    done
    for d in 1 2 3; do
      shot "dialog$d-$mode" --page 0 --dialog "$d" --theme "$mode"
      shot "dialog$d-$mode-1280x720" --page 0 --dialog "$d" --theme "$mode" --size 1280x720
    done
    shot "quickpanel-$mode" --page 0 --dialog 5 --theme "$mode"
    shot "home-$mode-1280x720" --page 0 --theme "$mode" --size 1280x720
  done
else
  step 2 "Skipped (-q)"; step 3 "Skipped (-q)"
fi

# Home clock: fonts x languages (time frozen so the shots are comparable)
step 4 "Home clock"
if (( quick )); then
  shot "clock-lcd-quick" --page 0 --clock-font lcd --time 12:34 --lang zh_TW
else
  for font in system lcd pixel aldrich bungee; do
    for lang in zh_TW en; do
      shot "clock-$font-$lang" --page 0 --clock-font "$font" --time 12:34 --lang "$lang"
    done
  done
  for t in 00:05 23:59; do   # hour / day edges
    shot "clock-edge-${t/:/}" --page 0 --time "$t" --lang en
  done
  shot "clock-1280x720" --page 0 --time 12:34 --size 1280x720
fi

if (( lint )); then
  step 5 "Lint of qml files"
  while IFS= read -r f; do
    n=0
    while IFS= read -r line; do
      n=$((n + 1))
      [[ "$line" =~ //[[:space:]]*allow-lint ]] && continue
      name=$(basename "$f"); text="${line#"${line%%[![:space:]]*}"}"
      if [[ "$line" =~ goTo\([[:space:]]*[0-9] || "$line" =~ navigate\([[:space:]]*[0-9] ]]; then
        failures+=("lint $name:$n: numeric page index: $text")
      fi
      if [[ "$line" =~ railW|NavRail ]]; then
        failures+=("lint $name:$n: leftover nav rail: $text")
      fi
      [[ "$line" =~ //[[:space:]]*allow-color ]] && continue
      if echo "$line" | grep -Eq '#[0-9A-Fa-f]{6,8}\b|Qt\.rgba\('; then
        failures+=("lint $name:$n: hard-coded colour: $text")
      fi
    done < "$f"
  done < <(find "$src/qml" -name '*.qml' -not -path "$src/qml/theme/*")
else
  step 5 "Skipped (add -l to lint)"
fi

if [[ -n "$qtr" ]]; then
  step 6 "QML unit tests"
  "$qtr" -input "$src/tests" >"$shotdir/qmltest.log" 2>&1 || failures+=("qmltestrunner failed, see $shotdir/qmltest.log")
else
  step 6 "Skipped (qmltestrunner not found)"
fi

if (( ${#failures[@]} )); then
  printf 'FAIL %s\n' "${failures[@]}"
  echo "${#failures[@]} problem(s) in $count run(s)."
  exit 1
fi
echo "ok: $count run(s), screenshots in $shotdir"
