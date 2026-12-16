---
status: accepted
importance: structural
date: 2026-12-16
read_if:
  - you plan or accept a slice of the C3 line
  - you write a learning or the evaluation of C3
refs:
  - .work/decisions/D-2DG5BJ2GEKOAFV5T-the-w-gates-hold-at-the-game-s-step-the-60-hz-figu.md
---

# D-UJCKJY3HR4YHVRY7 The C3 line matches the Goose milestone 1 and its W gate matrix, and the evaluation compares five dimensions across three lines

## Context
The C3 line exists to judge C3 against Goose and pomar on the same game (owner, C3 kickoff sheet, question parity). The Goose milestone's W gates name the rate each holds at, and the pomar line's evidence may be measured at another rate.

## Decision
- The C3 line's milestone 1 has the Goose milestone's two success criteria (U-CYOKJ7DQOPD7RTFN, the Goose line's unit, retired on this branch) and its revised W gate matrix, rate by rate.
- The written evaluation compares toolchain, development friction, FFI, correctness and performance across the three lines, and separates what the language causes from what a library causes.
- Where a pomar result is missing or measured differently, the evaluation says so instead of treating it as equivalent.

## Why
With one fixed baseline a difference in effort or result is the language's. Without the split between language and library, a binding or renderer choice would read as a verdict on C3; without the gaps shown, an uneven comparison would look even.

## Consequences
- A change to the Goose milestone's acceptance is a question for this line too.
- Each slice keeps evidence on the five dimensions as learnings, so the evaluation is drawn from them and not from memory.
