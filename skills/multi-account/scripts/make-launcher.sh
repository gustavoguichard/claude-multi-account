#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat >&2 <<'EOF'
usage: make-launcher.sh <app-path> <slug|default> [hue-radians] [preview.png]
  default        opens the plain Claude instance (~/Library/Application Support/Claude)
  <slug>         opens an instance with its own data folder Claude-<slug> and
                 CLAUDE_CONFIG_DIR=~/.claude-<slug>
  hue-radians    icon hue shift, 0 keeps Claude's icon
  preview.png    also write a 512px PNG of the icon there
EOF
  exit 64
}
[[ $# -ge 2 ]] || usage
app=$1
slug=$2
hue=${3:-0}
preview=${4:-}
claude=/Applications/Claude.app
here="$(cd "$(dirname "$0")" && pwd)"

[[ -d $claude ]] || { echo "Claude desktop not found at $claude" >&2; exit 69; }
[[ $slug == default || $slug =~ ^[a-z0-9][a-z0-9-]*$ ]] || usage
[[ $app == *.app ]] || { echo "app path must end in .app" >&2; exit 64; }

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

if [[ $slug == default ]]; then
  cat > "$work/launch.sh" <<'EOF'
#!/bin/bash
pid=$(pgrep -f '^/Applications/Claude.app/Contents/MacOS/Claude$' | head -1)
if [[ -n $pid ]]; then echo "$pid"; exit 0; fi
open -n /Applications/Claude.app
EOF
else
  cat > "$work/launch.sh" <<EOF
#!/bin/bash
pid=\$(pgrep -f '^/Applications/Claude.app/Contents/MacOS/Claude --user-data-dir=.*/Claude-$slug\$' | head -1)
if [[ -n \$pid ]]; then echo "\$pid"; exit 0; fi
open -n /Applications/Claude.app --env "CLAUDE_CONFIG_DIR=\$HOME/.claude-$slug" --args "--user-data-dir=\$HOME/Library/Application Support/Claude-$slug"
EOF
fi
chmod +x "$work/launch.sh"

cat > "$work/applet.applescript" <<'EOF'
set pidText to do shell script quoted form of (POSIX path of (path to resource "launch.sh"))
if pidText is not "" then
	tell application "System Events" to set frontmost of (first process whose unix id is (pidText as integer)) to true
end if
EOF

src_icns="$claude/Contents/Resources/$(defaults read "$claude/Contents/Info.plist" CFBundleIconFile)"
[[ $src_icns == *.icns ]] || src_icns="$src_icns.icns"
icns="$work/icon.icns"
cp "$src_icns" "$icns"

if [[ $hue != 0 ]]; then
  if xcrun --find swiftc >/dev/null 2>&1; then
    iconutil -c iconset -o "$work/src.iconset" "$src_icns"
    xcrun swiftc -O "$here/hue.swift" -o "$work/hue" 2>/dev/null
    mkdir "$work/out.iconset"
    for png in "$work/src.iconset"/*.png; do
      "$work/hue" "$png" "$work/out.iconset/$(basename "$png")" "$hue"
    done
    iconutil -c icns -o "$icns" "$work/out.iconset"
  else
    echo "swiftc not found (xcode-select --install); keeping Claude's icon" >&2
  fi
fi

mkdir -p "$(dirname "$app")"
rm -rf "$app"
osacompile -o "$app" "$work/applet.applescript"
cp "$work/launch.sh" "$app/Contents/Resources/launch.sh"
rm -f "$app/Contents/Resources/Assets.car"
plutil -remove CFBundleIconName "$app/Contents/Info.plist" 2>/dev/null || true
cp "$icns" "$app/Contents/Resources/applet.icns"
codesign --force -s - "$app" 2>/dev/null
codesign -v "$app"
touch "$app"
/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -f "$app"

if [[ -n $preview ]]; then
  iconutil -c iconset -o "$work/preview.iconset" "$icns"
  cp "$work/preview.iconset/icon_512x512.png" "$preview"
  echo "preview $preview"
fi

echo "built $app ($slug)"
