---
status: accepted
date: 2026-12-16
read_if:
  - you add a file under another licence, or vendor code
  - you ship a build or artifact that bundles assets
refs:
  - REUSE.toml
  - LICENSES/EUPL-1.2.txt
---

# D-JO7PNQYUUANSDMVD darg is EUPL-1.2; skelly-assets stay out of the repo

## Context
The repo went public before a licence was chosen. The owner chose EUPL-1.2 (m1-plan sheet, question licence).

## Decision
darg's code and content are EUPL-1.2, declared for every path in REUSE.toml with the text in LICENSES/. skelly-assets are fetched by digest and never committed, so their CC-BY-NC-SA-4.0 terms apply to what a player downloads, not to this repo.

## Why
One licence across the owner's game code (skelly's code is EUPL-1.2). Keeping assets out of the repo keeps the two licence scopes apart without relicensing anything.

## Consequences
- A file under another licence (vendored code, a third-party asset) needs its own REUSE annotation and its text in LICENSES/.
- A build or artifact that bundles skelly-assets must carry their licence and credits from the release's manifest.
