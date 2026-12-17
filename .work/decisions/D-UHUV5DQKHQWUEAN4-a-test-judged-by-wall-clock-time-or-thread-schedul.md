---
status: accepted
date: 2026-12-17
read_if:
  - writing or changing a test that asserts a time, a cost or which thread ran
  - a timing test fails in CI or under load
refs:
  - mise-tasks/test-timing
  - mise-tasks/test
---

# D-UHUV5DQKHQWUEAN4 A test judged by wall-clock time or thread scheduling runs apart from the suites

## Context
The suites run their tests in parallel on a shared host. Tests whose verdict is a step's cost or which worker thread ran failed whenever the host was loaded. The gate's reruns grew to cost more time than its real findings, and a failure there said nothing about the code.

## Decision
A test whose verdict is a time or a thread schedule is named with the `test_timing_` prefix. The suites skip it, and `mise run test-timing` runs it alone, also as its own CI step. That task fails unless each test prints its completion marker. The suites carry no per-test deadline.

## Why
- Widening the bounds until load could not break them would have made the timing claims empty.
- Retrying on failure would hide a real regression behind a lucky second run.
- Running the tests alone keeps the bounds honest and the suites deterministic.
- The markers stop a skipped or early-returning timing test from reading as a pass.
- pomar's default 10 s per-test deadline is a wall-clock assertion on every test, so the suites turn it off; only the timing task judges time.

## Consequences
A new timing claim goes under the prefix and adds its marker to test-timing's list, and `mise run test-timing` joins the checks before a commit that touches one. Running alone still exposes it to whatever else the host runs, so a failure there is checked against the host's load before it counts against the code.
