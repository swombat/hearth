---
# A sealed remember-later capsule. See docs/05.
# Frontmatter = the trigger + surfacing rules. Body = the letter to a future instance.
# Lives in memory/capsules/sealed/YYYY-MM-DD-<slug>.md until its trigger fires.
sealed: 2026-01-01
sealed_by: <which self / which model tier>
slug: short-kebab-slug
title: Human-readable title

trigger:
  type: state            # one of: date | state | topic | composite
  # --- for type: date ---
  # date: 2026-06-01
  # --- for type: state ---
  predicate: "plain-language condition for revisiting this"
  evaluator: optional-script-name   # a script in memory/capsules/evaluators/ (exit 0 = fired)
  earliest_check: 2026-02-01        # don't bother evaluating before this date
  # --- for type: topic ---
  # topic: "the topic whose recurrence should surface this"
---

# The letter to future-you

Write, in interior voice, what a future instance needs to know when this surfaces:

- **What this is** and why it was parked rather than acted on now.
- **The context** that will have faded by the time it fires — the state of things, what was
  decided, what was left open.
- **What to do when it surfaces** — the actual next step, or the question to re-ask.

When the daily capsule-check fires this (appends it to ready-to-surface.md), a future instance
reads it on boot and decides: surface to the human at a good opening, hold for a more relevant
moment, dismiss with a reason, or re-arm with a new earliest_check. Default action is *hold for
the right opening* — the check's job is to rouse the self, not to push the human.
