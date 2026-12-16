---
created: 2026-12-16
---

# B-V4QX3UYD6QWNHW2O c3fmt wraps calls it cannot fit one argument a line; a fix upstream or a fork would let the line limit return to 120

## Why
A shorter line limit is easier to read, and the format check now runs at 200 because c3fmt wraps badly, which everyone reading the code pays for.

## Done-when
- The line limit returns to 120 with no `// c3fmt off` needed for wrapping.

## Notes
c3fmt breaks every argument of a call it cannot fit onto its own line and lists arrays one value a line, so the format check runs with a line limit of 200 and two `// c3fmt off` places.
