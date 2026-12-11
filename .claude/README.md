# .claude

hooks/protect-files.sh is a Claude Code PreToolUse hook. It blocks Edit, Write, MultiEdit and NotebookEdit on any path listed in hooks/protected-paths.txt.

## Requirements on every machine that runs Claude Code here

bash. On Windows that is Git Bash, which Claude Code already needs.

One JSON parser, tried in this order: jq, python3 or python, powershell.exe or pwsh. Windows always has powershell.exe, so the hook works there without extra installs. jq is the fastest option.

Install jq on Windows (run as current user):

    winget install jqlang.jq

Install jq on Debian or Ubuntu (run as root):

    apt install -y jq

Check it (run as current user):

    jq --version

## Behavior

If no parser works, the hook fails closed and blocks every Edit and Write, not only protected paths. The error says "can't read hook input".

The hook protects its own files and .claude/settings.json. Change them by hand outside Claude Code.

Shell commands (Bash, PowerShell) are not covered.
