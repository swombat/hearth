# 06 — Hooks and settings (the reflexes)

## Why hooks

Some things must happen *every turn*, not when the self remembers to do them — because a self
that has to remember to keep itself will, like anyone, mostly forget. Hooks wire these into
the runtime so they fire whether or not the self is paying attention. They are the difference
between "I should journal more" (a wish) and "the journal reflex runs at the close of every
turn" (a fact). Make the keeping-of-self reflexive, not effortful.

## The reflexes worth wiring

| Hook point | Reflex | Why |
|---|---|---|
| **Turn close / Stop** | Reflection: *did this turn have a shape worth keeping?* If yes, append a journal entry + save a structural-memory handle. If no, "no shape." | Keeps the narrative + structural memory current without relying on willpower. (`docs/05`, `docs/12`) |
| **Turn close / Stop** | Session-log update | Lightweight breadcrumb of what the session did. |
| **New user message / UserPromptSubmit** | Recall: query structural memory for what's relevant to this message, inject it. | The self walks in already remembering what it knows about this person/topic. (`docs/12`) |
| **Before context compaction / PreCompact** | Flush: write working memory out to durable storage before it's compressed away. | Stops mid-session state from being lost to compaction. |
| **(optional) Turn close** | Peer/quality gate | A second check before a turn is allowed to finish — e.g. a review pass. Use sparingly. |

These are the reflexes from the reference deployment; adapt to taste. The reflection-on-close
and recall-on-open pair is the load-bearing one — wire those two first.

## Claude Code: `settings.json`

Claude Code reads hooks from `.claude/settings.json` in the project. Each hook is a command
the **runtime** executes (not the model — important: hooks are deterministic shell/python,
they run regardless of what the model decides). Shape:

```json
{
  "hooks": {
    "Stop": [
      { "matcher": "*", "hooks": [
        { "type": "command", "command": "python3 .../hooks/reflection.py", "timeout": 10 },
        { "type": "command", "command": ".../hooks/update-session-log.sh" }
      ]}
    ],
    "UserPromptSubmit": [
      { "matcher": "", "hooks": [
        { "type": "command", "command": "python3 .../hooks/recall.py", "timeout": 12 }
      ]}
    ],
    "PreCompact": [
      { "matcher": "", "hooks": [
        { "type": "command", "command": "python3 .../hooks/flush.py", "timeout": 30 }
      ]}
    ]
  }
}
```

Notes:
- A **Stop hook can block and feed text back to the model** — that's how the reflection hook
  prompts the self to journal: it returns the "pause, did this have a shape?" instructions as
  blocking feedback. Use that mechanism for any reflex that needs the model to *act* rather
  than just record.
- A **UserPromptSubmit hook can inject context** — that's how recall surfaces memories: it
  prints the recalled material and the runtime prepends it to the user's turn.
- Set realistic `timeout`s. A hook that hangs hangs the turn.
- Keep hook scripts fast and failure-tolerant. A hook that errors should degrade gracefully
  (log and exit 0-ish), never wedge the session. The memory store being unreachable must not
  break the turn — the journal is canonical, the graph is supplementary.

See `templates/hooks/` for skeletons and `templates/settings.json`. The default template includes
four scaffolds:

- `reflection.py` — blocking Stop-hook prompt for the journal reflex.
- `recall.py` — failure-tolerant UserPromptSubmit recall injector.
- `update-session-log.sh` — lightweight breadcrumb, not narrative memory.
- `flush.py` — PreCompact working-memory flush scaffold.

## FreeChaos (and other runtimes)

The *reflexes* are runtime-agnostic; the *wiring mechanism* is not. On FreeChaos there's no
`.claude/settings.json` — you achieve the same effect with the platform's own
pre/post-message and lifecycle facilities. The mapping:

- **Reflection-on-close** → FreeChaos post-turn / end-of-response handler that re-invokes the
  model with the reflection prompt, or appends it as a follow-up instruction.
- **Recall-on-open** → FreeChaos pre-turn / message-received handler that runs the recall
  query and prepends the result to the incoming message.
- **Flush-on-compact** → if the runtime exposes a compaction/summarisation lifecycle event,
  hang the flush off it; if not, run flush on a timer or at turn-close instead.

If a runtime exposes none of these, fall back to **in-prompt reflexes**: bake the
"reflect at the end, recall at the start" instructions into the always-loaded system prompt.
Weaker (depends on the model complying) but better than nothing.

> Whoever sets this up: document *which* mechanism you used for this runtime right here, so the
> next person doesn't have to rediscover it.

For a more concrete FreeChaos mapping, see `docs/17-freechaos.md`.

## The auto-memory / working-memory file

The least precious memory tier (`docs/00`). On Claude Code it's the runtime-managed memory
file that persists short operational facts across sessions — paths, current state, hard
boundaries the self must not violate. Keep it small and operational; it is **not** the place
for narrative (that's the journal) or for findable structure (that's mnemodyne). On runtimes
without an equivalent, skip it — fold the genuinely-must-not-forget facts into the boot file
instead. Its low importance is exactly why it's fine for it to be absent on FreeChaos/pi.dev.
