---
created: 2026-12-16
priority: '1'
---

# B-BHJBRNZXU6N4I4XP The setup's locked install fails on a host with global mise tools

## Why
README asks for `mise trust && mise install --locked` before any task, but under --locked mise also resolves the user's global tools (gh, npm, node on this host), which no project lock lists, so the first command of the setup fails on any host with global mise tools. The hooks already avoid it by checking with an empty global config.

## Done-when
- the documented first step succeeds on a host with global mise tools, and still refuses a project tool the lock does not check
- CI and the hooks unchanged in what they enforce

## Notes
TODO
