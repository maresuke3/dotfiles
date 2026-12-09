#!/usr/bin/env bash
# レビュー役が結果のファイルを書き終えるのを待つ。
# usage: wait_for_review.sh <result_file> <pane_id> [timeout_seconds]
# 終了コード：0 = 最後の行が REVIEW_DONE になった
#             1 = レビュー役が、結果を書き終えずに入力待ちに戻った
#             2 = 時間切れ（既定 1800 秒）
set -uo pipefail

CONDUCTTY="${CONDUCTTY:-/Applications/Conductty.app/Contents/MacOS/conductty}"
INTERVAL="${INTERVAL:-10}"

if [[ $# -lt 2 ]]; then
  echo "usage: $(basename "$0") <result_file> <pane_id> [timeout_seconds]" >&2
  exit 64
fi
result="$1"
pane="$2"
timeout="${3:-1800}"

done_writing() { [[ -f "$result" ]] && tail -n 1 "$result" | grep -q '^REVIEW_DONE'; }
# Claude と codex は作業中に「esc to interrupt」を出す（大文字・小文字が違う）。agents の RUN は入力待ちでも出るので使えない
busy() { "$CONDUCTTY" capture "$pane" 2>/dev/null | grep -qi "esc to interrupt"; }

# 送ってすぐは、まだ作業中の表示が出ていないことがあるので、最初の1回は待ってから見る
sleep "$INTERVAL"
elapsed="$INTERVAL"
idle_count=0
while (( elapsed < timeout )); do
  if done_writing; then
    echo "review done: $result"
    head -n 1 "$result"
    exit 0
  fi
  if busy; then
    idle_count=0
  else
    # 書き終える直前に一瞬だけ入力待ちに見えることがあるので、2回続けて入力待ちなら止まったとみなす
    idle_count=$((idle_count + 1))
    if (( idle_count >= 2 )); then
      done_writing && { echo "review done: $result"; head -n 1 "$result"; exit 0; }
      echo "pane $pane is idle but $result is not finished" >&2
      exit 1
    fi
  fi
  sleep "$INTERVAL"
  elapsed=$((elapsed + INTERVAL))
done
echo "timeout after ${timeout}s waiting for $result" >&2
exit 2
