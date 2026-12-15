#!/usr/bin/env bash
set -euo pipefail

rc="${1:-$HOME/.zshrc}"
begin="# >>> claude-multi-account >>>"

touch "$rc"
if grep -qF "$begin" "$rc"; then
  echo "hook already in $rc"
  exit 0
fi

cp -p "$rc" "$rc.bak-claude-multi-account"

cat >> "$rc" <<'EOF'

# >>> claude-multi-account >>>
_claude_accounts_map="$HOME/.config/claude-multi-account/folders.tsv"
_claude_accounts_hook() {
  local folder dir best="" bestlen=0 here=${PWD:A}
  if [[ -r $_claude_accounts_map ]]; then
    while IFS=$'\t' read -r folder dir; do
      [[ -z $folder || $folder == \#* ]] && continue
      if [[ $here == "$folder" || $here == "$folder"/* ]] && (( ${#folder} > bestlen )); then
        best=$dir
        bestlen=${#folder}
      fi
    done < "$_claude_accounts_map"
  fi
  if [[ -n $best ]]; then
    export CLAUDE_CONFIG_DIR=$best
    _CLAUDE_ACCOUNTS_SET=1
  elif [[ -n $_CLAUDE_ACCOUNTS_SET ]]; then
    unset CLAUDE_CONFIG_DIR _CLAUDE_ACCOUNTS_SET
  fi
}
autoload -Uz add-zsh-hook
add-zsh-hook chpwd _claude_accounts_hook
_claude_accounts_hook
# <<< claude-multi-account <<<
EOF

echo "hook added to $rc (backup: $rc.bak-claude-multi-account)"
