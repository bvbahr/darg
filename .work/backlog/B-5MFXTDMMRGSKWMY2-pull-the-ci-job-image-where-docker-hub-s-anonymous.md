---
created: 2026-12-16
---

# B-5MFXTDMMRGSKWMY2 Pull the CI job image where Docker Hub's anonymous limit cannot stop CI

## Why
From 20:30 on 2026-12-16 every CI run on every line failed in 15 s: Docker Hub refused the anonymous pull of the debian job image (toomanyrequests), so a PR could not be checked until the limit window passed.

## Done-when
- the job image comes from a registry whose limit the runners do not hit (a mirror of the same digest, or a pull with credentials)
- the image stays pinned by digest
- CI green

## Notes
TODO
