---
date: 2026-12-16
read_if:
  - you bump the pomar pin in mise.toml
  - you claim a build or test speed-up from a toolchain change
refs:
  - mise.toml
  - mise.lock
  - tools/darg-env
---

# L-3ZWA43XHKA6HEOLH A pomar bump is a one-line pin whose gain on this host is below the noise

## Observation
Toolchain: moving pomar 0.1.0 to 0.1.1 was a pin and a lock regeneration with the suite unchanged (912 tests, 92 Box3D tests, smoke). It bought failure modes that are louder: an explicit unusable TMPDIR is an error, and a failed codegen thread stops the build before it links. No speed-up was reliably measurable: the host is shared (load 15 to 22), three interleaved samples per version gave overlapping user-CPU ranges, and a cold `pomar build` of darg was already under half a second. Development friction: wall time on this host cannot support a speed claim. FFI, correctness and the Pomar/Box3D separation: unchanged, since the bump touches the compiler and its prebuilt BearSSL and GL loader objects, never libbox3d.

## Why it matters
Bump the pin for what the release changes in behaviour; do not promise speed unless it is measured with more samples on a quiet host. tools/darg-env makes TMPDIR before pomar runs, so the new TMPDIR check cannot trip the tasks.
