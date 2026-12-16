---
phase: finalize
parent: U-CZPIW4VEQATBJEAG
owner:
  - claude
created: 2026-12-16
success_criteria:
  - 'Over std/json values: member by member, arrays of objects by id, else whole; refusals by full path for unknown keys and ids, keys given twice, ids given twice, type changes'
  - Tests for each rule and refusal, at the top, nested and inside arrays
  - Its PR into pomar merges after an astra review and green CI, with a learning on the five dimensions
---

# task/override-merge

## Purpose
The pure merge of a partial document over a base (S4 PLAN, override-merge).

## Scope
In: `src/content/override.pmr`, the merge of one parsed partial document over one parsed base, and its refusals.
Out: reading files, the `-tuning-override` option, naming the document in a message, reload (tuning-integration).

## Context & constraints
std/json's Value keeps every member of a repeated key (`Obj { keys, vals }`, as `reader.pmr` notes), so a key given twice is seen by walking `json::members`; `json::get` reads the last. The merge refuses a key or id given twice in the override, in a value that replaces whole, and in a base object it rebuilds; a base object nothing merges into passes through untouched, repeats included, for its loader to refuse. Keys and ids are checked before the values under them merge, in the order of the override. The loaders stay the only statement of what a value may be, so the merge checks no value, only kinds.


## Next
Green CI on PR #38, then merge.

## Evidence
- Criteria 1 and 2: `tools/pomar test src --run override` runs 49 tests in `src/content/override_test.pmr`, each rule and refusal at the top, in a section and inside an array element, including repeats in the base and in replacing values, quoted paths and the two-id reverse-order merge; the whole suite `tools/pomar test src` 747 passed, 0 failed; `tools/check` clean.
- Criterion 3: astra reviewed PR #38 (five findings, all fixed; re-review "ready to merge"), CI "Checks, tests and build" passed on 8478c11; the five-dimension learning is L-GVZTZO6EZ27P75LM (correctness).

## Harvest
- [x] decision: an array merges by id only where the base array is non-empty and every entry is an object with a string `id`; otherwise it replaces whole. An override entry of a by-id array without an id is refused (NotKeyed), so a forgotten id never silently replaces the array. refs: src/content/override.pmr
- [x] decision: a key given twice is refused in the base too, where the merge rebuilds the object, rather than kept in the result: json::put replaces a member, and keeping repeats would mean building Value.Obj by hand for a case the loader refuses anyway. Repeats in a base object nothing merges into pass through untouched for the loader. Whole-replacing values are checked recursively for repeated keys and ids. Paths quote any key that is no plain name, and every id, as JSON. refs: src/content/override.pmr
- [x] learning: std/json keeps duplicate keys, so "a key given twice" is detectable on a parsed Value, in the override as in reader.pmr; the merge and the reader each walk `json::members` for it. dimension: correctness
- [x] backlog: reader.pmr's duplicate-key walk and override.pmr's are two copies of one check; fold them once a third caller exists

## Log
- 2026-12-16 initialized
- 2026-12-16 phase initialize → execute
- 2026-12-16 merge and tests written; suite and check green
- 2026-12-16 review fixes: base and replacing values checked for repeats, paths quoted, non-string ids named
- 2026-12-16 astra re-review: all five findings resolved, ready to merge (PR #38)
- 2026-12-16 phase execute → finalize
