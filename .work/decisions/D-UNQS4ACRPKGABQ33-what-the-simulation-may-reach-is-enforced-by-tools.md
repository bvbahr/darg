---
status: accepted
importance: structural
date: 2026-12-16
read_if:
  - you import a std module or declare a foreign function in src/sim or src/content
  - you bump pomar
  - you change the import check
refs:
  - tools/check-imports.py#check_allowed
  - toolchain/sim-std.txt
---

# D-UNQS4ACRPKGABQ33 What the simulation may reach is enforced by tools/check-imports against a closed allowlist

## Context
D-F3G7J4PTL2L7V7IN keeps the simulation behind an input-command boundary with no clock or device. A convention would not survive a pomar bump or a hurried edit.

## Decision
Every file under src/sim and src/content, tests included, may import only modules of those two trees and the std modules on toolchain/sim-std.txt, and may declare no foreign function or bring in foreign code. The list is an allowlist; it must be closed under std's imports, hold the prelude the pinned pomar gives every file unasked, and name each foreign function a listed module calls. A symbolic link in either tree is refused. This refines D-F3G7J4PTL2L7V7IN.

## Why
A denylist passes every std module added later unread. A foreign function bypasses imports altogether, and the prelude reaches every file without an import. Naming each foreign call makes a pomar bump that adds a clock or file read anywhere the simulation can reach fail the check until someone reads it.

## Consequences
- A pomar bump re-reviews the list; mise run test-check-imports keeps fixtures for each way round the check.
