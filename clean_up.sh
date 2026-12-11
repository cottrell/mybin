#!/bin/bash

################################################################################
# System & Docker Cleanup Script
################################################################################
#
# This script safely clears disk space by removing:
# - Package manager caches (apt)
# - Unused dependencies
# - Old journal logs
# - Old disabled Snap revisions
# - Unused Docker images and containers
#
# USAGE:
#   chmod +x clean_up.sh
#   ./clean_up.sh        # Interactive (prompts for each step)
#   ./clean_up.sh -y     # Auto-confirm all steps
#
# SAFETY:
#   - Prompts for confirmation before destructive operations
#   - Logs all operations to $HOME/logs/cleanup_*.log
#   - Uses filters to preserve recent data (7+ days)
#
################################################################################

set -euo pipefail

AUTO_YES=false
if [[ "${1:-}" == "-y" || "${1:-}" == "--yes" ]]; then
  AUTO_YES=true
fi

# Create logs directory
mkdir -p "$HOME/logs"
TIMESTAMP=$(/bin/date +%Y-%m-%dT%H:%M:%S)
LOG_FILE="$HOME/logs/cleanup_${TIMESTAMP}.log"

# Log header
echo "================================" | tee -a "$LOG_FILE"
echo "System & Docker Cleanup Started" | tee -a "$LOG_FILE"
echo "Timestamp: $TIMESTAMP" | tee -a "$LOG_FILE"
echo "================================" | tee -a "$LOG_FILE"
echo "" | tee -a "$LOG_FILE"

  # Function to prompt user
  prompt_user() {
    local question="$1"
    if $AUTO_YES; then
      echo "$question (y/n) y [auto]"
      return 0
    fi
    local response
    read -p "$question (y/n) " -n 1 -r response
    echo ""
    [[ $response =~ ^[Yy]$ ]]
  }

  # ============================================================================
  # APT PACKAGE MANAGER CLEANUP
  # ============================================================================
  echo "[1/5] Package Manager Cleanup..."
  if prompt_user "Clear apt package cache?"; then
    echo "  → Running: apt clean"
    sudo apt clean
    echo "  → Running: apt autoclean"
    sudo apt autoclean
    echo "  ✓ Apt cache cleared"
  else
    echo "  ✗ Skipped apt cache cleanup"
  fi
  echo ""

  # ============================================================================
  # REMOVE UNUSED DEPENDENCIES
  # ============================================================================
  echo "[2/5] Removing Unused Dependencies..."
  if prompt_user "Remove unused dependencies (apt autoremove)?"; then
    echo "  → Running: apt autoremove"
    sudo apt autoremove -y
    echo "  ✓ Unused dependencies removed"
  else
    echo "  ✗ Skipped dependency removal"
  fi
  echo ""

  # ============================================================================
  # JOURNAL LOG CLEANUP
  # ============================================================================
  echo "[3/5] Cleaning Journal Logs..."
  if prompt_user "Clear journal logs older than 30 days?"; then
    echo "  → Running: journalctl --vacuum-time=30d"
    sudo journalctl --vacuum-time=30d
    echo "  ✓ Old logs cleaned"
  else
    echo "  ✗ Skipped journal cleanup"
  fi
  echo ""

  # ============================================================================
  # OLD SNAP REVISIONS CLEANUP
  # ============================================================================
  if command -v snap &> /dev/null; then
    echo "[4/5] Cleaning Old Snap Revisions..."
    if prompt_user "Remove disabled (old) snap revisions?"; then
      LANG=en_US.UTF-8 snap list --all | awk '/disabled/{print $1, $3}' | while read -r snapname revision; do
        echo "  → Removing $snapname (revision $revision)"
        sudo snap remove "$snapname" --revision="$revision"
      done
      echo "  ✓ Old snap revisions cleaned"
    else
      echo "  ✗ Skipped snap cleanup"
    fi
  else
    echo "[4/5] Cleaning Old Snap Revisions..."
    echo "  ⚠ Snap not installed, skipping"
  fi
  echo ""

  # ============================================================================
  # DOCKER CLEANUP
  # ============================================================================
  if command -v docker &> /dev/null; then
    echo "[5/5] Docker Cleanup..."

    # Prune containers older than 7 days (168 hours)
    if prompt_user "Prune Docker containers unused for 7+ days?"; then
      echo "  → Running: docker container prune (168h+ unused)"
      /usr/bin/docker container prune --filter "until=168h" -f | tee -a "$LOG_FILE"
      echo "  ✓ Old containers pruned"
    else
      echo "  ✗ Skipped container prune"
    fi
    echo ""

    # Prune unused images
    if prompt_user "Prune unused Docker images (including dangling)?"; then
      echo "  → Running: docker image prune (all unused, 168h+ old)"
      /usr/bin/docker image prune -a --filter "until=168h" -f | tee -a "$LOG_FILE"
      echo "  ✓ Unused images pruned"
    else
      echo "  ✗ Skipped image prune"
    fi
    echo ""
  else
    echo "[5/5] Docker Cleanup..."
    echo "  ⚠ Docker not installed, skipping"
    echo ""
  fi

  # ============================================================================
  # OPTIONAL DISK CLEANUP TOOLS (gdu, kondo)
  # ============================================================================
  if ! command -v gdu &> /dev/null; then
    if prompt_user "gdu (fast disk usage analyzer) is not installed. Install via apt?"; then
      echo "  → Running: sudo apt install -y gdu"
      sudo apt install -y gdu
      echo "  ✓ gdu installed"
    fi
    echo ""
  fi

  if ! command -v kondo &> /dev/null && command -v cargo &> /dev/null; then
    if prompt_user "kondo (project build-artifact cleaner) is not installed. Install via cargo?"; then
      echo "  → Running: cargo install kondo"
      cargo install kondo
      echo "  ✓ kondo installed"
    fi
    echo ""
  fi

  # ============================================================================
  # SUMMARY
  # ============================================================================
  echo "================================"
  echo "Cleanup Completed!"
  echo "Log saved to: $LOG_FILE"
  echo "================================"
  echo ""
echo "To check freed space, run:"
echo "  df -h"
