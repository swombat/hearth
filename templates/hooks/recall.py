#!/usr/bin/env python3
"""
recall.py — UserPromptSubmit memory-recall injector. See docs/06, docs/12.

A Claude Code *UserPromptSubmit* hook. Before the model sees a new message, it queries the
structural memory graph for what's relevant and prints it; the runtime prepends that text to
the turn, so the self walks in already remembering.

CRITICAL: must be failure-tolerant. If the graph is unreachable, print nothing and exit 0 —
NEVER break the turn because the memory store is down. The journal is canonical; the graph is
supplementary.
"""
import sys

def main():
    # 1) read the incoming user message (the runtime passes it in — adapt to your version:
    #    via argv, stdin, or an env var).
    user_msg = sys.stdin.read() if not sys.stdin.isatty() else ""

    # 2) query the memory graph (pseudocode — use your mnemodyne client):
    #
    #    from mnemodyne_client import client
    #    c = client()
    #    if not c.healthcheck():
    #        return                      # graph down: surface nothing, don't break the turn
    #    result = c.recall(query=user_msg, walk_depth=2, walk_count=8, reinforce=True)
    #    lines = [f"[{r['node_type']}] {r['content']}" for r in result["results"][:6]]
    #
    lines = []  # placeholder

    # 3) print recalled context so the runtime injects it ahead of the user's turn.
    if lines:
        print("<recalled-memory>")
        for ln in lines:
            print("  " + ln)
        print("</recalled-memory>")

if __name__ == "__main__":
    try:
        main()
    except Exception:
        # Degrade silently — a memory outage must never break a conversation.
        pass
    sys.exit(0)
