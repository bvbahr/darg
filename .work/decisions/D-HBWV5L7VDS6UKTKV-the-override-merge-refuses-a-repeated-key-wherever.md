---
status: accepted
date: 2026-12-16
read_if:
  - you rebuild a parsed JSON document
  - you change how content refusals name a path
refs:
  - src/content/override.pmr#check_unique
  - src/content/override.pmr#in_object
---

# D-HBWV5L7VDS6UKTKV The override merge refuses a repeated key wherever it would lose one, and quotes keys and ids in its paths

## Context
std/json keeps every member of a repeated key, and the content loaders refuse a key given twice. The merge builds its result with `json::put`, which replaces a member, so a repeat in the base would vanish before the loader saw it.

## Decision
The merge refuses a key or id given twice wherever it would lose one: in the override, in any value that replaces whole, and in a base object it rebuilds. A base object the override does not reach is copied untouched, repeats included, for its loader to refuse. Paths name keys plainly when they are plain names and JSON-quoted in brackets otherwise; every id is JSON-quoted.

## Why
The merge must never hide evidence the loader needs, and one rule ("a key given twice is refused") is simpler than keeping repeats by building objects by hand for a case that is refused anyway. Quoting keeps an empty or dotted key from reading as another path.

## Consequences
A repeat in the base is reported by the merge when an override touches its object, and by the loader otherwise; the wording differs but both name the full path.
