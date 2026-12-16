# Design: the goosew shadow-run job

Why it is shaped this way: the job exists to report, so nothing in it may block a pull request, and everything it fetches is third-party code that must be pinned and verified. `.github/workflows/ci.yml` is still changing on S1's branch, so this is a separate workflow file to add once that branch has merged; it does not touch `ci.yml`.

The pin is one file, `toolchain/goosew`, read by the mise task, the workflow cache key and nothing else. Bumping goosew is a one-file change.

```sh
# toolchain/goosew
GOOSEW_TAG=v2026.6-4
GOOSEW_SHA256=aa139a0d5998bedd1c5a1320d0f75e711ad1877dcd0c7f751a0dadbc18cd908c
```

## `.github/workflows/shadow-wasm.yml`

`continue-on-error: true` on the job keeps a red result from blocking the pull request; the job shows a red cross in the checks list, which is the signal, and is not a required check. The action SHAs are the ones `ci.yml` pins (checkout, mise-action), plus actions/cache v6.1.0, resolved on 2026-12-16 from its release tag.

```yaml
# SPDX-FileCopyrightText: Björn Roberg
# SPDX-License-Identifier: EUPL-1.2

# A shadow run: darg's headless tests through goosew (goose-to-wasm), a third-party Goose compiler for
# WebAssembly. It reports what a browser build would hit (B-6FX6H4Z5KAKNEGJ6) and gates nothing.
name: goosew shadow run

on:
  pull_request:
  workflow_dispatch:

concurrency:
  group: ${{ github.workflow }}-${{ github.ref }}
  cancel-in-progress: true

permissions:
  contents: read

jobs:
  shadow-wasm:
    name: goosew shadow run (informational)
    runs-on: ubuntu-latest
    timeout-minutes: 10
    continue-on-error: true
    steps:
      - name: Point the build directory at the runner's temp
        run: echo "DARG_BUILD=$RUNNER_TEMP/darg" >> "$GITHUB_ENV"

      # No submodules: goosew does not use the pinned Goose compiler.
      - uses: actions/checkout@3d3c42e5aac5ba805825da76410c181273ba90b1 # v7.0.1

      # The pinned archive, keyed by the pin file, so a new tag or digest is a cache miss. The task
      # verifies the digest on every download; a cache hit is trusted because only this key writes it.
      - uses: actions/cache@55cc8345863c7cc4c66a329aec7e433d2d1c52a9 # v6.1.0
        with:
          path: ${{ runner.temp }}/darg/goosew
          key: goosew-${{ hashFiles('toolchain/goosew') }}

      # Node 26 is goosew's documented runner; mise provides it without another action to pin.
      - uses: jdx/mise-action@ea69a564b0fc6275e517b0f8e00bb1c5cb3cbedd # v5.6.1
        with:
          version: 2026.12.2
          install: false

      - name: Shadow run
        run: mise exec node@26 -- mise run shadow-wasm
```

`install: false` skips the tools `mise.toml` pins (cmake, reuse): the shadow run needs none of them. `mise run` does evaluate `mise.toml`'s `[env]`, whose `GOOSE_REV` runs `git ls-files`, which works without the submodule checked out. Verify both when adding the job; if the env fails, run the task script directly with `DARG_BUILD` set, as `bash mise-tasks/shadow-wasm`.

The results are the job summary (`GITHUB_STEP_SUMMARY`): one table row per step, and the tail of each step's log folded under it. Nothing is uploaded.

## `toolchain/goosew` and `mise-tasks/shadow-wasm`

The run needs more than one command (fetch and verify, stage the sources, six steps, a summary), so it is a task. It was run for real against `origin/slice/toolchain-loop-ci` at `ba479da` with an empty `DARG_BUILD`: the digest check passed, the no-physics tests built and printed `all checks passed` under Node 26.12.1, and the four steps that touch physics or gfx failed with the errors recorded in STATE.md. That is the expected steady state until a Wasm physics backend exists, so the job will show red until then; the summary's table says which steps.

