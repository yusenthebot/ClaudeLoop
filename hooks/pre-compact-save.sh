#!/bin/bash
# EvolvingLoop — PreCompact hook.
# Checkpoints a durable RESUME pointer the moment context compaction fires.
#
# A long-running loop survives compaction by reading its state from disk, not from
# context. This hook guarantees an on-disk snapshot exists at the instant of every
# compaction — even if the model hadn't yet checkpointed STATUS.md this round. It
# captures only volatile git truth + a STATUS.md copy; the real state still lives in
# STATUS.md / progress.md / git. It is a BACKSTOP, not the primary state. Always
# exits 0 — never blocks compaction.
#
# Install:
#   cp pre-compact-save.sh ~/.claude/hooks/ && chmod +x ~/.claude/hooks/pre-compact-save.sh
# then register it under "hooks": { "PreCompact": [...] } in ~/.claude/settings.json
# (see the repo README).

SESSIONS_DIR="$HOME/.claude/sessions"
mkdir -p "$SESSIONS_DIR" 2>/dev/null

TIMESTAMP=$(date -u +"%Y-%m-%dT%H:%M:%SZ")
echo "[$TIMESTAMP] compaction in $(pwd)" >> "$SESSIONS_DIR/compaction-log.txt" 2>/dev/null

# Branch-scoped pointer so parallel sessions never clobber each other.
ROOT=$(git rev-parse --show-toplevel 2>/dev/null)
BRANCH=$(git rev-parse --abbrev-ref HEAD 2>/dev/null)
SAFE_BRANCH=$(echo "${BRANCH:-nogit}" | tr '/ ' '__')
RESUME="$SESSIONS_DIR/resume-${SAFE_BRANCH}.md"

{
  echo "# RESUME pointer — written by PreCompact hook (backstop, not primary state)"
  echo "compacted_at: $TIMESTAMP"
  echo "cwd: $(pwd)"
  if [ -n "$ROOT" ]; then
    echo "worktree: $ROOT"
    echo "branch: ${BRANCH:-?}"
    echo "head: $(git -C "$ROOT" rev-parse --short HEAD 2>/dev/null)"
    echo
    echo "## uncommitted (names only)"
    git -C "$ROOT" status --porcelain 2>/dev/null | head -40
    echo
    echo "## recent commits"
    git -C "$ROOT" log --oneline -8 2>/dev/null
    echo
    if [ -f "$ROOT/STATUS.md" ]; then
      echo "## STATUS.md (snapshot at compaction)"
      cat "$ROOT/STATUS.md" 2>/dev/null
    else
      echo "## STATUS.md: absent — ORIENT must rebuild state from progress.md + git"
    fi
  else
    echo "worktree: (not a git repo — resume from progress.md + the /loop prompt goal)"
  fi
} > "$RESUME" 2>/dev/null

echo "[PreCompact] resume checkpoint -> $RESUME" >&2

# Pass stdin through unchanged.
cat
