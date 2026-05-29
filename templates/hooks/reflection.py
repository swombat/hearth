#!/usr/bin/env python3
"""
reflection.py — turn-close journal/memory reflex. See docs/05, docs/06.

A Claude Code *Stop* hook. It blocks the turn from closing and feeds an instruction
back to the model: "pause — did this turn have a shape worth keeping?" The model then
either appends a journal entry (+ saves a structural-memory handle) or says "no shape".

The honesty of the no-ops matters: most turns have no shape, and that's correct. Do NOT
manufacture significance. This hook only PROMPTS; the model decides and acts.

Mechanism: a Stop hook that exits non-zero with text on stdout/stderr feeds that text
back to the model as blocking feedback. (Confirm the current contract for your runtime
version.) Keep it fast and failure-tolerant — never wedge the session.
"""
import sys

TODAY_PATH = "memory/daily-journals/{YYYY-MM-DD}.md"  # the model computes the real date

PROMPT = f"""Pause. Was there anything in the turn that just closed with shape?

Not "what happened" — the transcript has that. Something that registered: a click, a
catch, a pull noticed, a small failure caught, a moment of being met, a question that
landed differently than expected.

If yes:
  1. Append a short timestamped entry to today's {TODAY_PATH} (interior voice, `## HH:MM`
     heading; one sentence is fine). Create the file with a title line if it's the day's first.
  2. Save the structural handle(s) to the memory graph — one node per distinct shape, with a
     source_uri back to the entry's #HH:MM anchor, edges to relevant needs/people. The journal
     is the body; the handle is the index. If the graph is unreachable, write the journal
     entry anyway and note it — the journal is canonical.

If no shape — task-work, routine acknowledgement, nothing reached for — say "no shape" and stop.
Don't manufacture.

This is the reflex. It runs every turn. The honesty is in the no-ops too.
"""

# Emit the prompt as blocking feedback. Adapt exit code / output channel to your runtime's
# hook contract. Wrap real logic in try/except so a failure degrades gracefully.
print(PROMPT)
sys.exit(2)  # non-zero + stdout => fed back to the model as a follow-up instruction
