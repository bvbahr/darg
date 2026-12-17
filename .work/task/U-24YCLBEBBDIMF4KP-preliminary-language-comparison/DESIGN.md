# Design

## Problem
The three lines have driven the same car since S4, so they can be compared for the first time. Their records were not kept alike: pomar and C3 wrote evidence per slice, Goose did not, and each line's coders knew only their own language, so no record says which is nicer to work with.

## Approach
Two sources, kept apart in the report.

**The record**, for toolchain, friction, FFI and correctness: the lines' learnings, decisions and units at origin/main, origin/pomar and origin/c3, Goose's share rebuilt from its deleted units in git history. Ecosystem is read from each project's own repository, docs and releases, dated.

**The exercise**, for how nice each is to work with: one small program of darg's shape (content, fixed step, a C call, tests, a change, planted faults), written in all three languages by three Sonnet coders, since Sonnet codes the lines. Each takes a different order (Goose, pomar, C3; pomar, C3, Goose; C3, Goose, pomar), so being first or last falls on every language once. Each keeps a diary as it goes and gives its own ranking before seeing another's. The lines' sources and learnings are closed to them.

The owner's own rating is a sheet beside the report, as the coders' taste is not the owner's.

## Alternatives considered
- Rating niceness from the lines' records alone: they note trouble and seldom pleasure, and each writer had one language to judge by.
- One coder per language: no one could compare, and a difference between coders would read as one between languages.

## Risks & open questions
- A model has read far more C than any of these, and C3 sits closest to C; the report says so beside any ranking.
- The exercise is small and cannot show what a language is like at darg's size; the record is what speaks to that.
- The host is shared, so wall times are indicative; user CPU is reported beside them.
- pomar and C3 were built after Goose and from its designs, so effort and speed are not scored.
