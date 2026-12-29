#!/bin/bash
# bundle.sh <folder> [swift build options]: builds AgentCat and puts everything needed to install it in a folder.
set -euo pipefail
out=$1
shift
cd "$(dirname "$0")/.."
version=$(cat VERSION)

# xcrun picks Xcode's Swift even if another toolchain comes first on PATH.
/usr/bin/xcrun swift build -c release "$@"
bin=$(/usr/bin/xcrun swift build -c release "$@" --show-bin-path)

app="$out/AgentCat.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp assets/AppIcon.icns "$app/Contents/Resources/"
cp "$bin/AgentCat" "$app/Contents/MacOS/"
cp scripts/{install-hooks.sh,uninstall-hooks.sh,hooks-common.sh} "$app/Contents/Resources/" # run from the cat's menu
cat > "$app/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleIdentifier</key><string>local.agentcat</string>
    <key>CFBundleName</key><string>AgentCat</string>
    <key>CFBundleExecutable</key><string>AgentCat</string>
    <key>CFBundleIconFile</key><string>AppIcon</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleShortVersionString</key><string>$version</string>
    <key>CFBundleVersion</key><string>$version</string>
    <key>LSMinimumSystemVersion</key><string>15.0</string>
    <key>LSUIElement</key><true/>
    <key>NSHighResolutionCapable</key><true/>
</dict>
</plist>
PLIST
cp "$bin/agentcat-hook" "$out/"
# Debug records hold the paths of the folder this was built in.
strip -Sx "$app/Contents/MacOS/AgentCat" "$out/agentcat-hook" 2>/dev/null
codesign --force --sign "${AGENTCAT_SIGN_IDENTITY:--}" "$app" "$out/agentcat-hook"
cp scripts/install.sh LICENSE "$out/"
