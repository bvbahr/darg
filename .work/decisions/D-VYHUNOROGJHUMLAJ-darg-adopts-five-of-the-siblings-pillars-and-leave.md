---
status: accepted
importance: structural
date: 2026-12-16
read_if:
  - you are writing or changing PILLARS.md, a lint, a check or a hook
  - you are deciding whether a value belongs in content or code
  - you are thinking of adding an agreements table, a reference machine or a suite budget
refs:
---

# D-VYHUNOROGJHUMLAJ darg adopts five of the siblings' pillars and leaves mork's heavy apparatus

## Context
darg is a variant of skelly and mork that deliberately does not follow their path. At kickoff the owner chose which of their pillars darg adopts (kickoff sheet, question carry-over).

## Decision
darg adopts five pillars from day one: content holds the values and code the mechanisms, with bad content an error at load and never a silent fallback; zero drift; a maintainable design over short-term churn, with trade-offs recorded; static analysis gating every commit; typed moddability, where a mod states only what it changes.
It leaves behind mork's agreements table, its one reference machine and its suite time budget.

## Why
The five are the ones both siblings arrived at for reasons that hold in any language: agents copy the patterns they find, so a fallback or a copied fact spreads. The three left out are mork's apparatus for a large two-language codebase with a performance target. A prototype that is still choosing its stack would pay their cost before it gets their benefit.

## Consequences
darg's PILLARS.md states the five, each with its reason and the file that enforces it, once that file exists.
