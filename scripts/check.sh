#!/usr/bin/env bash
# Smoke check for the Pi UI on PC (mock backend): launches the built riserbot-frontend over a matrix of
# pages / themes / languages / accents / dialogs / window sizes, saves screenshots to
# build/shots/, and fails on any crash or QML warning in the output.
#   scripts/check.sh            full matrix
#   scripts/check.sh -q         home + settings, dark/light, zh_TW only
#   scripts/check.sh -l         also fail on hard-coded colours in qml (outside qml/theme)
# Build first:  scripts/dev.sh -n        Exit code 0 = pass.
set -uo pipefail
. "$(dirname "${BASH_SOURCE[0]}")/_qt.sh"
quick=0 lint=0
while getopts "ql" o; do case $o in q) quick=1 ;; l) lint=1 ;; *) exit 2 ;; esac; done
[[ -x "$exe" ]] || { echo "Not built: $exe  (run scripts/dev.sh -n)" >&2; exit 1; }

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
for mode in dark light; do
  for lang in "${langs[@]}"; do
    for pg in "${pages[@]}"; do
      shot "p$pg-$mode-$lang" --page "$pg" --theme "$mode" --lang "$lang"
    done
  done
done

if (( ! quick )); then
  # App screens (opened with --screen)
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
  for d in 1 2; do   # picker / confirm over an App screen (they must be drawn above it)
    shot "screen-settings-dialog$d" --screen settings --section 4 --dialog "$d"
  done
  for mode in dark light; do   # Wi-Fi password entry over the network page
    for lang in zh_TW en; do
      shot "wifi-password-$mode-$lang" --screen settings --section 0 --dialog 4 --theme "$mode" --lang "$lang"
    done
  done
  for mode in dark light; do   # home card pages
    for card in 0 1 2; do
      shot "card$card-$mode" --page 0 --card "$card" --theme "$mode"
    done
  done
  for card in 0 2; do
    shot "card$card-offline" --page 0 --card "$card" --offline
  done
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
    shot "home-$mode-1280x720" --page 0 --theme "$mode" --size 1280x720
  done
fi

# Home clock: layouts x fonts x languages (time frozen so the shots are comparable)
if (( quick )); then
  for layout in vertical analog; do
    shot "clock-$layout-quick" --page 0 --clock-layout "$layout" --time 12:34 --lang zh_TW
  done
else
  for layout in horizontal vertical analog; do
    for font in system lcd pixel aldrich bungee; do
      for lang in zh_TW en; do
        shot "clock-$layout-$font-$lang" --page 0 --clock-layout "$layout" --clock-font "$font" --time 12:34 --lang "$lang"
      done
    done
    for t in 00:05 23:59; do   # hour / day edges
      shot "clock-$layout-edge-${t/:/}" --page 0 --clock-layout "$layout" --time "$t" --lang en
    done
  done
  shot "clock-vertical-1280x720" --page 0 --clock-layout vertical --time 12:34 --size 1280x720
fi

if (( lint )); then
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
fi

if [[ -n "$qtr" ]]; then
  "$qtr" -input "$src/tests" >"$shotdir/qmltest.log" 2>&1 || failures+=("qmltestrunner failed, see $shotdir/qmltest.log")
else
  echo "note: qmltestrunner not found, skipping QML unit tests"
fi

if (( ${#failures[@]} )); then
  printf 'FAIL %s\n' "${failures[@]}"
  echo "${#failures[@]} problem(s) in $count run(s)."
  exit 1
fi
echo "ok: $count run(s), screenshots in $shotdir"
