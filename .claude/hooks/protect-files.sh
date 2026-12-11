#!/bin/bash
# protect-files.sh: PreToolUse hook. Exit 2 blocks the tool call and sends stderr to the agent.
# Patterns live in .claude/hooks/protected-paths.txt, one bash glob per line, matched
# against the path relative to the project root. Lines starting with # are comments.

INPUT=$(cat)

# Fail closed if jq is missing or the input can't be parsed.
FILE_PATH=$(printf '%s' "$INPUT" | jq -er '.tool_input.file_path // .tool_input.notebook_path // ""') || { echo "Blocked: can't read hook input (is jq installed?)" >&2; exit 2; }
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
