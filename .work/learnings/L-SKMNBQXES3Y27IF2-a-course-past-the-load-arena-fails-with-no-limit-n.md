---
date: 2026-12-17
read_if:
  - loading a course or a fixture into a fixed arena
  - a load error that says JSON does not fit in the allocator, or course is full
refs:
  - src/loader/course_files.pmr#LOAD_BYTES
  - src/loader/course_files.pmr#load_course
---

# L-SKMNBQXES3Y27IF2 A course past the load arena fails with no limit named unless the load's own limit refuses it first

## Observation
A course past the arena is refused as "json is not JSON: JSON does not fit in the allocator at byte 0", which names no limit. A fixture arena smaller than the course instead panics with "allocation of N bytes failed: course is full". The load's own limit now refuses such a course before either can happen. That ordering is not asserted by any test.

## Why it matters
Either message means a course reached the arena without the load limit refusing it first. Check that limit before reading the message as a JSON or memory fault. A fixture needs an arena of at least the load limit.
