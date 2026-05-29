#!/usr/bin/env python3
"""
flush.py — PreCompact working-memory flush scaffold. See docs/06.

Use this only for low-precious operational state that would otherwise be lost during context
compaction: current project paths, incomplete handoffs, temporary boundaries. Do not use it for
narrative memory; journal entries belong in memory/daily-journals, and structural handles belong
in mnemodyne.

Runtime contract varies. Adapt how this script receives the pre-compact summary/context.
Failure must degrade to exit 0 so compaction is never wedged by the flush hook.
"""
from __future__ import annotations

import json
import os
import sys
from datetime import datetime, timezone
from pathlib import Path


def main() -> None:
    self_dir = Path(os.environ.get("SELF_DIR", Path.cwd()))
    out = self_dir / "automation" / "state" / "working-memory-flushes.jsonl"
    out.parent.mkdir(parents=True, exist_ok=True)

    # Adapt per runtime: stdin, env var, temp file, or hook payload JSON.
    payload = sys.stdin.read() if not sys.stdin.isatty() else ""
    if not payload.strip():
        return

    row = {
        "ts": datetime.now(timezone.utc).isoformat(),
        "event": "precompact_flush",
        "note": payload.strip()[:8000],
    }
    with out.open("a", encoding="utf-8") as f:
        f.write(json.dumps(row, ensure_ascii=False) + "\n")


if __name__ == "__main__":
    try:
        main()
    except Exception:
        pass
    sys.exit(0)
