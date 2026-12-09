#!/usr/bin/env bash
# Conductty のペインに1行の文を入れて、Enter で送信する。
# usage: send_to_pane.sh <pane_id> <message>
#   DRY_RUN=1 のときは、送らずに送る内容だけを出す。
set -euo pipefail

CONDUCTTY="${CONDUCTTY:-/Applications/Conductty.app/Contents/MacOS/conductty}"

if [[ $# -ne 2 ]]; then
  echo "usage: $(basename "$0") <pane_id> <message>" >&2
  exit 64
fi
pane="$1"
message="$2"

# 改行を含めると、途中で送信されてしまうことがある
if [[ "$message" == *$'\n'* ]]; then
  echo "message must be a single line" >&2
  exit 65
fi

# AI が終了してシェルに戻ったペインに送ると、依頼文がシェルのコマンドとして動いてしまう
if ! "$CONDUCTTY" agents 2>/dev/null | grep -q "^\[$pane\] "; then
  echo "pane $pane has no running AI agent (not in 'conductty agents'); not sending" >&2
  exit 69
fi

# 作業中のペインに送ると、その作業に割り込んでしまう
if "$CONDUCTTY" capture "$pane" 2>/dev/null | grep -q "esc to interrupt"; then
  echo "pane $pane is busy (esc to interrupt is shown); not sending" >&2
  exit 75
fi

if [[ "${DRY_RUN:-}" == 1 ]]; then
  printf 'would send to pane %s: %s\n' "$pane" "$message"
  exit 0
fi

"$CONDUCTTY" send "$pane" "$message" >/dev/null
# 文が入りきる前に Enter を送ると、途中で切れることがある
sleep 1
"$CONDUCTTY" send "$pane" $'\r' >/dev/null
echo "sent to pane $pane"
