---
date: 2026-12-16
read_if:
  - you want a vendored submodule's files out of the REUSE check
refs:
  - REUSE.toml
  - mise-tasks/check
---

# L-7JWBUJDEGFTN7F4J reuse cannot leave a path inside an included submodule out of its lint

## Observation
reuse 6.3.0 run with --include-submodules covers the whole submodule. REUSE.toml takes only path, precedence, copyright and licence, with no exclude key. The superproject's .gitignore is not applied inside a submodule, because git ls-files at the top does not look inside it, and lint has no ignore option.

## Why it matters
A path inside a vendored submodule cannot be dropped from the check by configuration, so every file in it needs an annotation or a notice.
