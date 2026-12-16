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
- Turning the lock on is not enforcing it: an ordinary install records a checksum a tool lacks and rewrites a stale lock, so the pin is whatever the download was. Only a locked install fails on a missing or wrong checksum.
- Enforcing it for every command would also refuse the user's own global tools, so the setup, the hooks and CI enforce it, each where it installs.
- A locked install of a Python tool needs an interpreter that is itself pinned.
- The licence linter fails where no encoding module is present, as in the CI image; the module is pinned with it, not taken from a system package.

## Why it matters
An unenforced lock reads as a pin and is not one; the two failures above surfaced only in the CI container, not on a developer's host that has libmagic.
