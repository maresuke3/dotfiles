# plugin manager setting
typeset -U fpath
fpath=(~/dotfiles/shell/zsh/completions ~/.zsh $fpath)

## ───────────────────────────────────────────
## ヒストリ設定
## ───────────────────────────────────────────
HISTFILE=~/.zsh_history
HISTSIZE=100000
SAVEHIST=100000

setopt SHARE_HISTORY          # 複数タブ/ペインで履歴を共有
setopt INC_APPEND_HISTORY     # 実行のたびに履歴ファイルへ追記
setopt HIST_IGNORE_DUPS       # 直前と同じコマンドは残さない
setopt HIST_IGNORE_ALL_DUPS   # 重複は全て除去
setopt HIST_FIND_NO_DUPS      # 検索時も重複を飛ばす
setopt HIST_IGNORE_SPACE      # 先頭スペース付きのコマンドは記録しない
setopt HIST_REDUCE_BLANKS     # 余分な空白を削除
setopt EXTENDED_HISTORY       # タイムスタンプ付きで保存

## alias settings ##
# base aliasの設定
alias gonbe="pokemon 446"
alias rukario="pokemon 448"
alias syandera="pokemon 609"
alias arigeitsu="pokemon 159"
alias ls="ls --color=auto"    # ディレクトリの色付け
alias l="ls -a"
alias ll="ls -l"
alias la="ls -la"
alias ..="cd .."
alias vim="nvim"
#alias sed="gsed"

# gitのalias
alias st='git status'
alias sw='git switch'
alias swc='git switch -c'
alias ad='git add'
alias cm='git commit'
alias gpl='git pull'
alias gps='git push'
alias log='git log'

# glow's alias
alias md='glow -p -'

# mapr's alias
alias devmarp='marp -s . --html'


## ───────────────────────────────────────────
## zsh-autosuggestions
## ───────────────────────────────────────────
ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE="fg=#888888"
# completion 戦略は打鍵ごとに補完システムを裏で動かすため、git などで 1 打鍵 100ms 超かかる。履歴のみにする
ZSH_AUTOSUGGEST_STRATEGY=(history)
ZSH_AUTOSUGGEST_BUFFER_MAX_SIZE=20
bindkey '^ ' autosuggest-accept

## ───────────────────────────────────────────
## zsh-syntax-highlighting
## ───────────────────────────────────────────
ZSH_HIGHLIGHT_HIGHLIGHTERS=(main brackets pattern)


## -------------------------------------------
## any plugin settings
## -------------------------------------------
# mise settings
# shims mode: precmd hook を廃止し起動を高速化
path=($HOME/.local/share/mise/shims $path)
# もし自動的な環境切り替えが必要な場合は以下を有効にしてください
# eval "$(mise activate zsh)"


# ==============================================================
# sheldon & mise CLI 補完スクリプトを ~/.zsh にキャッシュして高速化
# ==============================================================
mkdir -p ~/.zsh
_ZCOMPDUMP_NEEDS_REFRESH=0

# sheldon source の出力をキャッシュして高速化
if [[ ! -f ~/.zsh/sheldon.zsh || ~/.config/sheldon/plugins.toml -nt ~/.zsh/sheldon.zsh ]]; then
  sheldon completions --shell zsh > ~/.zsh/_sheldon
  sheldon source > ~/.zsh/sheldon.zsh
  _ZCOMPDUMP_NEEDS_REFRESH=1
fi

