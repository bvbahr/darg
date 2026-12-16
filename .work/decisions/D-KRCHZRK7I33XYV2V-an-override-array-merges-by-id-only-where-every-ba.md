---
status: accepted
date: 2026-12-16
read_if:
  - you merge or override content arrays
  - you add an array of objects to a tuning document
refs:
  - src/content/override.pmr#merge_array
  - src/content/override.pmr#is_keyed
---

# D-KRCHZRK7I33XYV2V An override array merges by id only where every base entry has a string id, and an entry without one is refused

## Context
A partial tuning document (`-tuning-override`, reload) is merged over the base; arrays of objects such as materials and axles are matched by `id`.

## Decision
An array merges by id only where the base array is non-empty and every entry is an object with a string `id`; any other array is replaced whole. In an array merged by id, an override entry without an id (or not an object) is refused, and an id that is not a string is refused at its own path.

## Why
A forgotten id would otherwise read as "replace the array" and silently wipe the base's entries; the person tuning one material never means that. An empty base array has nothing to match against, so replacing it is the only reading.

## Consequences
An override that means to replace a keyed array whole cannot; it must name each entry. No document needs that today.
