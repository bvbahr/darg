---
phase: finalize
parent: U-OTZ33ADLNWQZB23E
owner:
  - claude
created: 2026-12-17
success_criteria:
  - the documented first step succeeds on a host with global mise tools, and still refuses a project tool the lock does not check
  - CI and the hooks unchanged in what they enforce
---

# task/locked-setup

## Purpose
The documented first setup step works on a host with global mise tools, without loosening what the lock checks

## Scope
In: one script, tools/install-locked, that the README, AGENTS.md, CI and both hooks run for the locked install.
Out: the check run's own tool resolution, and mise.lock itself.

## Context & constraints
mise 2026.12.6 has a setting that does this, `locked_scopes`, but ignores it in a project's mise.toml ("for security
reasons"); only an environment variable or the user's global config sets it. So the project cannot carry it as
configuration, and a script sets it for its one install. A mise task cannot be the first step, as `mise run` installs
a missing tool unlocked before it runs anything.

### Origin
Promoted from backlog: B-BHJBRNZXU6N4I4XP The setup's locked install fails on a host with global mise tools

### Why
README asks for `mise trust && mise install --locked` before any task, but under --locked mise also resolves the user's global tools (gh, npm, node on this host), which no project lock lists, so the first command of the setup fails on any host with global mise tools. The hooks already avoid it by checking with an empty global config.

### Done-when
- the documented first step succeeds on a host with global mise tools, and still refuses a project tool the lock does not check
- CI and the hooks unchanged in what they enforce

### Notes
The hooks' empty global config (MISE_GLOBAL_CONFIG_FILE) did not keep the user's global tools out on this host:
with it set, `mise ls --current` still listed the global tools and `mise install --locked` still failed. The hooks'
test stand-in checked the variable, not the effect. The hooks now use the same script, and the variable is gone.


## Next
<!-- The cursor of the unit being worked: what is about to happen, and for a held unit the reason first.
     Rewrite it freely. A unit with open children keeps none: its present is its children. -->

## Evidence
<!-- Proof against success_criteria: test runs, commits, measurements. -->
- On this host (global gh, npm, node) `mise install --locked` failed with "npm@latest is not in the lockfile";
  `tools/install-locked` ends "7 already installed", exit 0.
- A scratch copy whose mise.toml pins uv 0.13.5, which mise.lock does not check: `tools/install-locked` fails with
  "uv@0.13.5 is not in the lockfile", exit 1.
- `mise run check`, `mise run test-hooks` and `mise run test-check-imports` exit 0; the hooks' stand-in now asserts
  the locked install is limited to the project's scope.

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->
- [ ] decision: the locked install is a script that sets mise's `locked_scopes` to the project for its one install,
  over a setting in mise.toml (mise ignores `locked_scopes` there), a mise task (`mise run` installs a missing tool
  unlocked first) and README wording (a host with global tools would still fail); one script serves README, CI and hooks.
- [ ] learning: toolchain; development friction. A mise variable that a test stand-in only checks is set can be
  inert: MISE_GLOBAL_CONFIG_FILE adds to the user's global config on mise 2026.12.6 and does not replace it, so the
  hooks' empty-global approach never kept the global tools out. Prove a fence by its effect (`mise ls --current`).
  FFI, correctness, performance and separating pomar from Box3D: not touched.

## Log
- 2026-12-17 initialized
- 2026-12-17 phase initialize → execute
- 2026-12-17 tools/install-locked is the one locked install: README, AGENTS.md, CI and the hooks run it
- 2026-12-17 phase execute → finalize
