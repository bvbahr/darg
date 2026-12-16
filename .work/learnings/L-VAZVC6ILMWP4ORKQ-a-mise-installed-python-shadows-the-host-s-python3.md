---
date: 2026-12-16
read_if:
  - pinning python (or any interpreter the host already has) in mise.toml
  - the pre-commit hook fails with an untrusted mise.toml in its staged copy
refs:
  - mise.toml
  - .githooks/pre-commit
---

# L-VAZVC6ILMWP4ORKQ A mise-installed python shadows the host's python3 in every checkout

## Observation
mise's installs and shims are per user, not per checkout. Installing python for one checkout put a `python3` shim ahead of the system one on every checkout's PATH; in any checkout that does not pin python, the shim then resolves the version from the current directory, and in the pre-commit hook's staged copy that directory's mise.toml is untrusted, so the commit failed. Pinning python on one branch broke commits on every other branch and on main until it was uninstalled.

## Why it matters
Pinning a tool the host already provides is not local to the change that pins it: it changes every other checkout and project of the user on that host until all of them carry the pin. darg keeps python3 a host tool for that reason. It stops mattering if the hook stops running anything from inside the staged copy's directory, or if every checkout pins the same interpreter.
