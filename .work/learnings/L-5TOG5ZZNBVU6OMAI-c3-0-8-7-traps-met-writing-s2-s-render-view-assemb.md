---
date: 2026-12-16
read_if:
  - you write C3
  - you write the evaluation of C3
refs:
  - src/sim/content.c3#Reader.unsigned
---

# L-5TOG5ZZNBVU6OMAI C3 0.8.7 traps met writing S2's render, view, assembly and test code

## Observation
Traps met in C3 0.8.7 while writing the render, view, assembly and test code of S2, each shown by a compile error or a wrong run:
- `foreach` over an initializer list needs a typed array; `Quat` has no `==`; an `if` with an `else` needs braces; a flag test needs a cast on the flag; element-wise vector min is `math::min(a, b)`; limits are `float::max` and `double::max`. The multiple-declaration point is L-Z4QH5H2XNEHIAUN7's.
- A `foreach` index and `List.len()` are signed (`sz`), so a `usz` index into a List needs a cast, and a narrowing check on a JSON number goes through `content::Reader.unsigned`.
- A lambda passed to a macro cannot be inferred, so a test helper takes the data to replace and not a mutation.
- A module name shared by `src/sim` and `src/sources` collides when one test imports both.

See also L-Z4QH5H2XNEHIAUN7.

## Why it matters
Each cost an edit or a rerun and none changed a design; they are worth knowing before the next slice's C3 is written, and for the C3 evaluation's weighing of a young compiler.
