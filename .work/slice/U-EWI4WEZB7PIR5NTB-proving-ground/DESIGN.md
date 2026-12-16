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
| Box3D externs and mirrors, layout tests, `physics_step` | B, src/physics, src/tests/physics_step.c3 | extended with the calls below |
| the import boundary for `darg::physics`; one world constructor with the world settings and the product friction rule (D-G56RCNKVLOCELJNC) | W, first PR | every world S3 makes, in the game and in tests |
| meshes, linear colour, mirrored placements, blending, the sRGB framebuffer, `render-check` | S2, first PR | the course, targets and props drawn; S3's checks join `render-check` |

## Content and its loader
- **Why three stages, as Goose had them.** Parse each part (pure), assemble the parts (ids unique across parts,
  references, `repeat` expanded, profiles resolved to hull points, placements within `MAX_EXTENT`), then build into
  a world (what only a world can check: a hull Box3D accepts with every authored point a vertex, and each start on
  level ground within 2 mm, its envelope clear). Stages 1 and 2 need neither B nor W, so they come first.
- **No file on the simulation's side.** `content::Reader` takes text; the course's parts come through a part source,
  a name in and its text or "cannot read" out. The app backs it with the files beside course.json (src/app/files.c3);
  the tests back it with documents embedded by `$embed` (src/tests/fixtures.c3), so the tests still read no file at
  run time. Nothing is found by listing a directory, so a stray file never changes the course.
- **Messages** are `course: <file>: <path>: <what>`, the path with the record's id once known; S1's reader gains the
  prefix and the path rather than the course wrapping it, so tuning and look keep one way of refusing.
