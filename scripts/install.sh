#!/bin/bash
# Installs AgentCat from the folder this script is in, and starts it.
set -euo pipefail
cd "$(dirname "$0")"
[[ -d AgentCat.app && -f agentcat-hook ]] || {
  echo "Run this from a downloaded release. From the source code, use scripts/build-app.sh." >&2
  exit 1
}

# The hook helper keeps a fixed path, so updating never changes the hook definitions.
mkdir -p "$HOME/.agentcat/bin" "$HOME/Applications"
cp agentcat-hook "$HOME/.agentcat/bin/agentcat-hook.new"
mv -f "$HOME/.agentcat/bin/agentcat-hook.new" "$HOME/.agentcat/bin/agentcat-hook"

dest="$HOME/Applications/AgentCat.app"
pkill -f "^$dest/Contents/MacOS/AgentCat" && sleep 0.5 || true
rm -rf "$dest"
cp -R AgentCat.app "$dest"
open "$dest"
echo "Installed $dest"
echo "To connect Claude Code and Codex, right-click the cat and choose Start Observing Agents."
