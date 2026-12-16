---
date: 2026-12-16
read_if:
  - you write C3 or judge its development friction
  - you write the evaluation of C3
refs:
  - c3c:README.md
---

# L-Z4QH5H2XNEHIAUN7 C3 0.8.7's syntax refusals cost one edit each, as its messages name the problem at the right column

## Observation
Writing the spike, c3c 0.8.7 refused multi-line string literals without backticks, the removed float.sizeof, and multiple declarations with initialisers in one statement (both `float a = x, b = y;` and a const pair); each message named the problem at the right column, so each cost one edit.

## Why it matters
Development-friction evidence for the evaluation: C3's differences from C bite a C-trained writer, but cheaply.
