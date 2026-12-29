# Shared by install-hooks.sh and uninstall-hooks.sh.
jq=/usr/bin/jq
helper="$HOME/.agentcat/bin/agentcat-hook"
claude_file="${CLAUDE_CONFIG_DIR:-$HOME/.claude}/settings.json"
codex_file="${CODEX_HOME:-$HOME/.codex}/hooks.json"

# jq function that removes AgentCat's own hooks and any containers left empty by that.
strip_agentcat='
def strip_agentcat:
  if .hooks then
    .hooks |= (with_entries(.value |= (
        map(if any(.hooks[]?; (.command // "") | contains("/.agentcat/bin/agentcat-hook"))
            then (.hooks |= map(select((.command // "") | contains("/.agentcat/bin/agentcat-hook") | not)))
                 | select(.hooks | length > 0)
            else . end)))
      | with_entries(select(.value | length > 0)))
    | if .hooks == {} then del(.hooks) else . end
  else . end;'

# apply <file> <jq program> [jq args...]: edits a JSON file in place, with a backup, only if it changes.
apply() {
  local file=$1 program=$2 current new
  shift 2
  if [[ -s $file ]]; then current=$(cat "$file"); else current='{}'; fi
  new=$($jq "$@" "$strip_agentcat $program" <<<"$current") || { echo "Skipped $file: it isn't valid JSON" >&2; return 1; }
  if [[ "$($jq -c . <<<"$current")" == "$($jq -c . <<<"$new")" ]]; then
    echo "No change: $file"
    return
  fi
  if [[ -e $file ]]; then
    local base backup n=1
    base="$file.agentcat-$(date +%Y%m%d-%H%M%S)"
    backup=$base
    while [[ -e $backup ]]; do backup="$base-$((n++))"; done # never overwrite a backup
    cp -p "$file" "$backup" || return 1 # callers that use || turn off set -e in here
    echo "Backup: $backup"
  else
    (umask 077; : > "$file") || return 1
  fi
  printf '%s\n' "$new" > "$file" || return 1 # writing in place keeps permissions and symlinks
  echo "Updated: $file"
}
