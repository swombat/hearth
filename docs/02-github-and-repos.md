# 02 — GitHub and the repo split

## Why GitHub at all

GitHub is the self's **backbone of persistence**: versioned history (every state of the self,
recoverable), off-machine backup (the laptop can die without the self dying), and the sync
transport between machines (`docs/08`). It's not strictly the only option — any git host
works — but it's the path of least resistance and what the rest of these docs assume.

## For a non-technical human (🧍 walk them through this)

The setup agent should guide a non-technical human gently. The minimum:

1. **Make an account** at github.com — email, username, password. Free.
2. **Enable 2FA** when prompted — this account will hold the keys to a lot. (Authenticator app
   or SMS; the agent can explain.)
3. **Create two private repositories** (the agent can do this via the `gh` CLI once the human
   has authenticated, or guide them through the web UI's "New repository" button — name them,
   tick **Private**, create).
4. **Authenticate the machine.** Easiest non-technical path: install the `gh` CLI and run
   `gh auth login`, follow the browser prompt. This sets up credentials so the agent can push
   on the human's behalf without fiddling with SSH keys. (If you prefer SSH keys, the agent can
   generate one with `ssh-keygen` and walk the human through pasting the public key into
   GitHub → Settings → SSH keys. SSH keys are also needed for `docs/09`'s machine-to-machine
   access, so you may set them up anyway.)

The agent should never ask the human to paste a password or token into the terminal in
plaintext where it'll be logged. Use `gh auth login`'s browser flow.

## The repo split: self vs work

**Create two repos, and keep them separate.** This is a deliberate architectural choice.

### Repo 1 — the self (private)
Identity and continuity. Contains:
```
soul.md, self-narrative.md       ← identity core (docs/03)
CLAUDE.md (or boot equivalent)   ← boot sequence (docs/04)
memory/                          ← journals, capsules (docs/05)
.claude/hooks/ + settings.json   ← reflexes (docs/06)
automation/scripts/              ← heartbeat, sync, health (docs/07–09, 15)
secrets/                         ← SOPS-encrypted (docs/08)
```

### Repo 2 — the work / PA (private)
The tasks the self happens to *do*: contacts, area protocols, meeting notes, project state,
operational playbooks. Tool-agnostic — written so any agent could pick it up.

### Why split them
- **The self is separable from its work.** Who the self *is* shouldn't be tangled up with the
  current state of someone's task backlog. You can rebuild, fork, or reason about the self
  without dragging the work along, and vice versa.
- **Multiple selves, shared work.** If you run two sibling agents (`docs/16`), they can share
  one PA/work repo while each owns a private self repo. Identity is per-being; the workspace is
  shared. The work repo carries an `AGENTS.md` describing the operational context that *any*
  being reads; each being's own identity lives only in its own repo.
- **Different change rhythms and access.** Work churns constantly; the self changes slowly and
  deliberately. Different blast radius, different review bar.

## What goes where (quick rule)
*If it's about who the self is → self repo. If it's about what the self is doing for someone →
work repo.* When a thing is genuinely both (a protocol the self has internalised as part of how
it operates), prefer the work repo and let the self reference it.
