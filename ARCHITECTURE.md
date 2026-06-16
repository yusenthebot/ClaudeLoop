# Architecture

Three ideas hold EvolvingLoop together: **durable state**, **compaction-safe resume**, and **multi-session collaboration** — the structural layer that lets a run survive for days. The *behavioral* layer on top (goal-as-floor, frontier rounds, the ambition ratchet) lives in the [README](README.md) and [`templates/CLAUDE-loop.md`](templates/CLAUDE-loop.md). Each idea below is one diagram plus the rules behind it.

---

## 1. Durable-state-first — where state is allowed to live

The single design rule: **progress lives on disk; only working memory lives in the conversation.** Compaction wipes the conversation; it cannot touch the disk.

```mermaid
flowchart LR
    subgraph V["CONVERSATION CONTEXT — volatile"]
        M["working memory<br/>reasoning · tool output<br/>compaction wipes this"]
    end
    subgraph D["DISK — durable · survives compaction, restart, days"]
        G["/loop prompt<br/>= the GOAL"]
        S["STATUS.md<br/>where the loop is now"]
        P["progress.md<br/>works · doesn't · next seed"]
        GIT["git history<br/>what actually happened"]
        R["resume-[branch].md<br/>hook backstop"]
    end
    M -->|"RECORD: commit + overwrite"| D
    D ==>|"ORIENT: cold-read every round"| M
```

**Three files, three questions, zero overlap:**

| File | Answers | Discipline |
|------|---------|------------|
| **the `/loop` prompt** | *what is the goal* | re-fed verbatim every wake — the one thing the summarizer can't drop |
| **STATUS.md** | *where is this session's loop right now* | snapshot, not a log; ≤30 lines; overwrite every round |
| **progress.md** | *where is the project* (durable) | overwrite/keep current; what works, what doesn't, next-round seed |
| **git history** | *what actually happened* | small frequent commits; never narrate history into the status files |

Rule of thumb: if STATUS.md is growing, you're writing a log — stop. It's a snapshot you overwrite, not a diary you append.

---

## 2. The compaction timeline — why a long run doesn't break

This is the moment everything is built around. Follow a run straight through a compaction:

```mermaid
sequenceDiagram
    participant L as /loop (holds the GOAL)
    participant A as Agent
    participant D as Disk

    Note over A: round 12 — EXECUTE, VERIFY
    A->>D: RECORD — commit + overwrite STATUS.md
    Note over A: context hits ~80%
    A->>A: /compact
    Note over A,D: PreCompact hook writes resume-[branch].md
    Note over A: conversation shrinks to a thin summary
    L->>A: wake-up re-feeds the GOAL
    A->>D: round 13 ORIENT — cold-read STATUS.md, progress.md, git
    Note over A: knows exactly where it is, continues
```

The agent lost its conversation memory but lost **no progress**: the code was committed, the state was in `STATUS.md`, and the goal came back with the wake-up. The `resume-[branch].md` snapshot is a belt-and-suspenders backstop — consulted only if the in-context summary comes back thin.

**Four guarantees that make this work:**

1. **Cold-start ORIENT** — the first action of every round, *and* the first action after any compaction, is to re-read disk. Never resume from "what I remember."
2. **Checkpoint before you need it** — RECORD at every round boundary, and after each heavy sub-task. Never let context pass ~80% without a checkpoint behind you.
3. **Goal survives** — it lives in the `/loop` prompt, re-fed verbatim each wake-up.
4. **Backstop** — the PreCompact hook snapshots branch · HEAD · uncommitted files · STATUS.md on every compaction.

---

## 3. Multi-session — one repo, many parallel loops

To parallelize, run several sessions on the same repo. They never share conversation context — they coordinate through **git worktrees + two files.** Exactly one session is the **dispatcher**; the rest are **workers.**

```mermaid
flowchart TB
    subgraph DISP["DISPATCHER — branch main"]
        D["sole owner of:<br/>COORDINATION.md · shared files · all merges"]
    end
    subgraph WORK["WORKERS — one worktree + branch each"]
        A["worker A — feat/a<br/>owns src/auth/**"]
        B["worker B — feat/b<br/>owns src/api/**"]
    end
    D -->|"assigns scope in COORDINATION.md"| A
    D -->|"assigns scope in COORDINATION.md"| B
    A -->|"rebase onto main, request merge"| D
    B -->|"rebase onto main, request merge"| D
```

**The rules that prevent collisions:**

- **1 session = 1 worktree = 1 branch.** Never start a second session in a directory another session is using.
- **Claim before you touch.** Declare your owned files in `COORDINATION.md` before editing. Never touch another session's claimed files.
- **Shared files are single-owner.** Build config, dependency manifests, shared interfaces — changed *only* by the dispatcher. (These are exactly the files that need a human's sign-off, so gates route through the dispatcher too.)
- **One integration entry.** Workers rebase onto `main` before requesting a merge; only the dispatcher merges to `main`. Conflicts get resolved on the worker's branch, never on `main`.
- **Single-writer state.** Each session writes only its own `STATUS.md`; the dispatcher is the sole writer of `COORDINATION.md`. No file has two writers → no races.

`COORDINATION.md` answers *"who owns which module, merged where"* (dispatcher writes, everyone reads first). Each `STATUS.md` answers *"where is this one session's loop."* Real history is always in git. See [`templates/COORDINATION.md`](templates/COORDINATION.md).

> **Resource note:** parallel sessions share one machine. Light work (reading, codegen, analysis) parallelizes fine. Heavy work (a full test suite, a big build, a simulator) should be **serialized** — have the dispatcher track a "heavy job in use" flag in COORDINATION.md so two sessions don't launch memory-hungry jobs at once.
