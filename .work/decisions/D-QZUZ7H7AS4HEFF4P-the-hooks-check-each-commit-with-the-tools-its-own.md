---
status: accepted
date: 2026-12-16
read_if:
  - you change the hooks' run_checks or what they trust
  - you bump a pin and push it
refs:
  - .githooks/lib#run_checks
  - mise-tasks/test-hooks
---

# D-QZUZ7H7AS4HEFF4P The hooks check each commit with the tools its own pins name

## Context
mise trusts only configuration it is told to, and a hook checks a copy of a commit, not the checkout. First the copy was checked with the checkout's tools, which made every branch that bumps a pin unpushable, since the commits either side of the bump cannot both match the checkout.

## Decision
- run_checks trusts the copy for that run alone (MISE_TRUSTED_CONFIG_PATHS), gives mise an empty global config of the hook's own, runs `mise install --locked` in the copy and the check through `mise x` there. A commit from before mise is checked with its own scripts.
- The hook therefore runs each checked commit's own mise configuration and check: it trusts the commits it checks, as running them would. A new pin costs one install, so its first push needs the network.
- Everything a hook run makes is under one scratch folder that the exit trap removes.

## Why
A commit is only proved by the tools it names. Refusing differing pins would make the pin bumps (B-YX7AWWBBVSEKOG4J) a special case with no working recovery; installing per snapshot costs one cached install per pin. The global config stays out because --locked refuses the user's own unlocked tools.

## Consequences
A branch that bumps a pin pushes in one go, and a hook never checks a commit with tools the commit does not name; the first push of a new pin needs the network; a check that must see the checkout's tools instead has to run outside the hooks. The pre-mise fallback (and python3-venv) goes when no commit before mise is pushed.
