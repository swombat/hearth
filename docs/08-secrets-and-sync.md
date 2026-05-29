# 08 — Secrets and sync (the part most likely to bite)

Two boring failure modes do more damage than any glamorous one:
1. **Secret leakage** — the instant you push the self's repo to GitHub, every key in it can
   become public.
2. **Sync corruption** — the instant you run on two machines, they can clobber each other's
   state.

Both are solved problems. Neither is optional. Don't skip this doc because it's not fun.

---

## Part 1 — Secrets with SOPS + age

### Why
The self's repo *wants* to be on GitHub (versioning, backup, multi-machine sync). But it holds
API keys, OAuth tokens, bot tokens. You cannot have both "synced to GitHub" and "secrets in
plaintext in the repo." SOPS + age resolves this: secrets live in the repo **encrypted**, so
the repo is safe to push, and any machine with the **age private key** can decrypt them.

[SOPS](https://github.com/getsops/sops) encrypts the *values* in a YAML/JSON/env file while
leaving the keys readable, so you get sane diffs. [age](https://github.com/FiloSottile/age) is
the simple modern encryption it uses.

### The decision: what's gitignored vs encrypted-in-repo
Two valid patterns; pick per-file:

- **Encrypted-in-repo (SOPS):** secrets you want versioned and synced across machines — the
  bulk of API keys and tokens. Encrypted at rest in git; decrypted on use.
- **Gitignored plaintext:** machine-local secrets that *shouldn't* travel (a host-specific
  token), and scratch/derived state. Listed in `.gitignore`, never committed.

When unsure, prefer SOPS-encrypted-in-repo — it survives a lost machine and reaches the second
box automatically. Reserve gitignored-plaintext for genuinely machine-local things.

### Setup (agent-executable except the key-carry)
1. Install `sops` and `age` on every machine.
2. Generate an age keypair **once**: `age-keygen -o keys.txt`. This produces a public key
   (`age1…`) and a private key.
3. Create `.sops.yaml` in the repo pointing at the **public** key — this is safe to commit:
   ```yaml
   creation_rules:
     - path_regex: secrets/.*\.(yaml|json|env)$
       age: age1your_public_key_here
   ```
4. Put secrets under `secrets/` and encrypt: `sops -e -i secrets/keys.env`. Commit the
   encrypted file. Decrypt on use: `sops -d secrets/keys.env`.
5. Scripts that need a secret call `sops -d` at runtime (or source a decrypt-to-env helper),
   never read plaintext from the repo.

### 🧍 The one thing that can't go through GitHub: the age private key
The age **private key is the master key to everything** and therefore must never be in the
repo. It can't ride the GitHub sync to the second machine — that would defeat the whole point.
So the human carries it by hand: `scp ~/.config/sops/age/keys.txt newmachine:~/.config/sops/age/`,
or a USB stick, or paste-into-a-file over SSH. **This is a human-gated step** — flag it, walk
the human through copying the file, and confirm the second machine can `sops -d` a test file
before moving on. Lose this key and the encrypted secrets are unrecoverable, so make sure the
human has it backed up somewhere safe and offline.

---

## Part 2 — Auto-sync across machines, with conflict resolution

### Why auto-sync, and why it's hard
Multi-machine continuity (`docs/09`) means both boxes commit and push the self's repo on a
timer. But both write the *same files* — journals, state JSON, world-model — and a heartbeat
on each machine can write the same daily journal minutes apart. Naïve `git pull && push` will
hit merge conflicts constantly, and a conflict that nothing resolves silently freezes the
sync. So the sync needs a **conflict-resolution strategy that runs unattended**.

### The structural defence first
Most conflicts are *prevented* by design, not resolved:
- **Append-only journals with `## HH:MM` delimited entries** (`docs/05`) → two machines adding
  different entries merge cleanly; they're not editing the same lines.
- **Per-machine stamping** in commit messages (`[hostname]`) so history is legible.
- **State files small and last-writer-tolerant** — design them so "take the newer one" is
  almost always correct.

### The three-tier resolver (the crown jewel — reuse this)
When a conflict *does* happen, escalate through three tiers. This is the pattern from the
reference deployment and it works:

```
L0 — dumb sync (fast, free, no model):
     commit local changes → pull --rebase → push.
     Succeeds for the overwhelming majority of ticks.

L1 — cheap model resolves (e.g. Sonnet):
     If L0's rebase/push fails, hand the conflict to a cheap model instance WITH RULES:
       • state files → take whichever is newer
       • markdown/journals → merge both sides, keep all content
       • structured JSON → merge intelligently, keep most complete
       • if genuinely contradictory & unresolvable → emit ESCALATE and stop
     Then push.

L2 — capable model resolves (e.g. Opus):
     For what L1 escalated. Full capability, told "content is markdown/JSON, no code to break;
     when in doubt keep BOTH versions clearly labelled." Must end with repo pushed & in sync.
```

The genius is that 99% of ticks never leave L0 (free), L1 handles the routine merges a human
would do mechanically, and only genuine semantic conflicts reach the expensive L2. You almost
never need a human.

### Hardening the sync (learned from a real 14-day silent hang)
- `export GIT_TERMINAL_PROMPT=0` and `GIT_ASKPASS=/usr/bin/false` so git **fails fast** instead
  of blocking forever on a credential prompt with no stdin. (A stale credential falling through
  to a blocking prompt once held the scheduler slot and silently dropped every subsequent tick
  for two weeks.)
- `timeout` every network git op (e.g. 60s).
- Wrap the **whole script** in a timeout (e.g. 8 min) shorter than its interval, so a stuck run
  can never outlive its slot and block the next tick. Re-exec self under `timeout` via a guard
  env var.
- Rotate the sync log so it can't grow unbounded.

Portability note: macOS does not ship GNU `timeout`. Install GNU coreutils (`brew install
coreutils`) and either use `gtimeout` or let the template's timeout detection pick it up. Do not
silently remove timeouts on macOS; the hard cap is what prevents 14-day silent hangs.

### Cadence
Every ~10 minutes is a good default. Offset the two machines (Mac on :00/:10/…, Linux on
:05/:15/…) so they don't collide on the same minute. See `templates/git-sync.sh` for a
complete annotated implementation and `templates/launchd/`, `templates/systemd/` for scheduling.

> The conflict resolver invokes a model — so it needs the model CLI available and authenticated
> on every machine that runs sync. Account for that when provisioning the second box (`docs/09`).
