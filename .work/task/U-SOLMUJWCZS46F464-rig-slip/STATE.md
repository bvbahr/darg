---
phase: finalize
parent: U-OTZ33ADLNWQZB23E
owner:
  - claude
created: 2026-12-17
success_criteria:
  - the driven rig reads the motor spin torque (wheel_joint_get_spin_torque) and the contact tangent impulse, and the slip is attributed with figures
---

# task/rig-slip

## Purpose
The driven rig's steady slip at coarse steps is attributed, with figures, to the solver or to a resistance

## Scope
In: the driven wheel rig of physics/wheel_contact_test.pmr reads the spin motor's torque and the ground's tangent push, and the slip is attributed at three step rates and in variations of the solver and the tyre.
Out: a change to the world's step, sub-steps or contact tuning (a choice for the vehicle's setup); the vehicle reading speed from the chassis (L-DSLMLRZCCNFZGPGM).

## Context & constraints
The binding already carries `wheel_joint_get_spin_torque` and the manifold's `friction_impulse`; nothing was added to it. A manifold's friction impulse is the last sub-step's (L-AVTHOATPZEICXE2S), so the push is read from the corner's momentum change over the step, which sums the sub-steps (L-F272W4QSGCMJO3ZU).

### Origin
Promoted from backlog: B-B66EAIHJPDJRIXTY Read the spin torque and tangent impulse in the driven wheel rig to explain its steady slip

### Why
The driven rig shows a steady slip at coarse steps (the chassis up to 8 % short of the speed the spin means); whether it is the solver or a resistance is unknown, and it decides whether a finer step or a tyre setting removes it.

### Done-when
- the driven rig reads the motor spin torque (wheel_joint_get_spin_torque) and the contact tangent impulse, and the slip is attributed with figures

### Notes
TODO


## Next
<!-- The cursor of the unit being worked: what is about to happen, and for a held unit the reason first.
     Rewrite it freely. A unit with open children keeps none: its present is its children. -->

