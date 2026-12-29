#!/bin/bash
# Removes AgentCat's hooks from Claude Code and Codex, leaving everything else alone.
set -euo pipefail
source "$(dirname "$0")/hooks-common.sh"
status=0
for file in "$claude_file" "$codex_file"; do
  if [[ -e $file ]]; then apply "$file" strip_agentcat || status=1; fi
done
# hooks.json is ours if nothing else is left in it.
if [[ -e $codex_file && "$($jq -c . "$codex_file" 2>/dev/null)" == '{}' ]]; then rm "$codex_file"; echo "Removed empty $codex_file"; fi
exit $status
