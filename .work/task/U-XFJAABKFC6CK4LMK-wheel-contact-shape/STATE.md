---
phase: execute
parent: U-OMJTIPX336RZR5EK
owner:
  - agent (Sonnet coder)
  - lead review
created: 2026-12-16
success_criteria:
  - 'a headless measurement loads a wheel on Box3D''s wheel joint (the 4x4''s road wheel radius 0.375 m and its share of the chassis mass, suspension as W''s fixture or the slice''s stated values) and rolls it over flat ground at the 4x4''s speeds, at 60, 120 and 240 Hz, for each candidate contact shape: the 32-side cylinder hull, a capsule along the axle, a sphere, and a rounded hull if the pin supports one'
  - it reports, per shape and rate, the chassis-point vertical excursion and the hub's contact loss (steps with no contact) over a fixed distance, as a table in the task's Evidence, reproducible by one named test command
  - the measurement is a test that asserts nothing it has not measured; the choice of shape is left to W and the owner, with the figures
---

# task/wheel-contact-shape

## Purpose
Measure what each candidate wheel contact shape does to a loaded, sprung wheel at the 4x4's speeds and step rates, so W and the owner choose the shape from figures (B-HZ26FXG2CLKK63SO).

## Scope
In: a headless one-corner measurement, the binding calls it needed (capsule shape, a body's contact data), the table.
Out: choosing the shape or the step rate; the seam, steering, drive and the four-wheel car (W, S4).

## Context & constraints
The wheel joint's axes, spring and warm-start facts are W's DESIGN (U-OMJTIPX336RZR5EK) and L-IC5C5BYVPS33XTCL; a shape call goes through the binding's mass replay (D-PQ5SAHZVM73KPKU7); the sim reaches the binding only through toolchain/sim-physics.txt (D-UNQS4ACRPKGABQ33).

### Origin
Promoted from backlog: B-HZ26FXG2CLKK63SO Vehicle wheel contact shape: test a smooth contact proxy against the loaded, constrained wheel before choosing a shape or step rate

### Why
Box3D's cylinder at the pin is a polygonal hull of at most 32 sides with no rounding. In S3's seam spike (PR #19) a 0.375 m drum strayed 121 mm at 60 Hz and 22 mm at 240 Hz over one flat box with no seam, so a faceted wheel may hop where no seam is. Astra judged it a separate vehicle risk: measure it on the real wheel joint (W) or the 4x4 (S2, S4).

### Done-when
<!-- Optional. Write one observable outcome per line, starting each with "- ". -->

### Notes
The test lives in physics/, beside the binding's proofs, so the sim's import boundary is untouched; only the binding's new calls joined toolchain/sim-physics.txt.


## Next
A Sonnet coder measures the candidate wheel contact shapes on a loaded wheel joint (PR into pomar, branch pomar-wheel-contact).

## Evidence
Reproduce (box3d.sh builds the library, then every test in physics/ runs; the second command runs the measurement alone and prints the rows):

    physics/box3d.sh test
    physics/box3d.sh build && tools/pomar test physics --run wheel_contact -v

`tools/pomar test src`: 533 passed. `physics/box3d.sh test`: 48 passed. `tools/check` clean. Two runs of the measurement printed identical tables.

**The rig** (physics/wheel_contact_test.pmr, one corner of the 4x4 per DESIGN.md of W): a chassis point of 1580.6 / 4 = 395.15 kg (no shape; turning, sideways motion locked) on a Box3D wheel joint to a 26.6 kg wheel (spin inertia 1.870, transverse 1.013), radius 0.375 m, width 0.1875 m, friction 0.775 on ground of 1.0 with the product mix, gravity 9.81, 4 sub-steps. Suspension as DESIGN's derivation, computed in the test: body frequency 2 Hz, damping ratio 0.7 on the joint's reduced mass (24.9 kg; joint hertz 7.96, joint damping ratio 2.79), anchor at the spring-free hub position, limits +-0.2 m about the 0.0621 m sag. The chassis point's forward speed is held at the roll's speed each step (a car's whole mass holds it), the wheel rolls free with no motor, so only the wheel moves the chassis vertically. Each run: 1 s settle (asserted: loaded contact, travel within 20 % of the sag), launch, 2 s run-up, then 100 m measured. Speeds 5, 15 and 30 m/s (a crawl, a track speed, a road speed), step rates 60, 120 and 240 Hz.

**Shapes**: the 32-side cylinder hull (`create_cylinder`, Box3D's maximum), a capsule along the axle (centres +-w/2, radius 0.375: a swept sphere, so a round section with a line contact), a sphere of radius 0.375. A rounded hull is not available at the pin: `b3HullData` has an inner radius only, `b3ShapeDef` no radius, and the shape types are capsule, compound, height field, hull, mesh and sphere (physics/box3d/include/box3d/types.h), so a cylinder cannot be rounded.

**Columns**: chassis point swing and hub swing are vertical peak to peak over the 100 m. A step has no loaded contact when no manifold point of any contact of the wheel was pushed on by the sub-steps (`totalNormalImpulse` is 0 for every point): a contact that is only near (speculative) does not count. Spin / (v/R) is the wheel's mean spin over the speed it rolls at (1 is no slip).

| contact shape | step Hz | speed m/s | chassis point swing mm | hub swing mm | steps with no loaded contact | spin / (v/R) |
|---|---|---|---|---|---|---|
| cylinder hull, 32 sides | 60 | 5 | 3.460 | 9.152 | 0 of 1203 | 1.005 |
| cylinder hull, 32 sides | 60 | 15 | 8.072 | 19.552 | 0 of 401 | 1.000 |
| cylinder hull, 32 sides | 60 | 30 | 34.632 | 30.002 | 0 of 202 | 0.990 |
| cylinder hull, 32 sides | 120 | 5 | 0.916 | 2.318 | 0 of 2403 | 1.001 |
| cylinder hull, 32 sides | 120 | 15 | 2.008 | 6.455 | 254 of 800 | 0.991 |
| cylinder hull, 32 sides | 120 | 30 | 0.749 | 11.789 | 100 of 401 | 0.993 |
| cylinder hull, 32 sides | 240 | 5 | 0.210 | 1.852 | 0 of 4803 | 1.002 |
| cylinder hull, 32 sides | 240 | 15 | 0.419 | 2.378 | 488 of 1600 | 0.997 |
| cylinder hull, 32 sides | 240 | 30 | 2.134 | 6.983 | 479 of 800 | 0.993 |
| capsule along the axle | 60 | 5 | 0.000 | 0.000 | 0 of 1199 | 1.007 |
| capsule along the axle | 60 | 15 | 0.000 | 0.000 | 0 of 400 | 1.034 |
| capsule along the axle | 60 | 30 | 0.049 | 0.022 | 0 of 200 | 1.074 |
| capsule along the axle | 120 | 5 | 0.000 | 0.000 | 0 of 2401 | 1.002 |
| capsule along the axle | 120 | 15 | 0.000 | 0.000 | 0 of 800 | 1.011 |
| capsule along the axle | 120 | 30 | 0.006 | 0.002 | 0 of 400 | 1.031 |
| capsule along the axle | 240 | 5 | 0.002 | 0.000 | 0 of 4799 | 1.001 |
| capsule along the axle | 240 | 15 | 0.003 | 0.000 | 0 of 1600 | 1.004 |
| capsule along the axle | 240 | 30 | 0.006 | 0.003 | 0 of 800 | 1.008 |
| sphere | 60 | 5 | 0.005 | 0.007 | 0 of 1199 | 1.007 |
| sphere | 60 | 15 | 0.009 | 0.010 | 0 of 400 | 1.034 |
| sphere | 60 | 30 | 0.243 | 0.145 | 0 of 200 | 1.086 |
| sphere | 120 | 5 | 0.003 | 0.006 | 0 of 2401 | 1.002 |
| sphere | 120 | 15 | 0.038 | 0.024 | 0 of 800 | 1.013 |
| sphere | 120 | 30 | 0.005 | 0.009 | 0 of 400 | 1.031 |
| sphere | 240 | 5 | 0.003 | 0.004 | 0 of 4799 | 1.002 |
| sphere | 240 | 15 | 0.001 | 0.004 | 0 of 1600 | 1.004 |
| sphere | 240 | 30 | 0.028 | 0.022 | 0 of 800 | 1.009 |

**Reading**:
- Sphere and capsule: chassis swing at most 0.243 mm (sphere, 60 Hz, 30 m/s) and 0.049 mm (capsule), every step loaded. Nothing to choose between them on flat ground at these figures.
- 32-side hull at 60 Hz: chassis swing 3.5, 8.1 and 34.6 mm at 5, 15 and 30 m/s, and the contact is loaded at every step; the hub's own swing (9.2, 19.6, 30.0 mm) is the facets plus the spring's answer to them, and at 30 m/s the chassis swings more than the hub, so the chassis is driven near its own resonance rather than filtered.
- 32-side hull at 120 and 240 Hz: chassis swing 0.2 to 2.1 mm (30 m/s at 240 Hz is the largest, 2.1 mm), but at 15 and 30 m/s a quarter to three fifths of the steps have no loaded contact (254 of 800, 100 of 401, 488 of 1600, 479 of 800). A step is about one facet of travel there (a facet is 73.6 mm; 15 m/s is 204 facets/s), so the wheel is skipping between facets and the swing alone hides it. At 5 m/s the hull's swing is its geometry: the 240 Hz hub swing 1.852 mm is R (1 - cos(pi / 32)) = 1.8 mm.
- Going 60 to 240 Hz the hull's hub swing at 30 m/s falls from 30.0 to 7.0 mm, the same direction as S3's drum (121 mm to 22 mm, an unsprung drum, another speed); the hull is not flat at 60 Hz at any of the three speeds.
- Round shapes at 60 Hz roll with the spin ahead of the road by up to 9 % at 30 m/s (1.074, 1.086), W's W2 note; at 240 Hz it is within 1 %.

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->
- [ ] decision: for W and the owner, the road wheel's contact shape: the figures favour a round one (sphere or capsule: at most 0.25 mm of chassis swing and every step loaded at 60, 120 and 240 Hz and up to 30 m/s) over the 32-side hull, which swings the chassis 35 mm at 30 m/s and 60 Hz and skips facets at 120 and 240 Hz; W's DESIGN already takes the sphere from the Goose run (W10), and this measures the same on pomar's rig; the hull would need a higher step rate and still skips
- [ ] decision: for W and the owner, whether to keep the step rate at 60 Hz: with a round wheel nothing in this table asks for more; with the hull 120 and 240 Hz cut the swing but not the lost steps
- [ ] learning: a faceted wheel's chassis swing under-reports hopping: at 120 and 240 Hz the 32-side hull swings the chassis under 2.2 mm while a quarter to three fifths of its steps at 15 and 30 m/s have no loaded contact
- [ ] learning: Box3D at the pin has no rounded hull (a hull carries no radius); a capsule or sphere is the only smooth contact
- [ ] learning: a manifold point's `totalNormalImpulse` counts each sub-step's push twice (solve and relax; Box3D halves it for a force), and a touching contact can be only speculative: "the wheel bears" means a point with a total above 0
- [ ] backlog: the capsule against the sphere where they differ: a steered, leaning or loaded-sideways wheel and kerbs and seams (a sphere has a point contact, a capsule a line), which flat ground cannot show
- [ ] backlog: repeat the measurement with the wheel driven by its spin motor at the 4x4's torques instead of a held chassis speed, to see the 60 Hz spin lead (up to 9 %) act on the chassis

## Log
- 2026-12-16 initialized
- 2026-12-16 phase initialize → execute
- 2026-12-16 bound the capsule shape and body contact data; measured 3 shapes x 3 rates x 3 speeds; table in Evidence
