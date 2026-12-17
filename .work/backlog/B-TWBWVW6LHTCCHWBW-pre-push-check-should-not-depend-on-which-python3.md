---
created: 2026-12-17
---

# B-TWBWVW6LHTCCHWBW Pre-push check should not depend on which python3 is first on PATH

## Why
On this host the first python3 is mise's shim, which refuses the pushed copy's untrusted config, so a plain push of main fails its check (L-VAZVC6ILMWP4ORKQ). Every session pushing main has to know to put /usr/bin first.

## Done-when
- A plain `git push` of main passes its check on a host whose first python3 is a mise shim

## Notes
Trusting the copy's config is not enough: its GOOSE_REV template runs git, and the copy is no repo.
