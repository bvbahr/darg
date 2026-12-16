---
status: accepted
date: 2026-12-16
read_if:
  - adding a tuning key or an override
refs:
  - src/tuning.goose#load_overridden
---

# D-XNEH4PPE6B2WOPZU A tuning override is a partial tuning laid over the base and checked whole

## Context
Trying a tuning without editing content/tuning.json needs an override file, and a run is only trustworthy if every key it uses is named and valued.

## Decision
A tuning override is a partial tuning laid over content/tuning.json member by member. A key the base does not have, or one given twice, is refused by name, and the merged tuning is checked whole afterwards.

## Why
The base stays the one place every key is named and given a value, and a misspelt override key is an error instead of a silent no-op.

## Consequences
Adding a tuning key means adding it to the base; an override can never introduce one.