## Evidence
<!-- Proof against success_criteria: test runs, commits, measurements. -->
- Attribution (sphere, driven, means over the 100 m window; the drive cap is 490 N m, a push of 1307 N): the ground's mean push along the road (from the corner's momentum, summed over the sub-steps) and the torque the motor must have given for the wheel's spin to change as it did against the ground's torque (`implied`, independent of the joint's read) are nil at every rate and speed (|implied| <= 4.1 N m, |push| <= 11.9 N, sphere and capsule; the test accepts under 1 % of the drive, 4.9 N m and 13 N), so no resistance holds the slip. The joint's own read (last sub-step's) is in the table as `torque` and is nil too, but it is not what shows the motor idle. The spin leads the road by the wheel's radius over the contact's lever below the hub, to 0.005: 60 Hz 30 m/s lever 345.715 mm gives 8.47 % against 8.54 % measured. The lever the contact's anchors give is the radius less half the hub's sink into the ground (58.569 mm there: 375 - 29.285 = 345.715), asserted to 1 mm. Sink and slip at 60/120/240 Hz, four sub-steps: 5 m/s 5.159/1.785/1.225 mm, 0.69/0.25/0.11 %; 15 m/s 23.422/9.391/2.915 mm, 3.23/1.27/0.39 %; 30 m/s 58.569/21.234/6.996 mm, 8.54/2.91/0.94 %. The held rows (wheel free, chassis held) show the same spin lead, so the motor is not the cause. The capsule agrees (30 m/s: 7.34/2.88/0.77 %).
- Settings at 60 Hz (sphere, slip at 15 and 30 m/s): 8 and 16 sub-steps alone 3.24 and 3.22 %, 6.91 and 6.42 %; 8 sub-steps with the stiffest contact Box3D takes (60 Hz) 2.30 and 4.14 %; 16 with 120 Hz 1.81 and 2.98 %; push-out speed x10 and tyre friction x2 change nothing (3.23 and 8.54 %). At equal solver passes per second (240): 60 Hz x 4 sub-steps 3.23 and 8.54 %, 120 Hz x 2 0.69 and 2.71 %, 240 Hz x 1 0.26 and 0.69 %. So at equal solver passes a finer step wins (asserted relationally: each finer matched row slips less and sinks less); more sub-steps alone barely help, a stiffer contact with them helps some (60 Hz x 16 with 120 Hz 2.98 % at 30 m/s, better than 60 Hz x 16 alone at 6.42 %); of the tyre only twice the friction was tried, and it changes nothing. The default contact hertz (30) is already Box3D's cap (0.125 over the sub-step) at 60 Hz x 4.
- The shipped world (content/world_settings.json: 240 Hz x 8 sub-steps; the rig's baseline is 4 sub-steps), sphere: slip 0.11, 0.44, 1.11 % at 5, 15, 30 m/s, sink 1.257, 3.276, 8.256 mm (240 Hz x 4: 0.11, 0.39, 0.94 %). At 30 m/s it is not under 1 %.
- Instrument: the wheel's spin balance (the motor's torque impulse as the joint reads it less the ground's torque on the wheel, the push at the lever below the hub plus the load at the lever ahead, equals the spin gained) closes to 0.002 % at one sub-step (240 Hz 15 m/s: 2436.86 given, 2362.09 + 74.80 taken; 60 Hz 2300.06 against 2225.27 + 74.80), not at four or more: the joint's torque read is the last sub-step's, and the balance is off by 4 to 13 % over the gather (60 Hz 5 m/s 879.79 against 782.69 + 24.93). The window's idle motor is therefore shown by `implied`, which uses only the spin's change and the contact's torque. The cylinder hull's motor reading differs (mean joint torque 5 to 308 N m, implied 153 to 249 N m, push near nil) and its attribution is deferred, its rows recorded not judged. Tests: test_wheel_contact_driven_slip_{shipped_sphere,rates_{sphere,capsule,cylinder_hull},settings_sphere}.
- astra review: round 1 ready after 6 fixes (78e84a5); round 2 all resolved, ready after two record fixes (drivetrain reads spin; rig, not vehicle), made by the lead
- merged as #86 in batch #85+#86; the integration PR #90 ran full CI green on pomar e5f81e3 plus both heads (run 49966237973); merged pomar equals the tested tree outside .work

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->
- [x] learning → L-DLDEIM7MAO5ODURB: a driven round wheel's steady slip is the contact's geometry, not a force: the ground's push and the motor's implied torque are nil while the spin leads the road by the wheel's radius over the contact's lever (the radius less half the hub's sink), and the sink falls with the step rate (30 m/s: 58.6, 21.2, 7.0 mm at 60, 120, 240 Hz), barely with the sub-steps alone, not with the push-out speed or twice the tyre's friction (refs: physics/wheel_contact_test.pmr#attribute_settings)
- [x] learning → L-EZFAR6PEO62KH4QC: at equal solver passes per second a finer step beats more sub-steps for a rolling wheel: 240 Hz x 1, 120 Hz x 2 and 60 Hz x 4 slip 0.69, 2.71 and 8.54 % at 30 m/s (refs: physics/wheel_contact_test.pmr#matched)
- [x] learning → L-EZFAR6PEO62KH4QC (the hertz cap) and L-LUF3R5PPTPT5MJT3 (the torque read): Box3D holds the soft contact's hertz under 0.125 over the sub-step, so the default 30 Hz is the cap at 60 Hz x 4 and stiffer contact needs more sub-steps first; the joint's spin torque read closes the wheel's spin balance at one sub-step only (refs: physics/wheel_contact_test.pmr#Setting)
- [x] backlog → B-6Z2TM5YORVPQKZOX: the cylinder hull's driven rows spend 5 to 308 N m of joint-read motor torque (153 to 249 N m implied) with a nil push, where the round wheels' read nil: not attributed
- [x] dropped by the lead (tolerated: the car's road speed comes from the chassis; the spin feeds the drivetrain's shaft speed, which picks the gear and reads the motor's torque curve (src/sim/car.pmr#drive), and the overlay's tachometer; spin is the right input to both, as a gearbox turns with its wheels, so the lead's effect is a shift up to about 1.1 % sooner in road speed at 30 m/s; the rig does not show that is negligible in the vehicle, which is a matter of how the shifts feel, judged on the vehicle and not here; L-DLDEIM7MAO5ODURB carries the figures): the shipped world (240 Hz x 8 sub-steps) still slips 0.11, 0.44, 1.11 % at 5, 15, 30 m/s (sphere, measured by test_wheel_contact_driven_slip_shipped_sphere): whether the vehicle should read speed from the chassis or from the spin, or tolerate that, is a choice for the lead and the owner; the coarse rig's 0.7, 3.2, 8.5 % at 60 Hz x 4 is not the vehicle's
- [x] dropped (the rule is already in every brief; the lead repeats it in follow-ups): a heredoc python edit slipped in against the no-code-edit rule once; Edit calls are cheap enough for every change

## Log
- 2026-12-17 initialized
- 2026-12-17 phase initialize → execute
- 2026-12-17 attributed: nil torque and push, slip is the contact lever (sink); the step rate removes it
- 2026-12-17 phase execute → finalize
