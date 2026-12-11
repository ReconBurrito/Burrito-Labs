#!/bin/bash
# protect-files.sh: PreToolUse hook. Exit 2 blocks the tool call and sends stderr to the agent.
# Patterns live in .claude/hooks/protected-paths.txt, one bash glob per line, matched
# against the path relative to the project root. Lines starting with # are comments.
# Needs bash (Git Bash on Windows) and one JSON parser: jq, python3/python, or powershell.exe.
# With no parser it fails closed and blocks every Edit/Write. See .claude/README.md.

INPUT=$(cat)

parse_jq() { command -v jq >/dev/null 2>&1 || return 1; printf '%s' "$INPUT" | jq -er '.tool_input.file_path // .tool_input.notebook_path // ""'; }
parse_py() {
  local py
  for py in python3 python; do
    command -v "$py" >/dev/null 2>&1 || continue
    printf '%s' "$INPUT" | "$py" -I -c 'import json,sys; t=json.load(sys.stdin).get("tool_input") or {}; print(t.get("file_path") or t.get("notebook_path") or "")' 2>/dev/null && return 0
  done
  return 1
}
parse_ps() {
  local ps
  for ps in powershell.exe pwsh; do
    command -v "$ps" >/dev/null 2>&1 || continue
    printf '%s' "$INPUT" | "$ps" -NoProfile -NonInteractive -Command '$ErrorActionPreference = "Stop"; try { $j = [Console]::In.ReadToEnd() | ConvertFrom-Json; $t = $j.tool_input; if ($t.file_path) { $t.file_path } elseif ($t.notebook_path) { $t.notebook_path } else { "" } } catch { exit 1 }' 2>/dev/null && return 0
  done
  return 1
}

if ! FILE_PATH=$(parse_jq) && ! FILE_PATH=$(parse_py) && ! FILE_PATH=$(parse_ps); then
  echo "Blocked: can't read hook input. Install jq (winget install jqlang.jq) or Python, or check the input." >&2
  exit 2
fi
FILE_PATH="${FILE_PATH%$'\r'}"
[ -z "$FILE_PATH" ] && exit 0

# Normalize Windows separators and make the path relative to the project root.
FILE_PATH="${FILE_PATH//\\//}"
ROOT="${CLAUDE_PROJECT_DIR:-$PWD}"
ROOT="${ROOT//\\//}"
REL="${FILE_PATH#"$ROOT"/}"
REL="${REL#./}"

LIST="$ROOT/.claude/hooks/protected-paths.txt"
[ -r "$LIST" ] || { echo "Blocked: protected-paths.txt missing at $LIST" >&2; exit 2; }

shopt -s nocasematch
while IFS= read -r pattern || [ -n "$pattern" ]; do
  pattern="${pattern%$'\r'}"
  case "$pattern" in ''|'#'*) continue ;; esac
  # shellcheck disable=SC2053
  if [[ "$REL" == $pattern || "$FILE_PATH" == $pattern ]]; then
    echo "Blocked: $REL matches protected pattern '$pattern'. Ask the owner to change it by hand." >&2
    exit 2
  fi
done < "$LIST"

exit 0
