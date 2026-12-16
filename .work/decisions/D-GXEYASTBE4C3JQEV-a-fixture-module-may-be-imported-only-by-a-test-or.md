---
status: accepted
date: 2026-12-16
read_if:
  - you share test setup between two test files
  - you change the import check (tools/check-imports.py)
refs:
  - tools/check-imports.py#fixture_verdict
---

# D-GXEYASTBE4C3JQEV A *_fixture module may be imported only by a _test or _fixture file

## Context
Names are package-wide and a test file cannot be imported, so shared test setup needs a module of its own, and only sim may import the Box3D binding. Such a module is then reachable by shipped code unless something stops it.

## Decision
The import check refuses a non-test importer of a *_fixture module; a fixture belongs to the module pomar loads it with, so one inside a production folder module is that module's.

## Why
A fixture builds what a test needs and nothing the shipped program may reach; a convention would not survive a hurried edit.

## Consequences
- mise run test-check-imports keeps a fixture for each way round, including the folder-module case.
