---
status: accepted
importance: structural
date: 2026-12-16
read_if:
  - you import a vehicle, a model or its mass, centre, inertia or collision
  - you are about to hand-write a vehicle's physical or driving value in darg
  - you change which skelly-assets release or skelly commit darg pins
refs:
  - skelly:packages/deadvox/docs/vehicles.md
  - skelly-assets:docs/decisions/0002-model-frame.md
supersedes:
  - D-QK4BZOW25UVCVYZ7
---

# D-VI6GHHVTED4CSCEW Vehicles come from the pinned skelly-assets release and skelly's vehicle content built on it

## Context
D-QK4BZOW25UVCVYZ7 took every physical vehicle value from the skelly-assets release. The release exports shape, mass, centre and collision, but no inertia and no driving values. The owner answered that skelly has them (s2-import sheet), and skelly's main does: typed part items in its ground-vehicles content, built on the same release.

## Decision
A vehicle comes from two pinned sources that must agree: the skelly-assets release (models, mass, centre, collision) and skelly's vehicle content at one commit (blueprint, driving values, and the rule that assembles mass, centre and inertia). darg follows skelly's assembly rule and authors no second copy of either. Where skelly holds a value only as a code constant, darg uses it as tuning content that cites its source, until skelly moves it into content.

## Why
skelly is the one place the game's vehicles drive, so its content and its rules are the authority on how a vehicle behaves; taking them avoids a darg-only model drifting from the game. Pinning both, and refusing a skelly commit built on another release, keeps the two from drifting apart.

## Consequences
- The import fetches skelly's content file and its release pin by commit and digest, outside Goose and never into the repo, and checks them against darg's release pin.
- The 4x4 weighs skelly's dry build (fluids are vessel contents in skelly), spare included as carried kit.
- skelly's content is EUPL-1.2 but carries figures derived from the CC-BY-NC-SA-4.0 assets; published builds carry the release's credits.
