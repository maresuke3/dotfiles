#!/usr/bin/env bash
# フォーカスしているペインを右に割り、レビュー役の AI を起動して、新しいペインの番号を出す。
# usage: start_reviewer.sh <ai> <workdir>
#   ai: claude | agy | codex（detect_ai.sh で選んだもの）
# 終了コード：0 = 起動した（標準出力にペイン番号）、1 = ペインを作れない、2 = AI が起動しない、3 = フォルダーを信頼するか聞かれた（人間が答える）
set -uo pipefail

CONDUCTTY="${CONDUCTTY:-/Applications/Conductty.app/Contents/MacOS/conductty}"
START_TIMEOUT="${START_TIMEOUT:-60}"

if [[ $# -ne 2 ]]; then
  echo "usage: $(basename "$0") <claude|agy|codex> <workdir>" >&2
  exit 64
fi
ai="$1"
workdir="$2"

# コードを変えさせないための起動の設定。結果のファイルだけは書けるようにする必要がある
case "$ai" in
  # Edit を禁じ、書き込みは結果のファイルを作る Write だけにする（Bash は auto モードの判定に任せる）
  claude) cmd="claude --permission-mode auto --disallowedTools Edit NotebookEdit" ;;
  # plan モードはファイルを書けないので、auto で起動し、変えないことは依頼文で縛る
  agy) cmd="agy --mode auto" ;;
  # 書けるのは作業ディレクトリと一時ディレクトリだけ。確認を求めて止まらないよう never にする
  codex) cmd="codex -s workspace-write -a never" ;;
  *) echo "unknown ai: $ai" >&2; exit 64 ;;
esac

pane_ids() { "$CONDUCTTY" panes 2>/dev/null | sed -n 's/^\[\([0-9]*\)\].*/\1/p' | sort; }

before="$(pane_ids)"
"$CONDUCTTY" split --right >/dev/null || { echo "split failed" >&2; exit 1; }
pane=""
for _ in 1 2 3 4 5 6 7 8 9 10; do
  sleep 0.5
  pane="$(comm -13 <(printf '%s\n' "$before") <(pane_ids) | head -n 1)"
  [[ -n "$pane" ]] && break
done
if [[ -z "$pane" ]]; then
  echo "new pane not found after split" >&2
  exit 1
fi

"$CONDUCTTY" rename-pane "$pane" "reviewer:$ai" >/dev/null 2>&1 || true
"$CONDUCTTY" send "$pane" "cd $(printf '%q' "$workdir") && $cmd" >/dev/null
sleep 0.5
"$CONDUCTTY" send "$pane" $'\r' >/dev/null

elapsed=0
while (( elapsed < START_TIMEOUT )); do
  # 初めて開くフォルダーでは、信頼するかを聞かれる。信頼するかは人間が決めるので、ここで止める
  if "$CONDUCTTY" capture "$pane" 2>/dev/null | grep -qiE 'trust (this|the) (folder|directory)|do you trust'; then
    echo "pane $pane: $ai asks whether to trust $workdir; a human must answer in pane $pane" >&2
    echo "$pane"
    exit 3
  fi
  if "$CONDUCTTY" agents 2>/dev/null | grep -q "^\[$pane\] "; then
    sleep 2
    # agents に出ても、信頼の確認の画面のことがあるので、もう一度見る
    if "$CONDUCTTY" capture "$pane" 2>/dev/null | grep -qiE 'trust (this|the) (folder|directory)|do you trust'; then
      echo "pane $pane: $ai asks whether to trust $workdir; a human must answer in pane $pane" >&2
      echo "$pane"
      exit 3
    fi
    echo "$pane"
    exit 0
  fi
  sleep 2
  elapsed=$((elapsed + 2))
done
echo "pane $pane: $ai did not start within ${START_TIMEOUT}s" >&2
"$CONDUCTTY" capture "$pane" 2>/dev/null | tail -n 5 >&2
exit 2
