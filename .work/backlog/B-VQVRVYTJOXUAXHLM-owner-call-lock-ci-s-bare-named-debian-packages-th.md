---
created: 2026-12-16
needs: owner
---

# B-VQVRVYTJOXUAXHLM Owner call: lock CI's bare-named Debian packages through snapshot.debian.org, or keep them floating

## Why
CI's container is pinned by digest and SDL3 by version, but `apt-get update` fetches the day's indexes, so gcc, Mesa, Xvfb and the rest can change between two pushes with no change in the repo. Locking them by version alone fails at Debian's next security update, which drops the superseded version. A snapshot.debian.org archive at a fixed date would freeze them all, at the cost of a slower and flakier apt. Which matters more is the owner's call; S1 left them floating.

## Done-when
- The owner has chosen, and toolchain/apt-packages.txt and the workflow say which and why

## Notes
- Raised in slice U-AX4RWFYEIX2RPTSY (S1); refs toolchain/apt-packages.txt, .github/workflows/pomar.yml
