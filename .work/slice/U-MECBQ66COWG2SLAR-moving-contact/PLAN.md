# Plan

Start after S5a (U-YBIF2NZT4IYC7AO6) has merged to main, or rebase onto it first. Step 1 touches every `s.car` and tuning, which S5a also edits. car.goose is not changed by any step. Each step is one commit, or a few, with the suite green. Bounds and their sources are in DESIGN.md's Gates.

## Steps
- [ ] **1. Vehicles in sim.** `sim::Vehicle`, `vehicles: Vehicle[..MAX_VEHICLES]`, `sim::player`. `create` takes start indices, player first, and builds vehicles before the course bodies. `step(s, cmds)` takes one command per vehicle and aborts on a mismatch. Any reset resets every vehicle and prop. Move every caller (darg, view, overlay, render_check, tests) to `sim::player(s)` and `[cmd]`. *Done when* the suite is green with no bound changed (S1), and new sim tests show S2 (only the throttled vehicle moves) and S3 (a reset restores both vehicles and the props) on a two-vehicle world.
- [ ] **2. Contact identity.** `sim::owner(s, body)` returns Vehicle, Element, Target or Prop with its index. *Done when* a test names every body of a two-vehicle course world correctly, wheels included.
- [ ] **3. Collision categories and the bullet chassis.** A sim-level module (e.g. `vehicle_contact.goose`, called after `car::create`) sets the chassis to a bullet. It gives the detail boxes DETAIL (meets WORLD), the wheels WHEEL (meets WORLD, HULL, WHEEL), and adds the massless 40-vertex contact hull from the chassis box corners (HULL, meets HULL and WHEEL). Course shapes and the tests' ground and obstacles carry WORLD. *Done when* the suite is green, and a test shows the detail boxes of two cars never collide, the hull never meets the ground, and the hull meets the other car's hull.
- [ ] **4. Prop gates.** A new test file with the 18 prop runs and gates P1 to P7. Classes and materials come from the course content. Measure P7 first: if the springs' stored energy shows as a rise, bound it by ½ k x² over the rig's travel, as DESIGN says. *Done when* every gate passes, and the cost per step in contact is reported with `harness::measure`.
- [ ] **5. Car-pair gates.** A new test file with the eleven pair scenarios and gates C1 to C7. Make the second car with the sim's own vehicle path (step 1), not a test-only builder, so the test covers what ships. *Done when* every gate passes. C7 follows the owner's answer on side rollover; with no answer yet, use the recommended one.
- [ ] **6. Rival content and the looped script.** `script::looped_command_at`, which refuses an empty script. A tuning key `rivals` that is checked: each start names a course start, each script reads and validates, and there are at most MAX_VEHICLES − 1. Shipped `"rivals": []`. The new start `s5c_yard_rival`, `content/scripts/yard_rival.json` and the override `content/yard.tuning.json`. *Done when* tests show the loop wraps, a bad rival entry is refused, and Y1: 60 loops stay inside the prop yard less 3 m and away from the props.
- [ ] **7. Drive the rival.** `darg` builds the rival commands per step from a counter that each reset zeroes, and passes all the commands to `sim::step`. *Done when* a test of the step-to-frame mapping passes, and a scripted two-vehicle run of N steps ends with the same poses twice (same commands, same world).
- [ ] **8. View, overlay, camera.** Upload the library once and add parts per vehicle. Tint the rival with `look.json` `rival_tint`. The camera stays on the player. Add the overlay's rival line. *Done when* render_check passes, and a screenshot of the yard override with the rival in view is on a dert sheet for the owner.
- [ ] **9. Owner's look.** The windowed build with `--tuning-override content/yard.tuning.json`: the player drives among the props and the rival. Record the owner's verdict in Evidence.

The car-pair scenarios and the prop grid are worth keeping. They become steps 4 and 5. The throwaway measurement code used for the design is not in the tree. Its numbers are in DESIGN.md.

## Children
None. The steps are this slice's tasks.

## Verification
- Props pushed with gated exchange, finite, no tunnelling, at the game's step: step 4 (P1 to P7).
- A second 4x4 on scripted input through the same command boundary, reset together: steps 1, 6 and 7 (S2, S3, Y1, and the step-to-frame test).
- Car-to-car head-on, side, rear and glancing, gated for finiteness, momentum, penetration and recovery: step 5 (C1 to C7).
- The player drives among the props and the rival in the windowed build: steps 8 and 9 (screenshot, then the owner's look).
