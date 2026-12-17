adhere to agent-herder.local.toml

@AGENTS.local.md holds what this host can carry (parallelism among it), untracked.

commit often ; commit coherently ; commit as you go
adhere to the project's rules and pillars (PILLARS.md)
do not take short cuts for code that will be merged

When you add or change a test that backs a measured claim, write down what would disprove the claim before you measure it. Derive each new or changed bound from the physics, the geometry, the specification or an agreed budget, never from the result you observed. Put a plausible defect in, confirm the intended assertion fails (not the build), take the defect out and confirm the test passes. Record the derivation, the mutation and the failure it caused in the unit's Evidence. One mutation can show several bounds if each one fails. A change that makes no measured claim needs no mutation.

Run the checks through `mise run` and nothing else, so you use the pinned compilers (`mise trust && tools/project-mise mise install --locked` fetches them by the checksums in `mise.lock`; `mise x -- pomar …` runs any other pomar command): `mise run check` before a commit, `mise run test` for the tests, `mise run test-timing` before a commit and alone, for the tests whose verdict is wall-clock time or thread scheduling (`test` and `box3d-test` skip them; name such a test `test_timing_`, and never assert a time or a thread elsewhere), `mise run box3d-test` for the Box3D binding (its sources are the submodule `physics/box3d`: check it out, and never commit its files, only the pointer), `mise run fmt` before you finish, and `mise run smoke` (or `mise run capture -- DIR` to look at the frames) after a change to what is drawn or read from a device, which the tests cannot see. After a change to a check or a hook, run `mise run test-check-imports` and `mise run test-hooks`; a std module the simulation needs joins `toolchain/sim-std.txt` only once read. Read pomar's own AGENTS.md (in the installed pomar, `$(mise where github:bbodi/pomarlang)/AGENTS.md`) before writing pomar. A bump of the pomar pin in `mise.toml` is a change of its own (D-DZYKDUKDU4SMWJHG), locked again with `mise lock`.

Enable the hooks once per worktree with `mise run install-hooks`; it sets `core.hooksPath` for this worktree only, because the worktrees of the clone run different hooks. That needs `git config extensions.worktreeConfig true` once per clone, which install-hooks asks for but never sets: it is the clone owner's setting.

Build output and caches go under `/scratch/$USER/darg` (or `DARG_BUILD`), never into the checkout and never into /tmp or ~.
