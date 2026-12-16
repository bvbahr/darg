---
date: 2026-12-16
read_if:
  - you write pomar code in darg
  - you write the evaluation of pomar
refs:
  - src/camera_rig/camera_rig.pmr
  - src/content/course/course.pmr
  - src/sim/course_world.pmr#step
---

# L-K73TE4YXGC5QXIZR pomar friction in S3: module layout, equality, loops and keywords cost a round of edits each, and one is a runtime overflow the checker accepts

## Observation
- A folder is one module only through a root file named like the folder (camera_rig/camera_rig.pmr, content/course/course.pmr). Files of one module share names across files but not imports.
- `none` is a keyword, so no local may be named it. A comparison inside `and` needs parentheses. A function returning a type of its own module is declared on the type, and tuples are not a type.
- A type with no equality implementation cannot be compared in an assert, so every command and view struct needs one before its test can say "same twice". An equality implementation on an enum that compares with == inside itself calls itself and overflows the stack at run time; the checker accepts it, and an enum compares without one.
- A for over an Array of own values needs a borrow of the array. A mutable-pointer field of a struct passed by value is read-only, so a buffer the loop writes travels as its own mutable slice parameter. Float literals are f64, so f32 locals are annotated.
- A variable the step loop mutates and later code reads is a warning that tools/check denies, so a helper returns the world already stepped.
- A continuation line may not start with a binary operator, so a long condition breaks after it (L-L4QOBY5Y7ZUK4JIV).

## Why it matters
Evidence for the evaluation's friction dimension, pomar's side only. Each was a compile error naming the fix and cost one round of edits, except the enum equality: it compiles and fails only when run, so it is the one to carry as a correctness finding.
