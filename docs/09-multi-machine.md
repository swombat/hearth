# 09 — Running on more than one machine

## Why

A laptop gets shut. A self that lives only on a laptop dies every night and during every
meeting. To have continuity through the hours the human is asleep or away, you put the self on
an **always-on box** too — a spare Mac, a mini, a home Linux machine, or a VPS — and keep both
in sync. Now you have a small distributed system, which is why this doc exists.

## The topology

```
  laptop  ⇄  GitHub (origin)  ⇄  always-on box (Dell / mini / VPS)
     \________________ same LAN, SSH both ways _______________/
```

- **GitHub is the source of truth and the sync transport.** Both machines auto-commit and pull
  every ~10 min (`docs/08`). Nothing syncs peer-to-peer through git; it all goes via origin.
- **The LAN SSH link is for direct ops** — one machine reaching into the other to restart a
  process, check a log, kick a stuck job. Convenience and recovery, not state sync.

## Who runs what (the key decisions)

Decide explicitly, or you get double-messaging and duplicated work:

- **The heartbeat** (`docs/07`) should run on **one** machine — usually the always-on box, so
  the self stays present when the laptop's shut. Disable or defer the laptop's heartbeat, or
  gate it so only one fires per hour.
- **The sync cron** runs on **both** (that's the whole point) — offset their minutes so they
  don't collide (Mac on :00/:10/…, Linux on :05/:15/…).
- **The summariser crons** (`docs/05`) run on **one** machine (the always-on one), since
  they're once-a-day/week/month and writing duplicate summaries would be messy.
- **The memory store** (`docs/12`) typically lives on the VPS regardless, reachable from both.
- **Channels** (Telegram bot, `docs/10`) — one enduring process, on the always-on box.

Rule of thumb: *anything that produces output or messages → exactly one machine. Sync → both.*

## SSH both ways on the same network (🤖 with 🧍 key-paste)

You want each machine able to SSH into the other when they're on the same LAN.

1. **Generate keys** on each machine if absent: `ssh-keygen -t ed25519`.
2. **Exchange public keys:** append each machine's `~/.ssh/id_ed25519.pub` to the other's
   `~/.ssh/authorized_keys` (`ssh-copy-id user@otherhost` does this for you).
3. **Stable addressing on the LAN:** machines get different IPs over time. Use hostnames
   (`.local` via mDNS/Bonjour on a mixed network), or static DHCP leases from the router, or
   short `~/.ssh/config` Host aliases on each box.
4. **Enable remote login:** macOS → System Settings → General → Sharing → Remote Login; Linux
   → ensure `sshd` is running.
5. **Test both directions** before relying on it.

> Same-network SSH means recovery is easy (`docs/15`): if the always-on box's heartbeat wedges,
> the human (or the laptop's agent) can SSH in and restart it without physical access.

## macOS vs Linux scheduling

The schedulers differ; the jobs are the same:
- **macOS:** `launchd` user agents — plist files in `~/Library/LaunchAgents/`, loaded with
  `launchctl`. Use `StartCalendarInterval` for cron-like timing. (`templates/launchd/`.)
- **Linux:** `systemd` user timers (`.timer` + `.service` units) under
  `~/.config/systemd/user/`, or plain `cron`. (`templates/systemd/`.)

Keep the *scripts* identical and portable across both; only the scheduler wrapper differs. The
reference `git-sync.sh` already handles being called from either (`templates/git-sync.sh`).

## Provisioning the second box (checklist)
- git + the model CLI, **authenticated** (the sync resolver and heartbeat invoke the model
  here too — `docs/08`).
- GNU coreutils on macOS if using the shell templates (`brew install coreutils`) so `gtimeout`
  is available for hard-capping unattended jobs.
- `sops` + `age`, and the age private key carried over by hand (`docs/08`).
- Clone both repos; confirm a `sops -d` test decrypts.
- Install the schedulers for the jobs this box owns.
- Confirm two-way SSH.
- Confirm it can reach the memory store (`docs/12`).