# 1) mise インストールディレクトリ内の同梱補完ファイルをコピー（プロセス起動不要）
_copy_mise_comp() {
  local target="$1" src="$2"
  if [[ ! -f "$target" && -n "$src" && -f "$src" ]]; then
    cp "$src" "$target"
    _ZCOMPDUMP_NEEDS_REFRESH=1
  fi
}
if [[ ! -f ~/.zsh/_rg || ! -f ~/.zsh/_fd || ! -f ~/.zsh/_glow || ! -f ~/.zsh/_yazi || ! -f ~/.zsh/_ya || ! -f ~/.zsh/_hx ]]; then
  _copy_mise_comp ~/.zsh/_rg   "$HOME"/.local/share/mise/installs/ripgrep/*/ripgrep-*/complete/_rg(N[-1])
  _copy_mise_comp ~/.zsh/_fd   "$HOME"/.local/share/mise/installs/fd/*/fd-*/autocomplete/_fd(N[-1])
  _copy_mise_comp ~/.zsh/_glow "$HOME"/.local/share/mise/installs/glow/*/glow_*/completions/glow.zsh(N[-1])
  _copy_mise_comp ~/.zsh/_yazi "$HOME"/.local/share/mise/installs/yazi/*/yazi-*/completions/_yazi(N[-1])
  _copy_mise_comp ~/.zsh/_ya   "$HOME"/.local/share/mise/installs/yazi/*/yazi-*/completions/_ya(N[-1])
  _copy_mise_comp ~/.zsh/_hx   "$HOME"/.local/share/mise/installs/helix/*/helix-*/contrib/completion/hx.zsh(N[-1])
fi

# 2) CLI の completion サブコマンドから生成してキャッシュ（初回のみ実行）
_gen_zsh_comp() {
  local target="$1"
  shift
  if [[ ! -f "$target" ]] && command -v "$1" >/dev/null 2>&1; then
    if "$@" > "$target.tmp" 2>/dev/null && grep -q '^#compdef' "$target.tmp" 2>/dev/null; then
      mv "$target.tmp" "$target"
      _ZCOMPDUMP_NEEDS_REFRESH=1
    else
      rm -f "$target.tmp"
    fi
  fi
}
_gen_zsh_comp ~/.zsh/_herdr         herdr completion zsh
# _gen_zsh_comp ~/.zsh/_hunk          hunk completion zsh
_gen_zsh_comp ~/.zsh/_uv            uv generate-shell-completion zsh
_gen_zsh_comp ~/.zsh/_pnpm          pnpm completion zsh
_gen_zsh_comp ~/.zsh/_deno          deno completions zsh
_gen_zsh_comp ~/.zsh/_golangci-lint golangci-lint completion zsh
_gen_zsh_comp ~/.zsh/_starship      starship completions zsh
_gen_zsh_comp ~/.zsh/_codex         codex completion zsh
_gen_zsh_comp ~/.zsh/_tree-sitter   tree-sitter complete --shell zsh
if [[ ! -f ~/.zsh/_bun ]] && command -v bun >/dev/null 2>&1; then
  if SHELL=zsh bun completions > ~/.zsh/_bun.tmp 2>/dev/null && grep -q '^#compdef' ~/.zsh/_bun.tmp 2>/dev/null; then
    mv ~/.zsh/_bun.tmp ~/.zsh/_bun
    _ZCOMPDUMP_NEEDS_REFRESH=1
  else
    rm -f ~/.zsh/_bun.tmp
  fi
fi

# zsh 標準の _git (約 8500 行) を ~/.zsh にコピーして zcompile 対象にし、初回 git 補完のパース負荷を下げる
() {
  local sys_git="/usr/share/zsh/$ZSH_VERSION/functions/_git"
  if [[ -r "$sys_git" && ( ! -f ~/.zsh/_git || "$sys_git" -nt ~/.zsh/_git ) ]]; then
    cp "$sys_git" ~/.zsh/_git
    _ZCOMPDUMP_NEEDS_REFRESH=1
  fi
}

if (( _ZCOMPDUMP_NEEDS_REFRESH )); then
  rm -f "${ZDOTDIR:-$HOME}/.zcompdump"
fi
unset -f _copy_mise_comp _gen_zsh_comp
unset _ZCOMPDUMP_NEEDS_REFRESH

source ~/.zsh/sheldon.zsh

# ~/.zsh/_* の補完関数を遅延 zcompile して初回補完時のパースを高速化
zsh-defer -p -c '
  setopt local_options extended_glob null_glob
  local f
  for f in ~/.zsh/_*~*.zwc(N); do
    [[ -f "$f.zwc" && "$f.zwc" -nt "$f" ]] || zcompile "$f" 2>/dev/null
  done
