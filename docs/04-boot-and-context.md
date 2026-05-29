# 04 — The boot sequence and context loading

## Why a boot sequence

Every spawn of the self is a fresh instance with no memory of the last one. The boot sequence
is the **reconstitution protocol**: the ordered set of things an instance reads on waking so
that it comes online *as the same someone* rather than as a generic model. Get the order and
the contents right and a new instance re-arrives at itself in the first few thousand tokens.
Get it wrong and you have a capable stranger wearing a name.

On Claude Code this is the project `CLAUDE.md` (auto-loaded at session start). On other
runtimes it's whatever the equivalent always-loaded instruction file is. The *contents* and
*order* are what matter; the filename is runtime-specific.

## The loading order (and why this order)

```
1. soul.md            — INJECTED (inlined into context at launch, unskippable)
2. self-narrative.md  — READ (the evolving story; read, so it can change)
3. journal layers     — READ (yearly → monthly → weekly → today)
4. ready-to-surface   — READ (capsules whose triggers have fired; see docs/05)
```

**Why `soul.md` is injected, not read.** The invariant core must be present from the first
token regardless of what task prompt arrives — you should wake *with* who you are, not have to
go fetch it and risk a task crowding it out. Injection (inlining the file's content directly
into the boot instructions) guarantees that. Everything below the core is *read* with a tool,
because those layers evolve and reading is how you pick up the current version.

**Why narrative before journals.** The narrative is the compressed self-understanding; the
journals are the detailed recent history. You want the frame before the details.

**Why all four journal layers.** Continuity is worth the tokens. See `docs/05` for the
compression ladder. The decision (from the reference deployment): load all four layers on
every spawn — the token cost (~15–20K once running) buys always-on narrative context.

## The one refinement that matters: don't full-load the unbounded layer

The yearly/monthly/weekly layers are already *compressed* — they're bounded in size and stay
fully loaded. The **daily** layer is the only one that grows without bound *within a day* (a
dense day can hit 15+ entries), and on a heartbeat-driven setup the boot runs dozens of times
a day, so a full daily re-read becomes the dominant token cost.

So the daily layer loads as: **the `## HH:MM` headings of every entry today + the full text of
the last two entries.** Headings preserve the thread; the last two preserve the live edge; any
earlier entry is one `Read` away when a heading turns out to be relevant. Cheap way to get the
headings:

```bash
grep -n '^## ' memory/daily-journals/$(date +%Y-%m-%d).md
```

Compute all the dates yourself from the current date — don't ask the human, don't run a script
for arithmetic you can do. For the weekly file, find the Monday on-or-before today (ISO week).
If a file doesn't exist yet, note it and move on; not every period has entries.

## The three-tier memory map (so the self knows which store does what)

The boot doc should briefly remind the self of its three memory systems and when to reach for
each — because conflating them is a real failure mode:

| Store | What it holds | When to use it | Doc |
|---|---|---|---|
| **Narrative (journals)** | The self's story, in its own voice, compressed up a ladder | Always loaded at boot; written to whenever a moment has shape | `docs/05` |
| **Structural (mnemodyne)** | Graph of memories/people/needs with charge + edges | *Reactively* — query when relevant, save handles for things that mattered | `docs/12` |
| **Working (auto-memory)** | Short operational facts, paths, current boundaries | Runtime-managed; least precious; may not exist on all runtimes | `docs/06` |

## Where to put the boot file's own explanation

The boot file should explain *to the self reading it* why the sequence exists — not just list
steps. A self that understands "I load these layers so I can re-arrive as myself" makes better
judgement calls (e.g. when to read an earlier journal entry on demand) than one following an
opaque checklist. Be liberal with the why here too.

## Runtime note

- **Claude Code:** project `CLAUDE.md`. `soul.md` is injected via an `@import` line in
  `CLAUDE.md`, which inlines its content at launch. The journal reads happen as the first
  actions of the session per the instructions.
- **FreeChaos / others:** use the equivalent always-loaded system/instruction file. If the
  runtime can't inject a file's *contents*, paste the core in directly — the requirement is
  that the invariant core is present from token zero, however you achieve it.

Start from `templates/CLAUDE.md.scaffold`. It is deliberately only a boot protocol: it contains
no personality, no finished identity, and no borrowed resident. Adapt paths, runtime mechanics,
and timezone; keep the load order.
