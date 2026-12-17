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
course_files::LOAD_BYTES is what the shipped course takes, measured, and was the course's share in a generation's arena (session::generation_bytes) with nothing enforcing it. The course format does not bound what a course takes of the arena: 32 parts, each of a document of 64 KB, 2000 elements, 2000 markers and starts, materials and targets too, routes of 64 waypoints that the checks walk, and a document's parse takes up to 128 bytes of arena for a byte (reader::READ_PER_BYTE). Backlog item B-OL3AAF6HXNKQNZLY asked what a course past it does and whether the load needs a limit of its own.

## Decision
The load has a limit of its own, an estimate: after each part it reads, the load takes the bytes that loading what it has read can take at most (course_files::bytes) and refuses naming course_files::LOAD_MOST (1 GiB) and the part that took it past. A generation's arena keeps LOAD_MOST and the part the format lets take the load past it (course_files::most_bytes, which follows the length of the content folder's path). The world's limit (session::WORLD_MOST) stays the refusal for a course the world cannot hold, and comes after.

The estimate charges what the load asks of the arena, not what a document says: each document the buffer of the most a document may be, whatever its length (the read asks for that many and keeps them), and the paths it is read under, by the real length of the folder; its text four parses and a read per byte; each record held several times with its id and key, the corners of its shape and its copies; a material's place among the ids; what the assembly starts as; for each target, the legs, turns, corners and waypoint paths its route's checks make, as many as a route of the most waypoints, colliding and going back and forth, makes. The one document an override rewrites, the surfaces, is charged as a document of the most bytes, plus what the merge itself takes of the bytes of the two documents it is given (course_files::MERGE_BYTES). The tuning source hands a document over as it is in effect, the file's text without an override and the merged text with one, and refuses a merged document longer than a document may be (tuning_source::within), so a start and `-print-tuning` are accounted by one representation and refused for the same parts however many spaces, or escapes the encoder would write longer, the file has.

The limit is 1 GiB by the owner's call (sheet pomar-course-load, 2026-12-17): raise it, and do not tighten the estimate. It costs address space only, which a generation's arena reserves lazily; a large admitted course can take more real memory and more time to load.

## Why
No bound over the format's own limits could be shown that fits the arena as it was: the worst course by those limits asks about 2 GB of the estimate, against a course share of 4 MB, and a measured example of the largest course of elements is no guarantee, since a course of markers, of dense text or of many short documents is another shape. The estimate is conservative by what it assumes, several times what the loads measured took, and is held by tests to be above what loads take for the shapes tried; it is the refusal that is the guarantee, and a legal course past it is refused with the limit named, and shortened or split by the modder, never a crash.

Refusing after a part, not before, leaves the one part that takes the load past: bounded by the format's limits, and held by a test to no more than LOAD_MOST, so a generation's course share is at most twice LOAD_MOST. The test shows only that the part the limits allow fits that, not that each limit matters to it: a part of twice the elements, or ten times the waypoints, still fits. The arena costs address space until it is used, as the world's cap does (D-OUFCTJOUZQIQNL2Z).

At 1 GiB the estimate admits the sample courses tried here of 24 added parts of 2000 elements, of 2000 elements and markers, and of valid documents padded with spaces. What is refused is a sample of documents filled with every kind of record at once, repeated elements and markers besides: one measured refusal, at big22.json of 24 added parts, 1100227756 bytes of load at most against the 1073741824 allowed. What was measured and is not a guarantee: peak of estimate for 24 added parts of 2000 elements 47 MB of 252 MB; of elements and markers 98 MB of 391 MB; 5 parts of records 7 MB of 272 MB; 3 parts of dense colliding ping-pong routes 23 MB of 378 MB; valid parts padded with spaces 3 MB of 930 MB; 32 parts of little text 2.4 MB of 81 MB. A reload refused by either limit leaves the drive as it was, the world, its ticks, the car's poses and the bindings (assets/session_test).

## Consequences
A generation's course share is LOAD_MOST and a part that crosses, 1315380494 bytes for a folder named content; a generation is 1618946366 bytes of address space, two of them 3237892732, reserved lazily. The estimate is far above a load's use, so a legal course can be refused on its text and records alone; the owner chose to raise the limit, not to tighten the estimate. The merge of the override is bounded by the bytes it is given, whatever they hold: it refuses a repeated id of a base array it merges (so that each entry of the override is used once), walks with a trail of steps and writes a path once, on a refusal, so an override that no loader accepts (a key and an array each as long as a document) is refused without taking more than a legal one (content/override.pmr, course_files::MERGE_BYTES). A part's route counters are bounded from the waypoint text alone (Held.of_most_part). The next rise of a format limit (more parts, longer documents, more records to a part) changes the estimate and may fail a test.
