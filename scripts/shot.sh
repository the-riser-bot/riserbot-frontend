#!/usr/bin/env bash
# Save a screenshot of one page: scripts/shot.sh -p 1 -l en -o build/pc_en.png [-- --offline --focus]
# 流程（執行時每步會印 ==> [n/2]）：
#   解析參數 -> 檢查已建置（沒有就提示跑 dev.sh -n）-> 1/2 以 --screenshot 啟動 app 存圖 -> 2/2 印出 app 的輸出，回傳其結束碼
set -uo pipefail
. "$(dirname "${BASH_SOURCE[0]}")/_qt.sh"
page=0 lang=zh_TW out=build/shot.png
while getopts "p:l:o:" o; do
  case $o in p) page=$OPTARG ;; l) lang=$OPTARG ;; o) out=$OPTARG ;; *) exit 2 ;; esac
done
shift $((OPTIND - 1))
[[ "${1:-}" == "--" ]] && shift          # remaining args go to the app
[[ -x "$exe" ]] || { echo "Not built: $exe  (run scripts/dev.sh -n)" >&2; exit 1; }
[[ "$out" = /* ]] || out="$src/$out"
mkdir -p "$(dirname "$out")"
echo "==> [1/2] Rendering page $page ($lang) -> $out"
"$exe" --lang "$lang" --page "$page" --screenshot "$out" "$@" >"$out.log" 2>"$out.err"
code=$?
echo "==> [2/2] App output (exit $code)"
cat "$out.log" "$out.err"
exit $code
