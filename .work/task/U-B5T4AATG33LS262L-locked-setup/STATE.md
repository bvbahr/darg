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
In: one fence of the user's global mise configuration, tools/project-mise, that the README, AGENTS.md, CI and both
hooks (install and check) run mise through.
Out: mise.lock itself.

## Context & constraints
mise 2026.12.6 has a setting that limits what --locked checks, `locked_scopes`, but ignores it in a project's
mise.toml, and it limits only what the lock checks: a global tool not yet installed would still be installed unlocked
by a project's setup. A mise task cannot be the first step, as `mise run` installs a missing tool unlocked before it
runs anything.

### Origin
Promoted from backlog: B-BHJBRNZXU6N4I4XP The setup's locked install fails on a host with global mise tools

### Why
README asks for `mise trust && mise install --locked` before any task, but under --locked mise also resolves the user's global tools (gh, npm, node on this host), which no project lock lists, so the first command of the setup fails on any host with global mise tools. The hooks already avoid it by checking with an empty global config.

### Done-when
- the documented first step succeeds on a host with global mise tools, and still refuses a project tool the lock does not check
- CI and the hooks unchanged in what they enforce

### Notes
The hooks' empty global config (MISE_GLOBAL_CONFIG_FILE) works in a snapshot outside the user's home, where the hooks
run it (`mise cfg` lists the empty file and the snapshot's mise.toml only). In a folder under the home it does not:
mise also finds `~/.config/mise/config.toml` and `conf.d` there, as configuration of an ancestor folder, which the
variable does not replace. That is what made it look inert when tried in a checkout. MISE_CONFIG_DIR, pointed at an
empty directory (toolchain/no-global-mise), fences both places, so the README step, which runs in a checkout, and the
hooks share it. A host-local mise.local.toml that needs a variable the user's global config sets (this host's does)
fails under the fence; a fresh clone has none.


## Next
<!-- The cursor of the unit being worked: what is about to happen, and for a held unit the reason first.
     Rewrite it freely. A unit with open children keeps none: its present is its children. -->

## Evidence
<!-- Proof against success_criteria: test runs, commits, measurements. -->
- On a host with global tools (a scratch home whose global config asks for an uninstalled ripgrep, the project
  copied beside it), plain `mise install --locked` fails; with only `locked_scopes=project` it would install ripgrep
  unlocked; `tools/project-mise mise install --locked` ends "4/4 · installed 0 tools · 4 already installed", exit 0,
  and ripgrep is not installed.
- The same copy with mise.toml pinning uv 0.13.5, which mise.lock does not check: "uv@0.13.5 is not in the
  lockfile", exit 1.
- `mise run check`, `mise run test-hooks` and `mise run test-check-imports` exit 0; test-hooks now also runs the
  real mise through the fence and expects only the fence's file and the project's mise.toml loaded.
- astra review: round 1 not ready (the fence removed), round 2 ready after 2 fixes (896cbd3), fixes in ea59a26 checked by the lead against them; pomar merged
- CI green on 5cc7f5a, its install through tools/project-mise; merged (#77)

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->
- [x] decision: the user's global mise tools are fenced out by one script, tools/project-mise, that points
  MISE_CONFIG_DIR at an empty tracked directory, for the setup step, CI and the hooks' install and check alike; over
  `locked_scopes` (ignored in mise.toml, and it lets a missing global tool be installed unlocked), a mise task (`mise
  run` installs a missing tool unlocked first) and README wording (a host with global tools would still fail).
- [x] learning: toolchain; development friction. mise 2026.12.6 finds `~/.config/mise` as configuration of an ancestor
  folder too, so MISE_GLOBAL_CONFIG_FILE fences only a folder outside the home, and a fence tried in a checkout looks
  inert. MISE_CONFIG_DIR at an empty directory fences both. Prove a fence by what `mise cfg` loads, in the place it
  runs. FFI, correctness, performance and separating pomar from Box3D: not touched.

## Log
- 2026-12-17 initialized
- 2026-12-17 phase initialize → execute
- 2026-12-17 tools/install-locked is the one locked install: README, AGENTS.md, CI and the hooks run it
- 2026-12-17 phase execute → finalize
- 2026-12-17 review: the fence is restored for install and check as tools/project-mise (MISE_CONFIG_DIR at an empty
  directory); the setup installs the project's tools only
- 2026-12-17 review round 2: project-mise also names MISE_GLOBAL_CONFIG_FILE, so a caller's own global config file is
  not read; test-hooks proves it with one that asks for a tool; README says settings and env are left out too
