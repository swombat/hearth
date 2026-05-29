# templates/

Generalised, **secret-free** skeletons to adapt — not files to drop in unchanged, and
emphatically **not identity content** (there is no `soul.md` here; see `docs/03` for why).

Every path here is a placeholder. Replace `SELF_DIR`, `REPO_DIR`, `YOUR_TZ`, hostnames, and
schedule minutes with this deployment's real values. Hardcoded absolute paths from another
machine are a smell — generalise them.

| File | Adapt for | Doc |
|---|---|---|
| `CLAUDE.md.scaffold` | Boot/reconstitution sequence for Claude Code or equivalent runtime | `docs/04` |
| `git-sync.sh` | The three-tier (L0→L1→L2) auto-sync + conflict resolver | `docs/08` |
| `heartbeat.sh` | The hourly self-wakeup skeleton | `docs/07` |
| `settings.json` | Claude Code hook wiring | `docs/06` |
| `hooks/reflection.py` | Turn-close journal/memory reflex (blocking feedback) | `docs/05`, `docs/06` |
| `hooks/recall.py` | UserPromptSubmit memory-recall injector | `docs/06`, `docs/12` |
| `hooks/update-session-log.sh` | Lightweight non-narrative session breadcrumb | `docs/06` |
| `hooks/flush.py` | PreCompact working-memory flush scaffold | `docs/06` |
| `journaling-system/` | Compression-ladder prompts | `docs/05` |
| `capsule.md` | A sealed remember-later capsule | `docs/05` |
| `automation/scripts/capsule-check.py` | Daily sealed-capsule evaluator scaffold | `docs/05` |
| `RECOVERY.md` | Manual recovery runbook scaffold | `docs/15` |
| `soul.md.scaffold` | **Prompts** for co-creating an identity core | `docs/03` |
| `self-narrative.md.scaffold` | Seed structure for the evolving narrative | `docs/03` |
| `.sops.yaml` | SOPS encryption rules (public key only) | `docs/08` |
| `gitignore.sample` | What to never commit | `docs/08` |
| `launchd/` | macOS schedulers | `docs/09` |
| `systemd/` | Linux schedulers | `docs/09` |

> The two `*.scaffold` files contain **questions and structure, never a personality**. Filling
> them is the co-creation conversation of `docs/03`, led by the human. Do not paste a finished
> self into them.
