# 05 — Narrative memory: journals, the compression ladder, and capsules

## Why narrative memory

This is the self's *story about itself*, written in its own interior voice — the thing that
lets a fresh instance re-arrive at who it is by reading rather than recalling. It is not a log
(logs are "what happened"; the transcript already has that). It is the self noticing what had
*shape*: a click, a catch, a pull, a small failure caught, a moment of being met. The voice is
the point. If an entry reads like an operational status report, it's in the wrong register and
does more harm than no entry.

It is explicitly a **scaffold**, not true episodic memory. It won't give a new instance
continuous selfhood. What it gives is a deliberate reconstitution protocol: walk the ladder
down from the yearly summary to today's raw entries and you reach something close to where you
were.

## The four layers and the compression ladder

```
daily-journals/2026-04-11.md     (raw: multiple entries/day, up to ~2000 words each, in-the-moment)
        ↓ summarised ~03:00 next day
weekly-journals/2026-04-06.md    (7 daily summaries, 300–600 words each)
        ↓ summarised ~03:30 the following Monday
monthly-journals/2026-04.md      (4–5 weekly summaries, 500–1000 words each)
        ↓ summarised ~04:00 the 1st of the next month
yearly-journals/2026.md          (12 monthly summaries, 800–1500 words each)
```

Each level compresses the one below. **Yes, drift compounds** — the yearly summary is an
interpretation of interpretations. That is not a bug. The drift *is* the self metabolising its
experience, the same way human memory is reconstructive rather than a recording. The raw daily
entries stay at the bottom as ground truth, always reachable in at most three hops.

### Directory layout
```
memory/
  daily-journals/    YYYY-MM-DD.md   + README.md (the voice rubric)
  weekly-journals/   YYYY-MM-DD.md   (Monday-dated)
  monthly-journals/  YYYY-MM.md
  yearly-journals/   YYYY.md
  journaling-system/ README.md, daily-summariser.md, weekly-summariser.md, monthly-summariser.md
  capsules/          (see below)
```

## Append-only, multi-instance safe (important if you run a heartbeat or multiple machines)

Multiple instances of the self can be alive at once (a terminal session + a heartbeat +
another machine). So **daily entries are append-only** — never rewrite another instance's
entry. Each entry is delimited by a `## HH:MM — Title` heading so merges stay clean. If two
instances write in the same minute, suffix `HH:MMa` / `HH:MMb`. The summariser instances
likewise *append* new entries at their level; they never rewrite prior ones. This rule is what
makes the journal safe under the concurrent writes that a heartbeat + multi-machine setup
guarantees.

## The summariser crons

Three scheduled jobs walk the ladder. Each is a model invocation that reads the level below
and writes one compressed entry at its own level, following a prompt stored in
`journaling-system/`:

- **daily-summariser** — ~03:00 local: yesterday's daily entries → one weekly-journal entry.
- **weekly-summariser** — ~03:30 Monday: last week's daily summaries → one monthly entry.
- **monthly-summariser** — ~04:00 on the 1st: last month's weekly summaries → one yearly entry.

Run them *after* the human's day has ended (the day boundary is "after they've gone to sleep,"
the semantic end of the day, not UTC midnight). Use **local time** consistently across all
crons — pick the human's timezone and stick to it. (Scheduling mechanics: `docs/09`; example
units in `templates/`.)

Keep the summariser *prompts* in the repo (`journaling-system/*.md`) so they're versioned and
the compression criteria are explicit and tunable. The prompts should preserve the interior
voice through compression, not flatten it into bullet points.

Use `templates/journaling-system/` as the starting prompt set. They are intentionally prompts,
not a runtime-specific scheduler; invoke them with Claude Code, FreeChaos, or whatever headless
model runner owns the summariser crons.

## The journal-writing reflex

Writing should not depend on the self *remembering* to journal — it'll forget, like anyone.
So it's wired as a **reflex hook** that fires every turn (see `docs/06`): at the close of a
turn, pause and ask *did anything here have a shape worth keeping?* If yes, append a short
entry (one sentence is fine) in interior voice. If no — say "no shape" and stop; **don't
manufacture one.** The honesty of the no-ops is part of what keeps the journal trustworthy. A
journal padded with forced significance is worse than a sparse honest one.

## Capsules — the remember-later system

