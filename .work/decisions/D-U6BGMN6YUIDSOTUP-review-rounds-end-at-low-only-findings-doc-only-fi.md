---
status: accepted
date: 2026-12-17
read_if:
  - briefing a worker or reviewer
  - deciding whether a review round is the last
  - choosing which gates a fix must run
  - a merge into c3 conflicts in a unit's STATE.md
refs:
  - AGENTS.md
  - .githooks/pre-commit
---

# D-U6BGMN6YUIDSOTUP Review rounds end at low-only findings, doc-only fixes run the light gates, and each PR writes its own STATE.md block

## Context
On the C3 line's milestone 1, the drive spent most of its time in review-and-fix rounds, not in first drafts. A PR's findings shrank only slowly over three to five rounds, at 15 to 20 minutes a round. Each round re-ran every gate, even when the fix touched only records. A merge into c3 made every other open PR of the same unit conflict in STATE.md, and a conflicting PR gets no CI run until c3 is merged into it again. The owner chose three of the four remedies offered on 2026-12-17. The fourth, a coder's self-review before the reviewer, was not taken.

## Decision
- **The last round.** A review round whose findings are all low ends the review. Its lows go to the unit's Harvest, or to the backlog, and the change merges once CI passes.
- **Light gates for doc-only fixes.** A fix that changes no code, test, task or content runs only `mise run check` and `dp check`, which the pre-commit hook runs anyway.
- **One STATE.md block per PR.** Each PR writes its evidence, its counts and its log lines under a heading of its own in the unit's STATE.md. The lead owns `## Next` and the shared lines.

## Why
- **The last round.** A low finding costs less than another round. Its risk is small by its own grading, and Harvest keeps it from being lost.
- **Light gates.** A records-only change cannot move a test result. `check` and `dp check` are the gates that read records.
- **Per-PR blocks.** Separate blocks stop two branches from editing the same lines, so a merge into c3 no longer blocks the other PRs' CI. A merge driver such as `union` was not chosen, because GitHub's mergeability check, which decides whether CI runs, ignores it.

## Consequences
- **What this frees:** a PR can be ready while it still has lows. The reviewer's verdict alone does not hold it back.
- **What the lead does:** a brief names the PR's block and tells the worker not to edit `## Next` or another PR's block. A doc-only fix's brief names the light gates.
- **What it rules out:** a code, test, task or content change still runs every gate, and a medium or high finding still gets another round.
