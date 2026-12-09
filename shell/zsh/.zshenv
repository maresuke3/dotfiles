typeset -U path

## ───────────────────────────────────────────
## 環境変数（全シェル共通）
## ───────────────────────────────────────────

# editor setting
export EDITOR=nvim
export VISUAL=nvim

# Cargo
# [[ -f "$HOME/.cargo/env" ]] && . "$HOME/.cargo/env"

# go env settings
export GO111MODULE=on

# PHP env value
export PHP_CONFIGURE_OPTS="--without-gd"

# local bin (sheldon etc...)
path=($HOME/.local/bin $HOME/dotfiles/cmd $HOME/work/mermd $path)

export GOOGLE_OAUTH_CREDENTIALS="$HOME/.config/google-calendar-mcp/gcp-oauth.keys.json"

# Serena MCP: don't send usage info (OS, version, settings) to the developer on every start
export SERENA_USAGE_REPORTING=false

# Terraform: HashiCorp 署名鍵漏洩（2026-12-05）への対応。init で lockfile を書き換えず、tfenv の自動インストール（checksum 照合なし）を止める
export TF_CLI_ARGS_init="-lockfile=readonly"
export TFENV_AUTO_INSTALL=false
