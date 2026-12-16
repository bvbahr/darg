adhere to agent-herder.local.toml

commit often ; commit coherently ; commit as you go
adhere to the project's rules and pillars (PILLARS.md)
do not take short cuts for code that will be merged

Run the checks through `tools/` and nothing else, so you use the pinned compilers: `tools/check` before a commit, `tools/pomar test src` for the tests, `tools/pomar fmt src` before you finish, and `tools/smoke` (or `tools/capture DIR` to look at the frames) after a change to what is drawn or read from a device, which the tests cannot see. Read pomar's own AGENTS.md (in the fetched archive) before writing pomar.

Enable the hooks once per worktree with `tools/install-hooks`; it sets `core.hooksPath` for this worktree only, because the worktrees of the clone run different hooks.

Build output and caches go under `/scratch/$USER/darg` (or `DARG_BUILD`), never into the checkout and never into /tmp or ~.