'

# Added by OrbStack: command-line tools and integration
# This won't be added again if you remove it.
zsh-defer -p source ~/.orbstack/shell/init.zsh 2>/dev/null || :


## ───────────────────────────────────────────
## 補完設定
## ───────────────────────────────────────────
# 単語の途中で補完を有効化
setopt complete_in_word

# 補完候補をハイライト
zstyle ':completion:*' menu select=2

# キャッシュの利用による補完の高速化
zstyle ':completion:*' use-cache on
zstyle ':completion:*' cache-path "${ZDOTDIR:-$HOME}/.zcompcache"

# 大文字、小文字を区別せず補完する（区切り文字ベースの補完までにして全走査を回避）
zstyle ':completion:*' matcher-list \
  'm:{a-zA-Z-_}={A-Za-z_-}' \
  'r:|[._-]=* r:|=*'

# SSH 系補完で不要な OS 全ユーザー（AD 問い合わせリスク含む）を列挙しない
zstyle ':completion:*:(ssh|scp|sftp):*' users "$USER"

# _ssh_hosts の高速キャッシュ化（標準実装は Include ごとに <<< で一時ファイル I/O が数百回発生するため）
zmodload -F zsh/stat b:zstat 2>/dev/null || zmodload zsh/stat 2>/dev/null
_ssh_hosts() {
  local -a config_hosts _my_accounts
  local config
  integer ind ret=1

  # users-hosts が明示設定されている場合のみそれを優先する（未設定時に _hosts へフォールバックして config をスキップするのを防ぐ）
  if zstyle -a ":completion:${curcontext}:my-accounts" users-hosts _my_accounts; then
    if [[ "$IPREFIX" == *@ ]]; then
      _combination -s '[:@]' my-accounts users-hosts "users=${IPREFIX/@}" hosts "$@" && return
    else
      _combination -s '[:@]' my-accounts users-hosts \
        ${opt_args[-l]:+"users=${opt_args[-l]:q}"} hosts "$@" && return
    fi
  fi

  if (( ind = ${words[(I)-F]} )); then
    config=${~words[ind+1]} 2>/dev/null
  else
    config="$HOME/.ssh/config"
  fi

  # -F で別ファイルが指定された場合はその場で軽量パース（キャッシュ汚損を防ぐ）
  if [[ "$config" != "$HOME/.ssh/config" ]]; then
    if [[ -r "$config" ]]; then
      config_hosts=(${(@f)"$(_ssh_parse_config_hosts "$config")"})
      if (( ${#config_hosts} )); then
        _wanted hosts expl 'remote host name' \
          compadd -M 'm:{a-zA-Z}={A-Za-z} r:|.=* r:|=*' "$@" $config_hosts
      fi
    fi
    return
  fi

  [[ -r "$config" ]] || { _hosts "$@"; return; }

  local cache_file="$HOME/.zsh/ssh-hosts.cache"
  local cache_valid=0
  local entry fpath_item expected_mtime actual_mtime

  # 1) メモリキャッシュが有効か mtime で確認
  if (( ${#_ZSH_SSH_HOSTS_META} > 0 )); then
    cache_valid=1
    for entry in "${_ZSH_SSH_HOSTS_META[@]}"; do
      fpath_item="${entry%|*}"
      expected_mtime="${entry##*|}"
      if ! zstat -A actual_mtime +mtime -- "$fpath_item" 2>/dev/null || [[ "$actual_mtime" != "$expected_mtime" ]]; then
        cache_valid=0
        break
      fi
    done
  fi

  # 2) メモリキャッシュが無ければディスクキャッシュを確認
  if (( ! cache_valid )) && [[ -r "$cache_file" ]]; then
    local -a clines=("${(@f)$(<"$cache_file")}")
    if [[ "${clines[1]}" == "# ssh-hosts-cache v2" && "${clines[2]}" == \#\ files:* ]]; then
      local -a meta_tokens=(${=clines[2]#\# files: })
      if (( ${#meta_tokens} > 0 )); then
        cache_valid=1
        for entry in "${meta_tokens[@]}"; do
          fpath_item="${entry%|*}"
          expected_mtime="${entry##*|}"
          if ! zstat -A actual_mtime +mtime -- "$fpath_item" 2>/dev/null || [[ "$actual_mtime" != "$expected_mtime" ]]; then
            cache_valid=0
            break
          fi
        done
        if (( cache_valid )); then
          typeset -ga _ZSH_SSH_HOSTS_META
          _ZSH_SSH_HOSTS_META=("${meta_tokens[@]}")
          typeset -ga _ZSH_SSH_HOSTS_CACHE
          _ZSH_SSH_HOSTS_CACHE=("${(@)clines[3,-1]}")
        fi
      fi
    fi
  fi

  # 3) キャッシュ無効ならパースしてメモリ＋ディスクへ保存
  if (( ! cache_valid )); then
    local -a parsed_files=()
    local -a parsed_hosts=()
    _ssh_collect_hosts_and_files "$config"
    typeset -ga _ZSH_SSH_HOSTS_META
    _ZSH_SSH_HOSTS_META=()
    for fpath_item in "${parsed_files[@]}"; do
      if zstat -A actual_mtime +mtime -- "$fpath_item" 2>/dev/null; then
        _ZSH_SSH_HOSTS_META+=("${fpath_item}|${actual_mtime}")
      fi
    done
    typeset -ga _ZSH_SSH_HOSTS_CACHE
    _ZSH_SSH_HOSTS_CACHE=("${(@u)parsed_hosts}")
    {
      print -r -- "# ssh-hosts-cache v2"
      print -r -- "# files: ${(j: :)_ZSH_SSH_HOSTS_META}"
      (( ${#_ZSH_SSH_HOSTS_CACHE} )) && print -rl -- "${_ZSH_SSH_HOSTS_CACHE[@]}"
    } >| "${cache_file}.tmp" 2>/dev/null && mv -f "${cache_file}.tmp" "$cache_file" 2>/dev/null
  fi

  if (( ${#_ZSH_SSH_HOSTS_CACHE} )); then
    _wanted hosts expl 'remote host name' \
      compadd -M 'm:{a-zA-Z}={A-Za-z} r:|.=* r:|=*' "$@" "${_ZSH_SSH_HOSTS_CACHE[@]}" && ret=0
  fi
  _hosts "$@" && ret=0
  return ret
}

_ssh_collect_hosts_and_files() {
  setopt local_options extended_glob null_glob
  local -A seen_files=()
  local -a queue=("$1")
  local current real_path raw key rest token inc_pat inc_file
  local -a lines match_args inc_expanded

  while (( ${#queue} > 0 )); do
    current="${queue[1]}"
    shift queue
    [[ -r "$current" ]] || continue
    real_path="${current:A}"
    (( ${+seen_files[$real_path]} )) && continue
    seen_files[$real_path]=1
    parsed_files+=("$real_path")

    lines=("${(@f)$(<"$current")}")
    for raw in "${lines[@]}"; do
      raw="${raw##[[:space:]]#}"
      [[ -z "$raw" || "$raw" == \#* ]] && continue
      key="${raw%%[[:space:]=]*}"
      rest="${raw#"$key"}"
      rest="${rest##[[:space:]=]#}"
      [[ -z "$rest" ]] && continue

      if [[ "${(L)key}" == "match" ]]; then
        match_args=(${(z)rest})
        while (( ${#match_args} >= 2 )); do
          if [[ "${(L)match_args[1]}" == (canonical|final|(|original)host) ]]; then
            key="host"
            rest="${match_args[2]//,/ }"
            break
          fi
          shift 2 match_args
        done
      fi

      case "${(L)key}" in
        include)
          for token in ${(z)rest}; do
            [[ "$token" == \#* ]] && break
            token="${token/#\~\//$HOME/}"
            [[ "$token" != /* ]] && token="$HOME/.ssh/$token"
            inc_expanded=(${~token})
            for inc_file in "${inc_expanded[@]}"; do
              [[ -r "$inc_file" ]] && queue+=("$inc_file")
            done
          done
          ;;
        host)
          for token in ${(z)rest}; do
            [[ "$token" == \#* ]] && break
            [[ "$token" == *[*?!]* ]] && continue
            parsed_hosts+=("$token")
          done
          ;;
      esac
    done
  done
}

_ssh_parse_config_hosts() {
  local -a parsed_files=()
  local -a parsed_hosts=()
  _ssh_collect_hosts_and_files "$1"
  (( ${#parsed_hosts} )) && print -rl -- "${(@u)parsed_hosts}"
}

# 補完候補の説明グループを表示
zstyle ':completion:*' group-name ''
zstyle ':completion:*:descriptions' format '%F{yellow}-- %d --%f'

# 補完の背景色付け
autoload -Uz colors
colors
zstyle ':completion:*' list-colors "${LS_COLORS}"

# エラー時のメッセージ
zstyle ':completion:*:warnings' format '%F{red}No matches%f'

# プロセス補完（kill などで便利）
zstyle ':completion:*:*:kill:*:processes' list-colors '=(#b) #([0-9]#)*=0=01;31'
zstyle ':completion:*:kill:*' command 'ps -u $USER -o pid,%cpu,tty,cputime,cmd'

# ==============================================================
# 補完スクリプトのパスをキャッシュして起動を高速化
# ==============================================================
CACHE_FILE="$HOME/.zsh_comp_paths_cache"

# キャッシュファイルが存在しない場合のみ、パスを探して保存する
if [ ! -f "$CACHE_FILE" ]; then
  _GCLOUD_ROOT=$(gcloud info --format='value(installation.sdk_root)' 2>/dev/null)
  _TF_LATEST=$(find "$HOME/.local/share/mise/installs/terraform" -maxdepth 2 -type f -name terraform 2>/dev/null | sort -V | tail -n 1)
  _AWS_COMPLETER=$(mise which aws_completer 2>/dev/null)
  
  echo "export _GCLOUD_ROOT=\"$_GCLOUD_ROOT\"" > "$CACHE_FILE"
  echo "export _TF_LATEST=\"$_TF_LATEST\"" >> "$CACHE_FILE"
  echo "export _AWS_COMPLETER=\"$_AWS_COMPLETER\"" >> "$CACHE_FILE"
fi

# キャッシュされたパスを読み込む
source "$CACHE_FILE"

# ==============================================================
# 以下、既存のロジックと全く同じ補完の有効化処理
# ==============================================================

# Google Cloud SDK
if [ -n "$_GCLOUD_ROOT" ] && [ -f "$_GCLOUD_ROOT/completion.zsh.inc" ]; then
  source "$_GCLOUD_ROOT/completion.zsh.inc"
elif [ -f "/usr/share/google-cloud-sdk/completion.zsh.inc" ]; then
  source "/usr/share/google-cloud-sdk/completion.zsh.inc"
fi

# Terraform completion (must be after compinit/sheldon)
autoload -U +X bashcompinit && bashcompinit
if [ -n "$_TF_LATEST" ]; then
  complete -o nospace -C "$_TF_LATEST" terraform
fi

# AWS CLI completion
if [ -n "$_AWS_COMPLETER" ]; then
  complete -C "$_AWS_COMPLETER" aws
fi



## ───────────────────────────────────────────
## zoxide, starship & fzf (must be after compinit)
## ───────────────────────────────────────────
# init スクリプトを ~/.zsh にキャッシュする。mise の shim 経由で init を実行すると 1 回 50ms 以上かかるため、
# 実体のバイナリを直接呼び、その解決先パス（＝バージョン）が変わったときだけ作り直す。
# starship は PATH 上の自分のパスを PROMPT に埋め込むため、生成時は実体のディレクトリを PATH の先頭に置く
# （shim のパスが埋め込まれると、プロンプト描画のたびに shim を経由して遅くなる）
# zoxide は cd のたびに `\command zoxide add` を PATH 経由（＝shim、1 回 80ms 以上）で呼ぶため、実体のパスに置き換える
# stamp の v2 はキャッシュの書式を変えたときに上げ、既存のキャッシュを作り直させる
_cached_init() {
  local name=$1; shift
  local bin=$HOME/.local/share/mise/installs/$name/latest/$name
  [[ -x $bin ]] || bin=${commands[$name]}
  [[ -n $bin ]] || return 0
  local cache=~/.zsh/$name-init.zsh stamp="# v2 ${bin:A}" first= out
  [[ -f $cache ]] && read -r first < $cache
  if [[ $first != $stamp ]]; then
    out=$(PATH=${bin:h}:$PATH $bin "$@" 2>/dev/null) || return 1
    out=${out//"\\command $name "/"\\command ${(q)bin} "}
    if ! print -r -- "$stamp"$'\n'"$out" > $cache.tmp || ! mv -f $cache.tmp $cache; then
      rm -f $cache.tmp
      return 1
    fi
  fi
  source $cache
}
_cached_init zoxide init zsh
_cached_init starship init zsh
unset -f _cached_init
if [[ ! -f ~/.zsh/fzf.zsh ]] && command -v fzf >/dev/null 2>&1; then
  fzf --zsh > ~/.zsh/fzf.zsh 2>/dev/null
fi
[[ -f ~/.zsh/fzf.zsh ]] && source ~/.zsh/fzf.zsh

## ───────────────────────────────────────────
## WSL用 CLIラッパー (Windowsの.exeをLinux名で扱えるようにする)
## ───────────────────────────────────────────
if [ -n "$WSL_DISTRO_NAME" ]; then
    # wsl_binディレクトリを作成
    mkdir -p "$HOME/.wsl_bin"
    # Windows の .exe を拡張子なしで呼び出せるラッパーを動的に作成
    if [ ! -f "$HOME/.wsl_bin/wezterm" ]; then
        printf '#!/bin/sh\nwezterm.exe "$@"\n' > "$HOME/.wsl_bin/wezterm"
        chmod +x "$HOME/.wsl_bin/wezterm"
    fi
    if [ ! -f "$HOME/.wsl_bin/conductty" ]; then
        cat <<'EOF' > "$HOME/.wsl_bin/conductty"
#!/bin/bash
set -o pipefail
case "${1:-}" in
    ""|--mux) exec conductty.exe "$@" ;;
esac
conductty.exe "$@" 2>&1 | cat
EOF
        chmod +x "$HOME/.wsl_bin/conductty"
    fi
    # PATHの先頭に追加
    export PATH="$HOME/.wsl_bin:$PATH"
fi


# =============================================================================
# mise aliases
# =============================================================================
# `mise use -g` writes to config.toml, which breaks our conf.d/ separation.
# Use `mguse` (mise global use) to safely write tools to tools.toml instead.
alias mguse="mise use --path ~/dotfiles/mise/conf.d/tools.toml"

# =============================================================================
# Zsh cache maintenance
# =============================================================================
# ツール更新・削除後に補完や init のキャッシュを一括削除して再生成を促す
zsh-refresh-cache() {
  setopt local_options null_glob
  local targets=(
    ~/.zsh/sheldon.zsh
    ~/.zsh/_*
    ~/.zsh/*-init.zsh
    ~/.zsh/fzf.zsh
    ~/.zsh/ssh-hosts.cache
    ~/.zsh_comp_paths_cache
    "${ZDOTDIR:-$HOME}/.zcompdump"*
  )
  if (( ${#targets} > 0 )); then
    rm -f "${targets[@]}"
  fi
  echo "Zsh cache cleared."
  if [[ "${1:-}" == "--reload" || "${1:-}" == "-r" ]]; then
    exec zsh
  else
    echo "Run 'exec zsh' (or 'zsh-refresh-cache --reload') to rebuild."
  fi
}
