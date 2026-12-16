---
date: 2026-12-16
read_if:
  - you bind a C callback that takes a context pointer in pomar
  - you collect query results through a Box3D callback
refs:
  - src/sim/queries.pmr
  - physics/box3d.pmr
---

# L-S7IEORB26JTANVJB pomar passes a C callback its context through an unsafe fn and a byte pointer, and the callback may write a fixed array of the struct

## Observation
A C callback with a context pointer works through an unsafe function pointer whose context is a mutable byte pointer cast from a pointer to a struct, with no adapter, and the callback may write into a fixed array of that struct. Box3D's collecting ray cast and overlap query run on this.

## Why it matters
It extends L-7PLFZZXXJPJN5KR3, which covers a plain function as a callback: the context-carrying callbacks need no C shim either, so the binding stays free of C adapters (pomar's side of the FFI dimension).
