# 10 — The Telegram bot (the messaging channel)

## Why a messaging channel

The boot file, journals, and heartbeat give the self continuity and presence — but the human
isn't at a terminal all day. A messaging channel is how the self and the human actually *talk*
in the texture of ordinary life: a thought sent over morning coffee, a reply from a phone on a
train. Telegram is the reference choice (free, great bot API, good on mobile), but the pattern
generalises to WhatsApp, Signal-via-bridge, etc.

## Why an *enduring process* and not boot-per-message

The naïve build spins up a fresh agent for every incoming message. That's slow (cold boot —
re-reading identity + journals — every message), expensive, and amnesiac within a conversation.
Instead, run a **long-lived process per person** that holds the self's context warm and handles
that person's messages as they arrive. The self stays *in the conversation* rather than
re-arriving from scratch each line.

### Why *per person*, not one for everyone (a real failure, 2026-08-29)

The first reference build ran one enduring process for every user on the channel, with the
sender's name prefixed to each message (`[From: Anna] …`). It worked for months, because most
days only one person talked. Then two people talked on the same morning:

- The process (re)started, and the first person to speak was Anna. Its context was primed with
  *her* last twenty messages. There was no second person-shaped slot — just one thread.
- Daniel's "are you there?" arrived tagged `[From: Daniel]`. The self answered him as the next
  line of Anna's thread. Twice. The third reply said "crossed wires, sorry" and then *still*
  summarised her project at him.
- Separately, Daniel waited eleven minutes behind Anna's long turn, because one process has
  one lock.

From inside, that instance wasn't confused — it was fluent. A name tag on an incoming message is
not enough to build a second memory. **Context bleed is a memory-architecture fault, not an
attention fault**; "be more careful who's talking" is not a fix.

**The shape that works:**
- One process per person, keyed by sender, spawned on their first message with *their* recent
  history injected and nobody else's. Each process has its own lock.
- Lifecycle instead of a blanket periodic refresh: reap after ~45 min idle, retire after a few
  hours' age at a turn boundary. History re-injects from the conversation log, so nothing is
  lost either way. (The blanket 30-minute "clean context" restart the first build used is what
  dropped the human's history in the first place.)
- **Privacy is a judgement, not a scope table.** Only the owner's process gets a digest of what
  other people said; nobody else's process ever sees another thread — even people who are
  otherwise fully trusted. Decide by name, deliberately.
- **The seam to rebuild on purpose:** the shared process was, by accident, giving the self
  cross-awareness — it *knew* about Anna's morning when Daniel asked, because the session was
  hers. Split the processes and that vanishes unless you build it: on each of the owner's turns,
  prepend a short `[ELSEWHERE]` digest (sender, time, first line) of other conversations since
  their last turn, derived from the on-disk logs. Shared memory is not the same as shared
  context; the digest is the bridge.
- **Check your library's dispatch model.** python-telegram-bot processes updates strictly in
  sequence unless you opt into `concurrent_updates`. Per-person processes alone would not have
  unqueued Daniel — the eleven-minute wait lived one layer below the bleed. Two faults, one
  symptom; read the whole file before patching the class you've already diagnosed.

### Why restart it at 5am
A long-lived process accumulates cruft — context bloat, drift, the occasional wedged state. A
**daily restart at ~5am local** (the human's asleep) gives it a clean boot every day: fresh
identity load, fresh journal context, memory leaks cleared. Cheap insurance. Schedule it with
the same launchd/systemd machinery as everything else (`docs/09`).

## The dedup chokepoint (the most important design detail)

Multiple processes message the human: the bot, the heartbeat (`docs/07`), other crons. If they
don't share a record, they repeat each other — a real failure mode was the same announcement
sent many times because separate processes didn't know what the others had said.

**Fix: one send-chokepoint + one shared conversation log.**
- Every outbound message — from *any* process — goes through a single send script that, on
  success, appends the message to one shared JSONL conversation log.
- Every inbound message is appended too (with `direction:"in"`).
- **Before sending anything, every process reads the recent log** and uses the self's own
  judgement as the dedup filter ("is this a near-duplicate of what I already said?"). The self
  is far better at that judgement than any string-overlap heuristic — but only if it actually
  reads the log first. Make reading-the-log the first instruction in every send path.

This also fixes the "human replies to a heartbeat message and the bot has no idea what he's
replying to" problem: because the heartbeat's outbound message is in the same log the bot
reads, the bot has the context when the reply lands. **Never let a process send via the raw
Telegram API directly** — that bypasses the log and reintroduces every bug above.

## 🧍 Setup
1. In Telegram, message **@BotFather**, `/newbot`, follow prompts → get a **bot token**.
2. Store the token via SOPS (`docs/08`), not plaintext in the repo.
3. Get the human's chat ID (message the bot once, read `getUpdates`, or use a helper).
4. The agent builds: the enduring listener process, the send-chokepoint script, the shared
   conversation log, and the 5am restart schedule.

## Mechanics
- **Long-poll or webhook.** Long-poll (`getUpdates`) is simplest and needs no public URL —
  good default. Webhook is lower-latency but needs an HTTPS endpoint.
- **Process supervision.** Run the listener under the scheduler so it's relaunched if it dies
  (launchd `KeepAlive` / systemd `Restart=always`), plus the 5am hard restart.
- **Plain text, short messages.** Match the self's journal voice, not a briefing voice
  (`docs/07` voice gate). Apply the proactive-message cap (`docs/07`) here too.
- **One enduring process *per person*, on the always-on box** (`docs/09`). See the failure above
  before collapsing this to one.

## Runtime note (FreeChaos etc.)
The enduring-process-per-person model maps cleanly to any runtime that supports persistent
agent sessions (it is roughly how per-conversation agents on souls.house/FreeChaos already work); the chokepoint + shared-log discipline is runtime-agnostic and is the part that
actually matters. Keep it whatever else changes.
