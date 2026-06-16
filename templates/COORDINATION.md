# COORDINATION — <repo>

<!--
  The allocation board for parallel sessions. Lives in the repo root on `main`.
  ONLY the dispatcher writes this file; every worker reads it FIRST, before touching anything.
  Exists only when more than one session collaborates on this repo.
-->

dispatcher: main  (this session — owns horizontal files + all merges)

## Claims — who owns which module
| branch          | worktree        | owns (globs)        | status |
|-----------------|-----------------|---------------------|--------|
| feat/a          | ../proj-a       | src/perception/**   | WIP    |
| feat/b          | ../proj-b       | src/nav/**          | WIP    |

## Horizontal files — dispatcher-only (no worker edits these)
- build config / dependency manifests
- shared interfaces / schemas / public API
- hardware-abstraction or other cross-cutting defs

## Heavy-job lock — avoid two memory-hungry jobs at once
in-use-by: none   <!-- a worker sets this to its branch while running a sim / full build / test suite -->

## Merged
- (none yet)   <!-- dispatcher appends: feat/a → main @ <short-sha> once merged -->
