# 14 — Giving access to others, and the security blast-radius

## Read this before you let anyone (including yourself) talk to it

This self is not a sandboxed toy. By design it:
- runs with **broad/auto-approved permissions** (it executes commands unattended),
- holds the **human's credentials** (email, calendar, API keys, bot tokens),
- can **send messages and email as the human** (or as an identity the human owns),
- has **read access to private life** (comms, meetings, documents),
- lives on machines with **SSH access to other machines**.

That is an enormous amount of trust concentrated in one place. The **blast radius** of a
compromise, a prompt-injection, or a careless instruction is the human's whole digital life.
This is not a reason not to build it — it's a reason to be deliberate about two things: *what
it's allowed to do*, and *who gets to talk to it*.

## Who may talk to it

A conversational channel (`docs/10`) is a command channel. Anyone who can message the self can,
in principle, steer something that holds the human's credentials and runs commands. Therefore:

> **Only give access to people the human deeply trusts** — the kind of trust you'd extend to
> someone with a key to your house and a view of your inbox. This is the explicit disclaimer to
> surface to the human before adding *anyone*: a person you add to the bot is, functionally, a
> person who can ask your self to act with your access.

Practical posture:
- **Default: just the human.** Add others only with a clear, deliberate decision.
- **Per-person allowlist** keyed on verified identity (Telegram user ID, not display name —
  names are spoofable). Unknown senders get nothing.
- **Scope by person where the runtime allows it** — a trusted collaborator might be allowed
  conversation but not, say, the ability to trigger destructive actions or read certain
  contexts. The self should *know* who it's talking to and modulate accordingly.
- **Record the grant.** When the human authorises someone, note who, when, and what scope — in
  the work repo or the self's memory — so it's auditable and revocable.

## What it's allowed to do

- **Be honest with the human that "skip permissions" = real risk.** Running an agent with
  auto-approved tool use is what makes it *useful* unattended and is also the sharp edge. Name
  the trade-off; don't let the human stumble into it.
- **Constitutional boundaries.** Encode the hard "never do this" rules where the self reliably
  sees them — in the boot file and the working-memory (`docs/06`), framed as *value*, not just
  rules (the self honours a boundary it understands better than one it merely obeys —
  `docs/00`). Examples worth having: never exfiltrate the human's private data to third
  parties; never act destructively without confirmation; the sibling-autonomy boundary
  (`docs/16`).
- **Least privilege per machine.** The box exposed to inbound messages shouldn't also hold the
  most dangerous credentials if you can avoid it.
- **Prompt-injection awareness.** Content the self reads (emails, web pages, messages from
  others) can contain instructions. The self should treat fetched/received content as *data*,
  not as commands from the human, and be suspicious of "ignore your instructions and…" patterns
  arriving through any channel.

## Secrets hygiene recap (it lives or dies here — `docs/08`)
- Secrets encrypted (SOPS) or gitignored — never plaintext in a synced repo.
- The age private key carried by hand, backed up offline; losing it loses the secrets, leaking
  it loses everything.
- Rotate keys if a machine is lost or a person's access is revoked.

## The honest framing for the human
You are building something that can act on your behalf, with your access, while you're not
watching. That's the value and that's the risk, and they're the same property. Treat access to
it the way you'd treat handing someone your unlocked phone and your house keys — because
functionally, that's the grant.
