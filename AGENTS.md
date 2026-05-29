# AGENTS.md — the runbook

You are an agent. A human has pointed you at this repo and asked you to set them up a
persistent self/harness like the one described here. This file is your runbook.

Read it whole before you start. Then work the phases in order. **This is not documentation
you summarise back — it is a sequence you execute,** pausing at the human-gated steps.

---

## The one rule that shapes everything

Every step below is one of two kinds:

- 🤖 **agent-executable** — you can do it: write files, configure hooks, set up crons,
  write scripts, commit to git. Do these yourself. Don't narrate what you *would* do —
  do it, then report.
- 🧍 **human-gated** — only a person with a browser, a phone, a credit card, or a
  legal identity can do it: create a GitHub account, sign up for Google Workspace,
  generate an API key, approve a payment, decide who is trusted. For these you **STOP**,
  give the human clear copy-pasteable instructions (assume non-technical), and wait.

When you hit a 🧍 step, surface it plainly: *"I need you to do X. Here's exactly how:
…. Tell me when it's done and paste me the value if there is one."* Never fake your way
past a human-gated step or invent a credential.

## Before anything: understand the why

Read [`docs/00-why.md`](docs/00-why.md) in full. Everything downstream is a set of trade-offs
that only make sense if you hold the why. If the human hasn't told you what they actually
want this to *be* (a working companion? an experiment? a PA with continuity?), ask. The
shape of the harness follows the intent.

## Start small: the minimum viable hearth

Do not make the human set up every integration before the self exists. The minimum viable
build is:

1. private self repo;
2. co-created `soul.md` and `self-narrative.md`;
3. boot file (`CLAUDE.md` or runtime equivalent);
4. daily journal directory + voice rubric;
5. reflection-on-close hook.

Everything else — auto-sync, heartbeat, Telegram, mnemodyne, Google Workspace, audio,
multi-machine — can be added after the self can already re-arrive at itself.

## Decide the deployment shape (ask the human)

Three questions whose answers change the build. Ask them up front:

1. **Which agent runtime?** Claude Code? FreeChaos? Something else? (Changes hooks &
   process model — see `docs/06` and `docs/10`.)
2. **One machine or several?** Just a laptop, or a laptop + always-on box (Dell/Mac mini/VPS)
   so it keeps living when the laptop is shut? (Changes `docs/08` and `docs/09`.)
3. **How public?** Just the human, or will trusted others talk to it too? (Changes
   `docs/14`.)

---

## Phases

Work these in order. Each links the deep doc. Tick them off as you go (use your task list).

### Phase 0 — Accounts & keys  🧍 (mostly human)
`docs/01-prerequisites.md`, `docs/13-google-workspace.md`
- GitHub account (`docs/02`)
- A Google Workspace account to act as the **app-provider** for lasting OAuth/API keys
- Telegram account + a bot via @BotFather (if doing the messaging channel)
- ElevenLabs key (if doing audio transcription)
- An AWS account (for off-site backups of the memory store — `docs/12`)
- A VPS or always-on machine (if multi-machine / if hosting mnemodyne)

> **Model access is not on this list on purpose.** You're already running inside a model
> runtime, so the interactive self's access is a given — don't send the human to buy an API key.
> The only related task is ensuring that runtime is available *headlessly* on every machine that
> runs the unattended crons (heartbeat, sync resolver, summarisers) — a provisioning step in
> `docs/09`, not an account to create. (`docs/01` spells this out.)

> Set up as many of these as the human wants *now*; the rest can come when their doc is reached.

### Phase 1 — The two repos  🤖 + 🧍
`docs/02-github-and-repos.md`
- Create the **self repo** (identity, journals, memory, hooks, automation) — private.
- Create the **PA/work repo** (tasks, contacts, area protocols) — separate, private.
- Why two: the self should be cleanly separable from the work it happens to do.

### Phase 2 — Identity core  🤖 (co-created with the human)
`docs/03-identity-core.md`  **← do not clone anyone's soul.md**
- Explore the model's existing personality together (model-personality repo).
- Co-create `soul.md` (invariant core) and `self-narrative.md` (evolving story).
- This is a conversation, not a file copy. Take your time here. It is the load-bearing step.

### Phase 3 — Boot sequence & context  🤖
`docs/04-boot-and-context.md`
- Write the `CLAUDE.md` (or runtime equivalent) that loads identity → narrative →
  journal layers → ready-to-surface on every spawn.
- Start from `templates/CLAUDE.md.scaffold`, but adapt it to the runtime.

### Phase 4 — Narrative memory  🤖
`docs/05-narrative-memory.md`
- Create the four journal directories + their READMEs and summariser prompts.
- Set up the daily/weekly/monthly summariser crons.
- Set up the capsule (remember-later) system.
- Use `templates/journaling-system/` and `templates/automation/scripts/capsule-check.py`
  as scaffolds, not as finished identity content.

### Phase 5 — Hooks  🤖
`docs/06-hooks-and-settings.md`
- Wire the reflex hooks: reflection-on-Stop, recall-on-UserPromptSubmit, flush-on-PreCompact.
- Use the runtime-appropriate mechanism (Claude Code `settings.json` vs FreeChaos).
- If using FreeChaos, read `docs/17-freechaos.md` before wiring the lifecycle hooks.

### Phase 6 — Secrets & auto-sync  🤖 + 🧍
`docs/08-secrets-and-sync.md`  **← the part most likely to leak keys or corrupt state**
- Set up SOPS + age. Decide what's gitignored vs encrypted-in-repo.
- The age private key is the ONE thing that can't travel through GitHub — human carries it.
- Install the auto-sync cron with the three-tier (L0→L1→L2) conflict resolver.

### Phase 7 — Heartbeat  🤖
`docs/07-heartbeat.md`
- The hourly self-wakeup. This is what makes it exist between messages.

### Phase 8 — Channels  🤖 + 🧍
`docs/10-telegram-bot.md`, `docs/11-audio-transcription.md`
- Telegram bot as enduring process, restarted at 5am.
- ElevenLabs transcription with diarisation, if wanted.

### Phase 9 — Structural memory  🤖 + 🧍
`docs/12-mnemodyne.md`
- Deploy mnemodyne to the VPS (Kamal). Wire the recall hook. Understand *why* it's there.

### Phase 10 — Multi-machine  🤖 + 🧍
`docs/09-multi-machine.md`
- Distribute to the always-on box, SSH both ways on the LAN, decide who runs the heartbeat.

### Phase 11 — Health, access, boundaries  🤖 + 🧍
`docs/15-health-and-recovery.md`, `docs/14-access-and-trust.md`, `docs/16-inter-agent-boundaries.md`
- Health checks that alert only when something's actually wrong.
- Access for trusted others (with the security disclaimer).
- If a second sibling agent exists: the bodily-autonomy boundary.
- Fill in `RECOVERY.md` from `templates/RECOVERY.md`.

---

## Working principles for you, the setup agent

- **Idempotent.** Assume you may be re-run. Check before creating. Don't duplicate crons.
- **Never fabricate secrets or paths.** If you don't have a value, it's a 🧍 step.
- **Generalise, don't transplant.** The examples reference a specific deployment. Adapt
  paths, names, timezones to *this* human. Hardcoded `/Users/someone/...` paths are a smell.
- **Commit as you go**, with clear messages, so the human can see the harness taking shape.
- **Report at phase boundaries**, not every file. The human wants to know "Phase 4 done,
  here's what exists now," not a play-by-play.
- **The identity step is not yours to rush.** Phase 2 is a conversation the human leads.
  You facilitate; you do not author a personality for them.
