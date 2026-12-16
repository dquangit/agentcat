#!/bin/bash
# Adds AgentCat's hooks to Claude Code and Codex. Safe to run again.
set -euo pipefail
source "$(dirname "$0")/hooks-common.sh"
[[ -x $helper ]] || { echo "Run scripts/build-app.sh first: $helper is missing" >&2; exit 1; }

shared='["SessionStart","UserPromptSubmit","PreToolUse","PostToolUse","PermissionRequest","SubagentStart","SubagentStop","Stop","Interrupt","SessionEnd"]'
add='strip_agentcat | reduce $events[] as $e (.; .hooks[$e] += [{hooks: [$hook]}])'
status=0

if [[ -d $(dirname "$claude_file") ]]; then
  apply "$claude_file" "$add" \
    --argjson events "$($jq -c '. + ["PostToolUseFailure","StopFailure","Notification"]' <<<"$shared")" \
    --argjson hook "$($jq -n --arg c "$helper" '{type: "command", command: $c, args: ["claude"], timeout: 2}')" || status=1
fi
if [[ -d $(dirname "$codex_file") ]]; then
  apply "$codex_file" "$add" \
    --argjson events "$shared" \
    --argjson hook "$($jq -n --arg c "\"$helper\" codex" '{type: "command", command: $c, timeout: 2}')" || status=1
  echo "Codex: run /hooks once in Codex to trust the new hooks."
fi
exit $status
