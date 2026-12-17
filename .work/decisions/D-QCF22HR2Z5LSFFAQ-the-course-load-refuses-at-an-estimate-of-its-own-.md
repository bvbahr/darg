---
status: accepted
date: 2026-12-17
read_if:
  - a course loads past course_files::LOAD_BYTES
  - a course is refused as taking too much to load
  - you change the course format's limits, or the size of a document
  - you change what a generation's arena is made of
refs:
  - src/loader/course_files.pmr#LOAD_MOST
  - src/loader/course_files.pmr#bytes
  - src/loader/course_files.pmr#most_bytes
  - src/drive/session.pmr#generation_bytes
  - src/drive/session.pmr#world_fits
  - src/assets/session_test.pmr
  - src/loader/course_files_test.pmr
---

# D-QCF22HR2Z5LSFFAQ The course load refuses at an estimate of its own, LOAD_MOST, and a generation's arena holds that and the part that passes it

## Context
course_files::LOAD_BYTES is what the shipped course takes, measured, and was the course's share in a generation's arena (session::generation_bytes) with nothing enforcing it. The course format does not bound what a course takes of the arena: 32 parts, each of a document of 64 KB, 2000 elements, 2000 markers and starts, materials and targets too, and a document's parse takes up to 128 bytes of arena for a byte (reader::READ_PER_BYTE). Backlog item B-OL3AAF6HXNKQNZLY asked what a course past it does and whether the load needs a limit of its own.

## Decision
The load has a limit of its own, an estimate: after each part it reads, the load takes the bytes that loading what it has read can take at most (course_files::bytes, derived from the document limit, the read's per-byte cost, the sizes of the records and how a growing array and an id's text are kept) and refuses naming course_files::LOAD_MOST (256 MB) and the part that took it past. A generation's arena keeps LOAD_MOST and the part the format lets take the load past it (course_files::most_bytes), so no course the loader reads takes more than the arena has. The world's limit (session::WORLD_MOST) stays the refusal for a course the world cannot hold, and comes after.

## Why
No bound over the format's own limits could be shown that fits the arena as it was: the worst course by those limits asks about 2 GB of the estimate (32 parts, each 64 KB of the densest text and every kind of record at its most), against a course share of 4 MB, and a measured example of the largest course of elements, 50 MB, is no guarantee, since a course of markers or of dense text is another shape. The estimate is conservative by what it assumes, two to thirty times what the loads measured took, and is held by tests to be above what loads take for the shapes the format allows most of; it is the refusal that is the guarantee, and a legal course past it is refused with the limit named, and shortened or split by the modder, never a crash.

Refusing after a part, not before, leaves the one part that takes the load past: bounded by the format's limits, and held to a budget of address space by a test (PART_ARENA_BUDGET), so that growing a limit of the format is a decision and fails it. The arena costs address space until it is used, as the world's cap does (D-OUFCTJOUZQIQNL2Z).

What was measured and is not a guarantee: a course of 4132 elements loads past LOAD_BYTES and builds at start and on a reload; 48132 elements and 48225 markers took 98 MB to load against the 240 MB estimated; documents filled with records took 7 MB against 191 MB. A reload refused by either limit leaves the drive as it was, the world, its ticks, the car's poses and the bindings (assets/session_test).

## Consequences
The estimate is far above a load's use, so a course of about 490 KB of text, which would load in a few MB, is refused; raising LOAD_MOST costs address space only and is the first move if a real course meets it. The next rise of a format limit (more parts, longer documents, more records to a part) changes the estimate and, past the budget, fails a test.