- **Owned storage.** S1's documents are read into the temporary allocator inside a pool; a course outlives its
  load, so the loaded `Course` (cue: `darg::sim::course`) holds its records in storage it owns and frees, and the
  parsed nodes stay temporary. Its limits are named constants with their reason (`MIN_ELEMENT_SIZE`, `MAX_EXTENT`,
  `MAX_ELEMENTS`, the props' 256), checked before anything is allocated for them.
- **Props** are a part's optional array (D-YSJDWFH3TAOY6YOA): an element's record plus exactly one of `mass` or
  `density`; the other arrays stay required, so an empty array is how a part says "none".
- **The refusals** are the Goose course tests' and its props', one mutation of the fixture course per row of the
  format's rules table (Goose DESIGN section 1), each first shown to have applied (`fixtures::replaced`).

## The layout's calls through B
The binding gains what S3 first calls, in src/physics, each struct mirrored whole and held by B's layout test, with
no C adapter unless a test shows the ABI needs one: `b3CreateHull` and `b3DestroyHull` with the hull's points read
back (the authored-point check); `b3CreateMesh`, its definition and data, `b3CreateMeshShape`, and the shape def's
material list (per-triangle materials); `b3World_CastRay` with a collecting callback, `b3World_CastRayClosest`,
`b3World_OverlapShape` with a shape proxy and a query filter (census, start checks, drops, probes, seam clearance);
kinematic bodies with `b3Body_SetTargetTransform`, `b3Body_SetTransform` and sleep control; `b3Body_SetName`;
`b3Shape_GetBody`. Why here and not left to B: B's scope names "the slice that first calls them" as their owner,
and adding them with S3's first caller keeps each extern tested by a use.
- The ray and overlap callbacks are the line's second C-to-C3 callback after B's friction rule; they run on the
  caller's thread during the query and reach state only through the context pointer, which the slice's learning
  records as FFI evidence.
- A mesh's triangles name their material in a byte, so a region takes at most 256; every course material goes on
  every region's shape, so the course is refused at load past Box3D's own limit, recomputed through B and not
  copied from goose_physics' 255.

## Surface friction under the tyre rule
content/course/surfaces.json already holds each surface as a factor of dry asphalt (D-G56RCNKVLOCELJNC). A shape's
material friction is the factor; the product with the other shape's friction is W's callback, installed by W's
constructor, so a world made any other way does not exist to be wrong. S3's checks use a reference body of
friction 1.0, so the effective grip they predict is the factor itself. Recomputed beside unchanged thresholds:
- the stopping distances on the lanes fixture's slabs, within 10 % of v^2 / (2 mu g);
- which dropped cubes must hold or slide. Under the factors the dirt ladder holds from g05 to g60 and puts g100 in
  the band left unasserted (tan 45 = 1.0 against 1.25 x 0.839), so no shipped element asserts a slide; the fixture
  course gains one profile steep enough to slide (pomar did the same, 50 degrees), so the slide branch is still
  exercised.

## The world: lifetime, poses, interpolation (S4's base)
- **One world per simulation.** `sim::create(tuning, course)` makes the world through W's constructor and builds the
  course into it; destroying the simulation destroys the world and only then frees the mesh data its shapes point
  at (Box3D keeps a pointer to the mesh data but copies a hull). No global state, so two simulations exist at once:
  S4's reload builds and checks a new one whole before letting the running one go.
- **Bodies in a fixed order**: elements (a paved region one body, named by its first slab), targets, props
  (D-YSJDWFH3TAOY6YOA), then whatever S4 adds. Static bodies keep no pose; every moving body has a `pose::Pose`
  held beside its record, so the renderer reads poses and never the world.
- **A step**: set each target's transform for the step about to be taken, from its path at tick + 1; apply the
  command; step the world with W's settings; read each moving body's transform into its `Pose.advance`; count the
  tick. The pose is read after the step and not computed, so what is drawn is what collides.
- **Interpolation** is `Pose.between(alpha)`, position linear and rotation by the shorter arc, as S1 has it; S3 adds
  a test that the arc is the shorter one when a body's quaternion changes sign between steps, since a spinning
  prop is where that first happens.
- **Queries see the course only.** Elements, targets and props get their own filter categories, and the course's
  own checks ask for the elements, so a target or a prop over a census point or a start is never ground (pomar
  D-7PMXWC7SC7EMXMQR).
- **The stand-in** moves into the world as a dynamic box at the tuning's start (`vehicle.start`), pushed and braked
  by the command as S1 pushes it, so it collides with the course; its tuning keeps the keys that still mean
  something to a body and loses the hand integration's. S4 replaces it.

## Scripted targets
A target's pose is `pose_at(path, tick, step_hz)`, a closed form of the step count (D-7AZD5LKLIELXLCGC): it cannot
drift and replays exactly from an empty command list. It stands at a waypoint and turns in place at pi/8 a step,
half Box3D's cap, so its kinematic body keeps up with the pose it is drawn at (L-7LIDQMWPVVIQYZOF). The Goose
target tests' paths carry with their hand values recomputed at this line's step rate; the turns' timing at 240 Hz is
a prediction, the pi/8 bound and the 1 mm and 0.004 rad bounds are not.

## Dynamic props
Built after the targets as dynamic bodies, with a mass turned into the density that gives it over the shape's
volume, so inertia comes from the shape. `sim::reset_props` puts every prop at its authored pose, at zero velocity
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
The seam test measures a 0.375 m sphere's clearance at 14 m/s across every butt seam and joined toe, after settling,
against 3 mm. Clearance is the sphere's height over the top element below it, by a ray against the elements'
category; Goose grew a ball by overlaps only because its wrapper's closest-point query skipped meshes.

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
its authored one. Pictures of the start, the jumps, the rough lanes, the rollover rig and a moving target go to the
owner on dert, judged by eye.

## Tests, Goose file to C3 file
| Goose at d4e4fb3 | here (src/tests) | world |
|---|---|---|
| course_tests | course_tests.c3: loads, reads back, every refusal, props' refusals, the mesh-material limit | stage 3 rows only |
| paving_tests | paving_tests.c3: regions closed and covering their slabs, joins, refusals, the closure check | none |
| target_tests | target_tests.c3: once, loop, pingpong, periods, at most pi/8 a step | none |
| course_world_tests | course_world_tests.c3: bodies are records, drawn is collided, census, drops, grip, seams | yes |
| prop_tests | prop_tests.c3: weight, rest, pushed, reset, reset asleep, drawn between steps | yes |
| sim_tests (targets, determinism) | sim_tests.c3, extended | yes |
| free_camera_tests | free_camera_tests.c3: flight, frame-rate independence, limits, starts, home, riding, bindings | none |
| look_tests | look_tests.c3 (S1's), the free camera's section and the ground's removal | none |
| render_check (grid, props) | S2's render-check entry | GL |
Every world test steps through the shared step helper at the game's rate, so no test assumes a rate; Goose's 60 Hz
step counts become seconds.

## Pull requests
Each with its tests, its STATE.md update and the C3 CI job green, after an independent review.
1. **Course as content** (starts now): `darg::sim::course` stages 1 and 2, the part source on both sides, the
   prefixed refusals in S1's reader, the course and props refusal tests, the target paths and their tests. Waits on
   the owner's ruling on non-contact targets (question 2), which decides a key of the format.
2. **Paving** (starts now, after 1): regions, joins, the closure check, the paving tests.
3. **Box3D calls for the course** (after B merges; not on W): the externs and mirrors above, their layout tests, and
   a headless use of each through B's step helper.
4. **The world** (after W's first PR, and 1 to 3): `sim::create(tuning, course)` through W's constructor, the build
   with its stage-3 refusals, the body order, pose records, kinematic targets, the stand-in as a body, the world
   tests. S4 starts from this PR, so it goes first once W lands.
5. **Props in the world** (after 4): build, poses, `sim::reset_props`, the prop tests.
6. **Free camera** (maths and bindings start after 1; no W, no S2): the camera, its bindings and their tests.
7. **Drawing** (after S2's first PR, 4, 5 and 6): the course, targets and props drawn, the game opening in the free
   camera with Tab to the stand-in, the depth decision, the render checks and the smoke, the pictures on dert.
   Waits on the owner's ruling on the ground's pattern (question 3).
The slice's five-dimension learning closes it.

## Alternatives considered
- **The format reworked into pomar's record-kind table.** Lost: the content and fixtures here are Goose's format,
  carried by PLAN.md; a table would be a refactor with no content to show for it.
- **Paving drawn per slab** (pomar D-CISBI6PTOJZG6JC7). Lost: drawing the region's own triangles lets one test
  probe every drawn triangle against the collision mesh, which Goose's course_world_tests already do.
- **Target timelines in whole steps** (pomar D-TRHYXLDEAX5T7C2W). Lost for now: Goose's closed form in f64 already
  cannot drift, and its tests' hand timings are the scenario carried; whole steps would move each by up to half a
  step. Reconsidered if a stage-boundary comparison needs a tolerance in practice.
- **A stand-in left outside the world** until S4. Lost: it would pass through the course it is shown driving on.
- **The world in the app, the simulation handed bodies.** Lost: the world is simulation state (D-F3G7J4PTL2L7V7IN);
  a replay or a test must reach it with no window.

## Divergences for the owner (D-5JO7DWGY6YPT64RZ)
None is decided here. Each shapes the pull request named.
1. **A wholly dry reference circle on the skid pad.** Goose: the skid pad's circles about (160, 0) at R 15, 30 and
   45, every one crossing the wet stripe; no wholly dry circle. Pomar: adds a dry reference circle, R 20 about
   (125, 0), with its start `s5a_skidpad_dry_r20` and its ticks, so steady cornering has a dry baseline. Cost here:
   a content edit to handling.json and one start; the census and start checks cover it unchanged. Shapes PR 1's
   shipped course and S5a's cornering runs. Recommendation: take pomar's, since S5a's cornering limit needs a
   circle with one surface under it and the Goose pad has none.
2. **Targets that do not collide.** Goose: every target is a collidable kinematic body that turns in place at
   waypoints; `tgt_orbit` crosses the skid pad's circles and can hit a car on them. Pomar: a `collides` key; a
   non-contact target filters out every contact, is set by transform and snaps its heading at waypoints, and
   `tgt_orbit` is non-contact because it crosses the dry circle. Cost here: one format key with its refusals, a
   filter and a second way to move a body. Shapes PR 1 (the format) and PR 4. Recommendation: take pomar's if
   question 1 is taken, as a target crossing a reference circle should not be able to spoil it; otherwise Goose's.
3. **The ground's pattern.** Goose (and S1 here): a 1 m grid, box-filtered analytically, lines a width on the
   surface (D-QA3UJYZJ32ROJGN7). Pomar: a 10 m world-space checker, the owner's ruling on that line. Cost here: S1's
   grid is built and S3 only adds its checks; a checker is a new shader path and new render checks, and the grid's
   checks would go. Shapes PR 7. Recommendation: keep the grid, already built and shown free of moire on the Goose
   line, and let the owner's screenshots on dert judge it.
4. **The free camera's home pose.** Goose (and course.json here): (0, 120, -320), pitch -25, the course in view at a
   low angle. Pomar: (0, 400, -250), pitch -60, framing the whole base and its wall, held by a test that projects the
   base's corners inside the view. Cost here: a content value and one test. Shapes PR 6 and 7. Recommendation:
   pomar's, as a test then holds what "the whole course in view" means.
Met and not put to the owner, as neither line's owner ruled them and both are mechanisms this design chooses with
its reasons above: the free camera's tuning in look.json (this line's D-7AZD5LKLIELXLCGC) against pomar's own
document and 85-degree limit (D-DCGGXVEOKAS2L347), target timelines, paving drawn per region, the seam's baseline
(pomar's owner ruled a lane baseline its own measurement needed; Goose's clearance after settling does not meet
that problem), and depth (above).

## Risks
- **W and S2 are in design.** PR 4 depends on W's constructor's shape and PR 7 on S2's contract; neither is fixed
  yet. S3 rebases onto them rather than writing its own (PLAN.md, Risks), and its PRs 1, 2, 3 and 6 need neither.
- **Box3D at 240 Hz and 8 sub-steps.** The Goose seam, drop and grip figures were measured at 60 Hz; the thresholds
  hold, the figures are measured again, and a threshold the C3 build fails goes to the owner with the run, not to
  a new bound.
- **Depth precision** (Drawing) is a known failure of the current framebuffer at the course's scale until PR 7
  decides it.
- **The census and drop tests' run time** at 240 Hz over about 150 elements is four times Goose's steps; it is
  measured, and the tests' world is shared across checks as Goose's was.
- **Mesh data lifetime.** Freeing mesh data before its world is a use after free Box3D does not catch; the world's
  destroy order is tested by running under the C3 build's safety checks and by creating and destroying worlds in
  a loop.
- **The collecting ray callback** is the second C-to-C3 callback: a mistake in its signature shows only at run
  time, so its layout and a known two-hit cast are tested with the externs.
