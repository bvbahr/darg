---
created: 2026-12-16
---

# B-IMXVNWF3P3Y4A5QS Move the pomar line's tasks and tools to mise

## Why
The owner wants mise as the one manager of tasks and tools on all three lines (2026-12-16), so a lane's setup reads the same everywhere and every tool arrives at a pinned, checked version. The Goose line already runs its tasks as mise file tasks; the pomar line runs its own scripts under tools/ and fetches pomar by hand.

## Done-when
- The scripts under tools/ that people and CI run are mise file tasks in mise-tasks/, and the README and hooks name them
- pomar comes from mise (its github backend lists github:bbodi/pomarlang 0.1.0) at the pinned release, in place of toolchain/pomar.pin and tools/fetch
- mise.lock holds each tool's version and checksum, and CI installs from it

## Notes
The pin's policy holds unchanged (D-DZYKDUKDU4SMWJHG): a bump is a change of its own. The system packages (tools/install-packages) may stay with apt.
