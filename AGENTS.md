adhere to agent-herder.local.toml

@AGENTS.local.md holds what this host can carry (parallelism among it), untracked.

commit often ; commit coherently ; commit as you go
adhere to the project's rules and pillars (PILLARS.md)
do not take short cuts for code that will be merged

Run the checks through `tools/` and nothing else, so you use the pinned compilers: `tools/check` before a commit, `tools/pomar test src` for the tests, `physics/box3d.sh test` for the Box3D binding (its sources are the submodule `physics/box3d`: check it out, and never commit its files, only the pointer), `tools/pomar fmt src` before you finish, and `tools/smoke` (or `tools/capture DIR` to look at the frames) after a change to what is drawn or read from a device, which the tests cannot see. After a change to a check or a hook, run `tools/test-check-imports` and `tools/test-hooks`; a std module the simulation needs joins `toolchain/sim-std.txt` only once read. Read pomar's own AGENTS.md (in the fetched archive) before writing pomar.

Enable the hooks once per worktree with `tools/install-hooks`; it sets `core.hooksPath` for this worktree only, because the worktrees of the clone run different hooks. That needs `git config extensions.worktreeConfig true` once per clone, which install-hooks asks for but never sets: it is the clone owner's setting.

Build output and caches go under `/scratch/$USER/darg` (or `DARG_BUILD`), never into the checkout and never into /tmp or ~.
