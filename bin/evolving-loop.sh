#!/usr/bin/env bash
# EvolvingLoop supervisor — run an autonomous loop unattended, surviving network
# drops, API errors, and crashes.
#
# Why external: a loop that dies from a network outage can't restart itself — the
# agent needs the API to even run. So this is an OUTSIDE supervisor. It checks
# connectivity each tick and runs ONE round per tick via `claude -p`; EvolvingLoop's
# durable state (STATUS.md + progress.md + git) makes every restart continue
# seamlessly, and each round gets a fresh context (no compaction to fight).
#
# Usage:
#   bin/evolving-loop.sh <name> <project-dir> <goal-file>
#     <goal-file> holds the round prompt (your open direction). See bin/loop-goal.example.
# Optional env:
#   INTERVAL=600        seconds between ticks / net re-checks (default 10 min)
#   ROUND_TIMEOUT=3600  max seconds for one round before it's killed (default 60 min)
#   PING_URL=https://api.anthropic.com/   endpoint used for the reachability check
#
# Run it:  nohup bin/evolving-loop.sh warehouse ~/warehouse-swarm goal.txt &
# Stop it: touch ~/.claude/loops/<name>.stop   (or kill the process)
set -uo pipefail

NAME="${1:?usage: evolving-loop.sh <name> <project-dir> <goal-file>}"
DIR="${2:?project dir}"
GOAL_FILE="${3:?goal file}"
INTERVAL="${INTERVAL:-600}"
ROUND_TIMEOUT="${ROUND_TIMEOUT:-3600}"
PING_URL="${PING_URL:-https://api.anthropic.com/}"

STATE="$HOME/.claude/loops"; mkdir -p "$STATE"
LOG="$STATE/$NAME.log"; HB="$STATE/$NAME.heartbeat"; LOCK="$STATE/$NAME.lock"; STOP="$STATE/$NAME.stop"

log() { echo "[$(date -Is)] $*" | tee -a "$LOG" >&2; }

# single instance per name
exec 9>"$LOCK"
flock -n 9 || { log "another supervisor for '$NAME' already running — exiting"; exit 0; }

# reachable if curl gets ANY HTTP response (401/404 are fine — server answered).
# non-zero only on DNS / connect / timeout failure = a real outage.
net_up() { curl -sS -o /dev/null --max-time 8 "$PING_URL" >/dev/null 2>&1; }

[ -f "$GOAL_FILE" ] || { log "goal file not found: $GOAL_FILE"; exit 1; }
[ -d "$DIR" ] || { log "project dir not found: $DIR"; exit 1; }
rm -f "$STOP"
log "supervisor up · name=$NAME dir=$DIR interval=${INTERVAL}s round_timeout=${ROUND_TIMEOUT}s"

backoff=0
while true; do
  [ -f "$STOP" ] && { log "stop file seen — exiting"; rm -f "$STOP"; exit 0; }

  if net_up; then
    backoff=0
    date +%s > "$HB"
    log "network OK — running one round"
    ( cd "$DIR" && timeout "$ROUND_TIMEOUT" claude -p "$(cat "$GOAL_FILE")" \
        --dangerously-skip-permissions ) >>"$LOG" 2>&1
    rc=$?
    if [ $rc -eq 0 ]; then log "round complete"
    elif [ $rc -eq 124 ]; then log "round hit ROUND_TIMEOUT (killed) — continuing next tick"
    else log "round exited rc=$rc (network/API/crash) — durable state intact, retrying next tick"; fi
    sleep "$INTERVAL"
  else
    # outage: do NOT relaunch into a dead network; back off (cap 10 min) and keep watching.
    backoff=$(( backoff < 600 ? backoff + 60 : 600 ))
    log "network DOWN — holding (no restart); recheck in ${backoff}s"
    sleep "$backoff"
  fi
done
