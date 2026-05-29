# 13 — Google Workspace and lasting API access

## Why this is fiddly, and why it matters

If the self is going to touch Gmail, Calendar, or Drive, it needs OAuth credentials that
**don't keep expiring**. This is the part that quietly defeats people: credentials created
under a personal Google account, with an app stuck in "testing" mode, hand back **refresh
tokens that expire every 7 days** — so the self's email access mysteriously dies every week and
the human has to re-authenticate forever.

The fix is structural: create the OAuth app under a **Google Workspace** account you control,
where you can configure the consent screen as **internal** (or publish it), and the refresh
tokens are long-lived. A small monthly Workspace fee buys you access that *stays working*.
That's the whole reason this doc exists as its own thing.

## The architecture: an app-provider Workspace + per-context accounts

Two roles, possibly the same account, often cleaner as separate:

- **The app-provider Workspace** — the account that *owns the OAuth application* (the
  credentials/client the self authenticates with). This is the thing that needs to be a
  Workspace account for token longevity.
- **The per-context mailboxes/calendars** — the actual Google accounts whose mail/calendar the
  self reads and acts on. There may be several (personal, a business, a project). Each is
  authorised to the one OAuth app.

## 🧍 Setup (walk a non-technical human through this carefully — it's the most clicky part)

1. **Create a Google Workspace account** (workspace.google.com) for a domain you control. The
   cheapest plan is fine. This becomes the app-provider.
2. **In Google Cloud Console**, under that Workspace's organisation:
   - Create a project.
   - Enable the APIs you need (Gmail, Calendar, Drive).
   - Configure the **OAuth consent screen** as **Internal** (Workspace-only) — this is what
     avoids the 7-day test-token expiry. (If you need external accounts authorised, you'll
     publish the app instead; internal is simpler when all accounts are under your control.)
   - Create **OAuth client credentials** (Desktop or Web type as appropriate) → download the
     client JSON.
3. **Store the client JSON via SOPS** (`docs/08`), never plaintext in the repo.
4. **Authorise each per-context account** to the app: run the OAuth flow once per account
   (browser consent), capture the **refresh token**, store it (SOPS). The agent can script the
   flow; the human does the browser click-through and approves.
5. **Verify longevity:** confirm tokens still work after a week. If they die in 7 days, the
   consent screen is still in testing mode — go back to step 2.

> The agent should narrate each Cloud Console step in plain language and let the human do the
> clicking. This is the single most "lost in a settings maze" part of the whole setup — slow
> down here, screenshot-level detail helps.

## Why not just use a personal account + app passwords?
App passwords and personal-account OAuth either expire fast, lack the scopes, or are being
deprecated. The Workspace-owned internal OAuth app is the path that *keeps working* unattended
— which is the whole point for a self that runs 24/7 and can't ask the human to re-auth every
week.

## Multiple accounts, cleanly
Store each account's tokens under a clear per-account key in the SOPS secrets, and have the
mail/calendar tooling select the account by name. This lets the self operate across several
identities/contexts without tangling them — and lets you add or revoke one account without
disturbing the others.
