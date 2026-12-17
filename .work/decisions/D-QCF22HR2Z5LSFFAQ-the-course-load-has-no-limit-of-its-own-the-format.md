---
status: accepted
date: 2026-12-17
read_if:
  - a course loads past course_files::LOAD_BYTES
  - you consider a byte limit for the course load
  - you change the course format's limits
refs:
  - src/loader/course_files.pmr#LOAD_BYTES
  - src/drive/session.pmr#generation_bytes
  - src/drive/session.pmr#world_fits
  - src/assets/course_load_test.pmr
---

# D-QCF22HR2Z5LSFFAQ The course load has no limit of its own: the format bounds it and the world's limit refuses a course too large

## Context
course_files::LOAD_BYTES is the course's share in the size of a generation's arena (session::generation_bytes), measured on the shipped course and enforced nowhere: a course loads into the generation's own arena, so a modder's course past it takes room the generation has to spare. Backlog item B-OL3AAF6HXNKQNZLY asked what then fails and whether the load needs a limit of its own, refusing with the limit named, so a failed reload leaves the drive as it was.

## Decision
The course load gets no limit of its own. A course past LOAD_BYTES loads, at start and on a reload, and what refuses a course too large is the world's limit, session::WORLD_MOST, which names the bytes and itself and leaves a reload's drive untouched (assets/course_load_test).

## Why
A generation's arena is about 300 MB, nearly all of it the formula for the content documents' reads, and it is only address space until used; the course format bounds what a course can take of it: 32 parts of at most 64 KB and 2000 elements each. The most the format lets a course make, 24 parts past the shipped eight, 48000 elements, loads in about 50 MB, a sixth of the arena, and the test holds it to a quarter. So no course the loader reads can fill the arena, and a limit of its own would refuse courses that load well, below a bound the format already gives. Before the arena could fill, the world's limit refuses: a course of 2 more parts (4000 elements) loads past LOAD_BYTES and builds, while 24 more ask 22 MB of the world's 16 MB and are refused before anything is built, at start and on a reload alike, the live world and the car as they were.

The refusal that a bounded arena gives is not one to rely on: loaded in an arena of LOAD_BYTES, a course past it is refused as "json is not JSON: JSON does not fit in the allocator", naming a part and no limit. That arena is only a test's; the game never loads in one.

## Consequences
Revisit if the format's bounds grow (more parts, longer documents, more elements to a part) or the world cap rises past what a quarter-of-generation test holds: the quarter test fails first. LOAD_BYTES stays what the shipped course needs, measured, and says so.
