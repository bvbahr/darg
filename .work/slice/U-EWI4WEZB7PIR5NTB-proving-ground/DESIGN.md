# Design

The C3 port of the Goose S3 and its three tasks (grid moire, dynamic props, ramp-toe seam). What the Goose line found
and settled (the format, the layout and its arithmetic, the seam experiment, the target's turn, the props' order and
reset) holds and is not repeated: this design says how it is built on this line, what it is built on, and in what
order. Sources, read where milestone PLAN.md's Sources say: the Goose DESIGN and STATE at `45bd338^` (the format is
its section 1, the layout its section 2), the tasks at `d49dd19^`, `0107d0a^` and `9da8a7b^`, the Goose tests at
`d4e4fb3` (src/tests/course_tests, course_world_tests, paving_tests, target_tests, free_camera_tests, look_tests,
prop_tests, sim_tests and src/render_check), and pomar's S3 at `fa31fcd^` with the records PLAN.md lists.

## Problem
The content is already here: the nine course parts (content/course), the free camera's and the grid's looks
(content/look.json), and the language-free fixtures (fixtures/course, lanes, paving, turns). Nothing reads the
course, no Box3D world exists in the simulation, and S1's stand-in is integrated by hand above a ground plane. S3
turns the content into a loaded course, a world it lives in, and a picture of both; and the world it builds is the
one S4 adds the 4x4 to, so its lifetime, its pose records and their interpolation are S3's to get right for S4.

## What this design rests on
| piece | from | S3's use |
|---|---|---|
| content reader, refusal, `MAX_EXACT_INTEGER` | S1, src/sim/content.c3 | every course key; messages gain a file and a JSON path |
| `pose::Pose`, `Pose.between` (slerp) | S1, src/sim/pose.c3 | one per moving body |
| `stepper::Stepper.alpha` | S1, src/loop/stepper.c3 | the draw's interpolation weight |
| the grid shader (D-QA3UJYZJ32ROJGN7) | S1, src/app/render.c3 | kept; S3 adds the checks that hold it |
| Box3D externs and mirrors, layout tests | B, src/physics | extended with the calls in "The binding" |
| the audited list of permitted Box3D functions (`physics` in toolchain/sim-boundary.json), read by both boundary checks; `world::create` (src/sim/world.c3), the only place a world is made, with the world settings and the product friction rule (D-G56RCNKVLOCELJNC); the shared game-step entry that replaces physics_step.c3's constants | W, first PR | every world S3 makes, in the game and in tests |
| meshes, linear colour, mirrored placements, blending, the sRGB framebuffer, `render-check` | S2, first PR | the course, targets and props drawn; S3's checks join `render-check` |

## Content and its loader
- **Three stages, as Goose had them.** Parse each part (pure), assemble the parts (ids unique across parts,
  references, `repeat` expanded, profiles resolved to hull points, placements within `MAX_EXTENT`), then build into
  a world (what only a world can check: a hull Box3D accepts with every authored point a vertex, and each start on
  level ground within 2 mm, its envelope clear). Stages 1 and 2 need neither B nor W, so they come first.
- **The simulation is handed text, never a way to fetch it.** The loader in src/sim reads course.json's text into
  its list of part names (pure), and loads from an in-memory collection of part name and text pairs. It calls
  nothing to obtain a part: a callback the app backed with files would let src/sim reach the filesystem through a
  path neither boundary check sees, and PILLARS.md forbids the reach, not only the import. The app reads
  course.json, asks the pure manifest reader for the names, reads those files beside it (src/app/files.c3) and passes
  the collection; a name the collection lacks is refused by the loader like any missing reference. The tests build
  the same collection from documents embedded by `$embed` (src/tests/fixtures.c3), so they read no file at run time.
  Nothing is found by listing a directory, so a stray file never changes the course.
- **Messages** are `course: <file>: <path>: <what>`, the path with the record's id once known; S1's reader gains the
  prefix and the path rather than the course wrapping it, so tuning and look keep one way of refusing.
