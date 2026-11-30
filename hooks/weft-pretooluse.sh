#!/usr/bin/env bash
# Weft PreToolUse guard — blocks commands guarded to non-current steps.
# Fast path: exits immediately if no active workflow.
set -euo pipefail
[ -n "${CLAUDE_PLUGIN_ROOT:-}" ] || exit 0

DIR="${CLAUDE_PROJECT_DIR:-.}"
INPUT=""
if [ ! -f "$DIR/.claude/weft/state.json" ]; then
  # The workflow may live in another folder, e.g. a git worktree (weft#12):
  # look in the hook input's cwd, then in that cwd's git toplevel.
  INPUT=$(cat)
  CWD=$(printf '%s' "$INPUT" | sed -n 's/.*"cwd" *: *"\([^"]*\)".*/\1/p' | head -n 1)
  [ -n "$CWD" ] || exit 0
  DIR="$CWD"
  [ -f "$DIR/.claude/weft/state.json" ] || DIR=$(git -C "$CWD" rev-parse --show-toplevel 2>/dev/null) || exit 0
fi
STATE="$DIR/.claude/weft/state.json"
[ -f "$STATE" ] || exit 0

# Fast bail: no non-empty guards anywhere → no python cold-start. Empty guards
# serialize as `"guards": []`; a non-empty array opens the bracket at line end.
grep -qE '"guards": \[$' "$STATE" || exit 0

[ -n "$INPUT" ] || INPUT=$(cat)
# Keep stderr separate: Claude Code shows an exit-2 block's stderr to the model.
echo "$INPUT" | CLAUDE_PROJECT_DIR="$DIR" python3 "${CLAUDE_PLUGIN_ROOT}/core/cli.py" guard
