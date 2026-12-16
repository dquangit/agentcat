#!/bin/bash
# Builds AgentCat, installs it to ~/Applications and starts it.
set -euo pipefail
cd "$(dirname "$0")/.."

# xcrun picks Xcode's Swift even if another toolchain comes first on PATH.
/usr/bin/xcrun swift build -c release
bin=$(/usr/bin/xcrun swift build -c release --show-bin-path)

stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT
app="$stage/AgentCat.app"
mkdir -p "$app/Contents/MacOS"
cp "$bin/AgentCat" "$app/Contents/MacOS/"
cat > "$app/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleIdentifier</key><string>local.agentcat</string>
    <key>CFBundleName</key><string>AgentCat</string>
    <key>CFBundleExecutable</key><string>AgentCat</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleShortVersionString</key><string>1.0</string>
    <key>CFBundleVersion</key><string>1</string>
    <key>LSMinimumSystemVersion</key><string>15.0</string>
    <key>LSUIElement</key><true/>
    <key>NSHighResolutionCapable</key><true/>
</dict>
</plist>
PLIST
codesign --force --sign "${AGENTCAT_SIGN_IDENTITY:--}" "$app"

# The hook helper keeps a fixed path, so rebuilding never changes the hook definitions.
mkdir -p "$HOME/.agentcat/bin"
cp "$bin/agentcat-hook" "$HOME/.agentcat/bin/agentcat-hook.new"
mv -f "$HOME/.agentcat/bin/agentcat-hook.new" "$HOME/.agentcat/bin/agentcat-hook"

dest="$HOME/Applications/AgentCat.app"
pkill -f "^$dest/Contents/MacOS/AgentCat" && sleep 0.5 || true
mkdir -p "$HOME/Applications"
rm -rf "$dest"
mv "$app" "$dest"
open "$dest"
echo "Installed $dest"
echo "Next: scripts/install-hooks.sh"
