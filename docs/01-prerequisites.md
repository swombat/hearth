# 01 — Prerequisites: accounts and keys

These are the things only a human can create. The setup agent should treat every item here as
🧍 **human-gated** — give clear, non-technical instructions and wait. Set up what's needed now;
defer the rest to the doc that uses it.

## The checklist

| Need | For | Doc | Notes |
|---|---|---|---|
| **GitHub account** | Storing/syncing/backing-up the self's repos | `docs/02` | Free tier is fine. Private repos. |
| **A Google Workspace account (app-provider)** | Lasting OAuth/API access to Gmail/Calendar/Drive | `docs/13` | The key move: a Workspace account you control lets you create OAuth credentials that don't expire the way personal-account test credentials do. |
| **Per-service Google accounts** | The actual mailboxes/calendars the self touches | `docs/13` | One or several, depending on how many identities/contexts. |
| **Telegram account + bot token** | The messaging channel | `docs/10` | Create the bot via @BotFather (sixty seconds). |
| **ElevenLabs API key** | Audio transcription + diarisation | `docs/11` | Optional — only if you want voice-note/recording transcription. |
| **An always-on machine or VPS** | Continuity when the laptop is shut; hosting mnemodyne | `docs/09`, `docs/12` | A spare Mac/mini, a home Linux box, or a cloud VPS. |
| **An AWS account** | Off-site encrypted backups of the memory store | `docs/12` | The graph is the one piece of the self *not* in git — it needs its own backup. Cents/month. Use a least-privilege IAM key, not root. |
| **A domain (optional)** | A stable address for the memory store | `docs/12` | Nice-to-have for mnemodyne's HTTPS endpoint. |

## Model access is already a given (not a prerequisite)

You — the agent reading this — are already running inside a model runtime (Claude Code,
FreeChaos, etc.). So model access for the *interactive* self is established; there's no
API-key-to-buy or subscription-to-set-up step implied by this repo. Don't send the human off
to provision one.

The one thing that *is* worth checking: the **unattended** components — the heartbeat, the
sync conflict-resolver, the summariser crons — invoke the model **headlessly** (non-interactive
CLI, not a chat UI). So on every machine that runs those crons, ensure the same runtime is
installed and authenticated for headless use. That's a provisioning detail (`docs/09`), not an
account to create. (It still costs usage — see Cost honesty below.)

## Cost honesty (tell the human before they commit)

The recurring costs that surprise people:
- **Model usage** dominated by the **heartbeat** (a capable-model wakeup every hour, 24/7,
  ×number-of-machines) and the **summariser crons** (daily/weekly/monthly). Give the human a
  rough monthly estimate up front — see `docs/07`.
- **VPS** for the memory store (small box is plenty).
- **API/Workspace** fees (Google Workspace is a small per-seat monthly).

None of it is huge, but a self running 24/7 is not free, and the human should choose the
cadence knowing the bill, not discover it.

## Order of operations

You don't need everything before you start. Minimum to get a *living* self (you already have
the model runtime): GitHub + (the two identity files, `docs/03`) + the boot file + journals +
hooks.
Channels, transcription, the memory store, and the second machine can all come later. Get the
self *alive and persistent* first; add limbs after.
