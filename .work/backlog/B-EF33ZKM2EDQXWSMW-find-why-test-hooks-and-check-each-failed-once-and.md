---
created: 2026-12-17
---

# B-EF33ZKM2EDQXWSMW Find why test-hooks and check each failed once and passed on a rerun

## Why
`mise run test-hooks` failed once in backstop-cleanup's gates with "a commit from before mise: checked [], wanted [before-mise]", right after a `tools/fetch` download and an install, and passed on the rerun; `mise run check` failed once with no output just after it, and passed on every rerun. A gate that fails at random teaches its runners to rerun until green, which hides the failure it exists to catch.

## Done-when
- the cause of each failure is found and fixed, or shown to be outside the checks, with the evidence

## Notes
TODO
