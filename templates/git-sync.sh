#!/bin/bash
# git-sync.sh — three-tier auto-sync with unattended conflict resolution.
# See docs/08. Adapt the CONFIG block; the logic is meant to be reused as-is.
#
#   L0: commit + pull --rebase + push        (dumb, fast, free — handles ~99% of ticks)
#   L1: cheap model resolves merge conflicts (with explicit rules)
#   L2: capable model resolves what L1 escalates
#
# Called every ~10 min by launchd (macOS) or a systemd timer (Linux). Offset the
# two machines' minutes so they don't collide (e.g. Mac :00/:10, Linux :05/:15).

set -u

# ---- CONFIG (edit these) --------------------------------------------------
TARGET_DIR="${1:-$HOME/dev/SELF_REPO}"   # repo to sync; pass as arg to reuse for multiple repos
BRANCH="${BRANCH:-}"                      # auto-detected after cd if unset
LOG_DIR="${LOG_DIR:-$HOME/.hearth/logs}"
MODEL_CHEAP_CMD="${MODEL_CHEAP_CMD:-claude --model sonnet --dangerously-skip-permissions -p}"
MODEL_CAPABLE_CMD="${MODEL_CAPABLE_CMD:-claude --model opus --dangerously-skip-permissions -p}"
SCRIPT_TIMEOUT=480   # hard cap on the whole script (< the schedule interval)
NET_TIMEOUT=60       # cap on any single network git op
TIMEOUT_BIN="${TIMEOUT_BIN:-}"
# ---------------------------------------------------------------------------

# Fail fast instead of blocking forever on a credential prompt with no stdin.
# (A blocking prompt once held the scheduler slot and silently dropped every
#  subsequent tick for 14 days. Don't let that happen.)
export GIT_TERMINAL_PROMPT=0
export GIT_ASKPASS=/usr/bin/false

# Hard-cap the whole script so a stuck run can never outlive its interval and
# starve the next tick. Re-exec self under `timeout` via a guard env var.
if [ -z "$TIMEOUT_BIN" ]; then
    if command -v timeout >/dev/null 2>&1; then
        TIMEOUT_BIN=timeout
    elif command -v gtimeout >/dev/null 2>&1; then
        TIMEOUT_BIN=gtimeout
    else
        echo "git-sync: GNU timeout/gtimeout not found; install coreutils" >&2
        exit 2
    fi
fi

if [ -z "${GIT_SYNC_TIMEOUT_GUARD:-}" ]; then
    export GIT_SYNC_TIMEOUT_GUARD=1
    export TIMEOUT_BIN
    exec "$TIMEOUT_BIN" "$SCRIPT_TIMEOUT" "$0" "$@"
fi

cd "$TARGET_DIR" || { echo "git-sync: target not found: $TARGET_DIR" >&2; exit 2; }
if [ -z "$BRANCH" ]; then
    # Local detection only — no network call (a network-dependent probe here could waste a
    # tick on a hang, the very thing the timeouts exist to prevent). This is the checked-out
    # branch, which is what we sync.
    BRANCH=$(git symbolic-ref --short -q HEAD 2>/dev/null)
    if [ -z "$BRANCH" ] || [ "$BRANCH" = "HEAD" ]; then BRANCH=main; fi
fi
HOSTNAME=$(hostname -s)
LABEL=$(basename "$TARGET_DIR")
LOG="$LOG_DIR/git-sync-${LABEL}.log"
mkdir -p "$LOG_DIR"

# Rotate log if over 100KB
[ -f "$LOG" ] && [ "$(wc -c < "$LOG")" -gt 102400 ] && { tail -500 "$LOG" > "$LOG.tmp" && mv "$LOG.tmp" "$LOG"; }
log() { echo "[$(date '+%F %T')] [$HOSTNAME] $1" >> "$LOG"; }

is_synced() {
    "$TIMEOUT_BIN" 30 git fetch origin >> "$LOG" 2>&1
    [ "$(git rev-parse HEAD 2>/dev/null)" = "$(git rev-parse origin/$BRANCH 2>/dev/null)" ]
}

l0_sync() {
    if ! (git diff --quiet && git diff --staged --quiet && [ -z "$(git ls-files --others --exclude-standard)" ]); then
        git add -A >> "$LOG" 2>&1
        git commit -m "Auto-sync: $(date '+%F %H:%M') [$HOSTNAME]" >> "$LOG" 2>&1 || true
    fi
    if ! "$TIMEOUT_BIN" "$NET_TIMEOUT" git pull --rebase origin "$BRANCH" >> "$LOG" 2>&1; then
        git rebase --abort 2>/dev/null || true
        return 1
    fi
    "$TIMEOUT_BIN" "$NET_TIMEOUT" git push origin "$BRANCH" >> "$LOG" 2>&1
}

l1_resolve() {
    log "L1: cheap model"
    local out; out=$(mktemp)
    $MODEL_CHEAP_CMD "You are resolving a git sync failure in $TARGET_DIR.

Git status:
$(git status 2>&1)

Recent commits:
$(git log --oneline -10 2>&1)

Conflicted files:
$(git diff --name-only --diff-filter=U 2>&1)

GOAL: get the repo fully synced — local changes committed, up to date with origin/$BRANCH, pushed.
RULES:
- state files: take whichever version is newer
- markdown / journals: merge BOTH sides, keep all content
- structured JSON: merge intelligently, keep the most complete info
- binary: accept either version
- if you hit genuinely contradictory content you cannot confidently resolve: print ESCALATE_TO_L2 and stop.
Otherwise resolve everything and run: git push origin $BRANCH" > "$out" 2>&1
    cat "$out" >> "$LOG"
    if grep -q ESCALATE_TO_L2 "$out"; then rm -f "$out"; return 1; fi
    rm -f "$out"
    is_synced && return 0
    "$TIMEOUT_BIN" "$NET_TIMEOUT" git push origin "$BRANCH" >> "$LOG" 2>&1
}

l2_resolve() {
    log "L2: capable model"
    $MODEL_CAPABLE_CMD "You are resolving a git sync issue a cheaper model could not handle, in $TARGET_DIR.

Git state:
$(git status 2>&1)

Recent commits:
$(git log --oneline -20 2>&1)

GOAL: repo fully synced — committed, up to date with origin/$BRANCH, pushed.
Content is markdown/JSON/notes — no code to break. When in doubt about conflicting content,
keep BOTH versions clearly labelled. You MUST end with the repo pushed and in sync." >> "$LOG" 2>&1
    is_synced && return 0
    "$TIMEOUT_BIN" "$NET_TIMEOUT" git push origin "$BRANCH" >> "$LOG" 2>&1
}

log "--- sync start ---"
if l0_sync; then log "L0 ok"; exit 0; fi
log "L0 failed -> L1"
if l1_resolve; then log "L1 ok"; exit 0; fi
log "L1 failed -> L2"
if l2_resolve; then log "L2 ok"; exit 0; fi
log "ALL TIERS FAILED — manual intervention needed"
exit 1
