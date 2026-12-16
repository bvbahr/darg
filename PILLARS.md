---
read_if:
  - you are deciding whether a value belongs in content or in code
  - you add a check, a hook or a lint, or weigh a short-term fix against a lasting design
  - you write or review a doc, a comment or a pull request
  - you add a way for content to change content
---

<!--
SPDX-FileCopyrightText: Björn Roberg
SPDX-License-Identifier: EUPL-1.2
-->

# Pillars

darg adopts five of its siblings' pillars. Each states why and cues the file that holds it, so the rule cannot drift from what enforces it (D-VYHUNOROGJHUMLAJ).

## Content holds values, code holds mechanisms

A designer's number that sits in code is a number only a programmer can change, and an agent that finds one copies the habit. So tuning lives in validated JSON, loaded at start. A literal is fine only for an impossibility, a unit conversion or a mechanism limit, as a named constant.

Bad content is an error at load, and never a silent fallback: a fallback hides a mistake as a game that merely feels wrong, and agents copy the fallbacks they find. See `src/content/reader.pmr`, which names the offending key and refuses the whole file, and `src/content/tuning_test.pmr`, which holds each refusal.

## Zero drift

A sentence that a code change can make false, without anyone touching it, will eventually be false, and readers act on it. So code owns what and how, kept true by types and tests, and prose holds the why. Prose cues code by path and symbol, and a superseded sentence is replaced, never amended.

The same goes for facts: each pin is written once, in `toolchain/`, and every script, hook and workflow reads it from there. `.work/` is kept well formed by `dp check` in the hooks (`.githooks/pre-commit`).

## A maintainable design over short-term churn

Tech debt compounds, so the proper design now is cheaper than the shortcut and its interest. Where a trade-off is made, its reason is recorded in a decision (`.work/decisions/`).

## Static analysis gates every commit

A defect found before a test or a player costs least. `mise run check` type-checks with warnings denied, checks the formatting, lints the licences and checks that the simulation imports no device, window, renderer or clock (`mise run check-imports`). `.githooks/pre-commit` blocks on it for what is committed and `.githooks/pre-push` for every commit pushed, and `.github/workflows/pomar.yml` blocks a pull request.

## Typed moddability: a mod states only what it changes

A mod that restates content to change part of it freezes the base as of its writing, so a later change to the base is lost without an error. Content is therefore typed and loaded whole, with every key known, so an override can later name only the keys it changes and clash loudly on the rest. See `src/content/reader.pmr` and the documents' own modules, such as `src/content/tuning.pmr`. The mechanism is `-tuning-override PATH`: typed partial overrides laid on the documents through this loader (`src/loader/tuning_source.pmr`, `src/content/override.pmr`), refused by name and path when they clash.
