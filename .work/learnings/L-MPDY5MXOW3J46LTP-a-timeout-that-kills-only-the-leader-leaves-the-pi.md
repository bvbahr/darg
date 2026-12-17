---
date: 2026-12-17
read_if:
  - running a subprocess under a timeout
  - xvfb-run or a server child holds a pipe
refs:
  - mise-tasks/smoke#end_group
---

# L-MPDY5MXOW3J46LTP A timeout that kills only the leader leaves the pipe held by the group

## Observation
Killing only the leader on a timeout left Xvfb holding the output pipe, and the read after the kill blocked forever. xvfb-run can also exit, on its temp-dir cleanup failure, before it stops Xvfb, so a normal exit leaks the server too. A group id can be reused once the leader is reaped and every member is gone. Earlier smoke runs left 14 orphaned Xvfb servers on this host.

## Why it matters
A run that starts a server must own its whole process group: end the group after every exit, timed out or not, keep the leader unreaped until the group is gone, and bound every drain. It stops mattering only if the program no longer runs under a wrapper that forks a server.
