#!/bin/bash
# Redraws the app icon, assets/AppIcon.icns, from the cat artwork. Run it after changing how the cats look.
set -euo pipefail
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
mkdir "$work/AppIcon.iconset"
/usr/bin/xcrun swift run AgentCat --icon "$work/AppIcon.iconset"
iconutil --convert icns --output assets/AppIcon.icns "$work/AppIcon.iconset"
