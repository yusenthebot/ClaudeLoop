# EvolvingLoop

**Give Claude Code a direction, not a finish line.** It researches, escalates, and rebuilds round after round — treating your goal as a *floor, not a ceiling* — and survives context compaction so it can run for hours or days.

You set the direction once. Each round the agent re-reads its state from disk, pushes the work to a higher bar (a better algorithm, a real stack, a new dimension), verifies it for real, and checkpoints — until *you* stop it, not until it does the minimum.

![EvolvingLoop system architecture](assets/evolvingloop-system-architecture.png)

---

## Two problems it solves

1. **Long autonomous runs die at context compaction.** When the conversation fills up, Claude Code summarizes it; if your progress lived in that conversation, the agent forgets where it was and drifts. → *Keep state in files, not the conversation.*
2. **Given a vague goal, agents satisfice** — they do the easiest adequate thing (a toy script) and declare victory after a few rounds. → *Treat the goal as a floor; make every round evolve the work.*

## The idea

```mermaid
flowchart TD
    DIR([" /loop · a DIRECTION, not a finish line "]) --> O
    O["ORIENT — cold-read disk: state + ambition horizon"] --> P["PLAN — escalate: a leap in kind, not an increment"]
    P --> E["EXECUTE — research-driven, test-first"]
    E --> V["VERIFY — run it for real, watch it work"]
    V --> R["RECORD — commit + checkpoint state + frontier"]
    R --> Q{"stated bar cleared?"}
    Q -->|no| O
    Q -->|"yes — it was a FLOOR"| F["FRONTIER round — research SOTA,<br/>raise the bar, maybe rebuild"]
    F --> O
    Q -->|"you stop it / CEO gate"| STOP([report])
```

> **Resume invariant** — at any instant, these alone suffice to continue with zero loss:
> `{goal in the /loop prompt} + STATUS.md + progress.md + git`.
> Compaction can fire anytime; the agent rebuilds "where am I" from disk, not memory.

---

## Convergent vs. evolving

A stated goal is a **floor, not a ceiling**. The loop runs in one of two modes:

| Mode | When | "Done" means |
|------|------|--------------|
| **Convergent** | bounded, checkable goal (bug fix, migration, "make test X pass") | acceptance met → stop |
| **Evolving / frontier** | open direction ("make it great", "explore", no fixed acceptance) | clearing the bar is round one's floor → research the frontier, raise the bar, keep going until *you* stop it |

In **evolving mode**, extra disciplines kick in:
- **DIVERGE** — periodically open a research workflow that looks *outward*: what's the state of the art? what would an expert reach for? what stack/fidelity makes this real, not a toy (real physics, C++, 3D, ML, real data)? Candidate frontiers get ranked by ambition × feasibility. *This is how the agent realizes it could use a real simulator or rewrite in C++ — structurally, not by luck.*
- **Ambition ratchet** — clearing the bar raises the bar.
- **Reconsider / demolish** — it may tear down and rebuild on a more capable substrate, gated on a real architectural argument, done spike-then-migrate (never delete-and-hope).
- **Guardrail** — evolve *what* you build, but converge *how each round lands*: every round still ends on real-verified, runnable, demonstrated ground. Ambition without a working drop each round is just thrashing.
- **Quality skills (auto-invoked at triggers)** — the loop pulls skills to fight its own ceilings: `red-team` (refute a result before believing it), `architecture-guard` (stop architecture drift over many rounds), `design-review` (screenshot + rubric for UI). See [`skills/`](skills/). Honest: these move self-deception and drift a lot, UX partly; raw invention is a model ceiling no skill lifts.

---

## The round cycle

| Step | What it does |
|------|--------------|
| **ORIENT** | Cold-read STATUS.md, progress.md (+ the `## Frontier` ambition horizon), `git log` from disk — never trust in-context memory |
| **PLAN** | Write your own round prompt — in evolving mode, a leap in kind, not an increment |
| **EXECUTE** | Build it, research-driven, test-first |
| **VERIFY** | Run it for real and *look* at the result — passing tests ≠ a real result |
| **RECORD** | Commit + overwrite STATUS.md / progress.md (incl. the next frontier) |

