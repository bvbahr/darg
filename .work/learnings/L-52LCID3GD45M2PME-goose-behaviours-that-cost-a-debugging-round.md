---
date: 2026-12-16
read_if:
  - you write Goose, above all content loading or validation
  - a Goose error makes no sense
refs:
  - src/content.goose
---

# L-52LCID3GD45M2PME Goose behaviours that cost a debugging round

## Observation
Goose behaviours met while writing S1 and S3 that its docs do not make obvious:
- a json node cannot be copied, only bound with `.=`;
- struct literal fields follow declaration order;
- a byte-array struct field filled after construction must be the growable kind;
- `import os;` functions are global, not namespaced;
- `exception::try`'s body must be a named function: a block literal compiles but its throws find no handler;
- `goose check` checks every non-generic function as a root, reachable or not, so a throwing function needs a caller inside a handler somewhere;
- a same-name overload set leaks into a function value, so content parsers take distinct names;
- validators that throw, caught once by the loader, give a validation chain without error plumbing;
- a labelled `return … from` cannot cross modules, so checks shared between modules throw instead;
- `match` takes integer constants only, not strings, so name-to-enum lookups are if-chains.

## Why it matters
Each cost a debugging round; content loading in later slices hits most of them.
