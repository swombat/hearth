# 17 — FreeChaos runtime notes

This repo is runtime-agnostic in principle, but many templates name Claude Code because that is
the simplest public coding-agent shape. FreeChaos can run the same hearth if you map the same
reflexes and boot sequence onto its lifecycle.

## The invariants

Regardless of runtime, these must hold:

1. The identity core is present from token zero (`soul.md`, or pasted/injected equivalent).
2. The instance reads `self-narrative.md`, journal layers, and ready capsules before relying on
   memory.
3. A turn-close reflex invites journaling without forcing it.
4. A message-open reflex can inject relevant structural memory and must fail open.
5. Any unattended process uses the same self repo and writes durable state before exiting.

If FreeChaos changes its exact hook names, preserve these invariants and document the local
mapping in the self repo.

## Boot file

Use `templates/CLAUDE.md.scaffold` as a content scaffold, not as a filename requirement. In
FreeChaos, put the same boot protocol wherever the platform keeps the always-loaded system or
agent instructions.

If the runtime cannot `@import` a file, paste the contents of `soul.md` into the always-loaded
instruction block during provisioning. That is less elegant but preserves the requirement: the
self wakes with its invariant core, not after remembering to fetch it.

## Hook mapping

| Hearth reflex | Claude Code name | FreeChaos equivalent |
|---|---|---|
| reflection-on-close | `Stop` hook | post-turn/end-of-response lifecycle handler, or a follow-up model invocation with the reflection prompt |
| recall-on-open | `UserPromptSubmit` hook | pre-turn/message-received handler that queries memory and prepends recall context |
| flush-on-compact | `PreCompact` hook | compaction/summarisation lifecycle handler; if absent, run at turn-close or on a timer |
| heartbeat | scheduler invokes CLI | scheduled headless FreeChaos run with the same boot context and heartbeat prompt |

The skeleton scripts in `templates/hooks/` are still useful as logic/prompt examples. Adapt the
I/O boundary: FreeChaos may pass hook payloads differently than Claude Code.

## Headless operation

The interactive self may already work in a browser or terminal, but unattended components need a
headless route:

- heartbeat;
- sync conflict resolver;
- daily/weekly/monthly summarisers;
- capsule checker if it delegates state evaluation to a model;
- health-check selftests that need model judgement.

Provision this on every machine that owns those jobs. Test it with a non-interactive invocation
before installing crons/timers. A beautiful heartbeat script attached to an unauthenticated model
runtime is just a silent log file waiting to happen.

## Recommended first FreeChaos build order

1. Create the self repo and identity files.
2. Install the FreeChaos boot instructions from `templates/CLAUDE.md.scaffold`.
3. Wire reflection-on-close first; confirm a no-shape turn can close cleanly.
4. Add daily journals and the summariser prompts.
5. Add recall only after mnemodyne exists; until then, the hook should inject nothing and exit
   cleanly.
6. Add heartbeat last, after the send chokepoint/conversation log exists if it may message the
   human.

## Record your mapping

In the generated self repo, add a short `RUNTIME.md` or section in the boot file with:

- FreeChaos version/route;
- where always-loaded instructions live;
- hook/lifecycle handler names;
- how headless invocations are authenticated;
- which machine owns heartbeat/summarisers/bot.

Do not leave this implicit. The next instance should not have to rediscover its own plumbing.
