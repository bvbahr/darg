# Design

Adapted for pomar from the Goose line's S3 design (U-QF2JELBWUYJK2ZYU, retired here; `dp dig U-QF2JELBWUYJK2ZYU`), with its owner's and lead's calls (road speed 100 km/h, separate zones off one straight, every feature kept, realistic grip with ice at 0.12). The format, layout, camera, target and tests carry over; what changes is the grip column (the milestone's tyre friction rule, PLAN.md "Tyre friction rule"), the reference vehicle (skelly's dry 4x4 from S2, not the 1785 kg kerb weight), and every Goose mechanism (the loader refactor, file names, the check task), which this line's S1 and B replace. The Goose line implemented the retired design on branch `slice/proving-ground` (a8ec4b8); it is a comparison for the learning, not a source.

## Problem
D-BI2B7SFTJORIACPV: milestone 1 drives on a hand-built, bounded course near the origin, authored as static boxes and hulls, so every handling test can rebuild it exactly; the build paves each region of slabs that meet at one drivable height as one mesh generated from those boxes, so a wheel does not feel their seams. It serves S5a (road speeds, braking, cornering, grip patches), S5b (slopes, bumps, kerbs, drops, jumps, landings, rollovers), S5c (moving contact: loose props, a second 4x4) and W (a landing and a grip change). It is content (D-VYHUNOROGJHUMLAJ: values in JSON, bad content an error at load, typed so a mod can later state only what it changes), and it must be inspectable with no vehicle (a free camera, a scripted target).

## Approach
- The course is JSON: a root file that lists part files; each part holds the same five arrays (materials, elements, markers, starts, targets). Parts exist so S5a, S5b and S5c each add to their own file and never conflict.
- An element is a static body with one box or hull shape. One more shape kind, `profile`, resolves to a hull at load: a convex polygon in the (z, y) plane extruded across x, because a slope or a kerb is what the owner reads and edits as rise and run, not as eight 3-D points.
- Drawn geometry is the collision geometry: the drawing builder reads the same points that built the shape, so there is no second description to drift.
- The loader is three stages: parse and check each part (pure, no physics); assemble the parts (ids, references); build into a Box3D world (hulls, then the checks that need the world: starts rest on ground and are clear). Stages 1 and 2 need nothing from B or W, so they are written first. Stages 1 and 2 live in `src/content/` and touch no filesystem: the root reader takes bytes, and parts come through a source interface (a part name in, its bytes or "cannot read" out) that a loader outside content backs with the files beside `course.json` and the tests back with fixtures in memory.
- The free camera is view state outside the simulation with its own command struct. A scripted target is inside the simulation as a kinematic body whose pose is a pure function of the step count, so it needs no input at all.
- S3 puts the first production Box3D world into S1's sim (PLAN.md names it the owner): the world's creation from the course, its stepping and destruction, per-body previous and current poses with full rotation in place of S1's single yaw-only pose, and interpolation by `alpha` across them. S4 adds the vehicle to that world.
- Units are metres, kilograms, seconds and, in content, degrees. The frame is S1's: +y up, +z along the main straight, +x to the left of a vehicle heading +z. A start's `yaw_deg` turns a vehicle about +y so its heading is (sin yaw, 0, cos yaw): yaw 0 heads +z, yaw 90 heads +x.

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
`course.json` lists its parts in `parts`, in load order; the source resolves each name next to `course.json`. References resolve after all parts are read, so a part may use what another defined (an element may use a material from `surfaces.json`). Nothing is found by directory listing: a part that is not named is not loaded, and a named part that is absent is an error, so a stray file never changes the course.

### Root (`course.json`), every key required
| key | type | rule |
|---|---|---|
| `format` | integer | must be 1; any other value is refused, never migrated |
| `name` | string | 1 to 40 bytes |
| `envelope` | object `{min, max}` | two `float3`, `min < max` on every axis: the space the largest vehicle needs above its start, in the vehicle's frame (origin on the ground between the axles). For the 4x4 (S2: z -2.544 to 2.094, x +-1.056, up to y 1.844): `min [-1.1, 0.05, -2.6]`, `max [1.1, 2.0, 2.2]` |
| `camera` | object `{position, yaw_deg, pitch_deg}` | the free camera's first pose: `[0, 400, -250]`, yaw 0, pitch -60. It frames the base and its wall (x -232..232, z -232..332, up to 3 m) at the tuned 60 degree vertical field and a 4:3 window, the narrowest supported, with every corner inside 90 % of the half-field; a camera test projects the corners, so a moved base or a changed field fails it |
| `parts` | string array | 1 to 32 file names, unique, each `^[a-z][a-z0-9_]*\.json$`, resolved by the source next to `course.json` |

### Part, every key required (an empty array says "none")
`{ "materials": [...], "elements": [...], "markers": [...], "starts": [...], "targets": [...] }`

**material** `{ id, friction, restitution, rolling_resistance, color }`
| key | rule |
|---|---|
| `id` | id (below) |
| `friction` | 0 to 2: the surface's grip factor under the milestone's friction rule (PLAN.md "Tyre friction rule"): dry asphalt is 1.0, and a tyre's own friction multiplies it |
| `restitution` | 0 to 1 |
| `rolling_resistance` | 0 to 1, Box3D's surface-material value; 0 everywhere until S4 decides whether rolling resistance belongs to the tyre or the surface (W10 measures what it does) |
| `color` | `float3`, each 0 to 1, linear; what the course is drawn in |

**shape** (used by elements, markers and targets)
| kind | other keys | rule |
|---|---|---|
| `box` | `half_extents` float3 | each > 0 |
| `hull` | `points` array of 4 to 128 `float3` | local coordinates; every point must be a vertex of the hull (rules) |
| `profile` | `width` number, `points` array of 3 to 32 `[z, y]` pairs | convex, counter-clockwise seen with +z to the right and +y up; extruded x = -width/2 to +width/2; resolved to a hull of 2n points |

**element** `{ id, material, shape, position, rotation_deg?, repeat? }`: a static, collidable, drawn body. `rotation_deg` is `[pitch, yaw, roll]` about x, y, z, applied roll first, then pitch, then yaw (q = Ry(yaw) Rx(pitch) Rz(roll)); absent means no rotation. `repeat` is `{ count, step }`: `count` 2 to 200, `step` a non-zero `float3`; instance i (1-based) sits at `position + (i-1) step` and has id `<id>_<i, two digits>`; absent means one instance. Local geometry stays near the body's origin (`position` is where the element is, `shape` is relative to it), so a hull far out on the course still has small coordinates.

**marker** `{ id, color, shape (box only), position, rotation_deg?, repeat? }`: drawn only, never collides: lines, distance ticks, radii. A marker's top sits 0.005 m above the surface it marks so it does not z-fight; that is a value in the content, not a rule.

**start** `{ id, note, position, yaw_deg, speed }`: where a vehicle is placed. `position` is the vehicle frame's origin on the ground, so its `y` is the surface height; `speed` is the initial speed along the heading in m/s (0 for a standing start; a fly-by start exists so a test does not depend on the drivetrain reaching road speed). `note`: 1 to 80 bytes, why this start exists. Ids carry the consuming slice as a prefix (`s5a_`, `s5b_`, `s5c_`) by convention only.

**target** `{ id, material, shape, mode, collides, waypoints }`: a scripted kinematic body. `mode` is `once` (stops at the last waypoint), `loop` (last waypoint back to the first) or `pingpong`. `waypoints` is 2 to 64 of `{ position, speed }`: the target travels from each waypoint to the next at that waypoint's `speed` (m/s, 0.1 to 60: the nominal speed, see Path sampling). Its heading follows the segment it is on. The initial pose is the first waypoint.

Orientation at a waypoint depends on `collides`, because Box3D moves a kinematic body toward a target pose by a velocity it derives from the quaternion difference (body.c 1268 to 1283 at the pin, exact only for small angles) and clamps rotation to 45 degrees a step (`B3_MAX_ROTATION`, solver.c 183 to 224), so a 90 degree turn in one step is neither reached nor what a struck body should feel:
- `collides: false`, non-contact scenery: the shape filters out every contact, the pose is set directly each step (`b3Body_SetTransform`, no velocity), and the heading snaps to the next segment at the waypoint.
- `collides: true`: the pose goes through `b3Body_SetTargetTransform`, and at each waypoint the target holds its position and turns in place at `TARGET_TURN_RATE` 90 degrees a second (1.5 degrees a step at 60 Hz, far inside the clamp and the small-angle range) before the next segment starts; the dwell, |turn| / rate, is part of the path's timeline, so the pose stays a closed form of the step count.

**id**: `^[a-z][a-z0-9_]{0,39}$`. Unique across elements, markers and targets together (they are all bodies or draw items named in errors and overlays); materials and starts each have their own namespace.

The record kinds and their body types are one table in the loader (kind, the keys it takes, static or kinematic), so S5c's `props` (a dynamic body with a density) is one more row plus its fixture and refusal tests, not a new path through the loader.

### Example (a kerb 0.19 m high, half the wheel radius, in `rough.json`)
```json
{ "id": "kerb_h19", "material": "concrete",
  "shape": { "kind": "box", "half_extents": [6.0, 0.345, 3.0] },
  "position": [-42.0, -0.155, -137.0] }
```
The box spans y -0.5 to 0.19: a kerb is a block whose top is its named height and whose body is buried, so nothing about it is thin.

### Validation rules and messages
Every failure refuses the whole course with one message, `course: <file>: <path>: <what>`, where `<path>` is the JSON path with the record's id once known (`elements[17] "kerb_h19"`). It is S1's content message (`tuning: <key> <what>`) with a file and a path, built through S1's shared content module (Needs from S1).

| class | rule | message (the substring a test pins) |
|---|---|---|
| file | the source cannot supply a part or the root | `course: cannot read <file>` |
| syntax | not JSON, or root not an object | `course: <file>: json: ...` / `: must be an object` |
| keys | a key the schema does not name | `<path>.<key> is not a course key` |
| keys | a required key absent | `<path>.<key> is missing` |
| type | a number where text goes, a 2-vector where 3 | `<path>.<key> must be ...` / `must have 3 numbers, got 2` |
| range | non-finite (an exponent that overflows) | `<path>.<key> must be finite` |
| format | `format` not 1 | `format must be 1, got N` |
| id | not `^[a-z][a-z0-9_]{0,39}$` | `id "Kerb 1" must match ...` |
| id | duplicate (within a part and across parts) | `id "x" is already defined in <file> <path>` |
| parts | listed twice, missing, or empty list | `parts: "x.json" is listed twice` / `cannot read` / `must not be empty` |
| reference | material not defined | `material "tarmak" is not defined; defined: asphalt_dry, ...` (every defined id, sorted) |
| material | friction, restitution or colour out of range | `friction must be from 0 to 2, got 3` |
| shape | box half extent <= 0 | `half_extents must be greater than 0 on every axis` |
| shape | thin element: smallest local extent < `MIN_ELEMENT_SIZE` 0.2 m | `smallest size 0.05 m is under 0.2 m (it could be tunnelled; bury it deeper)` |
| shape | hull: fewer than 4 or more than 128 points | `points must be 4 to 128, got 3` |
| shape | hull: all points within one plane, or repeated (stage 1, checked in pomar so the cause is exact) | `points do not form a solid hull (all within one plane)` |
| shape | hull: Box3D returns no hull for points that are not coplanar (stage 3) | `points do not form a hull Box3D accepts` |
| shape | hull: a point is not a vertex of the built hull, read back by vertex (stage 3) | `point 5 is not a vertex of the hull (interior, or on a face or edge)` |
| shape | hull: the built hull reaches `B3_MAX_HULL_VERTICES`, faces or edges (stage 3) | `hull has 128 faces, Box3D's limit; split the element` |
| shape | profile: not counter-clockwise, not convex, repeated point | `profile must be convex and counter-clockwise (turn at point 3 goes the wrong way)` |
| shape | profile: width < 0.2, fewer than 3 points | `width must be at least 0.2` |
| placement | any world-space vertex beyond `MAX_EXTENT` 500 m of the origin | `must keep the body within 500.0 m of the origin, it reaches 612.0 m (D-BI2B7SFTJORIACPV)` |
| repeat | count outside 2..200, step zero | `repeat.count must be from 2 to 200, got 1` |
| start | `speed` outside 0..60, `yaw_deg` not finite | `speed must be from 0 to 60, got 80` |
| start | no ground within 2 mm below `position.y` (floating or buried; a ray from above, every hit collected) | `start "x": ground at (x, z) is 0.020 m, not y 0.000` |
| start | ground not level within 3 degrees | `start "x": the ground there slopes 11.3 degrees` |
| start | the envelope overlaps an element (`b3World_OverlapShape` with the envelope as a box proxy at the start's pose) | `start "x": the vehicle envelope overlaps element "kerb_h19"` |
| target | `collides` not a boolean | as types |
| start | none defined in the whole course | `course has no start` |
| target | fewer than 2 waypoints, a zero-length segment, `speed` outside 0.1..60, a round of more than a day at those speeds, unknown `mode` | `waypoints[1] is the same point as waypoints[0]` |
| target | a pose outside bounds, or a thin shape | as elements |

Deliberately not a rule: overlapping elements of different materials at the same height (stage 3 cannot know what the author meant); the census catches it (section 4). Constants named in code with their reason: `MIN_ELEMENT_SIZE` (the wheel radius is 0.375 m and Box3D's linear slop 5 mm, so anything under 0.2 m in every direction is geometry the solver can pop a wheel off), `MAX_EXTENT` (Box3D's f32 positions: at 500 m the spacing is 3e-5 m, far below the slop; beyond is milestone 2's problem), `MAX_ELEMENTS` 2000 (a part larger than that is a generator's output, not a hand-built course).

### How a later slice adds an element, with no code change
1. Add an object to the `elements` (or `markers`, `starts`, `targets`, `materials`) array of its own part, or add a part file and one name to `parts`.
2. Run the headless tests. The load tests refuse a mistake naming the record; the census and the collision probes (section 4) cover the new element without being edited, because they iterate every element.

Adding a *kind* (a cylinder, a mesh, a sensor zone, S5c's dynamic props) is a code change in one place, the record-kind table and its builder, plus a fixture and a refusal test. Ids are the handle for typed partial overrides later (`{ "id": "ice", "friction": 0.2 }` states only what changes); that mechanism arrives with S4's tuning and nothing in this format blocks it.

## 2. Layout, to scale

Reference vehicle, skelly's dry 4x4 (S2, U-GO4FAHXPAJENBQ6G): wheel radius r = 0.375 m (width 0.1875), wheelbase 2.54 m, track 1.486 m, chassis 4.64 m long (z -2.544 to 2.094) by 2.11 m wide, 1.844 m high, ground clearance 0.185 m, 1687 kg, centre of mass 0.641 m up. Static rollover limit on a flat side slope: atan((track/2) / h) = atan(0.743 / 0.641) = 49.2 degrees before suspension roll; the slide limit on dirt (effective 0.65 for the 4x4) is 33.0 degrees, so the car slides before it tips on any side slope here, and a rollover needs a trip (a kerb or a rail met while sliding): the rollover rig is built that way.

Every flat surface is at one of two heights, so coplanar overlaps never happen: **ground y = 0.00** (dirt, the base) and **paved y = +0.02** (roads, pads, lanes). The 2 cm lip where paved meets dirt is 5 % of a wheel radius and four times Box3D's linear slop. Slabs of one layer meet butt exactly, at coordinates that are multiples of 0.5 m, with no overlap. Slabs are 0.5 m thick or more, buried down to y -0.5 (ground) / -0.48 (paved).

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
(Rows between -80 and -200 repeat as drawn.) The origin is the braking line, at the middle of the straight. The base spans x -230 to 230, z -230 to 330; a perimeter wall (concrete, 2 m thick, 3 m high, outside the base) keeps vehicles and later props in. Everything is within 330 m of the origin.

### Zones
| zone | where (x, z) | what | why |
|---|---|---|---|
| base | -230..230, -230..330; top 0 | `dirt`, 1 m thick | the catch-all floor; a vehicle that leaves a zone is still on ground |
| run-up | -12..12, -200..0; paved | `asphalt_dry`, one slab | arithmetic below |
| braking lanes | z 0..200; x -12..-6 dry, -6..0 wet, 0..6 loose, 6..12 ice; paved | four 6 m slabs, 200 m long | one braking line, four grips: the same approach, only the surface differs |
| gravel trap | -12..12, 200..260; paved | `loose_gravel` | a runoff for a car that did not stop |
| end berm | -12..12, 262..266 | concrete box 3 m high | the straight ends |
| skid pad | 100..220, -60..60; paved | tiles of `asphalt_dry`; wet stripe x 150..170 over the full z; ice patch x 190..214, z -12..12 | a dry reference circle R 20 about (125, 0), x 105..145, wholly dry; circles about (160, 0) that cross a grip change mid-corner |
| jump complex | x 30..80, z -150..130 | J1 and J2 | S5b jumps and landings; W's landing |
| arena | 100..220, 100..200; paved | one dry slab | S5c head-on, tail and side contacts |
| prop yard | -220..-160, -40..40; paved | one dry slab | S5c loose props; reserved |
| rough lanes | x -130..-30, z -200..-60 | five lanes, centres x -42, -60, -78, -96, -114 | S5b bumps, kerbs, drops, rubble |
| grade ladder | x -144..-36, z 0..46; approach z -45..0 | seven hills, centres x -42, -58, ... -138 (pitch 16, 12 wide) | named grades |
| cross slopes | x -88..-24, z 70..110 | three strips | side slopes, lateral slide |
| rollover rig | x -70..-50, z 120..250 | lead-in 40 m, ice lane 60 m, run-out 30 m, nothing else within 25 m of the rails | rollover and recovery |

### Run-up and braking straight
g = 9.81 m/s2. Road speed 100 km/h = 27.78 m/s (owner), v2 = 771.6 m2/s2. The stopping distance at effective friction mu is d = v2 / (2 mu g): every tyre at its grip, no reaction time. Effective friction is the 4x4's under the milestone rule (tyre 0.775 times the surface factor):

| surface | mu (4x4) | decel m/s2 | from 100 km/h | from 60 km/h | from 50 km/h |
|---|---|---|---|---|---|
| dry | 0.775 | 7.60 | 50.7 m | 18.3 m | 12.7 m |
| wet | 0.5503 | 5.40 | 71.5 m | 25.7 m | 17.9 m |
| loose | 0.3999 | 3.92 | 98.3 m | 35.4 m | 24.6 m |
| ice | 0.1201 | 1.18 | 327.4 m | 118 m | 81.8 m |

The braking zone is 200 m: twice the 100 km/h figure for dry, wet and loose (101, 143, 197 m), room for a car that brakes at half its limit. Ice from 100 km/h cannot fit and need not; ice tests start at 50 km/h (82 m, doubled 164 m) and the start `s5a_brake_ice_50` says so.

Run-up: reaching 27.78 m/s after 200 m of constant acceleration needs 1.93 m/s2 (0 to 100 km/h in 14.4 s); W2 predicts 3.0 m/s2 for skelly's 4x4 in third gear of the high range, and the fly-by starts reach road speed with no run-up anyway. The straight is 400 m (200 run-up, 200 braking) plus the 60 m gravel trap.

### Grip patches
The `friction` column is the surface factor (content); the effective grip is what the 4x4 gets (tyre 0.775 times the factor); the factors and their reasons are PLAN.md's, copied nowhere else but this content.

| material | friction (factor) | 4x4 effective | restitution | colour | reason for the effective grip |
|---|---|---|---|---|---|
| `asphalt_dry` | 1.0 | 0.775 | 0 | mid grey | the reference road: the tyre's own rating |
| `asphalt_wet` | 0.710 | 0.5503 | 0 | dark blue-grey | wet asphalt runs 0.5 to 0.6 |
| `loose_gravel` | 0.516 | 0.3999 | 0 | tan | loose surfaces run 0.35 to 0.5 (a Coulomb value; sinking is not modelled) |
| `ice` | 0.155 | 0.1201 | 0 | pale cyan | ice runs 0.05 to 0.15; slippery but controllable |
| `dirt` | 0.839 | 0.65 | 0 | brown | packed earth 0.6 to 0.7; holds to 33.0 degrees |
| `concrete` | 1.0 | 0.775 | 0 | light grey | kerbs, ledges, banks, walls, rails |
| `rubble_rock` | 0.968 | 0.75 | 0 | dark brown | rock boxes |
| `target_orange` | 1.0 | 0.775 | 0 | orange | scripted targets |

Restitution is 0 everywhere: a landing that bounces would test Box3D's restitution threshold (1 m/s), not the suspension. Skid pad speeds at the limit, v = sqrt(mu g R): the dry reference circle, R 20 about (125, 0), gives 12.3 m/s (44 km/h) with nothing but dry asphalt under it (its outer wheels reach x 103.9, inside the pad's edge at 100, and its inner side stays 5 m west of the wet stripe); about (160, 0), every circle crosses the wet stripe twice, so on dry R 15, 30, 45 m (10.7, 15.1, 18.5 m/s, 38, 54, 67 km/h) are grip-change circles, wet R 30 gives 12.7 m/s (46 km/h), and the ice patch at R 30 gives 5.9 m/s (21 km/h). R 45 plus half a vehicle fits the 60 m half-width with 13 m to spare. Holding on a slope needs mu >= tan(angle): dirt holds the 4x4 to 33 degrees, ice to 6.8 degrees (a 12 % grade).

### Slopes of named grades (grade ladder, dirt)
A hill is one `profile` hull: up-slope, a 6 m flat top, a symmetric down-slope, toe at z = 0, buried to y -0.5. The name is the grade (rise over run); the flat top is longer than the 4x4's 4.64 m so it can sit wholly on top.
| id | grade | angle | rise | run (each side) | length | note |
|---|---|---|---|---|---|---|
| `hill_g05` | 5 % | 2.9 deg | 1.00 m | 20.0 m | 46 m | a road gradient; rolling, hill start |
| `hill_g10` | 10 % | 5.7 deg | 2.00 m | 20.0 m | 46 m | steep road; ice slides at 12 % |
| `hill_g20` | 20 % | 11.3 deg | 2.00 m | 10.0 m | 26 m | |
| `hill_g30` | 30 % | 16.7 deg | 2.10 m | 7.0 m | 20 m | |
| `hill_g45` | 45 % | 24.2 deg | 2.25 m | 5.0 m | 16 m | front bumper near the ground: approach angle |
| `hill_g60` | 60 % | 31.0 deg | 3.00 m | 5.0 m | 16 m | within the 4x4's hold on dirt (33 deg), barely |
| `hill_g100` | 100 % | 45.0 deg | 3.00 m | 3.0 m | 12 m | beyond it (tan 45 = 1.0 > 0.65): a wall |

Side slopes (`cross_g10`, `cross_g20`, `cross_g30`, 16.7 deg at most): a profile yawed 90 degrees, 12 m of slope then a 4 m shoulder, rises 1.2, 2.4 and 3.6 m, 40 m long along z (z 70..110), at x origins -40, -64 and -88; driven along z at the slope's mid-width (x origin + 6). All are below the 4x4's slide limit on dirt, so they test lateral hold and roll feel; the tip limit (49.2 degrees) is out of reach by design, see the rollover rig.

### Bumps, kerbs, edges, drops (rough lanes; names carry the height in cm; r = 0.375 m)
| feature | lane (x) | z | heights | as r | element |
|---|---|---|---|---|---|
| kerb ladder | -42 | -177 + 20 i, i = 0..5 (6 m deep, 12 m wide) | 0.05, 0.10, 0.19, 0.30, 0.375, 0.50 | 0.13, 0.27, 0.51, 0.80, 1.00, 1.33 | boxes, concrete, top at the height, buried to -0.5. 0.375 equals the radius; 0.50 cannot be climbed by wheel contact alone |
| humps | -60 | -180, -160, -140 | 0.05, 0.10, 0.15 | 0.13, 0.27, 0.40 | profile: base 4 m, top 1 m |
| washboard w1 | -60 | -120, pitch 1.2, 16 ridges (to -102) | 0.05 | 0.13 | `repeat` of a ridge profile 0.5 m base, 0.2 m top: about 12 Hz at 14 m/s, near wheel hop |
| washboard w2 | -60 | -90, pitch 2.4, 12 ridges (to -63.6) | 0.08 | 0.21 | ridge base 0.8 m: about 6 Hz at 14 m/s, body and wheel together |
| rubble | -78 | -190..-130, 14 m wide | tops 0.05..0.20 | | about 36 `rubble_rock` boxes 0.5 to 1.2 m in plan, yaw 0..360, pitch and roll within 10 deg, from a fixed seed; written by `tools/course-gen` (its seed in it) and kept as content, hand-owned after |
| causeway | -96 | -190..-134 | bank 0.6 | 1.6 | up-ramp 5 m, five banks of 8 m (concrete) with gaps of 0.4, 0.75, 1.5, 3.0 m, down-ramp 5 m. The gaps are 0.5, 1, 2 and 4 wheel diameters and the last exceeds the 2.54 m wheelbase. The gap floor is the base (0.6 m below): a car that falls in is recovered by S4's reset |
| ledges | -114 | -195..-77 | 0.5, 1.0, 2.0, 4.0 | | each: a 20 % approach ramp (run 2.5, 5, 10, 20 m), a 14 x 14 m plateau, then the drop. Drop speeds from rest, sqrt(2 g H): 3.1, 4.4, 6.3, 8.9 m/s |

Paved-to-dirt lips (0.02 m) are not named features; they are a property of the two layers.

### Jumps and landing (jump complex)
Both lanes are 16 m wide, paved, lip at z = 0, on a 144.5 m approach (z -150 to -5.5; at the 1.93 m/s2 sizing figure that is 23.6 m/s, 85 km/h, at the kicker). Flight numbers are for the ramp's angle at the lip, flat air, no suspension rebound (which moves them by a metre or two).
| id | x | kicker (rise x run, angle) | what follows | flight |
|---|---|---|---|---|
| J1 table-top | 32..48 | 1.2 x 5.5 m, 12.3 deg | 12 m gap (dirt, 1.2 m below), a 10 m table at the kicker's height (concrete), a down-ramp 1.2 x 5.5 m to the paved landing at z 27.5..130 | reaches the table above 60.5 km/h (range sin(2 theta) v2 / g = 12 m at 16.8 m/s); at 100 km/h it lands about 37.6 m past the lip, on the flat |
| J2 big air | 56..72 | 2.0 x 5.5 m, 20.0 deg | a gap to a paved landing at z 12..130 (a short jump lands on dirt, 2 m down) | at 60 km/h lands 22.6 m past the lip, at 100 km/h 55.5 m, apex 4.6 m above the lip |

The landing slabs are 102.5 m (J1) and 118 m (J2) long and 16 m wide: the 100 km/h flights plus 50 m of settling.

### Rollover and recovery (rollover rig)
A tipping car needs lateral force above the slide limit, which only a trip gives. The rig: 40 m of paved lead-in (x -68..-52, z 120..160), a 60 m ice lane (z 160..220, `ice`) with a concrete rail 1 m wide and 0.25 m high on each side (0.67 r: a trip, not a wall), and 30 m of paved run-out. A car enters at 60 km/h, a steer input slides it sideways at 0.12 g, and it meets a rail at a lateral speed of several m/s. The clear dirt 25 m beyond each rail is the room to roll and recover.

### Start points (yaw 0 unless stated; y is the surface height there)
| id | position (x, y, z) | speed | note |
|---|---|---|---|
| `s5a_standing_runup` | (0, 0.02, -195) | 0 | acceleration from rest over the whole 200 m |
| `s5a_cruise_100` | (-9, 0.02, -60) | 27.8 | road speed 2.2 s before the braking line, dry lane |
| `s5a_cruise_60` | (-9, 0.02, -60) | 16.7 | 60 km/h, for corners and braking |
| `s5a_brake_dry_100` | (-9, 0.02, -60) | 27.8 | 50.7 m limit |
| `s5a_brake_wet_100` | (-3, 0.02, -60) | 27.8 | 71.5 m |
| `s5a_brake_loose_100` | (3, 0.02, -60) | 27.8 | 98.3 m |
| `s5a_brake_ice_50` | (9, 0.02, -60) | 13.9 | 81.8 m |
| `s5a_skidpad_dry_r20` | (105, 0.02, 0) | 0 | the dry reference circle, R 20 about (125, 0), start on its west, heading +z |
| `s5a_skidpad_r15` | (145, 0.02, 0) | 0 | circle R 15 about (160, 0), start on its west, heading +z; crosses the wet stripe north and south |
| `s5a_skidpad_r30` | (130, 0.02, 0) | 0 | R 30; crosses the wet stripe north and south |
| `s5a_skidpad_r45` | (115, 0.02, 0) | 0 | R 45; its east point meets the ice patch |
| `s5a_pad_ice_run` | (202, 0.02, -50) | 11.1 | 40 km/h straight through the ice patch (24 m, 2.2 s) |
| `s5b_hill_g05` ... `s5b_hill_g100` | (-42 - 16 i, 0, -40), i = 0..6 | 0 | one per hill: a standing start 40 m before the toe |
| `s5b_kerbs_slow` / `s5b_kerbs_fast` | (-42, 0, -197) | 4.2 / 11.1 | 15 and 40 km/h at the ladder |
| `s5b_humps_60` | (-60, 0, -199) | 16.7 | |
| `s5b_washboard_w2` | (-60, 0, -99) | 22.2 | |
| `s5b_rubble_crawl` | (-78, 0, -196) | 2.8 | 10 km/h |
| `s5b_causeway` | (-96, 0, -199) | 8.3 | 30 km/h |
| `s5b_ledge_05` ... `s5b_ledge_40` | (-114, 0, before each ramp) | 3.0 | four starts |
| `s5b_jump_j1_standing` / `s5b_jump_j2_standing` | (40 / 64, 0.02, -145) | 0 | the run-up gives about 85 km/h |
| `s5b_jump_j1_70` / `s5b_jump_j2_100` | (40 / 64, 0.02, -40) | 19.4 / 27.8 | fly-by |
| `s5b_cross_g10` / `_g20` / `_g30` | (-34 / -58 / -82, 0, 60) | 5.6 | on the dirt 10 m before the strip, at its mid-width |
| `s5b_rollover_rig` | (-60, 0.02, 125) | 16.7 | 60 km/h into the ice lane |
| `s5c_yard` | (-190, 0.02, 0) | 0 | prop yard centre |
| `s5c_arena_a` / `s5c_arena_b` | (160, 0.02, 105) / (160, 0.02, 195), yaw 180 | 0 | head on, 90 m apart |
| `s5c_arena_c` | (110, 0.02, 150), yaw 90 | 0 | side-on to the line between a and b |

A start's `y` is written, then checked against the ground at load, so a start that a later element covers fails at load, not at the owner's desk.

### Markers (drawn only)
A line across the straight at z = 0 (the braking line) and a tick every 10 m along z = 10..190, both 24 m wide, 0.3 m deep, 0.005 above paved, white; a longer tick every 50 m. Posts every 10 m along both sides of the straight (x = +-13, 0.2 x 1 x 0.2 m). Skid-pad radii as short ticks around (160, 0) at R 15, 30 and 45 and around (125, 0) at R 20, every 15 degrees (rotated boxes, hence `rotation_deg`). Landing-zone ticks every 10 m.

### Scripted targets
| id | where | shape | path |
|---|---|---|---|
| `tgt_pace` | straight, x = -9 | box half extents `[1.05, 0.7, 2.3]`, `target_orange` | `once`, collides, (-9, 0.72, -190) to (-9, 0.72, 250) at 27.8 m/s: a lead car through the course in 15.8 s |
| `tgt_crossing` | straight at z = 120 | same | `pingpong`, collides, (-30, 0.72, 120) to (30, 0.72, 120) at 6 m/s: broadside across the road, 10 s each way plus a 2 s turn at each end |
| `tgt_orbit` | skid pad | same | `loop`, non-contact, (130, 0.72, -30), (190, 0.72, -30), (190, 0.72, 30), (130, 0.72, 30) at 8 m/s: a 240 m lap in 30 s, its corners snapped; it crosses the dry reference circle, so it must not collide |

Scenery for S3 (inspection, camera follow); S5c is where the collidable ones hit and are hit. Their poses are not checked for clearance against starts.

### Element count
About 150 elements after `repeat` (base and walls 5, road 9, pad 11, jumps 8, hills 7, cross 3, rough about 80 with rubble, rollover 5, yard and arena 2) and about 120 markers; each element is one body and one shape.

## 3. The free camera and the scripted target

### Free camera
View state, not simulation state: a camera value (position, yaw, pitch, speed) advanced once per frame by a pure function of (camera, camera command, frame seconds, camera tuning, course), so it runs headless. The camera command (move: right, up, forward each -1..1; look: yaw and pitch change in radians, scaled on the device side; fast; speed steps; home; next start -1/0/+1; follow -1/0/+1) comes from camera bindings that mirror S1's bindings: keys and sticks differ only there.
| input | command |
|---|---|
| W S, A D, E Q (or Space, Ctrl) | move forward/back, right/left, up/down |
| Shift | fast (times `fast_multiplier`) |
| mouse, right button held (relative mode) | look |
| gamepad | right stick look; left stick move; triggers up and down; bumper fast |
| mouse wheel | speed steps: one notch is times 1.25, clamped to `speed_min`..`speed_max` |
| Home | home: the course's `camera` pose |
| `[` and `]` | next start -1 / +1: a spot `start_offset` behind and above the start, looking along its heading |
| T | follow: cycle through none, then each target, keeping the offset in the target's frame, interpolated by `alpha` like any pose |

The camera never touches the physics world; it reads the course's starts and the targets' interpolated poses. Pitch is clamped to +-`pitch_limit_deg`. Tuning keys, a `camera` object in `content/tuning.json` validated through S1's module: `move_speed` 12, `fast_multiplier` 5, `speed_step` 1.25, `speed_min` 0.5, `speed_max` 200, `look_sensitivity_deg_per_pixel` 0.12, `pitch_limit_deg` 89, `fov_deg` 60, `near` 0.1, `far` 1200, `start_offset` `[0, 3, -8]`.

### How both stay outside the input boundary (D-F3G7J4PTL2L7V7IN)
- The sim's boundary is S1's command struct, and the sim never reads a device, a window or the frame clock. The camera is not the simulation: it has its own command, integrates over frame seconds (it is not replayed or authoritative), and no simulation module imports the camera or its bindings. S1's import check already refuses a camera module in the sim; S3 names its camera modules so that check sees them, and adds the check's own test case for a camera import.
- The target takes no command at all. Its pose is a pure function of (path, step count, step rate), so a replay of an empty command list reproduces it exactly. Before `b3World_Step`, the sim's step sets each target for the step about to be taken from the pose at tick + 1: a collidable one by `b3Body_SetTargetTransform` (the step's time, wake), a non-contact one by `b3Body_SetTransform`. The target is simulation state, deterministic, with no device and no frame clock behind it.

### Path sampling
Segment i has length L_i and nominal speed v_i, so duration T_i = L_i / v_i; a collidable target adds a dwell D_i = |turn at waypoint i| / `TARGET_TURN_RATE` before each segment but the first (and, for `pingpong`, the 180 degree turn at each end), a non-contact one none. The timeline is whole steps: the path is built for the step rate, and each segment and each dwell is round(duration x rate) steps, at least one, so every waypoint is on a step and no comparison of seconds decides which stage a step is in. **The authored speed is therefore nominal**: a segment is covered in the steps its duration rounds to (an error of half a step in time, except where the one-step minimum applies: a 0.1 m leg at 60 m/s is 0.1 steps and gets 1, 0.9 steps off). `TARGET_TURN_RATE` is nominal in the same way: a dwell is round(|turn| / rate x step rate) steps, at least one, so a small turn is turned faster than the rate, and a round is held to a day at the nominal speeds at load, which with the 0.1 m/s floor keeps its steps far inside an int. `once`: clamp the step to the round's length. `loop`: the step modulo the length, the last segment running from the last waypoint to the first. `pingpong`: the round is forward then back along the same segments at the same speeds. Position interpolates linearly within the segment by step / segment steps and holds during a dwell; heading is the segment's direction, turning by the shorter way at the fixed rate during a dwell. The pose at step n is a closed form of n, never an accumulated sum, so it cannot drift.

## 4. Tests (headless, `pomar test`: no window, no GPU)
Refusal tests follow S1's pattern: mutate a known-good text, check that the mutation applied, expect a refusal naming the cause.

**Fixtures.** A small fixture course beside the tests (a root and one part: two materials, one box element, one profile element, one steep profile of 50 degrees, one marker, one start, a collidable and a non-contact target), not the shipped course, so editing the shipped content never breaks a refusal test. Geometry fixtures for the world checks: two slabs of different materials overlapping at one height (the census must fail), two slabs butt-joined at a 0.5 m seam (it must pass), and a start buried in a box (the start check must fail).

**Load tests (pure, stages 1 and 2)**
- the shipped course loads, every part, with the element count within a wide band (100..400);
- the fixture loads and every field reads back;
- one refusal per row of the rules table, naming `<file>: <path>` and the cause: unreadable part and root, not JSON, root not an object, an unknown key in each record kind (a typo such as `half_extent`), a missing key in each, wrong type, wrong vector length, a non-finite number (`1e999`), `format` 2, a bad id, a duplicate id in one part and across two, duplicate, missing or empty `parts`, an undefined material (the message lists the defined ones), friction -1 and 3, colour 1.5, a zero half extent, an element thinner than 0.2 m, hulls of 3 and 129 points, a clockwise, concave or repeated-point profile, a position at 600 m, `repeat.count` 1 and 201, a zero `repeat.step`, a start at speed 80, a target with one waypoint, with two equal waypoints, with speed 0, and with mode `"bounce"`.

**Build tests (Box3D world, stage 3)**
- a hull of coplanar points is refused in stage 1; a hull with an interior point is refused naming the point, found by reading the built hull's vertices back (below) and comparing them with the authored points; a start 0.1 m in the air, buried, on a 10 degree slope, and inside a box are each refused naming the start (and, for the last, the element, found by the envelope overlap query);
- the world has one body per element and instance, named by id, and every element's drawing vertices equal its hull's vertices;
- **surface census**: cast a ray down from y = 50 with `b3World_CastRay` and a callback that collects every hit (not the closest only), on a 1 m grid across the paved zones and a 4 m grid elsewhere, the grid offset by 0.25 m so no ray lands on the 0.5 m seam lattice where two slabs share an edge. At every grid point the two highest hits are 1 mm or more apart in y or share a material (no coplanar ambiguity), and every point inside -230..230 x -230..330 hits something (no hole to fall through). The overlap fixture fails it and the butt-joined fixture passes;
- **seam**: a sphere of radius 0.375 m, rolling at 14 m/s, crosses each butt seam of equal-height slabs (run-up to lanes, lane to lane, pad tiles; slope transitions such as ramp toes are not seams and are left out). Its settled height above the surface is measured over a stretch at least 5 m from any seam, and the seam displacement is its height's deviation from that baseline within 1 m either side of the seam: within 3 mm (a wheel must not jump at a seam). Every wheel is put down 9 m before its seam, so each crossing has one run and one phase, from the side whose stretch 5 to 7 m before the seam is 5 m or more from every other seam, the parallel ones beside the line included: a lane's seam with the gravel trap is rolled from the trap, as along the lane's middle the lanes' own seams run 3 m beside it. A lane is 6 m wide, too narrow for that run or for a baseline 5 m from any seam, so a lane-to-lane crossing starts on the lane beyond, over a paved seam 6 m before the measured one, and takes its baseline on a flat seamless slab of the lane's material, paved as the course is (owner, drive-calls/pomar-s3-ground); on every other seam that slab's baseline is the course's own within 0.1 mm. The seams are paved (D-BI2B7SFTJORIACPV, Risks); a lane put back as a box of its own fails the test. A crossing can be smooth at its one phase over an edge Box3D has not joined, so each seam is also asked of the mesh as built: along its whole shared edge, the two slabs' top triangles share their edges' welded vertices, wound one each way.

**Placing probes, with no per-element code.** For each element, find exposed top points: its local bounding-box centre and four quarter points, each a collecting ray down from y = 50 whose highest hit is on that element (an element with none is dead content, `element "x" is entirely covered`). A probe goes there only if `b3World_OverlapShape` finds its drop volume (the probe's box from the hit up to 0.5 m above its top) clear of every other element; points are at least 1 m apart, and all probes share one world. A probe whose footprint corners, each tested by a ray, all hit the same element within 1 mm of the centre's plane is *supported*; any other is a probe on an edge, a ridge or a narrow top.

**Collision probe (every element).** A 0.4 m cube (density 200, friction 1.0, the reference tyre of the friction rule, so the effective grip is the surface's factor), dropped with its base 0.5 m above the hit, stepped 4 s (240 steps at 60 Hz). On every element: the cube's centre never goes below the element's surface along the drop ray by more than 8 mm (no tunnelling; 5 mm slop plus margin). On a supported, flat (normal within 1 degree of vertical) footprint: it is asleep or below 0.01 m/s, its centre at hit height plus 0.2 within 8 mm. Unsupported probes assert only no tunnelling, since a cube on a ridge or an edge rightly tips off.

**Planar friction (grip slabs and slopes).** A low, broad slider (a box 1.0 x 0.1 x 1.0 m, density 200, friction 1.0) with its rotation locked (Box3D's motion locks on all three angular axes), so it slides and cannot tip or roll, and friction is the only thing measured:
- flat grip slabs (dry, wet, loose and ice lanes, and the dirt): started at 8 m/s along +z, its stopping distance is within 10 % of v2 / (2 mu_eff g), with mu_eff the surface factor (dry 3.26 m, ice 21.0 m; the lanes are 200 m). The measured values are reported too, so W and S4 see what Box3D does.
- slopes (the grade ladder and the fixture's 50 degree slope), set on a supported footprint with theta the normal's angle from vertical: at rest if tan(theta) < 0.8 mu_eff, travelled 1 m or more if tan(theta) > 1.25 mu_eff, the band between not asserted. On the dirt ladder (factor 0.839) that asserts g05..g60 hold and leaves g100 in the band; the fixture's slope asserts a slide.

A new element is covered by adding it; no test edit.

**Camera and target (pure)**
- the camera: 1 s of forward move at `move_speed` 12 moves 12 m along the heading; fast multiplies; look clamps pitch at the limit; wheel steps clamp speed; the same commands give the same state twice; next start wraps and places the camera at `start_offset` in the start's frame; home restores the pose; the shipped course's home pose projects the base's eight corners inside 90 % of the half-field at the tuned field and a 4:3 window;
- the path: `once` holds at the end, `loop` repeats with period T, `pingpong` returns at 2T; headings follow the segments; positions at 5 sampled ticks match hand-computed values; per-segment speeds time each segment by L/v; a collidable path's dwell holds position and turns by the shorter way at `TARGET_TURN_RATE`, and a non-contact path's heading snaps at the waypoint;
- the kinematic bodies (world): for each kind, at the step before a waypoint, at it, mid-dwell (collidable) and 30 steps after, the body's position is within 1 mm and its heading within 0.1 degree of the path's pose; the non-contact target generates no contact with a body placed on its path; after 600 sim steps with the idle command both are within those bounds of the path's pose at 600; two sims stepped identically have bit-identical target and probe poses (determinism).

Timing: about 150 probes for 240 steps plus seam, friction and census is a few seconds in one world. `pomar test` runs each test in its own process with a 10 s default timeout (S1), so the world tests set their timeout, and the measured time goes into the learning's performance dimension.

## What S3 needs from S1, B and W (stated, so a change there is seen)
- **S1, content module:** whole-file refusal, every key required, unknown key an error, the message naming the key; `Reader.open` already takes text. S3 needs it to take a prefix (`course: <file>:`) and a JSON path; if it only knows its present form, S3 widens it in the module, not around it. Part files come through S3's source interface, never a path read inside content.
- **S1, sim and stepper:** S1 leaves one stand-in with a yaw-only pose and its own integration; S3 replaces it with the Box3D world it owns (Approach), per-body poses with full rotation, and `alpha` across them, keeping S1's fixed step and command boundary.
- **S1, import check and layout:** the camera and its bindings sit on the input/render side; the course file loader sits outside content.
- **S1, render contract:** transform, mesh, camera. S3 needs per-vertex colour and one static course mesh plus a few boxes moved by interpolated pose; colour comes from S2's extension (S2 owns it, PLAN.md).
- **B, binding:** B has world, body, box hull, hull shape, sphere shape, step, mass data and `world_is_valid`, and mirrors `b3HullData` with `vertex_count` and `point_offset`. S3 adds to B's module, with B's layout test for each new struct and no adapter: `b3CreateHull` and `b3DestroyHull`; the hull's vertices read in pomar by reproducing Box3D's inline `b3GetHullPoints` (the points at `point_offset` bytes from the hull), with a test that compares them with a box hull's known corners; `b3World_CastRay` with its collecting callback and result, `b3World_OverlapShape` with a shape proxy, `b3Shape_GetBody`, `b3Body_SetName`, kinematic bodies with `b3Body_SetTargetTransform` and `b3Body_SetTransform`, the body definition's motion locks, the shape filter, and `b3ShapeDef.baseMaterial` (friction, restitution, rolling resistance, user material id).
- **W, first PR:** the import boundary that lets the sim reach B's binding, and the world settings (gravity, step, sub-steps, workers and the friction callback) in one shared module; S3's world is created through it, so a test world and the game's world cannot differ. Until it lands, stages 1 and 2, the camera and the target path are S3's work.

## Alternatives considered
- **One `course.json` with all elements.** Rejected: S5a, S5b and S5c add to it in parallel and conflict on every merge.
- **Heightfield or authored mesh terrain.** Out by D-BI2B7SFTJORIACPV; `shape.kind` is where milestone 2 adds it. The mesh the build generates for a paved region is not authored terrain: the content still holds only boxes and hulls.
- **A generator in code (procedural rubble, washboards).** `repeat` covers regular repetition; rubble is laid out by `tools/course-gen`, an offline authoring aid with a fixed seed whose output is byte-identical on every run, and kept as JSON, so the game carries no random generator; the JSON remains the maintained source and a hand edit to it is as good as an edit to the script.
- **Patches as raised overlays** (a 1 cm step per patch): rejected, the step becomes a bump at every grip change and contaminates the grip tests.
- **A separate visual description.** Rejected: drift.
- **A start's y looked up at load.** Rejected: an explicit y checked against the ground catches a later element that moves the surface under a start.
- **The target consuming commands like a vehicle** (S5c's second 4x4 does): kept apart; a target is geometry on a path.
- **Surface values as absolute coefficients with a tyre of 1.0** (the retired rule): replaced by the milestone's rule, so the 4x4's tyre is skelly's, read and not replaced (D-VI6GHHVTED4CSCEW).

## Risks
- **Thin geometry and tunnelling.** Box3D's continuous collision is on by default with 4 sub-steps. At 100 km/h a vehicle moves 0.46 m a step; the 6 m deep kerbs and 2 m walls are far deeper than that. The danger is geometry thin in the direction of travel: `MIN_ELEMENT_SIZE` holds every element to 0.2 m, and every kerb, bump and hump is a buried block, never a slab of its stated height. The smallest named feature (0.05 m) is ten times the slop; the collision probes exercise each. S5c's dynamic props and a 60 m/s target are what could still tunnel.
- **Ghost collisions at butt seams.** Adjacent boxes with coplanar tops expose an internal edge a wheel can catch, and butted boxes threw the seam test's wheel by up to 261 mm. D-BI2B7SFTJORIACPV takes the mesh: the build paves each region as one generated mesh with per-triangle materials, shared vertices and Box3D's internal-edge handling, while the content stays boxes and hulls. The seam test measures every seam against 3 mm; a box meeting a paved region at its height would still be a seam, as a wheel settles about 5 mm lower on a box than on a mesh.
- **Hull limits.** At most 128 vertices, faces and edges (`B3_MAX_HULL_*`); the build must not silently thin a hull, so every authored point must be a vertex and a profile has at most 32 points. Concave terrain is several convex elements; the loader can detect a point that is not a vertex, not an author's concave intent. Coplanar points are refused in pomar before Box3D sees them, so a null `b3CreateHull` and a hull that dropped points at a limit each get their own message. Box3D copies a hull into the world's database when the shape is made, so the loader frees its own.
- **Friction.** The callback multiplies, so the stored factors depend on it: a world created without the shared settings would mix by Box3D's geometric mean and give ice 0.39 instead of 0.155 for the slider. Every world S3 builds comes from W's settings module, and the friction test catches a world that does not. A tyre straddling two lanes has two contacts with their own friction: physical, and a split-grip braking case for free.
- **Overlapping surfaces at one height** produce two manifolds with different friction for one contact; the two-layer rule and the census prevent it.
- **Precision.** 500 m limits positions to a spacing of 3e-5 m; hulls carry small local coordinates. Drawing the 560 m base from 0.1 m near to 1200 m far may z-fight markers 5 mm above paved at distance; decided against the render, not here.
- **Kinematic targets.** `b3Body_SetTargetTransform` sets the velocity that reaches the pose in one step, so a collidable target's turns are bounded (format) and its pose error is tested; a struck target behaves as infinite mass (intended, recorded so S5c does not read it as a bug). A non-contact target set by `b3Body_SetTransform` carries no velocity, so it must never touch anything, which its filter and test hold it to.
- **The giant base slab.** One 460 x 560 m box overlaps every broadphase query; fine for a static body, a content change if a profiler ever points at it.

## Open questions
Settled by the owner and lead on the Goose line, and carried: road speed 100 km/h; separate zones off one straight; every feature stays; realistic grip with ice at 0.12. The dry figure is the tyre's 0.775, the owner's call (PLAN.md, Tyre friction rule).

Settled in wave A's design review: targets snap at waypoints only when they cannot collide and turn at a bounded rate when they can (the format above); S3 owns the sim's Box3D world (PLAN.md).

Settled by the owner (drive-calls/pomar-m1-wave-a, 2026-12-16):
1. **Drawing as designed:** a world-space 10 m checker in the ground's shader (render only, helps perceive speed), the colours above, and markers in the first drawing.
2. **Camera keys and gamepad layout** as designed, provisional defaults.

## Carried harvest (to promote at this slice's finalize, each confirmed here first)
- decision: the proving ground is a multi-part JSON course drawn from its collision points, with two flat layers (ground 0, paved +0.02) so no surfaces are coplanar.
- decision: a scripted target is simulation state, a pure function of the step count, snapped when it cannot collide and turned at a bounded rate when it can; the free camera is view state with its own command boundary.
- backlog: S5c's loose props need a `props` row and a dynamic body kind in the course's record-kind table.
