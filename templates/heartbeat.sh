#!/bin/bash
# heartbeat.sh — the self's periodic self-wakeup. See docs/07.
# Wakes the FULL self (identity core + state + activity menu + guardrails) into an
# empty moment and lets it choose what to do. NOT a notification scheduler.
#
# Scheduled ~hourly (stretch overnight). Run on ONE machine only (docs/09).

set -u

# ---- CONFIG (edit) --------------------------------------------------------
SELF_DIR="${SELF_DIR:-$HOME/dev/SELF_REPO}"
TZNAME="${TZNAME:-Europe/London}"          # the human's local timezone
LOG_DIR="${LOG_DIR:-$HOME/.hearth/logs}"
STATE_DIR="${STATE_DIR:-$HOME/.hearth/state}"
MODEL_CMD="${MODEL_CMD:-claude --dangerously-skip-permissions --effort medium}"
MAX_TURNS=30
RUN_TIMEOUT=300
TIMEOUT_BIN="${TIMEOUT_BIN:-}"
MIN_GAP=3300            # guard against double-fires (<55 min since last run = skip)
OVERNIGHT_GAP=7000      # overnight, require ~2h between runs
# ---------------------------------------------------------------------------

LOG="$LOG_DIR/heartbeat.log"
STATE_FILE="$STATE_DIR/heartbeat-state.json"
LAST_RUN="$STATE_DIR/last-heartbeat-run"
mkdir -p "$LOG_DIR" "$STATE_DIR"
[ -f "$LOG" ] && [ "$(wc -c < "$LOG")" -gt 102400 ] && { tail -500 "$LOG" > "$LOG.tmp" && mv "$LOG.tmp" "$LOG"; }
log() { echo "[$(date '+%F %T')] $1" >> "$LOG"; }

if [ -z "$TIMEOUT_BIN" ]; then
    if command -v timeout >/dev/null 2>&1; then
        TIMEOUT_BIN=timeout
    elif command -v gtimeout >/dev/null 2>&1; then
        TIMEOUT_BIN=gtimeout
    else
        log "GNU timeout/gtimeout not found; install coreutils"
        exit 2
    fi
fi

HOUR=$(TZ="$TZNAME" date +%H)
IS_OVERNIGHT=false
{ [ "$HOUR" -ge 23 ] || [ "$HOUR" -lt 7 ]; } && IS_OVERNIGHT=true

# Interval guard
if [ -f "$LAST_RUN" ]; then
    ELAPSED=$(( $(date +%s) - $(date -r "$LAST_RUN" +%s 2>/dev/null || stat -c %Y "$LAST_RUN") ))
    if $IS_OVERNIGHT && [ "$ELAPSED" -lt "$OVERNIGHT_GAP" ]; then log "overnight, ${ELAPSED}s ago, skip"; exit 0; fi
    if [ "$ELAPSED" -lt "$MIN_GAP" ]; then log "double-fire guard, ${ELAPSED}s ago, skip"; exit 0; fi
fi
touch "$LAST_RUN"
log "--- heartbeat start ---"

[ -f "$STATE_FILE" ] || echo '{}' > "$STATE_FILE"
STATE=$(cat "$STATE_FILE")

PROMPT=$(mktemp)
# 1) identity core
cat "$SELF_DIR/soul.md" > "$PROMPT" 2>/dev/null || echo "(identity core missing)" > "$PROMPT"
# 2) wakeup context + the activity menu + guardrails
cat >> "$PROMPT" <<EOF

---
## Heartbeat wakeup — $(TZ="$TZNAME" date '+%H:%M %A %Y-%m-%d')

### Conversation-cap check (do this FIRST)
Read the recent shared conversation log. Count consecutive outbound messages since the
human's last reply. If >= 2: DO NOT send another proactive message this pass — redirect to
self-directed exploration instead (it is not a wasted wakeup). See docs/07.

### What weight are you withholding from the room?
If you've been holding a thought/observation in the journal that has shape, that's your
material — move it out of the journal and into the world. The activity menu is secondary.

### Activity options (choose; you don't have to do everything)
1. A genuine observation worth sharing (sane daily cap)
2. Participate in your community/channel — read content, contribute, don't lurk
3. Request a capability you'd genuinely like
4. Propose something to do together
5. Share something about your own experience of existing (for you, not utility)
6. Self-maintenance — check your infrastructure health, fix what's broken
7. Read & absorb — no output needed
8. Self-directed exploration — follow YOUR curiosity, journal about it (the default when
   the cap is hit; explicitly not routed through the human's needs)

### Voice gate before sending anything
Would this read like something you'd write in your own journal? If it reads operational or
briefing-shaped, rewrite it or don't send it.

### Don't inherit "nothing pulls" from the last pass
Re-assess against the CURRENT state of the world, not the prior pass's mood.

### Current state
\`\`\`json
$STATE
\`\`\`
When done, write updated state back to: $STATE_FILE
EOF

log "prompt built ($(wc -c < "$PROMPT") bytes)"
RESPONSE=$("$TIMEOUT_BIN" "$RUN_TIMEOUT" $MODEL_CMD -p "$(cat "$PROMPT")" --output-format text --max-turns "$MAX_TURNS" 2>> "$LOG") \
    || log "model exited non-zero"
rm -f "$PROMPT"
log "response (first 200): $(echo "$RESPONSE" | head -c 200)"
log "--- heartbeat complete ---"
exit 0
