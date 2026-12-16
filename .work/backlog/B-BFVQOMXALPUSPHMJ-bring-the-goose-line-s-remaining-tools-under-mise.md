---
created: 2026-12-16
---

# B-BFVQOMXALPUSPHMJ Bring the Goose line's remaining tools under mise, locked

## Why
The owner wants mise as the one manager of tasks and tools on all three lines (2026-12-16), so a lane's setup reads the same everywhere and every tool arrives at a pinned, checked version. The Goose line already runs its tasks as mise file tasks and pins cmake, uv and reuse in mise.toml, but some of what it runs still arrives another way, and nothing is locked by checksum.

## Done-when
- Every tool the tasks, the hooks and CI call comes from mise.toml, or the item records why it cannot (the Goose compiler is built from its submodule; the system packages stay with apt)
- mise.lock holds each tool's version and checksum, and CI installs from it
- node, which shadow-wasm runs, is pinned in mise.toml rather than on the CI job's command line and in the owner's user config

## Notes
Seen on 2026-12-16: no mise.lock; locally node comes from ~/.config/mise/config.toml, in CI from `mise exec node@26.12.1`; goosew arrives through the goosew-fetch task. A bump stays a change of its own (D-23IZ7YJAH4XQ4H5O).
