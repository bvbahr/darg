---
status: accepted
date: 2026-12-16
read_if:
  - you bump the skelly-assets or skelly pin
  - you write an asset test that skips when the pack is not fetched
  - you change where a vehicle file is downloaded, verified or read
refs:
  - toolchain/vehicle-sources.json
  - src/content/sources.pmr#check_release
  - src/content/tar.pmr#Archive.index
  - src/assets/vehicle_load.pmr#Fetched.open
  - src/assets/pack_test.pmr
  - tools/fetch
---

# D-6P7KGL4YAE62D7WF The vehicle sources are pinned in one file, fetched by tools/fetch, and read in pomar from the verified archive

## Context
S2 needs two release assets and two skelly files, all digest-pinned (D-VI6GHHVTED4CSCEW). pomar's std has no SHA-256, but has gzip, so a pomar program can read an archive it cannot verify.

## Decision
One pin file holds the tag, commit and sha256 of all four files, and nothing else writes them. tools/fetch, the one digest-verified download the toolchain also uses, puts them in a digest-keyed cache outside the repo. pomar reads the pack from that cache through its gzip and a GNU tar reader limited to what the packer writes; skelly's release.json is checked against the pin by the agreement tests (src/assets/pack_test.pmr), and a disagreement names the file and the field.

## Why
Two verifiers would be one too many, and the toolchain's fetch runs before pomar exists, so verifying cannot be pomar's. Reading the archive in pomar leaves no extracted tree beside it that could drift from the digest, and the cache holds only files whose names are their digests. The tar reader takes only the packer's subset, so a changed export is a load error instead of a silent misread.

## Consequences
- A pin bump is a change of its own, with the golden regenerated (D-ZGDPJIVDXUXGOJBF keeps both lines on the same pins).
- Digests are verified at fetch, where a cache hit is verified again under the lock so a restored CI cache is no more trusted. Runtime loading reads the cache by name and does not re-verify, and the agreement of release.json with the pin is a test, not a load step.
- A test that skips offline skips only when a fetched file is absent; a path of the wrong kind fails, so a bad cache cannot pass as offline.
- Readers under src/content take bytes; the cache lookup lives outside it.
