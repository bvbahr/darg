---
status: accepted
date: 2026-12-17
read_if:
  - a course loads past course_files::LOAD_BYTES
  - a course is refused as taking too much to load
  - you change the course format's limits, or the size of a document
  - you change what a generation's arena is made of
  - you change how the tuning source hands a document over
refs:
  - src/loader/course_files.pmr#LOAD_MOST
  - src/loader/course_files.pmr#bytes
  - src/loader/course_files.pmr#most_bytes
  - src/loader/tuning_source.pmr#within
  - src/drive/session.pmr#generation_bytes
  - src/drive/session.pmr#world_fits
  - src/assets/session_test.pmr
  - src/loader/course_files_test.pmr
---

# D-QCF22HR2Z5LSFFAQ The course load refuses at an estimate of its own, LOAD_MOST, and a generation's arena holds that and the part that passes it

## Context
course_files::LOAD_BYTES is what the shipped course takes, measured, and was the course's share in a generation's arena (session::generation_bytes) with nothing enforcing it. The course format does not bound what a course takes of the arena: 32 parts, each of a document of 64 KB, 2000 elements, 2000 markers and starts, materials and targets too, and a document's parse takes up to 128 bytes of arena for a byte (reader::READ_PER_BYTE). Backlog item B-OL3AAF6HXNKQNZLY asked what a course past it does and whether the load needs a limit of its own.

## Decision
The load has a limit of its own, an estimate: after each part it reads, the load takes the bytes that loading what it has read can take at most (course_files::bytes) and refuses naming course_files::LOAD_MOST (256 MB) and the part that took it past. A generation's arena keeps LOAD_MOST and the part the format lets take the load past it (course_files::most_bytes). The world's limit (session::WORLD_MOST) stays the refusal for a course the world cannot hold, and comes after.

The estimate charges what the load asks of the arena, not what a document says: each document the buffer of the most a document may be, whatever its length (the read asks for that many and keeps them); its text four parses and a read per byte; each record held several times with its id and key and the corners of its shape; what the assembly starts as. The one document an override rewrites, the surfaces, is charged as a document of the most bytes, and the tuning source refuses a document, merged or re-encoded, longer than a document may be (tuning_source::within), so the base, the override and the merged text are each held to the limit the estimate charges, and a start and `-print-tuning` are refused for the same parts however many spaces the file has.

## Why
No bound over the format's own limits could be shown that fits the arena as it was: the worst course by those limits asks about 2 GB of the estimate, against a course share of 4 MB, and a measured example of the largest course of elements is no guarantee, since a course of markers, of dense text or of many short documents is another shape. The estimate is conservative by what it assumes, three to thirty times what the loads measured took, and is held by tests to be above what loads take for the shapes tried, each term measured on the smallest case that takes it; it is the refusal that is the guarantee, and a legal course past it is refused with the limit named, and shortened or split by the modder, never a crash.

Refusing after a part, not before, leaves the one part that takes the load past: bounded by the format's limits, and held by a test to no more than LOAD_MOST, so a generation's course share is at most twice LOAD_MOST. The test shows only that the part the limits allow fits that, not that each limit matters to it: a part of twice the elements, or ten times the waypoints, still fits. The arena costs address space until it is used, as the world's cap does (D-OUFCTJOUZQIQNL2Z).

What was measured and is not a guarantee: a course of 4132 elements loads past LOAD_BYTES and builds at start and on a reload; 48132 elements took 47 MB against 205 MB estimated; with 32225 markers 55 MB against 245 MB; documents filled with records 7 MB against 227 MB; the most parts, each as short as one can be, 2.4 MB against 39 MB. A reload refused by either limit leaves the drive as it was, the world, its ticks, the car's poses and the bindings (assets/session_test).

## Consequences
The estimate is far above a load's use, so a legal course is refused on its text alone: about 505 KB of text in 16 documents, even all spaces, is past LOAD_MOST. Raising LOAD_MOST costs address space only; whether a legal course may be refused on its estimate, and at what total, is the owner's to decide, and LOAD_MOST stays as it is until then. The next rise of a format limit (more parts, longer documents, more records to a part) changes the estimate and may fail a test.
