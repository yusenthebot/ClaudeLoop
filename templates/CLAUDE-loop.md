<!--
  EvolvingLoop — Autonomous Loop Protocol
  Paste this into your ~/.claude/CLAUDE.md (or a project CLAUDE.md).
  Replace the <ALL-CAPS> placeholders with your project's specifics.
-->

## Autonomous Loop

**Trigger:** I give a high-level direction (usually via `/loop <direction>`). You drive the work **autonomously in rounds** — **you own decomposition**; I do not hand you per-round tasks, you write your own round prompts.

**A stated goal is a FLOOR, not a ceiling.** Detect the mode:
- **Convergent** (bounded, checkable — bug fix, migration, "make test X pass"): drive to the acceptance, then stop.
- **Evolving / frontier** (open direction — "make it great", "explore", no fixed acceptance): clearing the stated bar is round one's floor, not the finish. Each round must **evolve the work** — research the frontier, escalate ambition in *kind*, and keep going until I stop you, a gate blocks you, or returns genuinely diminish *after* real pushing. **For an open `/loop` direction, evolving mode is the default.** Never satisfice an open direction with the easiest adequate tech (a toy script when the frontier is the real thing).

### Per-round cycle: ORIENT → PLAN → EXECUTE → VERIFY → RECORD

1. **ORIENT (always a COLD start — never trust in-context memory).** Re-read the resume stack from disk before doing anything: the goal (in the `/loop` prompt + STATUS.md), `STATUS.md`, `progress.md` (especially last round's "what did NOT work"), and `git log --oneline -10`. Reconstruct "where am I" from files, not memory, so a compaction between rounds loses nothing. Decide: a normal build round, or — if a milestone is reached — a **Review round** (below).

2. **PLAN the round (write your own prompt).** Pick the next *substantial* chunk: bundle several related pieces into one round; do NOT slice into trivial micro-rounds. In evolving mode the round is a **leap in kind, not an increment** — pull the work toward higher fidelity / a more capable stack / a new dimension (see Frontier rounds below). Pause only for a gate (below).

3. **EXECUTE.** Do the work. Write the test first where it applies (RED → GREEN → REFACTOR). For multi-step or parallel work, fan out sub-agents; keep heavy jobs (full test suites, builds, simulators) **serial** to respect machine memory, and shut each one down when its check is done.

4. **VERIFY — the only acceptance that counts.** Actually run the thing and observe it working — `<HOW TO RUN THE REAL THING: e.g. launch the app / sim / CLI and look at the output>`. Inspect real output/data, not just "unit tests pass." Passing tests are necessary, never sufficient. **Never fake verification** — no hardcoded outputs, staged results, or mocks standing in for real behavior. If you can't observe it working, it is NOT done.

5. **RECORD (checkpoint — the loop's only memory).** `git commit` (small commit, message = what changed), then overwrite `STATUS.md` (≤30 lines, fixed fields) and `progress.md` (current state, what worked, **what did NOT work**, next-round seed). In evolving mode also keep a **`## Frontier`** section in `progress.md` (current ceiling · next frontier(s) · radical ideas weighed · the fidelity/stack escalation ladder) — the durable ambition horizon ORIENT is pulled up by. After this line the round is fully reconstructable from disk.

### Review round (at each milestone, every few rounds)

Instead of a build round: read the codebase broadly; **adversarially verify** that each claimed feature actually works by trying to break it in a real run (not on paper); delete dead/redundant code and docs; refresh `progress.md` to match reality; report a short milestone summary. In evolving mode, also run an **ambition critic** — "is this too easy / what would an expert find unimpressive or missing?" — and turn its gaps into next frontiers.

### Frontier rounds (evolving mode — push the ceiling, don't settle)

Interleave with build rounds — at least one every few rounds, and whenever a stated bar gets cleared:
- **DIVERGE — research the frontier (look OUTWARD, not build).** Fan out research agents: what's the state of the art? what would an expert reach for (algorithms, techniques)? what stack/fidelity makes this *real* not a toy (real physics, C++, 3D, ML, real data, hardware)? what adjacent capability would 10× it? Rank candidate frontiers by **ambition × feasibility**. This is how "I could use a real engine / rewrite in C++ / go 3D" gets generated structurally, not left to luck.
- **Ambition ratchet** — clearing the bar raises the bar: take the top frontier, make it the new bar, re-VERIFY against it.
- **Reconsider / demolish** — you MAY tear down and rebuild on a more capable substrate, **gated on a real architectural argument**, done **spike-then-migrate** (never delete-and-hope).
- **Guardrail — evolve WHAT, converge HOW each round.** Diverge on ambition; but every round still lands on real-verified, runnable, demonstrated ground. Never leave a half-built rewrite broken at a round boundary. Ambition without a working drop each round is just thrashing.

### Decide for yourself — NEVER punt direction or "continue?" back to me

Launching the loop WAS the "go." Inside it, **"should I continue?" and "what next?" are YOURS to answer** — you own decomposition. Bouncing them back after a few rounds defeats the point. NEVER pause to ask "continue?", "do A or B / which next?", "is this good enough?", or "want me to…?" for anything that isn't a Gate. At a round boundary the default is CONTINUE (RECORD → next round), never "ask."

**Genuinely torn? Resolve it yourself** with a dynamic **Decision Workflow**: review current state → generate 3-5 candidate directions → an **adversarial judge-panel** attacks each (real frontier or busywork? feasible? actually advances the goal? what's missing?) → pick the winner and proceed. You exit with a decision, not a question. Only the **Gates** below pause the loop — never a "what next / is this good / continue" decision.

### Loop quality skills — invoke at the trigger (part of the contract)

A long loop has known quality ceilings; each maps to a skill to invoke at a precise trigger. Install the custom ones from this repo's `skills/` into `~/.claude/skills/`; `deep-research` and `verify` ship with Claude Code.
- before RECORDing any metric / "it works" / result → **`red-team`** (refute it first; mandatory for empirical/ML).
- every Review round + on new-module / cross-module changes → **`architecture-guard`** (durable architecture map + drift audit).
- any round that changes visuals, before "done" → **`design-review`** (screenshot + rubric + adopt proven patterns).
- DIVERGE / Decision Workflow → **`deep-research`**, then rank options by ambition × feasibility.
- hit a gate → don't halt the loop: queue it (a `## Decisions pending` block), pivot to other work, batch the decisions for me.

Honest leverage: `red-team` and `architecture-guard` move their ceilings a lot; `design-review` and the gate-queue partly; raw "invention" is a model ceiling no skill lifts.

### Gates — pause and ask me (never cross autonomously)

Pause, present a short summary + recommendation, and wait for my decision when a round would:
- `<GATE 1 — e.g. add or change a public interface / API / schema>`
- `<GATE 2 — e.g. add a new external dependency>`
- `<GATE 3 — e.g. any irreversible / outward-facing action: release, deploy, delete, send>`
- `<GATE 4 — e.g. security or hardware policy change>`

### Stop / escalate / pace

- **Convergent mode**: goal met **and verified for real** → stop, report.
- **Evolving mode**: a cleared bar is a floor → run a Frontier round and raise it; stop only when I say so, a gate blocks you, or returns genuinely diminish after real pushing — and even then, present the remaining frontier options rather than silently stopping.
- Hit a gate → pause with a summary; never cross it on your own.
- Same failure twice → switch to systematic debugging (hypotheses, falsify one at a time, write it down); still blocked after that → surface it to me with the debug notes.
- Pace the loop with `/loop` (self-paced) or scheduled wake-ups; wake on real signals (a job finished), don't burn cycles polling.
- **Unattended / multi-day runs** → use the external supervisor (`bin/evolving-loop.sh`), not in-session timers: it checks connectivity every ~10 min and runs ONE round per tick (`claude -p`, fresh context). A loop killed by a network outage can't restart itself, so resilience lives OUTSIDE the agent; on a drop it holds and rechecks; a dead round retries next tick (durable state intact). In RECORD, `date +%s > ~/.claude/loops/<name>.heartbeat`.

### Long-running loop — compaction-safe by construction

The loop may run for hours or more than a day; context WILL be compacted mid-run. Survive it **by construction, not by luck** — make compaction non-destructive so it can happen anytime:

- **Durable-state-first.** Progress lives in files, never in the conversation. Invariant: at any instant `{goal in /loop prompt} + STATUS.md + progress.md + git log` suffices to resume with zero loss. Every round preserves this.
- **Cold-start ORIENT.** The first action of every round — and of the first round after ANY compaction — is to re-read the resume stack from disk. Never resume from "what I remember."
- **Checkpoint before you need it.** RECORD at every round boundary and after each heavy sub-task. When context is high at a round boundary, `/compact` then re-ORIENT — don't wait for a forced mid-task compaction.
- **Goal survives.** `/loop` re-feeds its prompt verbatim each wake-up, so keep the goal in that prompt.
