---
phase: finalize
parent: U-H2GKZYCQLINLK324
owner:
  - lead (Opus 5.5)
  - coder Sonnet 5.5
created: 2026-12-17
success_criteria:
  - a commit runs only the per-commit checks that keep history coherent (dp check --staged, the commit-msg lint), in seconds
  - a push runs mise run check on the tip of each pushed ref, blocking the push if it fails; intermediate commits are not guaranteed to pass
  - mise run test runs named test modules when asked, and the full suite by default; CI still runs the full check and suite on every pull request
  - AGENTS.md says when the full suite runs and when a targeted run is enough
---

# task/selective-checks

## Purpose
A commit cost about 80 s and a full test run is long; both dominated the dev loop. Cheap commits, checked pushes and targeted tests keep the gates where they matter (D-H53B5GCD4IJBTFJM).

## Scope
In: the pre-commit and pre-push hooks, `mise run test -- <module>`, AGENTS.md "Checks".
Out: making `mise run check` itself faster; CI's gate, which is unchanged.

## Context & constraints
CI runs the full check, suite and windowed build on every pull request and must keep doing so. The compiler and the tools come from the checkout, so the hooks guard that the checkout matches what they check.


## Next
Re-review of the fixes to the first review (astra FIX); then lead pushes and merges.

## Evidence
<!-- Proof against success_criteria: test runs, commits, measurements. -->
- commit hook time: 83 s before (old pre-commit, measured on this change's staged tree), 0.6-0.7 s after (dp check --staged)
- push of a commit that breaks goose format --check, to a local bare remote: blocked in 5.6 s, 'pre-push: mise run check fails at 8ebae70 Break formatting'; the unbroken tip pushed in 81 s; a branch deletion push skipped the check
- mise run test -- drive_tests: 1 of 28 modules, 8 s; finish line 'all checks passed in 1 of 28 modules: drive_tests'
- mise run test -- drive_tests nope: prints 'unknown test module: nope' with the known names, exit 2; 'nope' alone exits 2
- mise run test (default): all checks passed in 28 of 28 modules, 39 s, exit 0 (the brief's 210-250 s was not seen on this host)
- CI (.github/workflows/ci.yml) unchanged in effect: mise run check, mise run test (no args), mise run build, render smoke on every pull request
- review round: deletion-only push (stub mise that fails, never called) exits 0 without touching the toolchain; a tag of a tree is reported and skipped
- review round: concurrent pushes to two bare remotes, one clean tip and one with a format break: the clean one pushed, the broken one blocked naming its commit, no pushed.* directory left under DARG_OUT
- review round: mise run test -- drive_tests nope exits 2 in 2.8 s with the known names and no test run; full suite 28 of 28 modules passes, 27 s
- astra review round 3: APPROVE (/opt/coding/share/darg/agent-herder/darg.selective-checks-review3.01MA0ZSTTAN7DAQP1WT60Q51F2.6.md)

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->
- [x] decision: (D-H53B5GCD4IJBTFJM) checks split by cost - commit runs dp check --staged only, push checks the tip, CI is the full gate; only the tip of a pushed ref is checked because CI gates a pull request on its tip alone and per-commit checks multiply the cost by the branch length
- [x] learning: (L-P26KKUUKGMRHZTSH) core.hooksPath is shared config pointing at the main checkout's .githooks, so a worktree's hook edits only run with git -c core.hooksPath=$PWD/.githooks
- [x] learning: (L-7XEDQ6FGVK2LC553) Goose cannot store function values or take explicit type arguments for them; a list of modules is a sequence of calls passing the function as a generic argument

## Log
- 2026-12-17 initialized
- 2026-12-17 phase initialize → execute
- 2026-12-17 owner, 2026-12-17: be more selective with checks; run the full test suite less often; the pre-commit check becomes a pre-push check
- 2026-12-17 targeted test modules: mise run test -- <module>…, unknown names fail
- 2026-12-17 pre-commit keeps dp check --staged; pre-push runs mise run check on each pushed tip
- 2026-12-17 review fixes: names validated before any test runs
- 2026-12-17 pre-push: deletions skip the toolchain, snapshot per push, tags peeled, mise.lock guarded
- 2026-12-17 decision D-H53B5GCD4IJBTFJM supersedes D-VYHUNOROGJHUMLAJ: checks per push and pull request
- 2026-12-17 pre-push: quiet peel of non-commit tags
- 2026-12-17 round 2: D-H53B5GCD4IJBTFJM regains the superseded decision's rationale and read_if cues; setup says what the hooks do
- 2026-12-17 phase execute → finalize
