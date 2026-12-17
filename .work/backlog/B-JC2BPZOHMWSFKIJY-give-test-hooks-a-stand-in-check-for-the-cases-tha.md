---
created: 2026-12-17
---

# B-JC2BPZOHMWSFKIJY Give test-hooks a stand-in check for the cases that only need a push

## Why
`mise run test-hooks` runs the real check on each of its 13 commits. That takes 8 minutes on an idle host and 19 under load, and it is required after any change to a check or a hook. Most cases test only whether the push hook calls the check, not what the check finds.

## Done-when
- the cases that only need the hook's call use a stand-in check, and the ones that test the real check's verdict still run it
- test-hooks still fails when the pre-push hook skips its check (the mutation from U-YEYTXFNHTC6EBXNA)

## Notes
From gate-flakes (U-YEYTXFNHTC6EBXNA), which already uses stand-ins for the network.
