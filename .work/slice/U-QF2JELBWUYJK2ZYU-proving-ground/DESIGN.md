# Design

Design only, no Goose code (S1 has not merged). Figures come from arithmetic checked in a throwaway script under
`/home/agent2/.cache/claude-tmp/claude-1003/s/206269748298/scratchpad/` (the ASCII plan) and by hand (the rest); the
sources are named where a number comes from another unit. S1 is read from its working tree (branch
`worktree-agent-a35b36418a8fba053`, uncommitted at the time of writing: `src/tuning.goose`, `src/sim.goose`,
`src/command.goose`, `src/tests/*`), so every statement about S1 is an assumption (section "Assumed from S1").

## Problem
D-DD5YX23AM4W3IDTS: milestone 1 drives on a hand-built, bounded course near the origin, built from static boxes and
hulls, so every handling test can rebuild it exactly. The course has to serve three later consumers with different
needs: S5a (road speeds, braking, cornering, grip patches), S5b (slopes, bumps, kerbs, drops, jumps, landings,
rollovers) and S5c (moving contact: loose props, a second 4x4), and W (the wheel-joint fixture, which wants a landing
and a grip change). It must be content (D-VYHUNOROGJHUMLAJ: values in JSON, bad content an error at load, typed so a
mod can later state only what it changes) and it must be inspectable with no vehicle (a free camera, a scripted
target).

## Approach
- The course is JSON: a root file that lists part files; each part holds the same five arrays (materials, elements,
  markers, starts, targets). Parts exist so S5a, S5b and S5c each add to their own file and never conflict.
- An element is a static body with one box or hull shape. One more shape kind, `profile`, is sugar that resolves to a
  hull at load: a convex polygon in the (z, y) plane extruded across x. It exists because a slope or a kerb is the
  thing the owner reads and edits as "rise and run", not as eight 3-D points.
- Drawn geometry is the collision geometry: the drawing builder reads the same points that built the shape. There is
  no second description to drift.
- The loader is three stages: parse and check each part (pure, no physics); assemble the parts (ids, references);
  build into a physics world (hulls, then the checks that need the world: starts rest on ground and are clear).
- The free camera is view state outside the simulation with its own command struct. A scripted target is inside the
  simulation as a kinematic body whose pose is a pure function of the step count, so it needs no input at all.
- Everything is metres, kilograms, seconds and, in content, degrees. Course frame: +y up, +z along the main straight,
  +x to the left of a vehicle heading +z. This is S2's vehicle frame (glTF: +z forward, +y up); a start's `yaw_deg`
  turns a vehicle about +y so its heading is (sin yaw, 0, cos yaw): yaw 0 heads +z, yaw 90 heads +x.

## 1. Content format

### Files
```
content/course/course.json      root: format, name, envelope, camera, parts
content/course/surfaces.json    part: the materials, and every flat surface (slabs, lanes, pads)
content/course/road.json        part: straight, braking lanes, markers, S5a starts, the pace target
content/course/handling.json    part: skid pad (wet stripe, ice patch), S5a starts, the orbit target
content/course/jumps.json       part: J1 table-top, J2 big air, landing, S5b starts
content/course/rough.json       part: kerb ladder, humps, washboards, rubble, causeway, ledges, S5b starts
content/course/grades.json      part: grade ladder, cross slopes, S5b starts
content/course/rollover.json    part: ice lane with trip rails, S5b starts
content/course/arena.json       part: S5c yard and arena, S5c starts, the crossing target
```
`course.json` lists its parts in `parts`, in load order. A part may also add to anything another part defined
(an element may use a material from `surfaces.json`), because references resolve after all parts are read.
Nothing is found by directory listing: a part that is not named is not loaded, and a named part that is absent is an
error, so a stray file never changes the course.

### Root (`course.json`), every key required
| key | type | rule |
|---|---|---|
| `format` | integer | must be 1; any other value is refused, never migrated |
| `name` | string | 1 to 40 bytes |
| `envelope` | object `{min, max}` | two `float3`, `min < max` on every axis; the space the largest vehicle needs above its start, in the vehicle's frame (origin on the ground between the axles; 4x4: z -2.544 to 2.094, x +-1.056, to y 1.844, S2). Value `min [-1.1, 0.05, -2.6]`, `max [1.1, 2.0, 2.2]` |
| `camera` | object `{position, yaw_deg, pitch_deg}` | the free camera's first pose: `[0, 120, -320]`, yaw 0, pitch -25 (the whole course in view) |
| `parts` | string array | 1 to 32 file names, unique, each `^[a-z][a-z0-9_]*\.json$`, resolved next to `course.json` |

### Part, every key required (an empty array is the way to say "none")
`{ "materials": [...], "elements": [...], "markers": [...], "starts": [...], "targets": [...] }`

**material** `{ id, friction, restitution, rolling_resistance, color }`
| key | rule |
|---|---|
| `id` | id (below) |
| `friction` | 0 to 2: the Coulomb coefficient against a tyre of friction 1.0 (see Risks, friction combining) |
| `restitution` | 0 to 1 |
| `rolling_resistance` | 0 to 1, passed to Box3D's `SurfaceMaterial`; 0 everywhere until W says what it does for a wheel |
| `color` | `float3`, each 0 to 1, linear; what the course is drawn in |

**shape** (used by elements, markers and targets)
| kind | other keys | rule |
|---|---|---|
| `box` | `half_extents` float3 | each > 0 |
| `hull` | `points` array of 4 to 128 `float3` | local coordinates; every point must be a vertex of the hull (see rules) |
| `profile` | `width` number, `points` array of 3 to 32 `[z, y]` pairs | convex, counter-clockwise seen with +z to the right and +y up; extruded x = -width/2 to +width/2; resolved to a hull of 2n points |

**element** `{ id, material, shape, position, rotation_deg?, repeat? }`: a static, collidable, drawn body.
`rotation_deg` is `[pitch, yaw, roll]` about x, y, z; the rotation is roll first, then pitch, then yaw (q = Ry(yaw)
Rx(pitch) Rz(roll)); absent means no rotation, and is the one optional key besides `repeat`, whose absence means one
instance. `repeat` is `{ count, step }`: `count` 2 to 200, `step` a non-zero `float3`; instance i (1-based) sits at
`position + (i-1) step` and has id `<id>_<i, two digits>`. Local geometry stays near the body's origin: `position`
is where the element is, `shape` is relative to it, so a hull far out on the course still has small coordinates.

**marker** `{ id, color, shape (box only), position, rotation_deg?, repeat? }`: drawn only, never collides: lines,
distance ticks, radii. A marker's top sits 0.005 m above the surface it marks so it does not z-fight; this is a
value in the content, not a rule.

