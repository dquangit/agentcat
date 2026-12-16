#!/bin/bash
# Builds AgentCat from source, installs it to ~/Applications and starts it.
set -euo pipefail
stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT
"$(dirname "$0")/bundle.sh" "$stage"
"$stage/install.sh"
echo "Next: scripts/install-hooks.sh"
