---
created: 2026-12-16
priority: '1'
---

# B-YX7AWWBBVSEKOG4J Bump pomar to 0.1.1

## Why
pomar 0.1.1 is out (2026-12-16): faster native builds (prebuilt BearSSL and GL loader objects, C sources compiled beside codegen, cheaper module loading, mold threads on debug builds), a newer Tinygen behind `--release`, builds that stop before linking when a codegen thread fails, and the CLI honouring TMPDIR (an error when an explicit TMPDIR is unusable). The pin moves only as a change of its own with the suite green (D-DZYKDUKDU4SMWJHG), and after mise-tasks (U-MBCP2LMSPIT4BSPG) merges, so the bump is one line in mise.toml and the lock.

## Done-when
- mise.toml pins github:bbodi/pomarlang 0.1.1 and mise.lock holds its checksums, matching the release's SHA256SUMS.txt
- check, test, smoke and box3d-test pass through mise at 0.1.1, with test and build times before and after recorded in Evidence
- the TMPDIR that mise sets exists before pomar runs, or the bump fails loudly
- CI green

## Notes
Release notes: https://github.com/bbodi/pomarlang/releases/tag/v0.1.1. No syntax or command changes are announced.