After `/compact`, the loop returns to ORIENT and rebuilds its state from disk — so a wiped conversation costs no progress.

---

## Quickstart

**1. Add the loop protocol to your CLAUDE.md** — copy [`templates/CLAUDE-loop.md`](templates/CLAUDE-loop.md) into `~/.claude/CLAUDE.md` (or your project's `CLAUDE.md`), and fill in the `<ALL-CAPS>` placeholders (verify command, gates, escalation ladder).

**2. Install the compaction backstop hook:**
```bash
cp hooks/pre-compact-save.sh ~/.claude/hooks/ && chmod +x ~/.claude/hooks/pre-compact-save.sh
```
Register it under `"hooks": { "PreCompact": [...] }` in `~/.claude/settings.json` (see the hook's header).

**3. Drop a `STATUS.md`** in your project root — copy [`templates/STATUS.md`](templates/STATUS.md).

**4. Start the loop — put the direction IN the prompt:**
```
/loop <your direction — open-ended for evolving mode, or a checkable goal for convergent>
```
Then walk away. `/loop` with no interval lets the agent self-pace, round after round.

---

## Run it unattended (survives network drops, crashes, days)

`/loop` keeps the loop alive only while your session is. For multi-day unattended runs, use the **supervisor** — an *external* driver, because a loop killed by a network outage **can't restart itself** (the agent needs the API to even run). It checks connectivity every ~10 min and runs one round per tick via `claude -p`; durable state makes every restart seamless, and each round gets a fresh context (no compaction to fight).

```bash
cp bin/evolving-loop.sh ~/.claude/bin/ && chmod +x ~/.claude/bin/evolving-loop.sh
cp bin/loop-goal.example my-loop.goal      # edit: set your project path + open direction
nohup ~/.claude/bin/evolving-loop.sh myproj ~/path/to/project my-loop.goal &
tail -f ~/.claude/loops/myproj.log         # watch it · stop: touch ~/.claude/loops/myproj.stop
```

- **Network down** → it holds and rechecks; never relaunches into a dead network.
- **A round dies** (network / API / crash) → durable state is intact, it retries next tick.
- **Survive reboot & logout** → install as a systemd user service (`bin/evolving-loop.service.example`).

The supervisor owns network resilience and cadence; the agent owns one round of work. (Knobs: `INTERVAL`, `ROUND_TIMEOUT`, `PING_URL`.)

---

## When it comes back to you

| Situation | Blocks? |
|-----------|---------|
| Convergent goal met & verified | stops, reports |
| Evolving: bar cleared | no — raises the bar and continues |
| A decision that's yours (new dependency, irreversible/outward-facing action) | **yes — waits for you** |
| Same failure twice | yes — debug write-up |

Define *your* gates in the CLAUDE.md template.

## Run several at once

One **dispatcher** + N **workers**, each in its own git worktree on its own branch, coordinating through files + git. See **[ARCHITECTURE.md](ARCHITECTURE.md)**.

## Repo layout

```
EvolvingLoop/
├── README.md                  ← you are here
├── ARCHITECTURE.md            ← diagrams: durable state, compaction timeline, multi-session
├── templates/
│   ├── CLAUDE-loop.md         ← the loop protocol (convergent + evolving) — paste into your CLAUDE.md
│   ├── STATUS.md              ← per-session loop seed (overwrite every round)
│   └── COORDINATION.md        ← who-owns-what board for parallel sessions
├── skills/                    ← quality skills (cp into ~/.claude/skills/)
│   ├── red-team/              ← refute results before believing them
│   ├── architecture-guard/    ← fight architecture drift across rounds
│   └── design-review/         ← screenshot + rubric for UI/UX
├── bin/
│   ├── evolving-loop.sh       ← unattended supervisor: net-check + resilient round driver
│   ├── loop-goal.example      ← the per-round prompt template
│   └── evolving-loop.service.example  ← systemd user service (survive reboot/logout)
└── hooks/
    └── pre-compact-save.sh    ← writes a resume pointer on every compaction
```

## License

MIT — see [LICENSE](LICENSE).
