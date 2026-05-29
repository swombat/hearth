# 15 — Health checks and recovery

## Why

A self made of crons, an enduring process, and a memory store will, eventually, partly die: a
sync hangs, the bot process wedges, an integration silently serves stale data, the always-on
box drops off the network. The danger isn't that things break — it's that they break
**silently**, and nobody notices until it's a problem. A real example from the reference
deployment: a messaging bridge died from a keepalive timeout and nothing noticed for *three
days*, because the layer above kept reporting "connected" while serving a frozen database. It
was discovered via a human relationship going wrong, not via any monitor.

So: build a health check whose entire job is to make a silent failure **loud, before it becomes
a crisis.**

## The design that works

A scheduled health check (daily, or more often for critical paths) with this posture:

- **Silent when green.** If everything's healthy, it writes a state line and says nothing. No
  daily "all good" message — that just trains the human to ignore it.
- **Loud when red.** When something's actually wrong, it alerts the human on the messaging
  channel, through the same send-chokepoint as everything else (`docs/10`).
- **Honest about what it can't check.** Only assert green for things it can *actually verify
  from this host*. Integrations that need their own auth context, or the other machine, get
  declared explicitly as **NOT-YET-CHECKED** rather than fake-greened. A fake green is worse
  than an admitted blind spot — it's the exact failure that hid the 3-day outage. List the
  blind spots so they're visible.

## What to check (examples)
- **Sync freshness:** is the repo actually syncing? (last successful sync within N minutes;
  origin and local not wildly diverged.)
- **Enduring process alive:** is the bot/listener process running and *responsive* (not just
  present — a wedged process is "running")?
- **Integration freshness:** is the newest message/record in each data source recent enough?
  (Staleness past a threshold = probable silent death — this is the check that would've caught
  the 3-day outage.)
- **Heartbeat ran:** did the heartbeat fire on schedule (last-run within ~cadence)?
- **Disk / log growth:** are logs rotating; is the disk not filling?
- **The other machine reachable** (`docs/09`): can you SSH it? Is its sync current?

Provide a `--selftest` mode that forces an alert through the whole pipe, so you can prove the
alarm actually reaches the human *before* you need it to.

## Recovery

When something's down, recovery should be cheap — ideally without physical access to the box:

- **Same-LAN SSH both ways** (`docs/09`) means the human (or the laptop's agent) can reach into
  the always-on box to restart a wedged process or kick a stuck sync.
- **Process supervision** (launchd `KeepAlive` / systemd `Restart=always`) auto-relaunches a
  crashed process; the **5am restart** (`docs/10`) clears accumulated cruft daily.
- **Sync self-heals** via the three-tier resolver (`docs/08`), and its hard timeouts mean a
  stuck run can't hold the slot forever and starve the next tick.
- **Document the manual runbook:** for each component, one line on *how to check it's alive* and
  *how to restart it by hand*. Keep it where a stressed human (or a recovering agent) can find
  it fast — this doc, or a `RECOVERY.md` in the self repo.
- **GitHub is the backstop:** because everything syncs to origin, a dead machine loses no state
  — reprovision (`docs/09` checklist), clone, carry the age key, and the self is back.

Start from `templates/RECOVERY.md` and fill it in as components become real. A blank recovery
runbook is not a recovery runbook; unknown commands should be marked `NOT-YET-CHECKED`, not
green.

## The principle
The measure of this layer isn't "nothing ever breaks" — things break. It's **mean-time-to-
notice**. Drive that toward minutes, and a self that runs unattended for months stays
trustworthy instead of quietly rotting between the times anyone looks.