- **Who owns the loaded course.** S1's documents are read into the temporary allocator inside a pool; a course
  outlives its load, so the loaded `Course` (cue: `darg::sim::course`) holds its records in storage it owns, and the
  parsed nodes stay temporary. The `Course` belongs to whoever loaded it (the app, or a test). A simulation built
  from it copies what it keeps (target paths, props' authored poses, the ids it names bodies by) and holds no
  reference, so the course may be freed once a simulation is built from it, and one course may seed several
  simulations. Limits are named constants with their reason (`MIN_ELEMENT_SIZE`, `MAX_EXTENT`, `MAX_ELEMENTS`,
  `MAX_MESH_MATERIALS` 255, the props' 256), checked before anything is allocated for them.
- **Props** are a part's optional array (D-YSJDWFH3TAOY6YOA): an element's record plus exactly one of `mass` or
  `density`; the other arrays stay required, so an empty array is how a part says "none".
- **The refusals** are the Goose course tests' and its props', one mutation of the fixture course per row of the
  format's rules table (Goose DESIGN section 1), each first shown to have applied (`fixtures::replaced`).
- **The mesh material limit stays 255.** D-PZVM2FTP3H7WUILL bounds a course at 255 materials and PLAN.md keeps the
  format's refusals and constants. Box3D's triangle index is a byte and would take 256, but a wider library limit
  does not change the content contract. Tests hold the boundary from both sides: a course of 255 materials loads
  and builds, with a ray finding the 255th on its triangle; one of 256 is refused at load by name.

## The binding: what S3 adds and who owns each call
Each call a slice first needs is bound by that slice, mirrored whole, held by B's layout test and used by a headless
test, with no C adapter unless a test shows the ABI needs one. Owners, one per extern:
| call | owner | S3's use |
|---|---|---|
| `b3DestroyHull`, `b3CreateHullShape`, `b3ComputeHullMass`, `b3MakeBoxHull`, `b3Body_SetTransform`, `b3Body_SetAwake`, `b3Body_IsAwake`, velocity setters, `b3Shape_SetFriction` | B (already bound) | used as they are |
| `b3CreateHull`; `b3Shape_GetHull` and the layout test of the hull's point offset | S3 PR 3 | hulls from authored points; the authored-point and drawn-corner checks. S2's PR 5 takes the accessor and its layout test from S3's PR 3 and depends on it for them |
| `b3CreateMesh`, `b3DestroyMesh`, `b3CreateMeshShape`, the mesh definition and data, the shape def's material list | S3 PR 3 | paved regions; teardown |
| `b3World_CastRay` with its result callback, `b3World_CastRayClosest`, `b3World_OverlapShape` with its callback and a sphere proxy, `b3DefaultQueryFilter` | S3 PR 3 | census, starts, drops, triangle probes, seam clearance |
| `b3Body_SetTargetTransform`, `b3Body_EnableSleep` | S3 PR 3 | targets |
| `b3Body_SetName`, `b3Body_GetName`, `b3Body_GetType`, `b3Shape_GetBody`, `b3Shape_GetMeshSurfaceMaterial` | S3 PR 3 | the read-backs the body assertions need: a body named by its record, of the right type, a hit's shape on the right body, and the material of the triangle hit (below) |
| `b3SetAllocator`, `b3GetByteCount` | S3 PR 3, test-only | the teardown test, in its own process |
| `b3MakeOffsetBoxHull`, `b3Body_GetShapeCount`, `b3Body_GetShapes`, `b3Shape_SetDensity` | S2 PR 5 | none |
| `b3Body_GetContactData`, `b3Body_GetContactCapacity` and the manifold types | S3 PR 4 (W's list did not have them yet) | the stand-in is on the ground when a touching contact of its body presses up; rays could miss a lip and meet a kerb's roof |
| `b3Joint_GetConstraintForce` | W | none |
- **A triangle's material is read through the hit, not the shape.** `b3Shape_GetSurfaceMaterial` answers a mesh's
  material zero whatever triangle was hit, so a probe would pass on the wrong material. A probe takes the material
  index from the ray result's `userMaterialId` (the build sets each material's user id to its index in the shape's list) and reads
  that index's friction back through `b3Shape_GetMeshSurfaceMaterial`, then compares both with the course record
  the triangle was paved from. The tests hit a triangle of a nonzero index, and on the 255-material course the
  triangle of the 255th.
- **Against W's audited list, whichever lands first.** If W's first PR is in when PR 3 starts, PR 3 adds each extern
  to the list in the commit that declares it (the source check refuses an unlisted declaration), the test-only pair
  where W's ruling on the binding's surface puts test-only calls, and its tests make worlds through `world::create`
  and step through W's shared entry. If PR 3 lands first, there is no constructor yet and B's step helper gives only
  a world definition, so PR 3's tests make their worlds as B's tests do now: `physics::create_world` on that
  definition with the friction rule installed, in src/tests only, a temporary test-only path. W's first PR then
  audits and lists every function the binding declares at that point, PR 3's among them, and migrates PR 3's tests
  to the constructor and the shared entry with B's. Either way no code outside src/tests calls
  `physics::create_world`, and after W's first PR none outside src/sim/world.c3 and W's listed binding tests.
- The ray and overlap callbacks are the line's second C-to-C3 callback after B's friction rule; they run on the
  caller's thread during the query and reach state only through the context pointer, which the slice's learning
  records as FFI evidence. A mistake in their signature shows only at run time, so each is tested with a known
  two-hit cast and a known two-shape overlap.

## Surface friction under the tyre rule
content/course/surfaces.json holds each surface as a factor of dry asphalt (D-G56RCNKVLOCELJNC). A shape's material
friction is the factor; the product with the other shape's friction is W's callback, installed by W's constructor.
S3's checks use a reference body of friction 1.0, so the effective grip they predict is the factor itself.
- **The shipped factors, not the fixtures' old ones.** fixtures/lanes/lanes.json and fixtures/course/ground.json
  carry Goose's coefficients (dry 0.9, wet 0.55, loose 0.4, ice 0.12, dirt 0.65, concrete 0.8). They stay as they
  are, language-free; the grip tests keep their geometry and replace each material's friction with the shipped
  factor read from content/course/surfaces.json (dry and asphalt_dry, wet and asphalt_wet, loose and loose_gravel,
  ice, dirt, concrete), each replacement shown to have applied and a fixture material with no shipped pair refused
  by the test. The same stopping check then runs on the shipped course's grip slabs, so the rule is held on the
  content that ships.
- **Recomputed beside unchanged thresholds:** the stopping distances, within 10 % of v^2 / (2 mu g); and which
  dropped cubes must hold or slide. Under the factors the shipped dirt ladder holds from g05 to g60 and puts g100 in
  the unasserted band (tan 45 = 1.0 against 1.25 x 0.839 = 1.049), so no shipped element asserts a slide. A
  fixture of its own (fixtures/slide), a dirt profile at 50 degrees under the shipped dirt factor 0.839 (tan 50 =
  1.19 over 1.049), keeps the slide branch asserted, as pomar's did; ground.json stays Goose's.

## The world: lifetime, poses, interpolation (S4's base)
- **One world per simulation.** `sim::create(tuning, course)` makes the world through `world::create` and builds the
  course into it (cue: `darg::sim::course_world`); no global state, so two simulations exist at once, and S4's reload
  builds and checks a new one whole before letting the running one go.
- **What the simulation owns.** The world, and every mesh data its shapes point at: Box3D copies a hull into the
  world but keeps a pointer to a mesh's data. Destroying the simulation destroys the world first and frees the mesh
  data after. A stage-3 refusal during the build tears down the half-built world the same way before the refusal is
  returned, so a failed build leaves nothing behind and the caller's course untouched.
- **Teardown order is tested, not assumed.** C3's safety checks cannot see a native free, and a destroy that merely
  succeeds proves no order.
  - The simulation makes and frees its meshes through one owner (cue: `course_world` mesh store) that keeps each
    mesh with the world it was made for. The store takes an optional observer, none in the game, told of each mesh
    with its world as it is created, so a build that is refused later has registered its meshes too.
  - Box3D's allocation callbacks are unsynchronized process globals and its byte count covers every allocation, so
    restoring them proves nothing for a test running beside it. The teardown test therefore runs in a process of its
    own: a target of its own (cue: `teardown-test`, src/tests/teardown), excluded from the `tests` target, run by
    its own mise task after the ordinary tests, in the check and in CI.
  - In that process it installs a recording allocator through `b3SetAllocator`, registers each mesh through the
    observer, and records at every free whether the freed block is a registered mesh and whether its world is still
    valid. It requires every registered mesh freed exactly once, each with its world already gone, and Box3D's byte
    count back at its value before the first build.
  - It runs a normal destroy, a build refused at stage 3 (a start off the ground, after the paving is built), and a
    replacement: a second simulation built and checked while the first is live, the first destroyed, the second
    stepped afterwards and destroyed last.
- **Bodies in a fixed order**: elements (a paved region one body, named by its first slab), targets, props
  (D-YSJDWFH3TAOY6YOA), then whatever S4 adds. Static bodies keep no pose; every moving body has a `pose::Pose`
  held beside its record, so the renderer reads poses and never the world.
- **A step**: set each target's transform for the step about to be taken, from its path at tick + 1; apply the
  command; step the world through W's shared entry; read each moving body's transform into its `Pose.advance`;
  count the tick. The pose is read after the step and not computed, so what is drawn is what collides.
- **Interpolation** is `Pose.between(alpha)`, position linear and rotation by the shorter arc, as S1 has it. It is
  tested on its own: a thrown, spinning prop drawn at alpha 0, 0.5 and 1 against the transforms read around the step,
  and the shorter arc kept when a body's quaternion changes sign between steps.
- **Queries see the course only.** Elements, targets and props get their own filter categories, and the course's
  own checks ask for the elements, so a target or a prop over a census point or a start is never ground (pomar
  D-7PMXWC7SC7EMXMQR).
- **The stand-in** moves into the world as a dynamic box at the tuning's start (`vehicle.start`), pushed and braked
  by the command as S1 pushes it, so it collides with the course; its tuning keeps the keys that still mean
  something to a body and loses the hand integration's. S4 replaces it.

## Scripted targets
A target's pose is `pose_at(path, tick, step_hz)`, a closed form of the step count (D-7AZD5LKLIELXLCGC): it cannot
drift and replays exactly from an empty command list. A collidable target stands at a waypoint and turns in place at
pi/8 a step, half Box3D's cap, so its kinematic body keeps up with its path (L-7LIDQMWPVVIQYZOF).
- **Accuracy is held against the path, not the record.** The recorded pose is read from the body, so comparing body
  and record would compare a value with itself. After each step the test evaluates `pose_at` at that tick on its own
  and asserts the body within 1 mm and 0.004 rad of it, through quarter and half turns; interpolation is tested
  apart (above).
- The Goose target tests' paths carry with their hand values recomputed at this line's step rate; the turns'
  timing at 240 Hz is a prediction, the pi/8 bound and the 1 mm and 0.004 rad bounds are not.
- If the owner adds non-contact targets (question 2), each kind keeps its own check: the collidable ones the pi/8
  turn and the accuracy bounds; the non-contact ones the motion the ruling gives them, and no contact with a cube
  placed on their path.

## Dynamic props
Built after the targets as dynamic bodies, with a mass turned into the density that gives it over the shape's
volume, so inertia comes from the shape. `Sim.reset_props` (src/sim/sim.c3) puts every prop at its authored pose, at zero velocity
and awake, and sets its recorded pose at rest there, so the reset's step is drawn from the authored pose at any
alpha. The reset is not a command: S4's input calls it (D-YSJDWFH3TAOY6YOA).

## The free camera and its command boundary
View state, never simulation state (D-7AZD5LKLIELXLCGC): `darg::view::free_camera` advances a camera by a
`free_camera::Command` over the frame's seconds, reading the course's starts and the targets' interpolated poses
and nothing of the world; `darg::input::free_camera_bindings` turns device readings into that command as S1's
bindings make `command::Command`. Its tuning is the look's `free_camera` section, already here. Both live on sides
the boundary list already forbids to src/sim (toolchain/sim-boundary.json: `darg::view`, `darg::input`), so the
existing checks hold the boundary with no new rule. The game opens in the free camera over the course; Tab switches
to the follow camera driving the stand-in, and only that view drives. Whether the view is well formed at the
look's pitch limit of 89 degrees is a test, as pomar's renderer refused a view near vertical.

## Paving, seams and joined toes
Pure geometry over the loaded course, with no world (cue: `darg::sim::paving`), so it is built and tested before
W lands. The designs carry as decided:
- each paved region, the level slabs that meet edge to edge at one height, is one closed mesh with shared seam
  vertices and per-triangle materials, its slabs' level face found in the world however the box is turned, slabs
  meeting only at a corner kept apart there (D-PZVM2FTP3H7WUILL);
- a profile standing flush against a region is joined into its mesh along the very chain of slab walls the join
  removes; any other contact is refused by name, and every region built is checked closed, so a case not yet found
  becomes a refusal and not a mesh that throws wheels (D-7RFQ2PGYNX7YMBXQ, L-45DFOMYVEHET7H7S);
- the paving tests' fixtures (fixtures/paving, lanes) and their mutations carry from Goose's paving_tests.

**The seam measurement is Goose's.** A 0.375 m sphere rolled at 14 m/s across every butt seam and joined toe of the
lanes fixture and the shipped course (J1's and J2's kickers among them) holds its clearance within 3 mm of the
clearance it settled to. Clearance is the distance from the sphere's centre to the nearest static surface: the
radius, bisected to 0.1 mm, of the largest ball there that overlaps no static shape, by `b3World_OverlapShape`
against the elements' category, which Box3D answers for meshes as for hulls. A vertical ray would not do: on a
slope the height over the surface below exceeds the normal distance (about 24 mm for a tangent sphere on J2's
face), which would change the gate rather than measure it, and at a toe the nearest surface is not the one below.

## Drawing
- **What collides is drawn** (D-LP6OOQFXMUU32H5P): each hull from the points that built it, each paved region from
  its paving triangles, markers as their boxes, targets and props as their shapes at their interpolated poses. The
  meshes go through S2's contract (one upload, a placement per draw, linear colour), so the course and the vehicle
  share one path; the course's static geometry is uploaded once in world space.
- **Depth.** S1 asks for a 24-bit depth buffer; at the course's home distance (about 340 m) with the near plane at
  0.25 m that resolves about 3 cm, coarser than the 2 cm between ground and paving and the 5 mm a marker sits above
  it (pomar met this, D-SJHHBJA67XCLKGHY). The drawing PR shows it by a render check of the two layers and a marker
  from the home pose, and records its own decision on the cure; pomar's logarithmic depth works on S2's default
  framebuffer and is the leading candidate. It touches the shared shader, so it goes through S2's contract, not
  around it.
- The look's `ground` plane and its smoke check go, as the course replaces them.

## Render checks
They join S2's `render-check` entry and its smoke (Mesa's software GL under Xvfb, frames never published,
D-P4AFTHHRZTOZCRY4): the far grid's mean and its squares' spread against 1 % (moire); the grid against the lines'
share counted at many points a pixel, within 0.006 of the linear range, on ground and on a wall lying in a grid
plane, each failing under the mutations the grid task names (nearest line only, a flat mean, no fade, full lines on
a face in a grid plane); the course drawn over the background; a thrown prop drawn at its half-step pose and not
its authored one. What the checks cannot judge is the owner's: pictures of the start, the jumps, the rough lanes,
the rollover rig and a moving target go to the owner on dert, and the owner's verdict is the evidence.

## Tests, Goose file to C3 file
| Goose at d4e4fb3 | here (src/tests) | world |
|---|---|---|
| course_tests | course_tests.c3: loads, reads back, every refusal, props' refusals, the 255 boundary | stage 3 rows only |
| paving_tests | paving_tests.c3: regions closed and covering their slabs, joins, refusals, the closure check | none |
| target_tests | target_tests.c3: once, loop, pingpong, periods, at most pi/8 a step | none |
| course_world_tests | course_world_tests.c3: bodies are records, drawn is collided, census, drops, grip, seams | yes |
| (none: the Goose line had no native mesh to free) | teardown/, its own target and process: mesh freed once, after its world | yes |
| prop_tests | prop_tests.c3: weight, rest, pushed, reset, reset asleep, drawn between steps | yes |
| sim_tests (targets, determinism) | sim_tests.c3, extended: target against its path, replay | yes |
| free_camera_tests | free_camera_tests.c3: flight, frame-rate independence, limits, starts, home, riding, bindings | none |
| look_tests | look_tests.c3 (S1's), the free camera's section and the ground's removal | none |
| render_check (grid, props) | S2's render-check entry | GL |
Every world test makes its world through `world::create` and steps through W's shared entry, so no test holds the
game's rate or sub-steps; Goose's 60 Hz step counts become seconds.

## Pull requests
Each with its tests, its STATE.md update and the C3 CI job green, after an independent review. The owner's rulings
(below) gate the PRs named; no PR starts on a question before its ruling.
1. **Course as content**: `darg::sim::course` stages 1 and 2, the manifest reader and the in-memory part
   collection, the app's file reading, the prefixed refusals in S1's reader, the course and props refusal tests,
   the 255 boundary, the target paths and their tests. Starts after rulings 1 (a start and markers of the shipped course)
   and 2 (a key of the format and the paths' motion).
2. **Paving** (after 1): regions, joins, the closure check, the paving tests.
3. **Box3D calls for the course** (B is merged, so it can start; with W's list if W is in, otherwise before it on
   the temporary test-only world path above): the externs S3 owns, their layout tests, and a headless use of each.
   S2's PR 5 depends on it for the hull accessor and its layout test.
4. **The world** (after W's first PR, and 1 to 3): `sim::create(tuning, course)` through `world::create`, the build
   with its stage-3 refusals, ownership and the teardown test, the body order, pose records, kinematic targets, the
   stand-in as a body, the world tests. S4 starts from this PR, so it goes first once W lands.
5. **Props in the world** (after 4): build, poses, `sim::reset_props`, the prop tests.
6. **Free camera** (after 1; no W, no S2): the camera, its bindings and their tests. Waits on question 4 (the home
   pose and whether a test holds its framing).
7. **Drawing** (after S2's first PR, 4, 5 and 6): the course, targets and props drawn, the game opening in the free
   camera with Tab to the stand-in, the depth decision, the render checks and the smoke, the pictures on dert.
   Waits on question 3 (the ground's pattern and its acceptance checks).
The slice's five-dimension learning closes it. Criteria a ruling changes are rewritten in STATE.md when it lands.

## Alternatives considered
- **The format reworked into pomar's record-kind table.** Lost: the content and fixtures here are Goose's format,
  carried by PLAN.md; a table would be a refactor with no content to show for it.
- **A part source the simulation calls.** Lost: backed by files, it is a filesystem reach from src/sim that no
  boundary check sees.
- **Paving drawn per slab** (pomar D-CISBI6PTOJZG6JC7). Lost: drawing the region's own triangles lets one test
  probe every drawn triangle against the collision mesh, which Goose's course_world_tests already do.
- **Seam clearance by a vertical ray.** Lost: it measures height, not distance, and so reads slope as bump.
- **Target timelines in whole steps** (pomar D-TRHYXLDEAX5T7C2W). Lost for now: Goose's closed form in f64 already
  cannot drift, and its tests' hand timings are the scenario carried; whole steps would move each by up to half a
  step. Reconsidered if a stage-boundary comparison needs a tolerance in practice.
- **A stand-in left outside the world** until S4. Lost: it would pass through the course it is shown driving on.
- **The world in the app, the simulation handed bodies.** Lost: the world is simulation state (D-F3G7J4PTL2L7V7IN);
  a replay or a test must reach it with no window.

## Divergences for the owner (D-5JO7DWGY6YPT64RZ)
The owner ruled all four on the sheet c3-s3-questions, each the first option, the one recommended, which each item
below marks. Each option states its cost.
1. **A wholly dry reference circle on the skid pad** (ruled a by the owner; gates PR 1; S5a's cornering runs). The Goose pad's circles at
   R 15, 30 and 45 about (160, 0) each cross the wet stripe or meet the ice patch.
   - a. Add pomar's dry circle, R 20 about (125, 0), its start `s5a_skidpad_dry_r20` and its ticks. Cost: a content
     edit to handling.json and one start, which the census and start checks cover; the shipped course then differs
     from Goose's, and tgt_orbit's path crosses the circle twice, on the square's west edge at (130, -19.4) and (130, 19.4).
   - b. Keep Goose's pad. Cost: none now; S5a's steady cornering has no circle with one surface under it, so its
     limit is read across surfaces or on a circle S5a lays then.
2. **Targets that do not collide** (ruled a by the owner; gates PR 1, the format and the paths, and PR 4). Two separate choices: whether a
   target can be made non-contact, and whether a non-contact target moves differently.
   Where tgt_orbit meets the skid pad: its centre runs a square of half-side 30 about the pad's centre (160, 0),
   between 30 m (mid-sides) and 30 x sqrt 2 = 42.43 m (corners) from it. Its path is tangent to the R 30 circle at
   the four mid-sides, so a car on R 30 meets it head on if their timing coincides. It never reaches R 45 or R 15
   by centre; at the corners it passes 2.57 m inside R 45, less than its own corner reach (about 2.5 m) plus a car's
   half-width, so a car on R 45 can be clipped there, a clearance risk rather than a crossing. The dry circle of
   question 1, if added, is crossed twice, at (130, -19.4) and (130, 19.4).
   - a. A `collides` key (default true); a non-contact target filters out every contact but moves exactly as a
     collidable one, turning in place at pi/8 a step; tgt_orbit made non-contact. Cost: one format key with its
     refusals and one filter; a car on R 30, near R 45's corners or on the dry circle passes through it.
   - b. Pomar's: the key, and a non-contact target set by transform each step whose heading snaps at waypoints;
     tgt_orbit made non-contact, as pomar's content has it. Collidable targets keep this line's pi/8 turn (pomar's
     90 degrees a second dwell is not part of this option). Cost: the key and filter of (a), plus a second way to
     move a body and a second accuracy check; non-contact paths no longer match Goose's in time.
   - c. Goose's: every target collidable, tgt_orbit included. Cost: none in code; S5a's runs on R 30 and the dry
     circle can be struck where the paths meet and on R 45 clipped at the corners, so S5a times its runs around the
     target or stops it.
3. **The ground's pattern** (ruled a by the owner; gates PR 7; changes success criterion 11 if the checker is chosen).
   - a. Keep the 1 m analytic grid already built (D-QA3UJYZJ32ROJGN7). Cost: none in code; S3 adds its retained
     checks (no moire within 1 %, pixel-by-pixel within 0.006).
   - b. Pomar's 10 m world-space checker instead. This is an acceptance change, not only a shader: the grid's
     retained render checks and D-QA3UJYZJ32ROJGN7 leave the criteria, replaced by checks the checker needs, and the
     milestone's carried S3 acceptance changes with them. Cost: a new shader path and new checks, and a decision
     that supersedes D-QA3UJYZJ32ROJGN7.
   - c. Both, the checker under the grid. Cost: both shaders' checks, and a picture the owner judges busier.
4. **The free camera's home pose** (ruled a by the owner; gates PR 6; touches course.json).
   - a. Pomar's (0, 400, -250) at pitch -60, held by a test that projects the base's corners inside the view. Cost: a
     content value and one test; the course seen from higher and flatter than on the Goose line.
   - b. Goose's (0, 120, -320) at pitch -25 as course.json has it. Cost: none now; the far end of the base is
     foreshortened and no test says what home must show.
Met and not put to the owner, as neither line's owner ruled them and both are mechanisms this design chooses with
its reasons above: the free camera's tuning in look.json (this line's D-7AZD5LKLIELXLCGC) against pomar's own
document and 85-degree limit (D-DCGGXVEOKAS2L347), target timelines, paving drawn per region, the seam's
measurement (pomar's owner ruled a lane baseline for a problem of pomar's own geometry; this line keeps Goose's
nearest-surface clearance after settling, which the gate was set on), and depth (above).

## Risks
- **W and S2 are in design.** PR 4 depends on W's constructor and shared entry, PR 7 on S2's contract. S3 rebases
  onto them rather than writing its own (PLAN.md, Risks), and its PRs 1, 2, 3 and 6 need neither.
- **Box3D at 240 Hz and 8 sub-steps.** The Goose seam, drop and grip figures were measured at 60 Hz; the thresholds
  hold, the figures are measured again, and a threshold the C3 build fails goes to the owner with the run, not to
  a new bound.
- **Depth precision** (Drawing) is a known failure of the current framebuffer at the course's scale until PR 7
  decides it.
- **The census, drop and seam tests' run time** at 240 Hz over about 150 elements is four times Goose's steps, and
  each seam sample bisects about twelve overlaps; it is measured, and the tests' world is shared across checks as
  Goose's was.
- **The recording allocator is global** to Box3D and unsynchronized, which is why the teardown test has a process
  of its own; a test that installs an allocator inside the ordinary run would be a defect to refuse in review.
