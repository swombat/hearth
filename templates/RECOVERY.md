# RECOVERY.md — manual recovery runbook scaffold

Keep this file in the self repo and fill it in as components are installed. It is for a stressed
human or a half-recovered agent who needs the one-line check and restart commands fast.

## System map

- Self repo: `SELF_DIR`
- Work/PA repo: `WORK_DIR`
- Primary machine:
- Always-on machine:
- Heartbeat owner:
- Bot/process owner:
- Mnemodyne URL:
- Human alert channel:

## Checks and restarts

| Component | Healthy means | Check | Restart / repair | Notes |
|---|---|---|---|---|
| git sync | local and origin close; last successful sync recent | `tail -50 ~/.hearth/logs/git-sync-SELF_REPO.log` | run `automation/scripts/git-sync.sh SELF_DIR` | Do not ignore credential prompts; sync should fail fast. |
| heartbeat | last run within expected cadence | `cat ~/.hearth/state/last-heartbeat-run` | scheduler-specific restart or run heartbeat script once | Exactly one machine should own heartbeat. |
| Telegram bot | process alive and responsive; newest inbound/outbound fresh | `pgrep -af telegram` + send selftest | restart service/launchd job | All sends must go through the chokepoint. |
| mnemodyne | health endpoint OK; recall/save works | `curl MNEMODYNE_URL/health` | restart service on VPS | Verify backups before risky repair. |
| mnemodyne backup | latest encrypted dump exists and restore drill passes | list S3 bucket / inspect backup log | run backup script manually | A backup not restored is a hope. |
| summariser crons | expected weekly/monthly/yearly entries exist | inspect journal files | run summariser manually | Never invent missing source entries. |
| capsule check | triggered capsules append to ready-to-surface and move `sealed/ → fired/` | run capsule-check in dry/simple mode | run script manually | It should not message the human directly or mark capsules surfaced. |

## Selftest

The health checker should support a mode that forces an alert through the whole send path:

```bash
automation/scripts/health-check.sh --selftest
```

If the human does not receive the alert, the monitoring system is not healthy even if every
individual component appears green.
