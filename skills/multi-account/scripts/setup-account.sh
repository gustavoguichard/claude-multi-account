#!/usr/bin/env bash
set -euo pipefail

usage() { echo "usage: setup-account.sh <slug> <folder> [folder...]" >&2; exit 64; }
[[ $# -ge 2 ]] || usage
slug=$1; shift
[[ $slug =~ ^[a-z0-9][a-z0-9-]*$ ]] || { echo "slug must be lowercase letters, digits and dashes: $slug" >&2; exit 64; }

base="$HOME/.claude"
dir="$HOME/.claude-$slug"
map_dir="$HOME/.config/claude-multi-account"
map="$map_dir/folders.tsv"

mkdir -p "$dir/projects" "$map_dir"
touch "$map"

shared=(settings.json CLAUDE.md keybindings.json statusline-command.sh commands agents hooks skills plugins output-styles)
for f in "${shared[@]}"; do
  if [[ -e "$base/$f" && ! -e "$dir/$f" && ! -L "$dir/$f" ]]; then
    ln -s "$base/$f" "$dir/$f"
    echo "linked   $dir/$f -> $base/$f"
  fi
done

for folder in "$@"; do
  folder="${folder/#\~/$HOME}"
  [[ -d $folder ]] || { echo "not a folder: $folder" >&2; exit 66; }
  logical="$(cd "$folder" && pwd -L)"
  folder="$(cd "$folder" && pwd -P)"

  for key in "$(printf '%s' "$folder" | sed 's/[^A-Za-z0-9]/-/g')" "$(printf '%s' "$logical" | sed 's/[^A-Za-z0-9]/-/g')"; do
    for src in "$base/projects/$key" "$base/projects/$key"-*; do
      [[ -d $src ]] || continue
      name="$(basename "$src")"
      if [[ ! -e "$dir/projects/$name" ]]; then
        cp -Rp "$src" "$dir/projects/$name"
        echo "copied   history $name"
      fi
    done
  done

  line="$(printf '%s\t%s' "$folder" "$dir")"
  if ! grep -qxF "$line" "$map"; then
    printf '%s\n' "$line" >> "$map"
    echo "mapped   $folder -> $dir"
  fi
done

echo "done     $dir"
