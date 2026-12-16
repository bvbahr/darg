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

Met in S2:
- a `return` inside a block passed to a function (`each`, `each_split`) returns from the enclosing function;
- a recursive call is refused while a growable local is in scope, so a recursive walk becomes an explicit stack;
- a growable array may not shrink while a struct holding views of other arrays is live, and references may not be stored in a recursive cycle, so a reader builds each item aside and appends it whole.

Met in the course props:
- a struct holds one growable field and it must be the last, so a second per-item list is a fixed-capacity `T[..N]` (as `Sim.prop_poses`), and a `root struct` is no way round it, as it cannot be returned by value;
- `json::member` returns an optional node, not a bool, so two of them compared with `!=` are two addresses: turn each into a bool first (`course_load::present`).

Met in S4:
- an entry point's uncalled functions are checked on their own, so a check that throws (exception::throw needs a caller's handler) and that no module of the entry calls fails its typecheck: it lives beside its only caller;
- a recursive fn may not take or build a non-fixed-size temporary in its cycle: pass buffers in by reference.

## Why it matters
Each cost a debugging round; content loading in later slices hits most of them.
