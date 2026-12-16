---
date: 2026-12-16
read_if:
  - you script a pomar build, fetch or cache
  - you write the evaluation of pomar
refs:
  - spike/sdl3-gl/spike.sh
---

# L-76IBTBK4DWDLS3M5 pomar v0.1.0's toolchain: in-place archive, fast builds, stray /tmp and ~/.cache writes, unreproducible release builds

## Observation
- The v0.1.0 release archive runs in place with no install, and `pomar doctor` passes beside it. It is checksummed but not signed.
- Builds are fast: a warm debug build of a 14k-line program (std and vendor included) takes about 60 ms; a release build, through cc -O2 with LTO, takes 1.3 to 2.4 s.
- pomar writes outside the paths it is given: `pomar doctor` and `pomar run` build in /tmp whatever TMPDIR says, and the C object cache follows XDG_CACHE_HOME (default ~/.cache/pomar). `pomar build -o` stays where it is told.
- Two release builds of the same source differ byte for byte, so a release binary cannot be verified by rebuilding it.
- Error messages mostly name the fix; one misled (a method called on the wrong receiver reported the argument's type instead).

## Why it matters
Evidence for the evaluation's toolchain dimension. The stray paths are why darg's scripts set the cache dir and avoid `pomar run`; the non-reproducible release is why CI's evidence is its own build, not a comparison with a local one.
