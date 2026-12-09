#!/usr/bin/env bash
# レビュー役に使える AI を、Claude → agy → codex の順に確かめ、最初に使えたものの名前を出す。
# usage: detect_ai.sh [ai ...]   （既定は claude agy codex）
# 終了コード：0 = 見つかった（標準出力に名前）、1 = どれも使えない
# コマンドが無い・ログインしていない・プランで使えない・使用量の上限は、どれも「短い質問に答えられない」で見分ける。
set -uo pipefail

PROBE_TIMEOUT="${PROBE_TIMEOUT:-90}"
prompt='OK とだけ返してください。'

probe() {
  case "$1" in
    claude) timeout "$PROBE_TIMEOUT" claude -p "$prompt" --permission-mode dontAsk ;;
    agy) timeout "$PROBE_TIMEOUT" agy -p "$prompt" --mode plan ;;
    codex) timeout "$PROBE_TIMEOUT" codex exec -s read-only --skip-git-repo-check "$prompt" ;;
    *) echo "unknown ai: $1" >&2; return 64 ;;
  esac
}

candidates=("$@")
[[ ${#candidates[@]} -eq 0 ]] && candidates=(claude agy codex)
for a in "${candidates[@]}"; do
  if ! command -v "$a" >/dev/null 2>&1; then
    echo "$a: not installed" >&2
    continue
  fi
  out="$(probe "$a" </dev/null 2>&1)"
  status=$?
  if [[ $status -eq 0 && "$out" == *OK* ]]; then
    echo "$a"
    exit 0
  fi
  echo "$a: unusable (exit $status): $(printf '%s' "$out" | tail -n 3 | tr '\n' ' ' | cut -c1-200)" >&2
done
exit 1
