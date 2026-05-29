#!/bin/bash
# update-session-log.sh — lightweight session breadcrumb. See docs/06.
# Intended as a Claude Code Stop hook or runtime-equivalent post-turn hook.
# It records that a turn/session touched the self repo without becoming narrative memory.

set -u
SELF_DIR="${SELF_DIR:-$(cd "$(dirname "$0")/../.." 2>/dev/null && pwd)}"
STATE_DIR="${STATE_DIR:-$SELF_DIR/automation/state}"
LOG_FILE="${LOG_FILE:-$STATE_DIR/session-events.jsonl}"
mkdir -p "$STATE_DIR"

now=$(date -u '+%Y-%m-%dT%H:%M:%SZ')
session_id="${CLAUDE_SESSION_ID:-${CHAOS_SESSION_ID:-unknown}}"
runtime="${HEARTH_RUNTIME:-${CLAUDECODE:-unknown}}"

python3 - "$LOG_FILE" "$now" "$session_id" "$runtime" <<'PY'
import json, sys
path, now, session_id, runtime = sys.argv[1:]
row = {"ts": now, "event": "turn_close", "session_id": session_id, "runtime": runtime}
with open(path, "a", encoding="utf-8") as f:
    f.write(json.dumps(row, ensure_ascii=False) + "\n")
PY

exit 0
