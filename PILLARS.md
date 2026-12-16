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

Bad content is an error at load, and never a silent fallback: a fallback hides a mistake as a game that merely feels wrong, and agents copy the fallbacks they find. The loader names the offending key and refuses the whole file, and a test holds each refusal.

## Zero drift

A sentence that a code change can make false, without anyone touching it, will eventually be false, and readers act on it. So code owns what and how, kept true by types and tests, and prose holds the why. Prose cues code by path and symbol, and a superseded sentence is replaced, never amended.

The same goes for facts: a pin has one declaration, and what is fetched is verified against it. The C3 compiler is to be pinned by the checksum in `mise.lock`, the vendored bindings by the commit recorded with them (D-73CFM6YJXEGNM6FO), and the vehicle sources by digest in `toolchain/vehicle-sources.json`; a check that fails on a copy differing from its pin is required wherever a pin is copied.

## A maintainable design over short-term churn

Tech debt compounds, so the proper design now is cheaper than the shortcut and its interest. Where a trade-off is made, its reason is recorded in a decision (`.work/decisions/`), which `dp check` keeps well formed in the pre-commit hook (`.githooks/pre-commit`).

## Static analysis gates every commit

A defect found before a test or a player costs least. `mise-tasks/check` holds the checks every commit must pass, and `.githooks/pre-commit` blocks a commit that fails it; a pull request is blocked the same way by a CI job. The C3 toolchain must bring the rest: a typecheck of every entry point, a format check, and the pin checks above, each in `mise-tasks/check` and in the CI job.

Today `mise-tasks/check` lints the licences and tests the vehicle-sources fetch, and no CI job exists yet; the CI job comes with the C3 toolchain slice.

## Typed moddability: a mod states only what it changes

A mod that restates content to change part of it freezes the base as of its writing, so a later change to the base is lost without an error. Content is therefore typed and loaded whole, with every key known, so an override can later name only the keys it changes and clash loudly on the rest. No mod mechanism exists yet; typed partial overrides arrive with the drivable vehicle, on the content loader.
