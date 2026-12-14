#!/bin/bash
set -euo pipefail

# Safe user-level cache cleanup script (no sudo, no virtualenv/project deletions).
# Usage:
#   clean_caches.sh           # Run cleanup
#   clean_caches.sh --dry-run # Show what would be cleaned without deleting

DRY_RUN=false
if [[ "${1:-}" == "--dry-run" || "${1:-}" == "-n" ]]; then
    DRY_RUN=true
    echo "[DRY RUN] No files will be deleted."
fi

run_cmd() {
    if $DRY_RUN; then
        echo "  [would run] $*"
    else
        echo "  -> $*"
        "$@"
    fi
}

echo "=== Disk usage before ==="
df -h / | tail -n 1

echo ""
echo "=== 1. uv cache ==="
if command -v uv >/dev/null 2>&1; then
    run_cmd uv cache prune --force
elif [[ -x "$HOME/.local/bin/uv" ]]; then
    run_cmd "$HOME/.local/bin/uv" cache prune --force
else
    echo "  (uv not found, skipping)"
fi

echo ""
echo "=== 2. bun cache ==="
if command -v bun >/dev/null 2>&1; then
    run_cmd bun pm cache rm
elif [[ -x "$HOME/.bun/bin/bun" ]]; then
    run_cmd "$HOME/.bun/bin/bun" pm cache rm
else
    echo "  (bun not found, skipping)"
fi

echo ""
echo "=== 3. npm cache ==="
if command -v npm >/dev/null 2>&1; then
    run_cmd npm cache clean --force
else
    echo "  (npm not found, skipping)"
fi

echo ""
echo "=== 4. Stale bash history temp files ==="
tmp_files=("$HOME"/.bash_history-*.tmp)
if [[ -e "${tmp_files[0]}" ]]; then
    run_cmd find "$HOME" -maxdepth 1 -name '.bash_history-*.tmp' -mtime +1 -delete
else
    echo "  (none found)"
fi

echo ""
echo "=== Disk usage after ==="
df -h / | tail -n 1
