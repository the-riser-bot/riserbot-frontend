#!/usr/bin/env bash
# Screenshot of the UI (mock backend, window off screen).
# Usage: scripts/shot.sh <out.png> [app args]      e.g.  scripts/shot.sh /tmp/a.png --screen weather --lang zh_TW
#   app args: --screen weather|calendar|settings|pomodoro|debuglog|pc|apps|modules|others  --section 0..7
#             --quick  --dock  --dialog power|confirm|password  --lang en|zh_TW  --settings <json>
# Build first:  scripts/dev.sh -n
set -euo pipefail
. "$(dirname "${BASH_SOURCE[0]}")/_ui.sh"
[[ -x "$exe" ]] || { echo "Not built: $exe  (run scripts/dev.sh -n)" >&2; exit 1; }
out=${1:?usage: shot.sh <out.png> [app args]}; shift
tmp=$(mktemp -d); echo '{}' > "$tmp/settings.json"          # a fresh settings file: the shot does not depend on your own settings
"$exe" --settings "$tmp/settings.json" "$@" --snapshot "$out"
rm -rf "$tmp"; echo "saved $out"
