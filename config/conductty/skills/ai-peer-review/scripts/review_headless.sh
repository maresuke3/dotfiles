#!/usr/bin/env bash
# ペインを使わずにレビュー役の AI を動かし、答えを結果のファイルに書く。ペインを作れなかったときに使う。
# usage: review_headless.sh <ai> <workdir> <result_file> <prompt>
#   prompt には「結果を Markdown で出力する。問題が無ければ1行目を LGTM、最後の行を REVIEW_DONE」と書く
#   （AI にファイルを書かせず、出力をそのまま結果のファイルにするため）
# 終了コード：0 = 結果あり、1 = AI が失敗した、2 = 結果の最後の行が REVIEW_DONE でない
set -uo pipefail

REVIEW_TIMEOUT="${REVIEW_TIMEOUT:-1800}"

if [[ $# -ne 4 ]]; then
  echo "usage: $(basename "$0") <claude|agy|codex> <workdir> <result_file> <prompt>" >&2
  exit 64
fi
ai="$1"
workdir="$2"
prompt="$4"
# codex は「..」を含むパスに書けないので、絶対パスに直しておく
result="$(cd "$(dirname "$3")" && pwd -P)/$(basename "$3")" || exit 64

cd "$workdir" || exit 1
# どの AI も、コードを書けない設定で動かす
case "$ai" in
  claude)
    timeout "$REVIEW_TIMEOUT" claude -p "$prompt" --permission-mode dontAsk \
      --allowedTools Read Grep Glob 'Bash(git diff:*)' 'Bash(git log:*)' 'Bash(git show:*)' 'Bash(git status:*)' \
      </dev/null >"$result"
    ;;
  agy) timeout "$REVIEW_TIMEOUT" agy -p "$prompt" --mode plan </dev/null >"$result" ;;
  codex) timeout "$REVIEW_TIMEOUT" codex exec -s read-only --skip-git-repo-check -o "$result" "$prompt" </dev/null >/dev/null 2>"$result.log" ;;
  *) echo "unknown ai: $ai" >&2; exit 64 ;;
esac
status=$?
if [[ $status -ne 0 ]]; then
  echo "$ai failed (exit $status)" >&2
  exit 1
fi
if ! tail -n 1 "$result" | grep -q '^REVIEW_DONE'; then
  echo "$result does not end with REVIEW_DONE" >&2
  exit 2
fi
head -n 1 "$result"