Why the sources are staged instead of used in place: goosew refuses `import x from "github.com/..."` ("remote package sources are not yet supported"), and `src/` must stay what upstream Goose builds. The task copies `src/` and `content/` into `$DARG_BUILD/shadow-wasm`, turns each pinned package import into a plain `import x;` (which resolves against goosew's `stdlib-web`, the browser stand-ins for physics and gfx), and adds `import vec;` where `float3` is used, because goosew's `float3` lives in `vec`. It also writes a second entry point without the physics tests, which is the part that can run today.

```bash
#!/usr/bin/env bash
#MISE description="Shadow-run the headless tests through goosew (Wasm under Node); informational, never a gate"
set -euo pipefail
shopt -s inherit_errexit

# goosew is a third-party Goose compiler that targets WebAssembly. This task learns what a browser
# build would meet (backlog B-6FX6H4Z5KAKNEGJ6); it gates nothing, and its failures are the findings.
# Needs: curl, tar, sha256sum and node (26 is goosew's documented runner). Not goose, not the submodule.

# shellcheck source=/dev/null
source toolchain/goosew
home=$DARG_BUILD/goosew
archive=goose-to-wasm-$GOOSEW_TAG-linux-x64
root=$home/$GOOSEW_TAG/$archive
stage=$DARG_BUILD/shadow-wasm
summary=${GITHUB_STEP_SUMMARY:-/dev/stdout}

# The archive is fetched into a directory of its own and checked against the pinned digest before it
# is unpacked; nothing from it runs except its documented bin/goosew and host.
if [[ ! -x $root/bin/goosew ]]; then
    mkdir -p "$home/$GOOSEW_TAG"
    curl -fsSL -o "$home/$GOOSEW_TAG.tar.gz" \
        "https://github.com/mewhhaha/goose-to-wasm/releases/download/$GOOSEW_TAG/$archive.tar.gz"
    echo "$GOOSEW_SHA256  $home/$GOOSEW_TAG.tar.gz" | sha256sum --check --strict
    tar -xzf "$home/$GOOSEW_TAG.tar.gz" -C "$home/$GOOSEW_TAG"
fi

# goosew cannot fetch a remote package (its stdlib-web carries browser stand-ins for physics and gfx),
# so the sources are staged with their package imports turned into plain imports; the repository
# itself is never touched. float3 is in `vec` for goosew, so files that use it import it.
rm -rf "$stage"
mkdir -p "$stage"
cp -r src content "$stage/"
(
    cd "$stage/src"
    sed -E -i 's/^import ([a-z_]+) from "[^"]+";/import \1;/' ./*.goose
    for f in $(grep -l 'float3' ./*.goose); do
        grep -q '^import vec;' "$f" || sed -i '0,/^import /s//import vec;\nimport /' "$f"
    done
    # The entry point without the part that needs physics: tuning, stepper and bindings.
    cat > tests_without_physics.goose <<'EOF'
import tests.harness;
import tests.input_tests;
import tests.tuning_tests;

fn main() {
    tuning_tests::run();
    input_tests::run();
    harness::finish();
}
EOF
)

cat > "$stage/run.mjs" <<'EOF'
import { readFile } from "node:fs/promises";
import { pathToFileURL } from "node:url";
const [root, wasm, tuning] = process.argv.slice(2);
const { runGoose } = await import(pathToFileURL(`${root}/host/web/index.js`).href);
const result = await runGoose(await readFile(wasm), {
    args: [wasm], files: { "content/tuning.json": await readFile(tuning, "utf8") },
});
process.stdout.write(result.stdout);
process.stderr.write(result.stderr ?? "");
process.exitCode = result.exitCode ?? 1;
EOF

goosew=$root/bin/goosew
web=(--stdlib "$root/stdlib-web")
failed=0

{
    echo "## goosew shadow run ($GOOSEW_TAG, sha256 ${GOOSEW_SHA256:0:12}, node $(node --version))"
    echo "| step | result |"
    echo "| --- | --- |"
} > "$summary"

# One step: its output is kept in a log, its result is a row, its tail is quoted in the summary.
step() {
    local name=$1; shift
    local log=$stage/${name// /_}.log
    if "$@" > "$log" 2>&1; then
        echo "| $name | ok |" >> "$summary"
    else
        echo "| $name | FAILED |" >> "$summary"
        failed=1
    fi
    {
        echo
        echo "<details><summary>$name</summary>"
        echo
        echo '```'
        tail -n 15 "$log"
        echo '```'
        echo "</details>"
    } >> "$stage/details.md"
}

cd "$stage"
step "check tests.goose"                     "$goosew" --check "${web[@]}" src/tests.goose
step "check darg.goose"                      "$goosew" --check "${web[@]}" src/darg.goose
step "build tests without physics"           "$goosew" "${web[@]}" -O2 -o without_physics.wasm src/tests_without_physics.goose
step "run tests without physics under node"  node run.mjs "$root" without_physics.wasm content/tuning.json
step "build tests.goose"                     "$goosew" "${web[@]}" -O2 -o tests.wasm src/tests.goose
step "run tests.goose under node"            node run.mjs "$root" tests.wasm content/tuning.json

cat "$stage/details.md" >> "$summary"
exit "$failed"
```

The task's steps are independent on purpose, so one failure does not hide the others; the exit status is the OR of them, which only colours the job. Known wart: when a build fails, the run step that follows fails on a missing `.wasm` and adds noise to the table. When the physics backend question is settled, the two physics steps stop being expected failures and the job becomes a real regression signal for the Wasm path; promoting it to a gate would be a separate decision.

Running `mise run shadow-wasm` locally needs Node 26 on the path (`mise exec node@26 -- mise run shadow-wasm`).