**start** `{ id, note, position, yaw_deg, speed }`: where a vehicle is placed. `position` is the vehicle frame's
origin on the ground, so its `y` is the surface height; `speed` is the initial speed along the heading in m/s (0
for a standing start; a fly-by start exists so a test does not depend on the drivetrain reaching road speed).
`note`: 1 to 80 bytes, why this start exists. Ids carry the consuming slice as a prefix (`s5a_`, `s5b_`, `s5c_`) by
convention only.

**target** `{ id, material, shape, mode, waypoints }`: a scripted kinematic body. `mode` is `once` (stops at the
last waypoint), `loop` (last waypoint back to the first) or `pingpong`. `waypoints` is 2 to 64 of `{ position, speed }`:
the target travels from each waypoint to the next at that waypoint's `speed` (m/s, > 0, at most 60). Its heading
follows the segment it is on. At a waypoint it stands and turns at pi/8 (a sixteenth of a revolution) per step:
Box3D caps a body's rotation at pi/4 per step, and a target turning faster is left behind the pose it is drawn at
(astra's review of PR 8). The initial pose is the first waypoint.

**id**: `^[a-z][a-z0-9_]{0,39}$`. Unique across elements, markers and targets together (they are all bodies or draw
items named in errors and overlays); materials and starts each have their own namespace.

### Example (a kerb 0.19 m high, half the wheel radius, in `rough.json`)
```json
{ "id": "kerb_h19", "material": "concrete",
  "shape": { "kind": "box", "half_extents": [6.0, 0.345, 3.0] },
  "position": [-42.0, -0.155, -137.0] }
```
The box spans y -0.5 to 0.19: a kerb is a block whose top is its named height and whose body is buried, so nothing
about it is thin (see rules).

### Validation rules and messages
Every failure refuses the whole course with one message, `course: <file>: <path>: <what>`. `<path>` is the JSON path
with the record's id once known (`elements[17] "kerb_h19"`), because the Goose tree parser keeps no line numbers.
This is S1's pattern (`tuning: <key> <what>`) with a file and an index added.

| class | rule | message (the substring a test pins) |
|---|---|---|
| file | unreadable part or root | `course: cannot read <file>` |
| syntax | not JSON, or root not an object | `course: <file>: json: ...` / `: must be an object` |
| keys | a key the schema does not name | `<path>.<key> is not a course key` |
| keys | a required key absent | `<path>.<key> is missing` |
| type | a number where text goes, a 2-vector where 3 | `<path>.<key> must be ...` / `must have 3 numbers, got 2` |
| range | non-finite (an exponent that overflows) | `<path>.<key> must be finite` |
| format | `format` not 1 | `format must be 1, got N` |
| id | not `^[a-z][a-z0-9_]{0,39}$` | `id "Kerb 1" must match ...` |
| id | duplicate (within a part and across parts) | `id "x" is already defined in <file> <path>` |
| parts | listed twice, missing, or empty list | `parts: "x.json" is listed twice` / `cannot read` / `must not be empty` |
| reference | material not defined | `material "tarmak" is not defined; defined: asphalt_dry, ...` (the list is every defined id, sorted) |
| material | friction, restitution or colour out of range | `friction must be from 0 to 2, got 3` |
| shape | box half extent <= 0 | `half_extents must be greater than 0 on every axis` |
| shape | thin element: smallest local extent < `MIN_ELEMENT_SIZE` 0.2 m | `smallest size 0.05 m is under 0.2 m (it could be tunnelled; bury it deeper)` |
| shape | hull: fewer than 4 or more than 128 points | `points must be 4 to 128, got 3` |
| shape | hull: coplanar or degenerate (stage 3, Box3D returns no hull) | `points do not form a solid hull: <physics::error()>` |
| shape | hull: a point is not a vertex (interior, or on a face or edge) | `point 5 is not a vertex of the hull (interior or coplanar)` |
| shape | profile: not counter-clockwise, not convex, repeated point | `profile must be convex and counter-clockwise (turn at point 3 goes the wrong way)` |
| shape | profile: width < 0.2, fewer than 3 points | `width must be at least 0.2` |
| placement | any world-space vertex beyond `MAX_EXTENT` 500 m of the origin | `reaches 612.0 m from the origin; the course must stay within 500 m (D-DD5YX23AM4W3IDTS)` |
| repeat | count outside 2..200, step zero | `repeat.count must be from 2 to 200, got 1` |
| start | `speed` outside 0..60, `yaw_deg` not finite | `speed must be from 0 to 60, got 80` |
| start | no ground within 2 mm below `position.y` (floating or buried) | `start "x": ground at (x, z) is 0.020 m, not y 0.000` |
| start | ground not level within 3 degrees | `start "x": the ground there slopes 11.3 degrees` |
| start | the envelope overlaps an element | `start "x": the vehicle envelope overlaps element "kerb_h19"` |
| start | none defined in the whole course | `course has no start` |
| target | fewer than 2 waypoints, a zero-length segment, `speed` <= 0, unknown `mode` | `waypoints[1] is the same point as waypoints[0]` |
| target | a pose outside bounds, or a thin shape | as elements |

What is deliberately not a rule: overlapping elements of different materials at the same height (stage 3 cannot know
what the author meant); the test census catches it instead (section 4). Constants named in code with their reason:
`MIN_ELEMENT_SIZE` (the wheel radius is 0.375 m and Box3D's linear slop is 5 mm, so anything under 0.2 m in every
direction is one tyre-width of geometry the solver can pop a wheel off), `MAX_EXTENT` (Box3D's f32 positions: 500 m
is a spacing of 3e-5 m, far below the 5 mm slop; beyond it is milestone 2's problem), `MAX_ELEMENTS` 2000 (a
sanity limit; a part larger than that is a generator's output, not a hand-built course).

### How a later slice adds an element, with no code change
1. Add an object to the `elements` (or `markers`, `starts`, `targets`, `materials`) array of its own part, or add a
   new part file and one name to `parts`.
2. Run the headless tests. The load tests refuse a mistake with a message naming the record; the census and the
   drop test (section 4) cover the new element without being edited, because they iterate every element.
Adding a *kind* (a cylinder, a mesh, a sensor zone, dynamic props for S5c) is a code change in one place, the shape
parser and its builder, plus a fixture and a refusal test. S5c's loose dynamic props need a sixth array (`props`: a
dynamic body, density, material) and are the first such change; they are not in S3. Ids are the handle for typed
partial overrides later (`{ "id": "ice", "friction": 0.2 }` states only what changes); that mechanism is not built
here (PILLARS: it arrives with the drivable vehicle) and nothing in this format blocks it.

## 2. Layout, to scale

Reference quantities (S2, `.work/slice/U-5JUORIEVP4L6RN6Z-4x4-assembly-import/DESIGN.md`): wheel radius r = 0.375 m
(diameter 0.75, width 0.1875), wheelbase 2.54 m, track 1.486 m, chassis 4.64 m long (z -2.544 to 2.094) by 2.11 m
wide, 1.844 m high, ground clearance 0.185 m at the front axle casing, mass 1785 kg, centre of mass about 0.65 m up.
Static rollover limit on a flat side slope: atan((track/2) / h_com) = atan(0.743 / 0.65) = 48.8 degrees before
suspension roll; the slide limit on dirt (mu 0.65) is atan 0.65 = 33.0 degrees, so a car slides before it tips on any
side slope here, and a rollover needs a trip (a kerb or a ditch edge met while sliding): the rollover rig is built
that way.

Every flat surface is at one of two heights so coplanar overlaps never happen: **ground y = 0.00** (dirt, the base) and
**paved y = +0.02** (roads, pads, lanes). The 2 cm lip where paved meets dirt is 5 percent of a wheel radius and four
times Box3D's linear slop. Slabs of one layer that meet butt exactly, at coordinates that are multiples of 0.5 m, with
no overlap. All slabs are 0.5 m thick or more (top minus bottom), buried down to y -0.5 (ground) / -0.48 (paved).

### Plan (1 char = 10 m in x, 20 m in z; +z up the page; column c starts at x = 10c - 230)
```
   z   (x runs -230 at the left edge to +230 at the right; the straight is at x -10..10)
  320 ..............................................
  260 ......................gg......................   g  gravel trap, 24 x 60 m
  240 ................oo....gg......................   o  rollover run-out (paved)
  220 ................II....gg......................   I  rollover ice lane, trip rails each side
  200 ................II....bb.........AAAAAAAAAAAA.   b  braking lanes (4 x 6 m, dry|wet|loose|ice)
  160 ................II....bb.........AAAAAAAAAAAA.   A  arena 120 x 100 (S5c)
  140 ................ll....bb.........AAAAAAAAAAAA.   l  rollover lead-in
  120 ................ll....bb..JJJJJ..AAAAAAAAAAAA.   J  jump complex: J1 (x 32..48), J2 (x 56..72)
  100 ..............CCCCCCC.bb..JJJJJ..AAAAAAAAAAAA.   C  cross slopes 10, 20, 30 percent
   80 ..............CCCCCCC.bb..JJJJJ...............
   60 ......................bb..JJJJJ..PPPPPPPPPPPP.   P  skid pad 120 x 120 (wet stripe, ice patch)
   40 .YYYYYY.HHHHHHHHHHHH..bb..JJJJJ..PPPPPPPPPPPP.   Y  prop yard 60 x 80 (S5c)
   20 .YYYYYY.HHHHHHHHHHHH..bb..JJJJJ..PPPPPPPPPPPP.   H  grade ladder: 7 hills, 5 to 100 percent
    0 .YYYYYY.Hhhhhhhhhhhh..bb..JJJJJ..PPPPPPPPPPPP.   h  hill approach (dirt, 45 m)
  -20 .YYYYYY..hhhhhhhhhhh..rr..JJJJJ..PPPPPPPPPPPP.   r  run-up (paved, 24 wide, z -200 to 0)
  -40 .YYYYYY..hhhhhhhhhhh..rr..JJJJJ..PPPPPPPPPPPP.   K  rough lanes: kerbs, humps, washboards,
  -60 ..........KKKKKKKKKK..rr..JJJJJ..PPPPPPPPPPPP.      rubble, causeway, ledges (5 lanes of 16 m)
  -80 ..........KKKKKKKKKK..rr..JJJJJ...............   .  dirt base, 460 x 560 m, perimeter wall
 -200 ..........KKKKKKKKKK..rr......................
```
(Rows between -80 and -200 repeat as drawn.) The origin is the braking line, at the middle of the straight. The base
spans x -230 to 230, z -230 to 330; a perimeter wall (concrete, 2 m thick, 3 m high, outside the base) keeps
vehicles and later props in. Everything is within 330 m of the origin.

### Zones
| zone | where (x, z) | what | why |
|---|---|---|---|
| base | -230..230, -230..330; top 0 | `dirt`, 1 m thick | the catch-all floor; a vehicle that leaves a zone is still on ground |
| run-up | -12..12, -200..0; paved | `asphalt_dry`, one slab | see arithmetic below |
| braking lanes | z 0..200; x -12..-6 dry, -6..0 wet, 0..6 loose, 6..12 ice; paved | four 6 m slabs, 200 m long | one braking line, four grips: the same approach, only the surface differs |
| gravel trap | -12..12, 200..260; paved | `loose_gravel` | a runoff that slows a car that did not stop; same material as the lane so no new value |
| end berm | -12..12, 262..266 | concrete box 3 m high | the straight ends; cars do not leave |
| skid pad | 100..220, -60..60; paved | tiles of `asphalt_dry`; wet stripe x 150..170 over the full z; ice patch x 190..214, z -12..12 | steady cornering on dry; a grip change crossed mid-corner (stripe at the circle's north and south, patch at its east) |
| jump complex | x 30..80, z -150..130 | J1 and J2, see below | S5b jumps and landings; W's landing |
| arena | 100..220, 100..200; paved | one dry slab | S5c head-on, tail and side contacts; nothing else on it |
| prop yard | -220..-160, -40..40; paved | one dry slab | S5c loose props; reserved, props come with S5c |
| rough lanes | x -130..-30, z -200..-60 | five lanes, centres x -42, -60, -78, -96, -114 | S5b bumps, kerbs, drops, rubble |
| grade ladder | x -144..-36, z 0..46; approach z -45..0 | seven hills, centres x -42, -58, ... -138 (pitch 16, 12 wide) | named grades |
| cross slopes | x -88..-24, z 70..110 | three strips | side slopes, lateral slide |
| rollover rig | x -70..-50, z 120..250 | lead-in 40 m, ice lane 60 m, run-out 30 m, no other element within 25 m of the rails | rollover and recovery |

### Run-up and braking straight: the arithmetic
g = 9.81 m/s^2. Road speed is 100 km/h = 27.78 m/s (the owner's call), v^2 = 771.6 m^2/s^2. Stopping distance on a surface with effective friction mu
is d = v^2 / (2 mu g), the limit with every tyre at its grip and no reaction time.

| surface | mu | decel (m/s^2) | from 100 km/h | from 60 km/h (16.67 m/s) | from 50 km/h (13.89 m/s) |
|---|---|---|---|---|---|
| dry | 0.90 | 8.83 | 43.7 m | 15.7 m | 10.9 m |
| wet | 0.55 | 5.40 | 71.5 m | 25.7 m | 17.9 m |
| loose | 0.40 | 3.92 | 98.3 m | 35.4 m | 24.6 m |
| ice | 0.12 | 1.18 | 327 m | 118 m | 81.9 m |

The braking zone is 200 m: twice the 100 km/h figure for dry, wet and loose (87, 143, 197 m), which leaves room for
a car that brakes at 50 percent of its limit. Ice from 100 km/h cannot fit (327 m) and does not need to; ice tests
start at 50 km/h (82 m, doubled 164 m, inside 200 m) and the start `s5a_brake_ice_50` says so.

Run-up: to be at v = 27.78 m/s after 200 m of constant acceleration needs a = v^2 / (2 d) = 771.6 / 400 = 1.93 m/s^2
(0 to 100 km/h in 14.4 s). A 1785 kg car with any reasonable engine beats that; if S4's 4x4 does not, the fly-by
starts (below) still reach road speed with no run-up. The straight is 400 m (200 run-up, 200 braking) plus 60 m
of gravel trap.

### Grip patches
Values are the effective friction against a tyre of friction 1.0 under a multiplying mix (Risks, friction
combining); the stored `friction` is the same number only if the world's rule is multiply.

| material | friction | restitution | colour | reason |
|---|---|---|---|---|
| `asphalt_dry` | 0.90 | 0 | mid grey | dry road tyre against asphalt peaks near 0.9 to 1.0; 0.9 is slightly conservative so 1 g is not free |
| `asphalt_wet` | 0.55 | 0 | dark blue-grey | wet asphalt is typically 0.5 to 0.6 |
| `loose_gravel` | 0.40 | 0 | tan | loose surfaces run 0.35 to 0.5 (a Coulomb value; the real loss from sinking is not modelled) |
| `ice` | 0.12 | 0 | pale cyan | ice is 0.05 to 0.15; 0.12 is slippery but not frictionless, so control is still possible |
| `dirt` | 0.65 | 0 | brown | packed earth 0.6 to 0.7; the base and the grade ladder: holds up to 33.0 degrees |
| `concrete` | 0.80 | 0 | light grey | kerbs, ledges, banks, walls, rails |
| `rubble_rock` | 0.75 | 0 | dark brown | rock boxes |
| `target_orange` | 0.80 | 0 | orange | scripted targets |

Restitution is 0 everywhere: a landing that bounces would be a test of Box3D's restitution threshold (1 m/s), not of
the suspension. The column exists for a later bounce pad or a mod.
Skid pad speeds at the friction limit, v = sqrt(mu g R): dry R 15, 30, 45 m gives 11.5, 16.3, 19.9 m/s (41, 59, 72
km/h); wet R 30 gives 12.7 m/s (46 km/h); the ice patch R 30 gives 5.9 m/s (21 km/h). R 45 plus half a vehicle fits
the 60 m half-width with 13 m to spare. Hold on a slope needs mu >= tan(angle): dirt (0.65) holds to 33 degrees, ice
(0.12) to 6.8 degrees (a 12 percent grade).

### Slopes of named grades (grade ladder, dirt)
A hill is one `profile` hull: up-slope, a 6 m flat top, a symmetric down-slope, toe at z = 0, buried to y -0.5. The
names are the grade (rise over run); the flat top is longer than the 4x4's 4.64 m so it can sit wholly on top.
| id | grade | angle | rise | run (each side) | length | note |
|---|---|---|---|---|---|---|
| `hill_g05` | 5 % | 2.9 deg | 1.00 m | 20.0 m | 46 m | a road gradient; rolling, hill-start |
| `hill_g10` | 10 % | 5.7 deg | 2.00 m | 20.0 m | 46 m | steep road; ice slides at 12 % |
| `hill_g20` | 20 % | 11.3 deg | 2.00 m | 10.0 m | 26 m | |
| `hill_g30` | 30 % | 16.7 deg | 2.10 m | 7.0 m | 20 m | |
| `hill_g45` | 45 % | 24.2 deg | 2.25 m | 5.0 m | 16 m | front bumper near the ground: approach angle |
| `hill_g60` | 60 % | 31.0 deg | 3.00 m | 5.0 m | 16 m | within dirt's hold (33 deg), barely |
| `hill_g100` | 100 % | 45.0 deg | 3.00 m | 3.0 m | 12 m | beyond dirt's hold (tan 45 = 1.0 > 0.65): cannot be held, a wall |
Side slopes (`cross_g10`, `cross_g20`, `cross_g30`, 16.7 deg at most): profile yawed 90 degrees, 12 m of slope then a
4 m shoulder, rises 1.2, 2.4 and 3.6 m, 40 m long along z (z 70..110), at x origins -40, -64 and -88; drive along z
at the slope's mid-width (x origin + 6). All are below the dirt slide limit of 33 degrees, so they test lateral hold and
roll feel; the tip limit (48.8 degrees) is out of reach by design, see the rollover rig.

### Bumps, kerbs, edges, drops (rough lanes; names carry the height in cm; r = 0.375 m)
| feature | lane (x) | z | heights | as r | element |
|---|---|---|---|---|---|
| kerb ladder | -42 | -177 + 20 i, i = 0..5 (6 m deep, 12 m wide) | 0.05, 0.10, 0.19, 0.30, 0.375, 0.50 | 0.13, 0.27, 0.51, 0.80, 1.00, 1.33 | boxes, concrete, top at the height, buried to -0.5. 0.375 is the "equals radius" kerb, 0.50 cannot be climbed by wheel contact alone |
| humps | -60 | -180, -160, -140 | 0.05, 0.10, 0.15 | 0.13, 0.27, 0.40 | profile: base 4 m, top 1 m |
| washboard w1 | -60 | -120, pitch 1.2, 16 ridges (to -102) | 0.05 | 0.13 | repeat of a ridge profile 0.5 m base, 0.2 m top: about 12 Hz at 14 m/s, near wheel hop |
| washboard w2 | -60 | -90, pitch 2.4, 12 ridges (to -63.6) | 0.08 | 0.21 | ridge base 0.8 m: about 6 Hz at 14 m/s, body-and-wheel together |
| rubble | -78 | -190..-130, 14 m wide | tops 0.05..0.20 | | about 36 `rubble_rock` boxes 0.5 to 1.2 m in plan, yaw 0..360, pitch and roll within 10 deg, fixed seed; written once by a throwaway script and kept as content, hand-owned after (open question 3) |
| causeway | -96 | -190..-134 | bank 0.6 | 1.6 | up-ramp 5 m, five banks of 8 m (concrete) with gaps of 0.4, 0.75, 1.5, 3.0 m between them, down-ramp 5 m. The gaps are 0.5, 1.0, 2.0 and 4.0 times the wheel diameter and the last exceeds the 2.54 m wheelbase. The gap floor is the base ground (0.6 m below): a car that falls in is recovered by S4's reset, not by a ramp |
| ledges | -114 | -195..-77 | 0.5, 1.0, 2.0, 4.0 | | each: 20 % approach ramp (run 2.5, 5, 10, 20 m), a 14 x 14 m plateau, then the drop to ground. Drop speeds from rest: sqrt(2 g H) = 3.1, 4.4, 6.3, 8.9 m/s |
Paved-to-dirt lips (0.02 m) are not named features; they are a property of the two layers.

### Jumps and landing (jump complex)
Both lanes are 16 m wide, paved, lip at z = 0, built on a 144.5 m approach (z -150 to -5.5; from rest at 1.93 m/s^2
that is sqrt(2 * 1.93 * 144.5) = 23.6 m/s = 85 km/h at the kicker, which is why a standing start is enough for most
jumps and the fly-by starts cover the rest). Flight numbers are for the launch angle of the ramp, at the lip, with
v at the lip, flat air (no suspension rebound, which changes them by a metre or two).
| id | x | kicker (rise x run, angle) | what follows | flight |
|---|---|---|---|---|
| J1 table-top | 32..48 | 1.2 x 5.5 m, 12.3 deg | 12 m gap (dirt, 1.2 m below), a 10 m table at the kicker's height (concrete), a down-ramp 1.2 x 5.5 m to the paved landing at z 27.5..130 | reaches the table above 60.5 km/h (range sin(2 theta) v^2 / g = 12 m at 16.8 m/s); at 100 km/h it lands about 37.6 m past the lip, 10 m beyond the ramp's end, on flat |
| J2 big air | 56..72 | 2.0 x 5.5 m, 20.0 deg | a gap to a paved landing at z 12..130 (so a short jump lands on dirt, 2 m down) | at 60 km/h lands 22.6 m past the lip, at 100 km/h 55.6 m, apex 4.6 m above the lip |
The landing slabs are 102.5 m (J1) and 118 m (J2) long and 16 m wide: the 100 km/h flights plus 50 m of settling. A start on each approach
(below) gives a 40 m to 140 m run before the lip.

### Rollover and recovery (rollover rig)
A tipping car needs lateral force above the slide limit, which only a trip gives. The rig: 40 m of paved lead-in
(x -68..-52, z 120..160), a 60 m ice lane (z 160..220, `ice` 0.12) with a concrete rail 1 m wide and 0.25 m high on
each side (0.67 r: a trip, not a wall), and 30 m of paved run-out. A car enters at 60 km/h, a steer input slides it
sideways at 0.12 g and it meets a rail at a lateral speed of several m/s. The clear dirt around it, 25 m beyond each
rail, is the room to roll and recover. Rollover on the dry lead-in needs a steer-then-counter manoeuvre; it is
not designed in.

### Start points (every S5 situation; yaw 0 unless stated; y is the surface height there)
| id | position (x, y, z) | speed | note |
|---|---|---|---|
| `s5a_standing_runup` | (0, 0.02, -195) | 0 | acceleration from rest over the whole 200 m |
| `s5a_cruise_100` | (-9, 0.02, -60) | 27.8 | road speed 2.2 s before the braking line, dry lane |
| `s5a_cruise_60` | (-9, 0.02, -60) | 16.7 | 60 km/h, for corners and braking |
| `s5a_brake_dry_100` | (-9, 0.02, -60) | 27.8 | 43.7 m limit |
| `s5a_brake_wet_100` | (-3, 0.02, -60) | 27.8 | 71.5 m |
| `s5a_brake_loose_100` | (3, 0.02, -60) | 27.8 | 98.3 m |
| `s5a_brake_ice_50` | (9, 0.02, -60) | 13.9 | 81.9 m |
| `s5a_skidpad_r15` | (145, 0.02, 0) | 0 | circle R 15 about (160, 0), start on its west, heading +z |
| `s5a_skidpad_r30` | (130, 0.02, 0) | 0 | R 30; crosses the wet stripe north and south |
| `s5a_skidpad_r45` | (115, 0.02, 0) | 0 | R 45; its east point meets the ice patch |
| `s5a_pad_ice_run` | (202, 0.02, -50) | 11.1 | 40 km/h straight through the ice patch (24 m, 2.2 s) |
| `s5b_hill_g05` ... `s5b_hill_g100` | (-42 - 16 i, 0, -40), i = 0..6 | 0 | one per hill: a standing start 40 m before the toe |
| `s5b_kerbs_slow` / `s5b_kerbs_fast` | (-42, 0, -197) | 4.2 / 11.1 | 15 and 40 km/h at the ladder |
| `s5b_humps_60` | (-60, 0, -199) | 16.7 | |
| `s5b_washboard_w2` | (-60, 0, -99) | 22.2 | |
| `s5b_rubble_crawl` | (-78, 0, -196) | 2.8 | 10 km/h |
| `s5b_causeway` | (-96, 0, -199) | 8.3 | 30 km/h |
| `s5b_ledge_05` ... `s5b_ledge_40` | (-114, 0, before each ramp) | 3.0 | a drop from rest-ish; four starts |
| `s5b_jump_j1_standing` / `s5b_jump_j2_standing` | (40 / 64, 0.02, -145) | 0 | the run-up gives about 85 km/h |
| `s5b_jump_j1_70` / `s5b_jump_j2_100` | (40 / 64, 0.02, -40) | 19.4 / 27.8 | fly-by |
| `s5b_cross_g10` / `_g20` / `_g30` | (-34 / -58 / -82, 0, 60) | 5.6 | on the dirt 10 m before the strip, at its mid-width (x origin + 6) |
| `s5b_rollover_rig` | (-60, 0.02, 125) | 16.7 | 60 km/h into the ice lane |
| `s5c_yard` | (-190, 0.02, 0) | 0 | prop yard centre |
| `s5c_arena_a` / `s5c_arena_b` | (160, 0.02, 105) / (160, 0.02, 195), yaw 180 | 0 | head on, 90 m apart |
| `s5c_arena_c` | (110, 0.02, 150), yaw 90 | 0 | side-on to the line between a and b |
A start's exact `y` is checked against the ground at load, so a start that is right today and is covered by a later
element fails at load, not at the owner's desk.

### Markers (drawn only)
A line across the straight at z = 0 (the braking line) and a tick every 10 m along z = 10..190, both 24 m wide,
0.3 m deep, 0.005 above paved, white; a longer tick every 50 m. Posts every 10 m along both sides of the straight
(x = +-13, 0.2 x 1 x 0.2 m). Skid-pad radii as short ticks around (160, 0) at R 15, 30 and 45 every 15 degrees.
Landing zone ticks every 10 m. The skid-pad ticks are rotated boxes, hence `rotation_deg`.

### Scripted targets
| id | where | shape | path |
|---|---|---|---|
| `tgt_pace` | straight, x = -9 | box 4.6 x 1.4 x 2.1 (half extents `[1.05, 0.7, 2.3]`), `target_orange` | `once`, (-9, 0.72, -190) to (-9, 0.72, 250) at 27.8 m/s: a lead car that runs the course in 15.8 s |
| `tgt_crossing` | straight at z = 120 | same | `pingpong`, (-30, 0.72, 120) to (30, 0.72, 120) at 6 m/s: broadside across the road every 10 + 8/step_hz s (a half turn at each end) |
| `tgt_orbit` | skid pad | same | `loop`, (130, 0.72, -30), (190, 0.72, -30), (190, 0.72, 30), (130, 0.72, 30) at 8 m/s: a lap of 240 m in 30 + 16/step_hz s (four quarter turns) |
They are inert scenery for S3 (inspection and camera-follow); S5c is where they hit and are hit. Their start poses
are not checked for clearance against starts.

### Element count
About 150 elements after `repeat` (base and walls 5, road 9, pad 11, jumps 8, hills 7, cross 3, rough about 80 with
rubble, rollover 5, yard and arena 2) and about 120 markers. Each element is one body and one shape.

## 3. The free camera and the scripted target

### Free camera
View state, not simulation state: `camera::Camera { position: float3, yaw: f32, pitch: f32, speed: f32 }`, advanced
once per frame by `camera::advance(cam, cmd, frame_seconds, camera_tuning, course) -> Camera`, a pure function over
plain data so it runs headless.
`camera::Command { move: float3 (right, up, forward, each -1..1), look: float2 (yaw and pitch change, radians, already
scaled by the device side), fast: bool, speed_steps: f32 (+1 faster, -1 slower), home: bool, next_start: i64
(-1, 0 or +1), follow: i64 (-1, 0 or +1) }` comes from `camera_bindings::to_command(readings, input)`, mirroring
`bindings::to_command` (S1): keys and sticks differ only there.
| input | command |
|---|---|
| W S, A D, E Q (or Space, Ctrl) | `move` forward/back, right/left, up/down |
| Shift | `fast` (x tuning `fast_multiplier`) |
| mouse, right button held (relative mode) | `look` |
| right stick, gamepad | `look`; left stick `move`; triggers up and down; bumper `fast` |
| mouse wheel | `speed_steps`, one notch is x1.25 of `speed`, clamped to `speed_min`..`speed_max` |
| Home | `home`: the course's `camera` pose |
| `[` and `]` | `next_start` -1 / +1: jump to a spot 8 m behind and 3 m above the start (tuning `start_offset`), looking along its heading |
| T | `follow` +1: cycle through the targets (none, then each), keeping the offset in the target's frame, interpolated by `alpha` like any pose |
The camera never touches the physics world and reads only: the course's starts (positions) and the targets' poses
(interpolated). Pitch is clamped to +-`pitch_limit_deg`. Tuning keys (in `content/tuning.json`'s new `camera`
object, validated like the rest): `move_speed` 12, `fast_multiplier` 5, `speed_step` 1.25, `speed_min` 0.5,
`speed_max` 200, `look_sensitivity_deg_per_pixel` 0.12, `pitch_limit_deg` 89, `fov_deg` 60, `near` 0.1, `far`
1200, `start_offset` `[0, 3, -8]`. The first two are values a designer changes, so they are content.

### How both stay outside the input boundary (D-F3G7J4PTL2L7V7IN)
- The sim's boundary is `command::Command` and the sim never reads a device, a window or the frame clock. The camera is
  not the simulation: it has its own boundary (`camera::Command`), takes the frame's seconds (render-side time is
  what it should integrate over, since it is not replayed or authoritative), and nothing in `sim` imports `camera`,
  `camera_bindings`, `bindings`, `devices` or `gfx`. A server would run `sim` and `course` and never `camera`.
- The target takes no command at all. Its pose is `target::pose_at(path, tick, step_hz)`, a pure function of the sim's
  step count (integer), so a replay of an empty command list reproduces it exactly. `sim::step` sets each target's
  kinematic transform for the step about to be taken (`physics::set_target_transform(body, pose_at(tick + 1), 1/step_hz,
  true)`) before `physics::step`. The target is therefore simulation state and deterministic, with no device and no
  frame clock behind it; the two properties the decision demands hold.
- Enforcement: a headless entry point pins `physics` only (S1's `tests.goose`), so any `gfx` import reachable from
  `sim` or `course_build` fails to compile in the test build. The remaining rule (sim imports no input or camera
  module) is a one-line import check added to `mise-tasks/check`, which the pillars already gate every commit on.

### Path sampling (`target::pose_at`)
Segment i has length L_i and speed v_i, so duration T_i = L_i / v_i; cumulative time is summed in f64 from integers' worth
of ticks (`t = tick / step_hz`). Between two segments the target stands at the waypoint and turns in place at pi/8
per step, the shorter way round; a turn of angle A takes A / (pi/8 * step_hz) s. `once`: the segments and the turns
between them, then t is clamped to that total and the target stays. `loop`: t mod the segments, with the last going
from the last waypoint to the first, and a turn after each. `pingpong`: forward then back along the same segments at
the same speeds, with a turn after each, including a half turn at either end. Position is the linear interpolation
inside the segment; heading is the segment's direction, reversed on the way back. The pose before step n+1 is a closed form of n+1, never an accumulated sum, so it cannot drift.

## 4. Tests (headless: no window, no GPU; physics only)
All new tests join `src/tests.goose` as `course_tests`, `course_world_tests`, `camera_tests` and `target_tests`, using
`harness::check` and S1's `refuses` pattern (mutate a known-good text, expect a load failure that names the cause).

**Fixtures.** The refusal tests mutate a small fixture course in `src/tests/fixtures/course/` (a root, one part: two
materials, one box element, one profile element, one marker, one start, one target), not the shipped course, so editing
the shipped content never breaks a refusal test. Each mutation first checks that it applied (as S1 does).

**Load tests (pure, stage 1 and 2)**
- the shipped course loads, every part, with the counts in section 2 within a wide band (elements 100..400);
- the fixture loads and every field reads back;
- one refusal per row of the rules table, each naming `<file>: <path>` and the cause: unreadable part and root, not JSON,
  root not an object, unknown key in each record kind (a typo such as `half_extent`), missing key in each, wrong type,
  wrong vector length, non-finite number (`1e999`), `format` 2, bad id, duplicate id in one part and across two,
  duplicate or missing or empty `parts`, undefined material (and the message lists the defined ones), friction -1
  and 3, colour 1.5, box with a zero half extent, an element thinner than 0.2 m, a hull of 3 points, an 129-point
  hull, a profile that is clockwise, concave, or has a repeated point, a position at 600 m, `repeat.count` 1 and 201,
  a zero `repeat.step`, a start with `speed` 80, a target with one waypoint, with two equal waypoints, with speed 0,
  and with `mode` `"bounce"`.

**Build tests (physics world, stage 3)**
- a hull whose points are coplanar is refused naming the physics error; a hull with an interior point is refused naming
  the point; a start 0.1 m in the air, buried, on a 10 degree slope, and inside a box are each refused naming the start
  and (for the last) the element;
- the built world has one body per element and instance, named by id (`physics::name`), and the drawing mesh has the same
  vertices as the physics hull (compare `physics::vertices` against what the mesh builder wrote, on every element);
- **surface census**: cast a ray down from y = 50 on a 1 m grid across the paved zones and a 4 m grid elsewhere. At every
  hit the nearest two hits must be 1 mm or more apart in y or share a material (no coplanar ambiguity), and every cell
  inside `-230..230 x -230..330` hits something (no hole to fall through, a design rule of the base);
- **seam**: a sphere of radius 0.375 m, spun to roll at 14 m/s, crosses each butt seam of equal-height slabs
  (run-up to lanes, lane to lane, pad tiles, J1 and J2 ramp toes) and its centre height never differs from r above
  the surface by more than 3 mm (a wheel must not jump at a seam); if it does, see Risks.

**The dropped-box check, on every surface, with no per-element code.** For each element, find an exposed top point:
try its local AABB centre and four quarter points; cast a ray down from y = 50 and take the first hit whose body is the
element (an element with no exposed point at all is an error: dead content, `element "x" is entirely covered`). Drop a
0.4 m cube (density 200, friction 1.0, the tyre's value) with its base 0.5 m above the hit, one cube per point, in one
world, points at least 1 m apart (skip a point near another). Step 4 s (240 steps at 60 Hz). With n the hit's normal
and theta its angle from vertical:
- flat (theta < 1 degree): the cube is asleep or at speed < 0.01 m/s and its centre is at `hit.y + 0.2` within 8 mm
  (the 5 mm slop plus margin);
- sloped: the cube never passes below the surface (the signed distance of its centre from the hit plane is at least
  0.2 minus 8 mm, never negative, i.e. no tunnelling); it is at rest if tan(theta) < 0.8 mu_eff and moving
  (travelled 1 m or more) if tan(theta) > 1.25 mu_eff; the band between is not asserted (a cube's static friction
  at the limit is a solver detail). On the dirt ladder this asserts g05..g45 hold, g60 is in the band, g100 slides.
A new element is covered by adding it; no test edit.

**Friction check.** On each flat grip slab (dry, wet, loose, ice lanes and the dirt), give the cube (friction 1.0) 8 m/s
along +z from rest; measure the stopping distance d. It must be within 10 percent of v^2 / (2 mu_eff g), with mu_eff
from the world's mixing rule (the single expression the test changes if the rule does). Reports the measured values
as well, so W and S4 learn what Box3D does. The slab lengths (200 m) exceed the 3.6 m and 27 m the dry/ice need.

**Camera and target tests (pure)**
- `camera::advance` with scripted commands: 1 s of `move.z = 1` at `move_speed` 12 moves 12 m along the heading; `fast`
  multiplies; look clamps pitch at the limit; wheel steps clamp speed; the same commands give the same state (run twice,
  compare); `next_start` wraps and places the camera at `start_offset` in the start's frame; `home` restores the pose;
- `target::pose_at`: `once` holds at the end, `loop` and `pingpong` repeat with their periods, turns included;
  headings follow the segments and turn in place at the waypoints, no step by more than pi/8; poses at sampled ticks
  match hand-computed values; a path with speeds differing per segment is timed by L/v per segment;
- the kinematic body turns with its drawn pose through a quarter turn and a half turn;
- the kinematic body: after 600 steps of `sim::step` with `IDLE`, the target body's position is within 1 mm of
  `pose_at(600)`; two sims stepped identically have identical target and dropped-cube poses (determinism).

Timing: about 150 cubes for 240 steps, plus seam, friction and census, is a few seconds in one world; no budget is
imposed (D-VYHUNOROGJHUMLAJ leaves mork's suite budget behind).

## 5. Risks
- **Thin geometry and tunnelling.** The solver has continuous collision (`WorldDef.enable_continuous` is on by
  default) and 4 sub-steps. At 100 km/h a vehicle moves 0.46 m a step; the 6 m deep kerbs and 2 m walls are far
  deeper than that in the direction of travel. The danger is geometry thin in the direction of travel: an
  element's smallest extent is held to 0.2 m by `MIN_ELEMENT_SIZE`, and every kerb, bump and hump is a buried block
  (its top is 0.05 m, its body 0.55 m), never a slab of its stated height. A 0.05 m top is 10 times the 5 mm
  linear slop; the 0.02 paved lip is 4 times it; the smallest named feature (washboard, 0.05 m) is the lowest the
  solver reliably resolves, and the drop test exercises each. The dynamic props of S5c and a 60 m/s target are what
  could still tunnel (backlog B-UHYEHYLCTT2H4VWV).
- **Ghost collisions at butt seams.** Adjacent boxes with coplanar tops expose an internal edge; a wheel's hull can
  catch it and bump. Box3D has edge handling for meshes, not for sets of boxes. Mitigations in the design: seams only at
  multiples of 0.5 m so coordinates are exact in f32, long seams cross the driven line at a right angle, lanes
  are full-length slabs, and the seam test measures the bump. If it exceeds 3 mm the fallback is one hull per paved
  region with the wet and loose materials as the per-shape material of a compound, which is a change to the build
  stage only, not the format. Recorded as a learning if it happens.
- **Hull limits.** A hull has at most 128 vertices, 128 faces and 128 edges (`B3_MAX_HULL_*`); the build must not
  silently thin a hull, which is why every authored point must be a vertex and a profile is limited to 32 points. A
  hull is convex: concave terrain (a bowl, a ditch) is built as several convex elements, never as one hull; the
  loader cannot detect a concave author intent, only a point that is not a vertex. `create_hull` returns a zero hull
  for coplanar points; that case is reported with `physics::error()`. Static hulls need no mass; a hull on a dynamic body
  does (not used in S3).
- **Friction combining.** Box3D's default mix is the geometric mean, sqrt(mu_a mu_b), and the larger restitution. With
  a tyre at 1.0 a surface of 0.12 gives 0.35, and 0.9 gives 0.95: the contrast between ice and dry is the
  square root of what the table says. The rule is a world setting (`WorldDef.friction_mixing`, `MIX_MULTIPLY` is
  available), not the course's. This design states surface values as effective coefficients, so it needs multiply and
  tyre 1.0; under the default every number in the table must be squared instead. The choice is shared with S1's world
  creation and W's box car, hence a backlog item, not decided here. A tyre straddling two lanes has two contacts, each
  with its own friction: physical, and it makes a split-grip braking case for free.
- **Overlapping surfaces at one height** produce two manifolds with different friction for one contact; the two-layer
  rule and the census prevent it, nothing else would.
- **Precision.** 500 m limits positions to a spacing of 3e-5 m; shapes are local to their bodies, so hulls carry small
  coordinates. Rendering the 560 m base at 0.1 m near to 1200 m far uses the sample's depth range: z-fighting between
  markers (5 mm above paved) and surfaces is possible at distance; markers rise by 0.005 only if the depth bias
  does not hide them (decided against the render, not here).
- **Kinematic targets.** `set_target_transform` computes a velocity to reach the pose in one step; a target at 27.8 m/s
  struck by a vehicle behaves as infinite mass. Intended, and recorded so S5c does not read it as a bug. A turn at a
  waypoint is a one-step angular jump.
- **The giant base slab.** One box of 460 x 560 m overlaps every query's broadphase; fine for a static body, noted if a
  profiler ever points at it (splitting it is a content change).

## Assumed from S1 (S1 had not merged; each item is read from its working tree)
- `content/tuning.json` and `src/tuning.goose`: a typed loader over the Goose `json` tree parser with a whole-file
  refusal naming the key, `only_keys` for unknown keys, and every key required. This design copies it. S1's helpers
  return out of `load` with a labelled return (`return ... from load`), which cannot be reused by another module;
  S3 therefore first moves the checks into a shared `src/content.goose` that throws with `exception::throw` (u8[] error)
  and has each loader catch with `exception::try`, as one refactor commit before the course loader. S3 also extends
  `tuning.json` with a `camera` object and removes its `ground` object, which the course replaces.
- `src/sim.goose`: `sim::create(t)` builds a ground box and a stand-in box from tuning. S3 changes it to
  `sim::create(t, course)`, builds the course into the world and keeps the targets; S1's sim tests (the box lands at
  0.5 etc.) need a fixture course with a flat slab, which is the S3 fixture. `Pose { previous, current }` and
  `Sim.tick` are reused for the targets.
- `src/stepper.goose` hands whole steps and `alpha`; `src/view.goose` is a stub that clears the screen: the real
  "visible primitive that sets the shared transform, render and camera contract" (PLAN S1) does not yet exist, so S3
  assumes it will give a pipeline taking a view-projection uniform and per-vertex position, normal and colour, as in
  Goose's `27_gfx_cube.goose`, and extends `view::draw` to draw one static course mesh (one vertex buffer, flat-shaded)
  and the targets' boxes by interpolated pose.
- `src/tests.goose` is the headless entry (pins `physics` only) and `harness::check` the only assertion helper;
  `mise run check` typechecks every entry point.
- **A conflict to settle.** S1's `command.goose` says "Forward is -z and right is +x, as the simulation's world has
  them" and its stand-in box is pushed along -z. This design, S2's vehicle frame and the task statement all have
  +z forward and +x to the left. S3 authors the course in +z forward; S1's comment and box are stand-ins for the vehicle
  and should move to +z when S4 replaces them, but one of the two statements must change before then.

## Alternatives considered
- **One `course.json` with all elements.** Rejected: S5a, S5b and S5c add to it in parallel and conflict on every
  merge; named part files are an explicit, load-ordered list.
- **Heightfield or mesh terrain.** Out by D-DD5YX23AM4W3IDTS; the format's `shape.kind` is where milestone 2 adds it.
- **A generator in Goose (procedural rubble, washboards).** `repeat` covers regular repetition in content; rubble is a
  script run once and kept as JSON, so the game never carries a random generator or a seed.
- **Patches as raised overlays** (a 1 cm step per patch) to avoid tiling: rejected, the step becomes a bump at every grip
  change and contaminates the grip tests; tiling with a seam test is cleaner.
- **Draw the course from a separate visual description.** Rejected: drift. Drawn from the collision points.
- **Collision at tests only through `sim`:** the course builds into any `physics::World`, so tests of the course need no
  `Sim`.
- **A start's y looked up at load instead of written.** Rejected: an explicit `y` checked against the ground catches a
  later element that moves the surface under a start, which a lookup would silently follow.
- **The target consuming `Command`s like a vehicle** (S5c's second 4x4 does that): kept apart; a target is geometry on a
  path and needs no vehicle.

## Risks & open questions
Settled (s3-ground sheet and the lead's calls):
1. **Road speed** is 100 km/h (owner), so the straight and the 200 m braking zone stand as sized.
2. **Layout** is separate zones off one straight (owner), so each test starts at its feature.
3. **Features:** all stay (lead); the rollover rig is the only repeatable rollover test.
4. **Grip** starts realistic, ice at 0.12 (lead), revisited after the owner's first drive.

Still open, defaults hold unless the owner says otherwise:
5. **Targets stop and turn in place at waypoints**, at pi/8 per step (Box3D's cap on a body's rotation is pi/4).
   Fine as scenery; if S5c wants a believable second vehicle path, say so now.
6. **Drawing.** A world-space 10 m checker in the ground's shader (a render-only mechanism, helps perceive speed), the
   colours above, and whether markers should be in the first drawing: yes by default.
7. **Camera keys and gamepad layout** are defaults to be changed on the owner's say.

Cross-slice (not owner taste, recorded as backlog):
- The friction mixing rule and the tyre's friction (multiply and 1.0 recommended) are shared with S1's world and W.
- S1's forward-axis statement must change (see Assumed from S1).
- S5c's loose props need a `props` array and a dynamic body kind: a later code change by design.
