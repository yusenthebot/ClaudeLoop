# LoopKeeper

**Keep Claude Code running autonomously for hours or days — and survive context compaction without losing your place.**

You give one goal. The agent breaks it into rounds, works each round, verifies it for real, checkpoints to disk, and keeps going — until the goal is met, it hits a decision that's yours, or it's truly blocked.

---

## The problem

Long autonomous runs die at one moment: **context compaction.** When the conversation fills up, Claude Code summarizes it to free space. If your progress lived in that conversation, the agent now half-forgets where it was — it redoes work, drifts off-goal, or hallucinates that something is done. Multi-hour runs break.

## The idea (one sentence)

**Keep progress in files, never in the conversation** — so compaction becomes a non-event the loop just walks through.

```mermaid
flowchart LR
    subgraph V["CONVERSATION — volatile, compaction wipes it"]
        M["working memory"]
    end
    subgraph D["DISK — durable, survives everything"]
        G["/loop prompt = GOAL"]
        S["STATUS.md"]
        P["progress.md"]
        GIT["git history"]
    end
    M -->|"RECORD writes"| D
    D -->|"ORIENT reads"| M
```

> **Resume invariant** — at *any* instant, these alone are enough to continue with zero loss:
> ```
> {goal in the /loop prompt} + STATUS.md + progress.md + git history
> ```
> Every round preserves this. Compaction can fire anytime; the agent rebuilds "where am I" from disk, not memory.

---

## How one round works

```mermaid
flowchart TD
    GOAL([" /loop · your GOAL lives here "]) --> O
    O["1 · ORIENT — cold-read STATUS.md + progress.md + git"]
    O --> P["2 · PLAN — write this round's prompt"]
    P --> E["3 · EXECUTE — build it, test-first"]
    E --> VF["4 · VERIFY — run it for real, watch it work"]
    VF --> R["5 · RECORD — commit + overwrite STATUS.md"]
    R --> Q{"goal done?"}
    Q -->|yes| DONE([stop + report])
    Q -->|"needs you"| ASK([pause + ask you])
    Q -->|no| C{"context full?"}
    C -->|no| O
    C -->|"yes ~80%"| K[/"/compact — hook saves resume pointer"/]
    K --> O
```

The arrow that matters: after `/compact`, the loop returns to **ORIENT**, which cold-reads disk. The conversation was wiped to a summary — but the agent rebuilds its state from `STATUS.md` + `git`, so the line of work is unbroken.

| Step | What it does | Why |
|------|--------------|-----|
| **ORIENT** | Re-read STATUS.md, progress.md, `git log` from disk | Cold start — never trust in-context memory |
| **PLAN** | Write your own prompt for this round | The agent owns decomposition, not you |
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
Then register it in `~/.claude/settings.json`:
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
| A decision that's yours (new dependency, API change, anything irreversible) | a short summary + recommendation | **yes — waits for you** |
| Milestone reached | brief milestone summary | no |
| Same failure twice, can't solve | a debug write-up | yes |

Define *your* gates in the CLAUDE.md template — the agent pauses at them instead of plowing through.

---

## Run several at once (one repo, many sessions)

One **dispatcher** + N **workers**, each in its own git worktree on its own branch. They coordinate through files + git, never through each other's context. See **[ARCHITECTURE.md](ARCHITECTURE.md)** for diagrams and rules.

```bash
# dispatcher stays on main; give each worker its own worktree + branch
git worktree add ../proj-a -b feat/a main
```

---

## Repo layout

```
LoopKeeper/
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
