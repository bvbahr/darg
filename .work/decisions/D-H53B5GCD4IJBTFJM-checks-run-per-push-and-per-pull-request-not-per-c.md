---
status: accepted
importance: structural
date: 2026-12-17
read_if:
  - you are writing or changing PILLARS.md, a lint, a check or a hook
  - you wonder which checks a commit, a push and CI each run
refs:
supersedes:
  - D-VYHUNOROGJHUMLAJ
---

# D-H53B5GCD4IJBTFJM Checks run per push and per pull request, not per commit

## Context
D-VYHUNOROGJHUMLAJ adopted five pillars, among them static analysis gating every commit, enforced by a pre-commit hook that took about 80 s per commit. The owner's direction of 2026-12-17: be more selective with the checks, run the full suite less often, and make the pre-commit check a pre-push check.

## Decision
Checks are split by cost. A commit is cheap: the hook runs only `dp check --staged`, and the commit-msg lint keeps the Work: trailer. A push checks its tip: `.githooks/pre-push` runs `mise run check` on the clean tree of the tip of each pushed ref. CI on the pull request is the full gate: the full check, the full suite and the windowed build.
The other four pillars of D-VYHUNOROGJHUMLAJ stand unchanged, as does leaving behind mork's agreements table, reference machine and suite budget. Static analysis now gates every push and every pull request, not every commit.
A coder iterates on the targeted modules (`mise run test -- <module>`), runs the full suite once before handing work to review, and a mutation check runs its target module.

## Why
Both the per-commit check and the full suite dominated the dev loop. What is published and what is merged must be green; a branch's middle commits need not be, and checking each would multiply the cost by the branch length.

## Consequences
Intermediate commits are not guaranteed to typecheck, be formatted or bisect cleanly; only a pushed tip and a merged pull request are. History is coherent (STATE with its code), not green.
PILLARS.md, AGENTS.md "Checks" and the milestone plan say so.
Carried over: darg's PILLARS.md states the pillars, each with its reason and the file that enforces it; the package pins are declared in each entry point because Goose has no shared declaration, and `mise-tasks/pins` fails when the copies differ or when the fetched package is not the pinned commit.
