---
status: accepted
date: 2026-12-16
read_if:
  - you add a pomar module or a tool that runs pomar
refs:
  - mise-tasks/check
  - mise-tasks/build
---

# D-K6JRDA3LGBACO3GY The pomar project folder is src/, apart from tools/ and content/

## Context
pomar's check, fmt, test and build take a project folder. darg also holds shell and Python tools, content documents and the work documents.

## Decision
The pomar project is src/: pomar's commands take src, and the repo-wide checks (reuse lint, the import check) cover the rest.

## Why
It keeps the pomar project apart from tools/ and content/, so pomar never reads a file that is not darg's program, and a later tool or document cannot become part of it by accident.

## Consequences
- Every tool passes src to pomar; a test resolves its imports from src.
