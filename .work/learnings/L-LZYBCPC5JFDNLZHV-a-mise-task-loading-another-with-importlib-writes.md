---
date: 2026-12-17
read_if:
  - writing a Python mise-task that imports another
refs:
  - mise-tasks/check-test
---

# L-LZYBCPC5JFDNLZHV A mise-task loading another with importlib writes a __pycache__ into the tree unless bytecode writing is off first

## Why it matters
Python caches the compiled module beside its source. A `__pycache__` under `mise-tasks/` then becomes a file of the tree: reuse and the input-keyed check (D-I5EIYVYX2Q25OC55) see it, and a test run can change the very inputs it hashes. Turning off bytecode writing before the import keeps the tree as it was.
