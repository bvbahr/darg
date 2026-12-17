---
created: 2026-12-17
---

# B-77ZONAYNJGQSF5QB Smoke: xvfb-run's cleanup error masks the showroom's exit code

## Why
TODO: the need or problem, and who has it.

## Done-when
- the smoke task reads the program's own exit code even when xvfb-run fails to clean up after it, or runs without xvfb-run's temp-dir wrapper
- CI's smoke step passes on repeated runs with no reruns

## Notes
The first CI run of both PR 70 and PR 71 failed in the headless smoke step with "showroom with no part exited 5, not 3". In each case the line came right after "xvfb-run: error: problem while cleaning up temporary directory". The showroom has no exit 5 (EXIT_REFUSED is 3), so xvfb-run's own cleanup failure replaced the program's exit code. A rerun of PR 70 passed.

This matters because a smoke check that fails at random teaches people to rerun CI rather than read it, and so it hides a real refusal.
