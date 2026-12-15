#!/usr/bin/env bash
set -uo pipefail

map="$HOME/.config/claude-multi-account/folders.tsv"

echo "== Config dirs and logged-in accounts"
for cfg in "$HOME/.claude.json" "$HOME"/.claude-*/.claude.json; do
  [[ -f $cfg ]] || continue
  email=$(/usr/bin/python3 -I -c 'import json,sys;print(json.load(open(sys.argv[1])).get("oauthAccount",{}).get("emailAddress") or "(not logged in)")' "$cfg" 2>/dev/null)
  echo "$(dirname "$cfg")  ->  $email"
done

echo
echo "== Keychain credential items (one per config dir once logged in)"
security dump-keychain 2>/dev/null | grep -o '"Claude Code-credentials[^"]*"' | sort -u

echo
echo "== Folder map ($map)"
[[ -f $map ]] && cat "$map" || echo "(none)"

echo
echo "== Shell hook"
hooks=$(grep -lF "# >>> claude-multi-account >>>" "$HOME/.zshrc" "$HOME/.bashrc" "$HOME/.bash_profile" "${XDG_CONFIG_HOME:-$HOME/.config}/fish/conf.d/claude-multi-account.fish" 2>/dev/null)
[[ -n $hooks ]] && echo "$hooks" || echo "(not installed in ~/.zshrc, ~/.bashrc, ~/.bash_profile or fish conf.d)"

echo
echo "== Running Claude desktop instances"
ps -axo pid,command | grep -E '/Applications/Claude.app/Contents/MacOS/Claude( |$)' | grep -v grep || echo "(none)"
