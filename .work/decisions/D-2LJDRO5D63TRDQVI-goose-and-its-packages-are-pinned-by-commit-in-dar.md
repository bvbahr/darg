---
status: accepted
importance: structural
date: 2026-12-16
read_if:
  - you bump Goose or one of its packages
  - you add a package or an entry point
  - the compiler or a package resolves to something unexpected
refs:
  - .gitmodules
  - mise-tasks/toolchain
  - mise-tasks/pins
---

# D-2LJDRO5D63TRDQVI Goose and its packages are pinned by commit in darg's own files

## Context
Goose resolves a package from a blessed list whose refs are tags, and its compiler bakes the path of its own source in for its standard library.

## Decision
The compiler is a git submodule, built without builtin packages into a directory keyed by its commit and shared by every checkout. Each package is pinned by full commit in the entry points' import lines, and a check refuses an import it cannot place.

## Why
A submodule makes the compiler's pin git's own fact, with no second file to drift. With the builtin list off, the package pins live in darg's source, where they can be compared, instead of in a list where a tag can move. A per-commit build outlives the worktree that started it, which a build inside a checkout did not.

## Consequences
- Bumping the compiler or a package is a change of its own, made with the suite green (D-23IZ7YJAH4XQ4H5O).
- The pin check reads imports through the compiler's own lexer, so it follows the language rather than a pattern.