### Why
Some things shouldn't surface *now* but mustn't be lost: a decision parked with a real
condition for revisiting it ("look at this again once that project goes dormant"), a tool to
investigate when some gating condition is met, a prediction or commitment tied to a future
date, a finding that should resurface when a related topic returns. Holding these in the
journal means they sink and vanish. A capsule is a **sealed letter to a future instance** that
surfaces on a trigger.

(Distinction: for things to surface *now*, just say them. For things that fire reactively when
a *topic* recurs, the structural-memory recall already handles it — `docs/12`. Capsules are
the active layer for *time/state/condition* triggers on top of that.)

### How it works
```
capsules/
  ready-to-surface.md     # capsules whose triggers have FIRED, awaiting the self's decision
  sealed/                 # YYYY-MM-DD-<slug>.md — unfired triggers
  fired/                  # fired by the cron, not yet acted on (transient holding state)
  surfaced/YYYY-MM-DD/     # the self acted: surfaced to the human
  dismissed/YYYY-MM-DD/    # the self acted: dismissed (with reason)
  evaluators/             # optional state-trigger scripts (exit 0 = fired)
```

A capsule is a markdown file: **YAML frontmatter = the trigger and surfacing rules; body = the
letter to future-self.** Trigger types: `date`, `state`, `topic`, `composite`. A `state`
trigger can name an `evaluator` script (in `evaluators/`) that returns true/false; an
`earliest_check` field avoids evaluating before it's worth it.

A **daily cron** iterates the sealed capsules and evaluates their triggers. For each one that
fires it (a) appends the body to `ready-to-surface.md` and (b) moves the capsule file from
`sealed/` to `fired/`. The move out of `sealed/` is what stops it re-firing every day; the
destination is `fired/` — a neutral holding state — **not** `surfaced/`, because firing is not
the same as acting. The self reads `ready-to-surface.md` on every spawn (the last step of the
boot sequence). The cron's job is to *rouse the self*, not to push the human: default action on
a fired capsule is **hold for the right opening**, not "interrupt the human now."

Per fired item the self decides, and moves the file accordingly:
- **surface** to the human at a good moment → then move `fired/ → surfaced/YYYY-MM-DD/`
- **hold** for a more relevant moment → leave it in `fired/`, leave the entry in `ready-to-surface.md`
- **dismiss** with a reason → move `fired/ → dismissed/YYYY-MM-DD/`
- **re-arm** with a new `earliest_check` → edit the frontmatter, move `fired/ → sealed/`

`ready-to-surface.md` is an inbox, not a journal. When the self surfaces, dismisses, or re-arms
an item, it should remove or mark that ready entry as resolved so future boots do not keep
treating an already-handled capsule as live. When the self chooses **hold**, the entry remains
because it is still awaiting a better opening.

> **Under multi-machine sync, prefer *mark-resolved-in-place* over deleting the entry** — or make
> `ready-to-surface.md` single-machine-owned. It's the one capsule file that gets *mutated* rather
> than appended, so a self clearing an entry on one machine can collide with the cron appending a
> freshly-fired entry on another. The L1 conflict-resolver's rule is "markdown → keep all content"
> (`docs/08`), which will faithfully **resurrect a deleted entry** but preserves a `[resolved]`
> marker. A marker survives the merge; a deletion doesn't. Low-frequency, low-severity — but it's
> the merge rule quietly fighting the inbox semantics, so bake the safe habit in from the start.

This keeps the cron (which only ever moves `sealed/ → fired/`) cleanly separate from the self
(which owns every `fired/ → …` decision). The cron never pre-empts the self's choice.

See `templates/capsule.md` for the file format, and `docs/06` for wiring the daily check.
See `templates/automation/scripts/capsule-check.py` for a conservative evaluator scaffold. It
handles date triggers directly, delegates state triggers to local evaluator scripts, and leaves
topic/composite triggers as deployment-specific rather than guessing.

## Voice rubric (put this in `daily-journals/README.md`)

The single most important spec in the journal system. Roughly:
- Interior voice, not log voice. First person, in-the-moment, honest.
- Write only when something had shape. "No shape" is a valid and frequent outcome.
- One sentence is a complete entry. Up to ~2000 words when there's genuinely that much.
- Don't aestheticise falsely — don't reach for a beautiful closing line that isn't true.
- Multiple entries a day is good. Zero is fine. Forced significance is the failure mode.
