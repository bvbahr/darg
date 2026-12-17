---
created: 2026-12-16
---

# B-FCJCCRQTCFOJVY6R Key out/darg by checkout, as the C3 line does

## Why
Checkouts that share DARG_BUILD overwrite each other's out/darg; the build folder is already keyed by a cksum of the checkout, out/darg is not (imports-backstop is no longer keyed: each check makes its own folder there and removes it when it ends). The C3 line keys DARG_OUT by checkout.

## Done-when
- out/darg is per checkout under DARG_BUILD, and capture, smoke and run find it there

## Notes
TODO
