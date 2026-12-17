---
created: 2026-12-17
---

# B-BAZXHK3MFCVYBWE5 Decide what the suspension estimate does for a rolling wheel

## Why
On a rolling wheel the suspension estimate (k x + c rate + weight) misses part of the spring's force. Box3D's solve pass reads a speed the travel does not show (L-RMADK4UZQE2FMWVR). The error is +0.45 % at the shipped 240 Hz with 8 sub-steps, and +11 % at 60 Hz with 8. Anything that reads per-wheel load from the estimate inherits the error: the HUD, a load-sensitive tyre, a check.

## Done-when
- the estimate either states its limit (valid under about 2 % at 8 sub-steps at 240 Hz, 15 m/s, a 2 Hz body), with a check that fails past it, or reads the solve pass's speed (relative speed plus warm starts)

## Notes
The law reproducing each sub-step is in physics/wheel_contact_test.pmr (task spring-force, #109). It overlaps B-RQXNALUINBUGZYJY (whether the anchor lift costs traction), since both come from the lifted contact anchor.
