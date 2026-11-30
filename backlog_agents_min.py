#!/usr/bin/env python3
"""Replace the backlog.md-generated AGENTS.md block with a minimal one.
Usage: backlog_agents_min.py [AGENTS.md|dir] ...   (default: ./AGENTS.md)
Idempotent; backlog re-injection is overwritten by re-running.
"""
import re, sys
from pathlib import Path

MIN = """<!-- BACKLOG.MD GUIDELINES START -->
## Backlog.md
- Use `backlog` CLI only. Never edit backlog markdown files directly.
- Unfamiliar command: `backlog <command> --help`.
- Do not read `backlog instructions *` unless stuck.
<!-- BACKLOG.MD GUIDELINES END -->"""
RX = re.compile(r"<!-- BACKLOG\.MD GUIDELINES START -->.*?<!-- BACKLOG\.MD GUIDELINES END -->", re.S)

for a in sys.argv[1:] or ["AGENTS.md"]:
    p = Path(a)
    if p.is_dir(): p = p / "AGENTS.md"
    t = p.read_text()
    n, c = RX.subn(lambda _: MIN, t)
    if not c: print(f"{p}: no backlog block"); continue
    if n != t: p.write_text(n)
    print(f"{p}: {len(t)} -> {len(n)} bytes")
