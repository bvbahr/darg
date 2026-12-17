---
status: accepted
importance: structural
date: 2026-12-17
read_if:
  - changing the pre-commit hook or mise-tasks/check
  - adding a check step or a test of the checks
refs:
  - mise-tasks/check
  - toolchain/checks.json
  - .githooks/pre-commit
---

# D-I5EIYVYX2Q25OC55 Check steps are skipped by an input-keyed record of their last pass, only in the hook's staged copy

## Context
Each commit ran all 18 check steps, which took 113 s even for a change to records alone. That made commits so costly that small, frequent commits stopped.

## Decision
- A step is skipped only when it passed before on the same key. The key covers:
  - the content and executable bit of every file the step names in `toolchain/checks.json`;
  - the libSDL3 that pkg-config names;
  - the `DARG_` overrides, including the content of the vehicle-sources file.
- Only the hook's staged copy skips or records, and only because the hook marks it with `DARG_CHECK_SNAPSHOT=1`.
- A symlink anywhere in the tree (`.git` alone excepted; under `excluded` and the pinned Box3D too, since the exclusions decide what is hashed and never whether a link counts) leaves every step with no key: each runs and none records.
- CI sets `DARG_CHECK_FRESH=1` and runs every step.

## Why
- Keying by inputs rather than by staged paths means the hook cannot be wrong about a path it never reads, and a second run of the same tree costs nothing.
- A working tree can hold ignored files and change during a run, so a pass recorded there could be untrue of the commit. The staged copy is fixed, and the explicit flag keeps any other tree without `.git`, such as an export or a tarball, from being taken for it.
- A symlink can lead outside what the key hashes.
- A step that opens a file it does not declare would be skipped wrongly, so the driver runs each step under strace where a pass is to be recorded (a miss in the hook's copy) and in every `DARG_CHECK_FRESH=1` run, and fails one that opens a file its inputs do not name. A working tree's run records nothing and is not traced. That adds no run, where running each step again in a tree of its declared inputs would add over 100 s; with `--seccomp-bpf`, which stops the tracee only at the calls traced, the long test steps are no slower than untraced (sim-symbols-test 51 s with `-f -y`, 30 s with `--seccomp-bpf`).
- A record says the pass was traced (the key holds it) and only a traced run writes one, so a run with no tracer neither records nor reuses an unverified pass. Without strace, with one that cannot trace here (probed at the start), or where the process is itself traced, the hook's copy runs its steps and records nothing, and a full run stops.
- Symlinks are keyed as a whole, not traced: the trace sees a file opened through a link only as its target (and a `..` after a link resolves elsewhere than the path reads), so following links path by path leaves holes, and a link no input names could be retargeted unseen. A tree that holds one is not keyed at all, which is simpler than keying each link's text; the checkout has none.
- The trace does not see: a file only looked at (stat) and a directory only listed; what lies outside the tree; a symbolic link that leads into the tree from outside it; a process that outlives the step; a process that unshares its directory. `.git` is the one directory a step may open unnamed, as the hook's copy has none; the tracked `.mise/locks` is keyed as a global input.
- The files mise loads as configuration at the top of the tree (`mise.toml`, `.mise.toml`, `mise.local.toml`, `mise.<environment>.local.toml`) are not step inputs either: every step that runs `mise` reads them, a host's `mise.local.toml` is untracked and absent from a copy of what is staged, and what they set (a PATH that picks other tools, `DARG_` values) reaches a step through the environment. So the hook hashes each that applies in the checkout and passes names and digests, never content (`mise.local.toml` holds a secret), as `DARG_MISE_CONFIG`, which every key holds; a change, an addition or a removal of one runs every step again. The mise configuration the copy itself holds is a global input to every key, so a staged `.mise.toml` that differs from the checkout's is seen. PATH is keyed too (next entry), and so is each tool it led to.
- A step is keyed by everything it read, and what cannot be digested refuses reuse; each exemption was the next hole, so there are almost none. The key holds the variables the shell, the loader and the tools resolve through (PATH, every `LD_*`, `PYTHON*`, `PKG_CONFIG_*`, and a few more): another PATH is a cache miss, which costs time where a wrong skip costs trust. A record of a pass holds the path and content digest of every regular file the step opened for reading or ran outside the tree (tools, shared libraries, modules, data, persistent caches), and a pass is reused only while each still has its digest. Content, not size and date, so a replaced file of the same size is seen. Each entry holds the permission bits as well, so a `chmod -x` is a miss. What the step made and left is keyed like any file (a binary it moved into place can be replaced, also in a directory it made first: the cold cache of `format` is that shape); left out are only what it made and removed again, and what is no file of the host's (`/proc`, `/sys`, `/dev`, a directory). Each symbolic link on the way to a file the step named is recorded with its target (the kernel's answer names only the file at the end). Every failed lookup the trace shows (run, open, stat, access, readlink: ENOENT or ENOTDIR) is recorded as absent, in the tree too unless the step's inputs cover the path and the pass is reused only while each still is, which closes a tool placed in an earlier PATH directory, a library in an earlier loader path and a module earlier on `sys.path`. A file that cannot be read when a pass is recorded means no record, and so does a trace that saw nothing outside the tree (no real step does; an empty record is refused as malformed); one that cannot be read when reuse is considered, or a malformed record, means no reuse; and with no tracer nothing is reused. `.mise/` in general stays a step's input. The `#!` interpreter of a script is not shown as run by the trace, but its libraries are.
- A tracer cannot be traced, so the test of the driver, which runs as a step of the driver, runs the driver with a stand-in `strace` first on its PATH. No variable names a tracer, so none can reach the hook or CI; the tracer is the `strace` on PATH, trusted as the other tools are. The real strace is tested only where the driver's probe finds it can trace.

## Consequences
- A new step, or a test that reads a new path, must be declared in `toolchain/checks.json`, or its run fails naming the path. A full run (`DARG_CHECK_FRESH=1`, which CI sets) needs strace, in `toolchain/apt-packages.txt`.
- `mise run check` in a working tree always runs everything.
