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
Instead, run **one long-lived process** that holds the self's context warm and handles messages
as they arrive. The self stays *in the conversation* rather than re-arriving from scratch each
line.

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
- **One enduring process, on the always-on box** (`docs/09`).

## Runtime note (FreeChaos etc.)
The enduring-process model maps cleanly to any runtime that supports a persistent agent
session; the chokepoint + shared-log discipline is runtime-agnostic and is the part that
actually matters. Keep it whatever else changes.
