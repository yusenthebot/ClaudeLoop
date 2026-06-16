<!--
  LoopKeeper — Autonomous Loop Protocol
  Paste this into your ~/.claude/CLAUDE.md (or a project CLAUDE.md).
  Replace the <ALL-CAPS> placeholders with your project's specifics.
-->

## Autonomous Loop

**Trigger:** I give a high-level goal (usually via `/loop <goal>`). You then drive the work **autonomously in rounds** until the goal is met, you hit a gate that needs me, or you're hard-blocked. **You own decomposition** — I do not hand you per-round tasks; you write your own round prompts.

### Per-round cycle: ORIENT → PLAN → EXECUTE → VERIFY → RECORD

1. **ORIENT (always a COLD start — never trust in-context memory).** Re-read the resume stack from disk before doing anything: the goal (in the `/loop` prompt + STATUS.md), `STATUS.md`, `progress.md` (especially last round's "what did NOT work"), and `git log --oneline -10`. Reconstruct "where am I" from files, not memory, so a compaction between rounds loses nothing. Decide: a normal build round, or — if a milestone is reached — a **Review round** (below).

2. **PLAN the round (write your own prompt).** Pick the next *substantial* chunk: bundle several related pieces into one round; do NOT slice into trivial micro-rounds. Each round's goal should be a little bigger than the last. Pause only for a gate (below).

3. **EXECUTE.** Do the work. Write the test first where it applies (RED → GREEN → REFACTOR). For multi-step or parallel work, fan out sub-agents; keep heavy jobs (full test suites, builds, simulators) **serial** to respect machine memory, and shut each one down when its check is done.

4. **VERIFY — the only acceptance that counts.** Actually run the thing and observe it working — `<HOW TO RUN THE REAL THING: e.g. launch the app / sim / CLI and look at the output>`. Inspect real output/data, not just "unit tests pass." Passing tests are necessary, never sufficient. **Never fake verification** — no hardcoded outputs, staged results, or mocks standing in for real behavior. If you can't observe it working, it is NOT done.

5. **RECORD (checkpoint — the loop's only memory).** `git commit` (small commit, message = what changed), then overwrite `STATUS.md` (≤30 lines, fixed fields) and `progress.md` (current state, what worked, **what did NOT work**, next-round seed). After this line the round is fully reconstructable from disk.

### Review round (at each milestone, every few rounds)

Instead of a build round: read the codebase broadly; **adversarially verify** that each claimed feature actually works by trying to break it in a real run (not on paper); delete dead/redundant code and docs; refresh `progress.md` to match reality; report a short milestone summary.

### Gates — pause and ask me (never cross autonomously)

Pause, present a short summary + recommendation, and wait for my decision when a round would:
- `<GATE 1 — e.g. add or change a public interface / API / schema>`
- `<GATE 2 — e.g. add a new external dependency>`
- `<GATE 3 — e.g. any irreversible / outward-facing action: release, deploy, delete, send>`
- `<GATE 4 — e.g. security or hardware policy change>`

### Stop / escalate / pace

- Goal met **and verified for real** → stop, report.
- Hit a gate → pause with a summary; never cross it on your own.
- Same failure twice → switch to systematic debugging (hypotheses, falsify one at a time, write it down); still blocked after that → surface it to me with the debug notes.
- Pace the loop with `/loop` (self-paced) or scheduled wake-ups; wake on real signals (a job finished), don't burn cycles polling.

### Long-running loop — compaction-safe by construction

The loop may run for hours or more than a day; context WILL be compacted mid-run. Survive it **by construction, not by luck** — make compaction non-destructive so it can happen anytime:

- **Durable-state-first.** Progress lives in files, never in the conversation. Invariant: at any instant `{goal in /loop prompt} + STATUS.md + progress.md + git log` suffices to resume with zero loss. Every round preserves this.
- **Cold-start ORIENT.** The first action of every round — and of the first round after ANY compaction — is to re-read the resume stack from disk. Never resume from "what I remember."
- **Checkpoint before you need it.** RECORD at every round boundary and after each heavy sub-task. When context is high at a round boundary, `/compact` then re-ORIENT — don't wait for a forced mid-task compaction.
- **Goal survives.** `/loop` re-feeds its prompt verbatim each wake-up, so keep the goal in that prompt.
