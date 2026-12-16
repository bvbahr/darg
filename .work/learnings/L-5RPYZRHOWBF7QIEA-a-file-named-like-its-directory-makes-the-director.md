---
date: 2026-12-16
read_if:
  - you add a file to a source folder
refs:
  - src/drive/session.pmr
---

# L-5RPYZRHOWBF7QIEA A file named like its directory makes the directory a module

## Observation
src/drive/drive.pmr made drive/ a module and broke `import "drive/pilot"`; renamed to session.pmr.

## Why it matters
Name a folder's file for what it holds, not for the folder.
