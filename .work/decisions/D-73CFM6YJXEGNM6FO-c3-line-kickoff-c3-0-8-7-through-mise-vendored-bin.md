---
status: accepted
date: 2026-12-16
read_if:
  - you bump C3 or a vendor binding, or add a platform
  - you add or change a CI job, or wonder whether a change needs a pull request
  - you choose which model codes or reviews
  - you add or load vehicle tuning values
refs:
  - mise.toml
  - c3-vendor:README.md
supersedes:
  - D-23IZ7YJAH4XQ4H5O
  - D-2LJDRO5D63TRDQVI
---

# D-73CFM6YJXEGNM6FO C3 line kickoff: C3 0.8.7 through mise, vendored bindings by commit, Linux, PRs into c3, a session of its own, herder roles, JSON tuning

## Context
The C3 line forks darg's main, whose kickoff record pins Goose and sets policy that holds for any language, and whose package-pin record pins Goose's packages. The owner answered the C3 kickoff sheet (shelf c3-kickoff, reviewed by astra) on 2026-12-16, and earlier directed that mise manages the tools and the tasks.

## Decision
- C3 is pinned to release 0.8.7 through mise, its checksum held in mise.lock, and bumped on purpose with the suite green.
- The vendor bindings the line uses are copied into the repo from a named commit of c3lang/vendor, never fetched by c3c's vendor-fetch, and may carry the line's own fixes.
- Tasks are mise file tasks.
- Milestone 1 builds and runs on Linux only; the browser stays backlog.
- Pull requests go into the branch c3, checked by a C3 CI job of their own; the Goose line's workflows do not run on this branch, and a pull request whose checks fail does not merge.
- The line is driven by a session of its own in its own checkout, run as though darg-c3 were a separate repo, with its own host settings.
- Roles come from agent-herder.local.toml, as on the other lines.
- Vehicle tuning values that the export does not own live in validated JSON, loaded at start and by a reload key that restarts the drive. A recovery reset keeps the tuning in force, so it is never refused by a file mid-edit (D-D27DHMNKZT2EEBU4; the owner's ruling on S4's sheet, 2026-12-17).

## Why
Same policy as the Goose and pomar lines, so the comparison measures the languages and not the process. C3 is before 1.0 and its releases may break, so the pin makes upstream churn arrive on darg's schedule; vendor-fetch always takes the bindings' latest release, so it cannot pin them. A session per line keeps each line's context and capacity its own.

## Consequences
- A C3 or binding bump is a change of its own, never folded into feature work.
- Each line's CI runs only on its own code.
- When agent-herder.local.toml changes, the roles follow it; this record does not restate it.
