---
status: accepted
importance: structural
date: 2026-12-16
read_if:
  - you change how the game or a test reads the vehicle sources
  - you consider hashing or unpacking the sources in the game
refs:
  - src/sources/cache.c3
  - src/sources/pins.c3
---

# D-VQ76JK7EYXSGP4JQ The game reads the vehicle sources from the verified cache's extracted tree by pinned digest and does not verify again

## Context
D-HPCNBJNQ2VAZGZYY left to the vehicle import what the game reads from the verified cache and whether it checks again. C3's std could hash and gunzip, so the game could verify for itself.

## Decision
The game and the tests read the vehicle sources only from the extracted tree that the pin file's digests key in the cache, after `mise run vehicle-sources` has verified them, and do not verify again. The reader holds one resolved entry and refuses a path that could leave the cache (`cache::locate`).

## Why
One verifier, which runs before a build exists, serves every reader; a second one in the game could drift from it. Holding one resolved entry keeps a whole entry in hand while a fetch swaps it, and refusing escaping paths keeps a document's text from naming a file outside the cache.

## Consequences
A cache edited by hand after the fetch is not noticed until the next fetch.
