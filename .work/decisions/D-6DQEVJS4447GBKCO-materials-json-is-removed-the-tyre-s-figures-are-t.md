---
status: accepted
date: 2026-12-16
read_if:
  - you add a tuning document or override a tyre figure
refs:
  - src/content/materials.pmr#friction
  - src/loader/tuning_source.pmr#DOCUMENTS
---

# D-6DQEVJS4447GBKCO materials.json is removed: the tyre's figures are the vehicle's, and no override reaches them

## Context
DESIGN s3 left materials.json holding the tyre once its surfaces map moved to the course's materials.

## Decision
materials.json is removed outright. The tyre's grip is the typed vehicle's, so `-tuning-override` cannot reach it.

## Why
The tyre repeated the vehicle's figures (D-7RVAN5YMEFSG4HGJ): one source per figure (DESIGN s1). An override of a copy would change nothing driven.

## Consequences
A different tyre is a change of the skelly pin, not of an override.
