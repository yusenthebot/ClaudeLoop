# ClaudeLoop

**Run Claude Code autonomously for hours or days — and survive context compaction without losing your place.**

You give one goal. The agent decomposes it into rounds, works each round, verifies it for real, checkpoints to disk, and keeps going — until the goal is met, it hits a decision that needs you, or it's truly blocked.

---

## The problem

Long autonomous runs die at one specific moment: **context compaction**. When the conversation fills up, Claude Code summarizes it to free space. If your progress lived in that conversation, the agent now half-forgets where it was — it restarts work, drifts off-goal, or hallucinates that something is done. Multi-hour runs break.

## The idea (one sentence)

**Keep progress in files, never in the conversation** — so compaction becomes a non-event the loop just continues through.

> **Resume invariant** — at *any* instant, these alone are enough to continue with zero loss:
> ```
> {goal in the /loop prompt} + STATUS.md + progress.md + git history
> ```
> Every round preserves this. Compaction can fire anytime; the agent rebuilds "where am I" from disk, not memory.

---

## How one round works

```mermaid
flowchart TD
    G["/loop GOAL — the goal lives in the prompt,<br/>re-fed verbatim on every wake-up"] --> O
    O["1 · ORIENT — cold-read disk<br/>STATUS.md · progress.md · git log"] --> P["2 · PLAN — write the next round's prompt<br/>(a bit bigger each time)"]
    P --> E["3 · EXECUTE — do the work, test-first"]
    E --> V["4 · VERIFY — actually run it, observe it works<br/>(not just unit tests passing)"]
    V --> R["5 · RECORD — git commit + overwrite STATUS.md / progress.md"]
    R --> D{"goal done?"}
    D -->|yes| STOP(["stop + report"])
    D -->|"needs a human decision"| ASK(["pause + ask you"])
    D -->|no| C{"context high?"}
    C -->|no| O
    C -->|"yes, ~80%"| K["/compact<br/>hook saves a resume pointer"]
    K --> O
```

The arrow that matters: after `/compact`, the loop goes **back to ORIENT**, which cold-reads disk. The conversation was wiped to a summary — but the agent reconstructs its state from `STATUS.md` + `git`, so the line of work is unbroken.

| Step | What it does | Why |
|------|--------------|-----|
| **ORIENT** | Re-read STATUS.md, progress.md, `git log` from disk | Cold start — never trust in-context memory |
| **PLAN** | Write your own prompt for this round | You own decomposition, not the human |
| **EXECUTE** | Do the work (test-first where it applies) | The actual build |
| **VERIFY** | Run it for real and *look* at the result | Passing tests ≠ working feature |
| **RECORD** | Commit + overwrite STATUS.md / progress.md | The loop's only memory is the disk |

---

## Quickstart

**1. Add the loop protocol to your CLAUDE.md** — copy [`templates/CLAUDE-loop.md`](templates/CLAUDE-loop.md) into `~/.claude/CLAUDE.md` (or your project's `CLAUDE.md`).

**2. Install the compaction backstop hook:**
```bash
cp hooks/pre-compact-save.sh ~/.claude/hooks/
chmod +x ~/.claude/hooks/pre-compact-save.sh
```
Then add it to `~/.claude/settings.json`:
```json
{
  "hooks": {
    "PreCompact": [
      { "matcher": "*", "hooks": [
        { "type": "command", "command": "bash ~/.claude/hooks/pre-compact-save.sh", "timeout": 5 }
      ]}
    ]
  }
}
```

**3. Drop a `STATUS.md` skeleton** in your project root — copy [`templates/STATUS.md`](templates/STATUS.md).

**4. Start the loop — put the goal IN the prompt:**
```
/loop <your goal, stated so "done" is checkable>
```
Example: `/loop migrate the auth module off the deprecated SDK; done when the app builds and the login e2e test passes`

Then walk away. `/loop` with no interval lets the agent self-pace, round after round.

---

## When it comes back to you

It runs quietly and only surfaces when it should:

| Situation | What you see | Blocks? |
|-----------|--------------|---------|
| Goal met & verified | completion report | stops |
| A decision that's yours (new dependency, API/interface change, anything irreversible) | a short summary + recommendation | **yes — waits for you** |
| Milestone reached | brief milestone summary | no |
| Same failure twice, can't solve | a debug write-up | yes |

Define *your* gates in the CLAUDE.md template — the agent pauses at them instead of plowing through.

---

## Run several at once (one repo, many sessions)

One **dispatcher** + N **workers**, each in its own git worktree on its own branch. They coordinate through files + git, never through each other's context. See **[ARCHITECTURE.md](ARCHITECTURE.md)** for the diagram and the rules.

```bash
# dispatcher stays on main; give each worker its own worktree + branch
git worktree add ../proj-a -b feat/a main
```

---

## Repo layout

```
ClaudeLoop/
├── README.md                  ← you are here
├── ARCHITECTURE.md            ← diagrams: durable state, compaction timeline, multi-session
├── templates/
│   ├── CLAUDE-loop.md         ← the loop protocol — paste into your CLAUDE.md
│   ├── STATUS.md              ← per-session loop seed (overwrite every round)
│   └── COORDINATION.md        ← who-owns-what board for parallel sessions
└── hooks/
    └── pre-compact-save.sh    ← writes a resume pointer on every compaction
```

## License

MIT — see [LICENSE](LICENSE).
