# Milestone 1 (physics and vehicles): slice plan

Order: S1; then wave A (S2, S3 and W in parallel); then S4; then S5a, after which the line pauses (D-2KI4ZHH34JFLZM2U); if it resumes, S5b and S5c, then S6. Each slice ends with a PR, green CI, an astra review and a Goose learning for the evaluation.

## S1: toolchain, loop, checks and CI
- Pin Goose and resolve every package to a commit (gfx's `v5` tag included). Lock Ubuntu deps and configure flags. CI uses runner-writable paths.
- A fixed-step sim, a render loop interpolating between steps, and a visible primitive that sets the shared transform, render and camera contract.
- An input-command boundary: devices become commands, and the sim never reads a device.
- A CPU-only test entry point that never opens gfx or polls input, and runs with no display and no GPU.
- Blocking checks (`goose check` and `goose format --check`) in a pre-push hook, on the tip of what is pushed, and on every PR. PILLARS.md links each pillar to what enforces it.

## Wave A, after S1
- **S2, 4x4 assembly import:** pin the release's manifest and needed pack archives by digest, and fetch them into a cache, never into the repo. Load the vehicle from its placements, through a GLB reader limited to the exporter's subset, with malformed-input tests. Aggregate part masses into mass, centre and inertia (mirroring, no spare, wheels as their own bodies) and check against upstream's mass tool. Derive wheel radius. List each missing driving value as upstream or tuning. Then draw the assembled 4x4 in an orbit view, with a software-Vulkan (lavapipe) render smoke test in CI.
- **S3, proving ground:** course content in JSON, collidable and drawn, with a free camera and a scripted target. Run-up and braking space, slopes, bumps, kerbs, edges, grip patches and repeatable start points.
- **W, wheel-joint fixture:** a bounded box car on Box3D wheel joints, exercising joint frames, steering, braking, suspension travel, grip changes and a landing. The tests and findings are kept; the box car is not.

## S4: the drivable 4x4, first owner drive
- The assembled body from S2, with road wheels mapped by site in typed content (spare excluded) on wheel joints, plus a basic drivetrain.
- Input with gamepad deadzones and disconnect handling, keyboard steering assistance, and default bindings.
- Reset to a safe spawn that clears velocities and interpolation history. A toggleable overlay: speed, commands, wheel contact and travel, and active tuning.
- Tuning JSON with typed partial overrides, a reload key and explicit reload errors. A chase camera.
- A documented Linux build-and-run. Your feel notes come back on a dert sheet that records the build and tuning identity.
- W's scenarios (W0 to W12) run on the 4x4 with their pass conditions, and the box car fixture is removed: until then it is W's only regression guard.

## S5: the envelope, in three slices
- **S5a, road and surfaces:** acceleration, braking and cornering at road speed; progressive lean, grip and slide; grip patches.
- **S5b, rough ground and air:** slopes, bumps and kerbs, jumps and landings, rollover and recovery.
- **S5c, moving contact:** loose dynamic props, and a second 4x4 on scripted input to hit and be hit by.
- A wheel-joint failure is reproduced in a test before a superseding decision plans cast-based wheels.

## S6: sign-off and close
- Tune on the full route, with both inputs, until you sign off "weighty and forgiving".
- At milestone close, the owner decides on cornerstones. The Goose evaluation and go/no-go no longer wait for S6 (D-2KI4ZHH34JFLZM2U).

## Settled
- The box-car spike is in, as W: diagnostic only.
- Pre-push checks block from S1; the pillars decision, as revised by D-H53B5GCD4IJBTFJM, gates pushes and pull requests, not every commit.
- Assets are fetched by digest and never committed, so the public repo redistributes nothing under CC-BY-NC-SA.
