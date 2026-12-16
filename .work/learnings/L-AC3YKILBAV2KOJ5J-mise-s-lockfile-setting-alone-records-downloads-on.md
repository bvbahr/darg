---
date: 2026-12-16
read_if:
  - you edit mise.toml's settings or CI's install step
  - CI fails with NoEncodingModuleError or a pipx tool will not install locked
refs:
  - mise.toml
  - .github/workflows/pomar.yml
---

# L-AC3YKILBAV2KOJ5J mise's lockfile setting alone records downloads: only install --locked enforces the lock

## Observation
- `lockfile = true` alone makes an install record a checksum a tool lacks and rewrite a stale lock, so the pin is whatever the download was. `mise install --locked` fails instead (a deleted checksum: "No lockfile checksum found"; a wrong one: an actual-versus-expected mismatch).
- The `locked` setting enforces it for every command but also refuses the user's own global tools, so it is not set; CI and the README use the flag.
- A locked pipx install needs an interpreter that is itself pinned, so python is pinned beside uv.
- reuse 6.3.0 raises NoEncodingModuleError where neither python-magic with libmagic nor charset-normalizer is present, as in the CI image; the extra is pinned through mise (`extras = "charset-normalizer"`), which gives the lock a folder named by the extras.

## Why it matters
An unenforced lock reads as a pin and is not one; the two failures above surfaced only in the CI container, not on a developer's host that has libmagic.
