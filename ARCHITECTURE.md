# Architecture

Three ideas hold ClaudeLoop together: **durable state**, **compaction-safe resume**, and **multi-session collaboration**. This page shows each as a diagram plus the rules behind it.

---

## 1. Durable-state-first — where state is allowed to live

The single design rule: **progress lives on disk, working memory lives in the conversation.** Compaction wipes the conversation; it cannot touch the disk.

```mermaid
flowchart LR
    subgraph V["CONVERSATION CONTEXT — volatile · compaction wipes this"]
        CTX["working memory<br/>reasoning · tool output · chatter"]
    end
    subgraph D["DISK — durable · survives compaction, restart, days"]
        GOAL["the /loop prompt<br/><b>= the GOAL</b>"]
        STATUS["STATUS.md<br/>where the loop is right now"]
        PROG["progress.md<br/>what works · what doesn't · next seed"]
        GIT["git history<br/>what actually happened"]
        RES["~/.claude/sessions/resume-&lt;branch&gt;.md<br/>hook backstop"]
    end
    CTX -->|"RECORD: commit + overwrite"| STATUS
    CTX -->|RECORD| PROG
    CTX -->|commit| GIT
    D ==>|"ORIENT: cold-read every round"| CTX
```

**Division of labor between the files — three files, three questions, zero overlap:**

| File | Answers | Discipline |
|------|---------|------------|
| **the `/loop` prompt** | *what is the goal* | re-fed verbatim on every wake — the one thing the summarizer can't drop |
| **STATUS.md** | *where is this session's loop right now* | snapshot, not a log; ≤30 lines; overwrite every round; fixed fields |
| **progress.md** | *where is the project* (durable record) | overwrite / keep current; what works, what doesn't, the next-round seed |
| **git history** | *what actually happened* | small frequent commits; never narrate history into the status files |

Rule of thumb: if STATUS.md is growing, you're writing a log — stop. It's a snapshot you overwrite, not a diary you append.

---

## 2. The compaction timeline — why a long run doesn't break

This is the moment everything is built around. Follow a run across a compaction:

```mermaid
sequenceDiagram
    participant L as /loop (holds the GOAL)
    participant A as Agent (conversation)
    participant Disk as Disk (STATUS · progress · git)

    Note over A: round 12 — EXECUTE → VERIFY
    A->>Disk: RECORD — commit + overwrite STATUS.md
    Note over A: context now ~80%
    A->>A: /compact
    Note over A,Disk: PreCompact hook fires →<br/>writes resume-&lt;branch&gt;.md
    Note over A: conversation collapses to a thin summary
    L->>A: wake-up — re-feeds the GOAL verbatim
    A->>Disk: round 13 ORIENT — COLD-READ STATUS.md + progress.md + git log
    Note over A: "I'm on feat/x, phase green,<br/>next = verify in real run" → continues
```

The agent lost its conversation memory but lost **no progress**: the code was committed, the state was in `STATUS.md`, and the goal came back with the wake-up. The PreCompact hook's `resume-<branch>.md` is a belt-and-suspenders backstop — read it only if the in-context summary comes back thin.

**Four guarantees that make this work:**

1. **Cold-start ORIENT** — the first action of every round, *and* the first action after any compaction, is to re-read disk. Never resume from "what I remember."
2. **Checkpoint before you need it** — RECORD at every round boundary, and after each heavy sub-task inside a long round. Never let context pass ~80% without a checkpoint behind you.
3. **Goal survives** — it lives in the `/loop` prompt, which is re-fed verbatim each wake-up.
4. **Backstop** — the `PreCompact` hook snapshots branch · HEAD · uncommitted files · STATUS.md to `~/.claude/sessions/resume-<branch>.md` on every compaction.

---

## 3. Multi-session — one repo, many parallel loops

To parallelize, run several sessions on the same repo. They never share conversation context — they coordinate through **git worktrees + two files**. Exactly one session is the **dispatcher**; the rest are **workers**.

```mermaid
flowchart TD
    subgraph R["one repo · separate git worktrees · one branch each"]
        DI["<b>DISPATCHER</b><br/>~/proj · branch main<br/>owns COORDINATION.md,<br/>horizontal files, all merges"]
        WA["<b>WORKER A</b><br/>~/proj-a · feat/a<br/>owns src/perception/**"]
        WB["<b>WORKER B</b><br/>~/proj-b · feat/b<br/>owns src/nav/**"]
    end
    DI -->|"assigns scope in COORDINATION.md"| WA
    DI -->|"assigns scope in COORDINATION.md"| WB
    WA -.->|"sole writer of its own"| SA[/"STATUS.md (A)"/]
    WB -.->|"sole writer of its own"| SB[/"STATUS.md (B)"/]
    WA ==>|"rebase onto main → request merge"| DI
    WB ==>|"rebase onto main → request merge"| DI
```

**The rules that prevent collisions:**

- **1 session = 1 worktree = 1 branch.** Never start a second session in a directory another session is using.
- **Claim before you touch.** Declare your owned files in `COORDINATION.md` before editing. Never touch another session's claimed files.
- **Horizontal files are single-owner.** Build config, dependency manifests, shared interfaces, hardware-abstraction defs — changed *only* by the dispatcher. (These are exactly the files that need a human's sign-off, so gates route through the dispatcher too.)
- **One integration entry.** Workers rebase onto `main` before requesting a merge; only the dispatcher merges to `main`. Conflicts get resolved on the worker's branch, never on `main`.
- **Single-writer state.** Each session writes only its own `STATUS.md`. The dispatcher is the sole writer of `COORDINATION.md`. No file has two writers → no races.

`COORDINATION.md` answers *"who owns which module, merged where"* (dispatcher writes, everyone reads first). Each `STATUS.md` answers *"where is this one session's loop"*. Real history is always in git. See [`templates/COORDINATION.md`](templates/COORDINATION.md).

> **Resource note:** parallel sessions share one machine. Light work (reading, codegen, analysis) parallelizes fine. Heavy work (a full test suite, a simulator, a big build) should be **serialized** — have the dispatcher track a "heavy job in use" flag in COORDINATION.md so two sessions don't launch memory-hungry jobs at once.
