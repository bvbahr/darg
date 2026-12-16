// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The proving ground as data (content/course/): static bodies of convex shapes, drawn-only markers,
// named start points, scripted targets and loose dynamic props. course_load.goose reads and checks it; course_world.goose
// builds it into a physics world. Every shape is held as the points of its convex hull, in its body's
// frame, so what collides and what is drawn come from the same points.

namespace course;

import frame;
import physics;
import target;

// The one format version read; any other is refused, never migrated.
let FORMAT = 1;

// The longest id. A repeated element's instances add "_" and a number, so they get room for it.
let MAX_ID = 40;
let MAX_INSTANCE_ID = 44;

// The most props a course holds: the simulation keeps each one's pose for drawing in a fixed list.
let MAX_PROPS = 256;

// Shapes thinner than this in every direction are a tyre-width of geometry the solver could pop a
// wheel off or tunnel through: the wheel radius is 0.375 m and Box3D's linear slop 5 mm.
let MIN_ELEMENT_SIZE: f32 = 0.2;
// Box3D positions are f32: within 500 m of the origin they are 3e-5 m apart, far below the 5 mm slop.
// Beyond that is milestone 2's problem (D-DD5YX23AM4W3IDTS).
let MAX_EXTENT: f32 = 500.0;

// Where a record was written: the part file and its JSON path, with its id once known, as an error
// names it (`elements[17] "kerb_h19"`).
struct Origin { part: i64, path: u8[..64] }

// The kind a shape was written as; each becomes hull points.
enum Kind { Box, Hull, Profile }

// The hull points `first` to `first + count` of the course's point pool, in the body's frame.
struct Shape { kind: Kind, first: i64, count: i64 }

struct Material {
    id:                 u8[..MAX_ID],
    origin:             Origin,
    friction:           f32,  // against a tyre of friction 1.0: the world multiplies the two
    restitution:        f32,
    rolling_resistance: f32,
    color:              float3,
}

// A static, collidable, drawn body.
struct Element {
    id:          u8[..MAX_INSTANCE_ID],
    origin:      Origin,
    material_id: u8[..MAX_ID],
    material:    i64,  // into the course's materials, once every part is read
    shape:       Shape,
    transform:   physics::Transform,
}

// A drawn-only box: lines, ticks and posts that never collide.
struct Marker {
    id:        u8[..MAX_INSTANCE_ID],
    origin:    Origin,
    color:     float3,
    shape:     Shape,
    transform: physics::Transform,
}

// Where a vehicle is placed: its frame's origin on the ground, heading along `yaw` (radians about up
// from frame::FORWARD), moving at `speed` m/s along the heading.
struct Start {
    id:       u8[..MAX_ID],
    origin:   Origin,
    note:     u8[..80],
    position: float3,
    yaw:      f32,
    speed:    f32,
}

// A kinematic body moved along its path by the simulation's step count (target.goose).
struct Target {
    id:          u8[..MAX_INSTANCE_ID],
    origin:      Origin,
    material_id: u8[..MAX_ID],
    material:    i64,
    shape:       Shape,
    path:        target::Path,
}

// A loose dynamic body: it starts at rest where it is authored and is moved by what touches it. Its
// weight is given as exactly one of a mass or a density, the other 0 (course_load.goose refuses both
// and neither).
struct Prop {
    id:          u8[..MAX_INSTANCE_ID],
    origin:      Origin,
    material_id: u8[..MAX_ID],
    material:    i64,
    shape:       Shape,
    transform:   physics::Transform,
    mass:        f32,  // kilograms
    density:     f32,  // kilograms per cubic metre
}

// The space the largest vehicle needs above its start, in the vehicle's frame.
struct Envelope { min: float3, max: float3 }

// The free camera's first pose; angles in radians.
struct Viewpoint { position: float3, yaw: f32, pitch: f32 }

root struct Course {
    name:      u8[..40]      = "",
    envelope:  Envelope      = Envelope { min: float3_0, max: float3_0 },
    camera:    Viewpoint     = Viewpoint { position: float3_0, yaw: 0.0, pitch: 0.0 },
    parts:     u8[..48][>..] = [],
    materials: Material[>..] = [],
    elements:  Element[>..]  = [],
    markers:   Marker[>..]   = [],
    starts:    Start[>..]    = [],
    targets:   Target[>..]   = [],
    props:     Prop[>..]     = [],
    points:    float3[>..]   = [],
}

// Where `o` was written, as an error names it.
fn place(c: const Course&, o: Origin) -> u8[] {
    return str(c.parts[o.part], ": ", o.path);
}

fn points(c: const Course&, s: Shape) -> const float3[:] {
    return c.points[s.first..s.first + s.count];
}

// The pose a target starts from.
fn start_pose(t: const Target&) -> physics::Transform {
    return target::pose_at(t.path, 0, 1);
}

// The index of the start named `id`, or NO_START.
fn start_named(c: const Course&, id: const u8[:]) -> i64 {
    for s, i in c.starts {
        if s.id == id { return i; }
    }
    return NO_START;
}

let NO_START = -1;

// The heading of a start: frame::FORWARD turned by its yaw.
fn rotation(s: const Start&) -> physics::Quat {
    return physics::quat_axis_angle(frame::UP, s.yaw);
}
