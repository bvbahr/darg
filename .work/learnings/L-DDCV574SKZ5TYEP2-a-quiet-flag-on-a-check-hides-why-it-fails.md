---
date: 2026-12-17
read_if:
  - adding or changing a check task
  - a check exits 1 with no output
refs:
  - mise-tasks/check
---

# L-DDCV574SKZ5TYEP2 A quiet flag on a check hides why it fails

## Observation
`reuse lint --quiet` reports a finding only through its exit code. The check failed twice with no message, and the output was not kept, so the cause could not be found afterwards.

## Why it matters
A check that fails without saying why costs a rerun and a guess each time. Run checks with their report kept, and print it when they fail. The same holds for any tool's quiet or summary mode.
