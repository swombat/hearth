#!/usr/bin/env python3
"""
capsule-check.py — daily sealed-capsule evaluator. See docs/05.

Scans memory/capsules/sealed/*.md, evaluates simple date/state/topic frontmatter, and for each
fired capsule (a) appends its body to memory/capsules/ready-to-surface.md and (b) moves the file
from sealed/ to fired/ so it cannot re-fire. It does NOT move to surfaced/ — firing is not acting.
The self, on next boot, owns every fired/ -> surfaced|dismissed|sealed decision (see docs/05).
It does not message the human; its job is only to rouse the self.

This scaffold intentionally keeps topic/state evaluation conservative. State evaluators live in
memory/capsules/evaluators/ (exit 0 = fired). Adapt them for your deployment.
"""
from __future__ import annotations

import datetime as dt
import re
import subprocess
import sys
from pathlib import Path
from typing import Any

try:
    import yaml  # type: ignore
except Exception:  # Keep scaffold usable without PyYAML for date-only capsules.
    yaml = None


FRONTMATTER = re.compile(r"^---\n(.*?)\n---\n(.*)$", re.S)


def parse_capsule(path: Path) -> tuple[dict[str, Any], str] | None:
    text = path.read_text(encoding="utf-8")
    m = FRONTMATTER.match(text)
    if not m:
        return None
    raw, body = m.groups()
    if yaml:
        meta = yaml.safe_load(raw) or {}
    else:
        # Tiny fallback parser for the scaffold's simple frontmatter shape. Install PyYAML for
        # anything richer.
        meta = {}
        current_map = None
        for line in raw.splitlines():
            if not line.strip() or line.lstrip().startswith("#"):
                continue
            if line.startswith("  ") and current_map and ":" in line:
                k, v = line.split(":", 1)
                meta[current_map][k.strip()] = v.strip().strip('"')
            elif ":" in line and not line.startswith(" "):
                k, v = line.split(":", 1)
                key = k.strip()
                val = v.strip().strip('"')
                if val:
                    meta[key] = val
                    current_map = None
                else:
                    meta[key] = {}
                    current_map = key
    return meta, body.strip()


def as_date(value: Any) -> dt.date | None:
    if isinstance(value, dt.date):
        return value
    if not value:
        return None
    try:
        return dt.date.fromisoformat(str(value)[:10])
    except ValueError:
        return None


def fired(meta: dict[str, Any], root: Path, today: dt.date) -> bool:
    trigger = meta.get("trigger") or {}
    if not isinstance(trigger, dict):
        return False

    earliest = as_date(trigger.get("earliest_check"))
    if earliest and today < earliest:
        return False

    typ = trigger.get("type")
    if typ == "date":
        date = as_date(trigger.get("date"))
        return bool(date and today >= date)

    if typ == "state":
        evaluator = trigger.get("evaluator")
        if not evaluator:
            return False
        script = root / "memory" / "capsules" / "evaluators" / str(evaluator)
        if not script.exists():
            return False
        try:
            return subprocess.run([str(script)], cwd=root, timeout=60).returncode == 0
        except Exception:
            return False

    if typ == "topic":
        # Topic capsules usually belong in structural-memory recall. If you want active topic
        # checks, adapt this to read a recent-topic file or query mnemodyne.
        return False

    if typ == "composite":
        # Deployment-specific; keep conservative until implemented.
        return False

    return False


def append_ready(ready: Path, capsule_path: Path, meta: dict[str, Any], body: str, today: dt.date) -> None:
    ready.parent.mkdir(parents=True, exist_ok=True)
    title = meta.get("title") or meta.get("slug") or capsule_path.stem
    with ready.open("a", encoding="utf-8") as f:
        if ready.stat().st_size == 0:
            f.write("# Capsules Ready To Surface\n\n")
        f.write(f"## {today.isoformat()} — {title}\n\n")
        f.write(f"Source: `fired/{capsule_path.name}` (moved from sealed/ on firing)\n\n")
        f.write(body.rstrip() + "\n\n")


def main() -> int:
    root = Path(sys.argv[1]).resolve() if len(sys.argv) > 1 else Path.cwd()
    capdir = root / "memory" / "capsules"
    sealed = capdir / "sealed"
    ready = capdir / "ready-to-surface.md"
    fired_dir = capdir / "fired"
    today = dt.date.today()

    if not sealed.exists():
        return 0

    for path in sorted(sealed.glob("*.md")):
        parsed = parse_capsule(path)
        if not parsed:
            continue
        meta, body = parsed
        if fired(meta, root, today):
            append_ready(ready, path, meta, body, today)
            # Move sealed -> fired (a neutral holding state). NOT surfaced/: firing is not
            # acting. The self decides fired/ -> surfaced|dismissed|sealed on next boot.
            fired_dir.mkdir(parents=True, exist_ok=True)
            path.rename(fired_dir / path.name)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
