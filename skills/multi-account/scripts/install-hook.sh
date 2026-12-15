#!/usr/bin/env bash
set -euo pipefail

case "${1:-}" in
  zsh|bash|fish) shell=$1; shift ;;
  *) shell=$(basename "${SHELL:-zsh}") ;;
esac

case "$shell" in
  zsh) rc="${1:-$HOME/.zshrc}" ;;
  bash) rc="${1:-$HOME/.bashrc}" ;;
  fish) rc="${1:-${XDG_CONFIG_HOME:-$HOME/.config}/fish/conf.d/claude-multi-account.fish}" ;;
  *) echo "unsupported shell: $shell (use zsh, bash or fish)" >&2; exit 1 ;;
esac

begin="# >>> claude-multi-account >>>"

mkdir -p "$(dirname "$rc")"
touch "$rc"
if grep -qF "$begin" "$rc"; then
  echo "hook already in $rc"
  exit 0
fi

backup=""
if [[ -s $rc ]]; then
  backup="$rc.bak-claude-multi-account"
  cp -p "$rc" "$backup"
fi

zsh_hook() {
  cat <<'EOF'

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
}

bash_hook() {
  cat <<'EOF'

# >>> claude-multi-account >>>
_claude_accounts_map="$HOME/.config/claude-multi-account/folders.tsv"
_claude_accounts_hook() {
  local folder dir best="" bestlen=0 here
  here=$(pwd -P 2>/dev/null) || here=$PWD
  if [[ -r $_claude_accounts_map ]]; then
    while IFS=$'\t' read -r folder dir || [[ -n $folder ]]; do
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
  elif [[ -n ${_CLAUDE_ACCOUNTS_SET:-} ]]; then
    unset CLAUDE_CONFIG_DIR _CLAUDE_ACCOUNTS_SET
  fi
}
claude() {
  _claude_accounts_hook
  command claude "$@"
}
case ";${PROMPT_COMMAND:-};" in
  *";_claude_accounts_hook;"*) ;;
  *) PROMPT_COMMAND="_claude_accounts_hook${PROMPT_COMMAND:+;$PROMPT_COMMAND}" ;;
esac
_claude_accounts_hook
# <<< claude-multi-account <<<
EOF
}

fish_hook() {
  cat <<'EOF'

# >>> claude-multi-account >>>
function _claude_accounts_hook --on-variable PWD
    set -l map $HOME/.config/claude-multi-account/folders.tsv
    set -l here (builtin realpath -- $PWD 2>/dev/null; or echo $PWD)
    set -l best ""
    set -l bestlen 0
    if test -r $map
        while read -l line; or test -n "$line"
            set -l parts (string split \t -- $line)
            set -l folder $parts[1]
            set -l dir $parts[2]
            if test -z "$folder"; or string match -q -- '#*' $folder
                continue
            end
            set -l len (string length -- $folder)
            if test "$here" = "$folder"; or test (string sub -l (math $len + 1) -- $here) = "$folder/"
                if test $len -gt $bestlen
                    set best $dir
                    set bestlen $len
                end
            end
        end <$map
    end
    if test -n "$best"
        set -gx CLAUDE_CONFIG_DIR $best
        set -g _CLAUDE_ACCOUNTS_SET 1
    else if set -q _CLAUDE_ACCOUNTS_SET
        set -e CLAUDE_CONFIG_DIR
        set -e _CLAUDE_ACCOUNTS_SET
    end
end
_claude_accounts_hook
# <<< claude-multi-account <<<
EOF
}

"${shell}_hook" >> "$rc"

if [[ -n $backup ]]; then
  echo "$shell hook added to $rc (backup: $backup)"
else
  echo "$shell hook added to $rc"
fi

if [[ $shell == bash && $rc == "$HOME/.bashrc" ]] && ! grep -qs '\.bashrc' "$HOME/.bash_profile" "$HOME/.profile"; then
  echo "note: macOS terminals start bash as a login shell, which reads ~/.bash_profile, not ~/.bashrc."
  echo "      Add this line to ~/.bash_profile so new terminals load the hook:"
  echo '      [[ -f ~/.bashrc ]] && . ~/.bashrc'
fi
