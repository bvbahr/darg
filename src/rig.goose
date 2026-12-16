// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The figures a car on four wheel joints is built from (car.goose), each taken from the one place that
// holds it: the chassis's mass and boxes from the assembly (assembly.goose), each road wheel's place,
// size, grip, brakes, drive and travel from the typed vehicle (vehicle.goose), the ride, lock and
// rolling resistance skelly keeps in code from vehicle_tuning.goose, and what only darg's joints need
// from darg's tuning. A rig is a plain value, so a test changes one figure of a copy and builds that.

namespace rig;

import assembly;
import exception;
import glb;
import mass;
import math;
import sources;
import tuning;
import vec;
import vehicle;
import vehicle_tuning;
import wheel;

// The corners' order, and how many there are. Left is +x, the vehicle frame's.
let FRONT_LEFT = 0;
let FRONT_RIGHT = 1;
let REAR_LEFT = 2;
let REAR_RIGHT = 3;
let CORNERS = 4;
let CORNER_NAMES = ["front left", "front right", "rear left", "rear right"];

// The most torque points and forward gears a rig holds: skelly's 4x4 has 5 of each.
let MAX_CURVE = 16;
let MAX_GEARS = 10;

struct Chassis {
    mass:     f32,
    center:   float3,  // of mass, in the vehicle frame
    inertia:  float3,  // about the centre: pitch (x), yaw (y), roll (z)
    friction: f32,
}

// One road wheel and what holds it. `site` is its hub at the loaded rest, in the vehicle frame.
struct Corner {
    fitting:     i64,            // the wheel's, into the assembly's fittings, which draws it
    site:        float3,
    tyre:        wheel::Tyre,
    share:       f32,            // of the chassis's weight it carries at rest
    droop:       f32,            // travel below the loaded rest
    bump:        f32,            // travel above it
    steered:     bool,
    brake:       vehicle::Brake,
    drive_share: f32,            // of the gearbox's output torque; 0 for a wheel nothing drives
    final_drive: f32,            // of the leg that drives it; 0 for a wheel nothing drives
}

// The ride a driver feels: the body's frequency and damping ratio on its springs (suspension.goose).
struct Ride { hertz: f32, damping_ratio: f32 }

// `centre_lock` is the angle of a wheel on the car's centreline at full lock, from which Ackermann gives
// each steered wheel's (`steering_angles`); `limit` stops a wheel at the inner wheel's full lock.
struct Steering { hertz: f32, damping_ratio: f32, max_torque: f32, limit: f32, centre_lock: f32 }

// The engine's torque curve, points (rpm, N m) with revs rising, and the gears it drives through.
struct Drive {
    idle:    f32,
    redline: f32,
    curve:   float2[..MAX_CURVE],
    ratios:  f32[..MAX_GEARS],  // forward, falling
    reverse: f32,
}

// What the air does to a car (car::drag): its density, the car's drag coefficient and its frontal area.
struct Air { density: f32, coefficient: f32, area: f32 }

struct Rig {
    chassis:         Chassis,
    corners:         Corner[CORNERS],
    ride:            Ride,
    steering:        Steering,
    hold:            wheel::Hold,
    drive:           Drive,
    air:             Air,
    standing_height: f32,  // how far the vehicle frame's origin stands above level ground at rest
}

// Reads the vehicle darg's tuning `t` names from the pinned sources into `v`, `a` and `meshes`, with the
// stand-ins for skelly's code constants, and derives its rig, the chassis's boxes appended to `boxes`.
// Throws a message naming what it refuses.
fn load(v: vehicle::Vehicle&, a: assembly::Assembly&, meshes: glb::Meshes&, boxes: mass::Box[>..]&,
        t: tuning::Vehicle) -> Rig {
    var s = sources::Sources { .. };
    sources::locate(s);
    vehicle::load(v, a, meshes, s, t.blueprint);
    let vt, err = vehicle_tuning::read(vehicle_tuning::PATH, s.skelly_commit);
    guard err.len == 0 else { exception::throw(copy(err)); }
    return derive(v, a, vt, t, boxes);
}

// `load`, with what it refuses as an error, empty on success.
fn read(v: vehicle::Vehicle&, a: assembly::Assembly&, meshes: glb::Meshes&, boxes: mass::Box[>..]&,
        t: tuning::Vehicle) -> Rig, u8[] {
    var r = default<Rig>();
    fn attempt() { r = load(v, a, meshes, boxes, t); }
    var refusal: u8[>..] = [];
    exception::try<u8[]>(attempt) { message => refusal.append(message); };
    return r, refusal;
}

// The rig of vehicle `v`, assembled as `a`, its chassis's collision boxes appended to `boxes` in the
// vehicle frame. Throws a message naming what it refuses.
fn derive(v: vehicle::Vehicle&, a: assembly::Assembly&, vt: vehicle_tuning::VehicleTuning, t: tuning::Vehicle,
          boxes: mass::Box[>..]&) -> Rig {
    let body = assembly::chassis(a);
    for f in a.fittings {
        if !f.spin { boxes.append(a.boxes[f.body.boxes.first..f.body.boxes.first + f.body.boxes.count]); }
    }
    for k in a.stowed { boxes.append(a.boxes[k.body.boxes.first..k.body.boxes.first + k.body.boxes.count]); }
    var r = Rig {
        chassis: Chassis { mass: body.mass, center: body.centre, inertia: body.inertia, friction: t.chassis_friction },
        corners: [default<Corner>(); CORNERS],
        ride:    Ride { hertz: vt.spring_hz, damping_ratio: vt.damping_ratio },
        steering: Steering { hertz: t.steering.hertz, damping_ratio: t.steering.damping_ratio,
                             max_torque: t.steering.max_torque, limit: 0.0, centre_lock: vt.steering_lock },
        hold:            t.hold,
        drive:           drive(v),
        air:             Air { density: vt.air_density, coefficient: vt.drag_coefficient, area: frontal_area(a) },
        standing_height: vehicle::standing_height(v),
    };
    place_corners(r, v, a, vt, t, body.centre);
    guard tan(r.steering.centre_lock) * half_track(r) < wheelbase(r) else {
        exception::throw("steering_lock turns the car about a point inside its track");
    }
    let inner, _ = steering_angles(r, 1.0);
    r.steering.limit = inner;
    refuse_infinite_brakes(r, t.brake_scale);
    return scale_brakes(r, t.brake_scale);
}

// Throws, naming the tuning key, when `scale` takes a wheel's pedal torque out of range: a scale that is
// positive and finite, for its own part, can still multiply a torque to infinity.
fn refuse_infinite_brakes(r: Rig, scale: tuning::BrakeScale) {
    for i in CORNERS {
        let front = i < REAR_LEFT;
        guard is_finite(r.corners[i].brake.pedal * (if front { scale.front } else { scale.rear })) else {
            exception::throw(str("vehicle.brake_scale.", if front { "front" } else { "rear" },
                                 " makes an infinite pedal torque at the ", CORNER_NAMES[i], " wheel"));
        }
    }
}

// The rig with each axle's pedal brake torque multiplied by its share of `scale`. The handbrake keeps the
// vehicle's torque: the scale is the pedal's balance, which the tuning keeps tunable apart from the content.
fn scale_brakes(r: Rig, scale: tuning::BrakeScale) -> Rig {
    var out = r;
    for i in CORNERS { out.corners[i].brake.pedal *= if i < REAR_LEFT { scale.front } else { scale.rear }; }
    return out;
}

// Each road wheel at the corner its site puts it on: ahead of or behind the wheels' middle, left or
// right of it. A vehicle with other than one wheel at each corner is refused.
fn place_corners(r: Rig&, v: vehicle::Vehicle&, a: assembly::Assembly&, vt: vehicle_tuning::VehicleTuning,
                 t: tuning::Vehicle, centre: float3) {
    guard v.wheels.len == CORNERS else {
        exception::throw(str(a.vehicle, ": a rig has ", CORNERS, " road wheels, the vehicle ", v.wheels.len));
    }
    var middle = float3_0;
    for w in v.wheels { middle += w.axle / CORNERS as f32; }
    let shares = vehicle::static_load_shares(v, centre, vt.min_load_share);
    var placed = [false; CORNERS];
    for w, i in v.wheels {
        let fitting = a.fittings[w.fitting];
        let corner = (if w.axle.z > middle.z { FRONT_LEFT } else { REAR_LEFT }) + (if w.axle.x > middle.x { 0 } else { 1 });
        guard !placed[corner] else { exception::throw(str(a.vehicle, ": ", fitting.id, " is a second wheel at one corner")); }
        placed[corner] = true;
        guard w.hanger != vehicle::NONE else { exception::throw(str(a.vehicle, ": ", fitting.id, " hangs from no suspension")); }
        let travel = articulation(v.hangers[w.hanger].suspension) / 2.0;
        let leg = w.leg;
        r.corners[corner] = Corner {
            fitting:     w.fitting,
            site:        w.axle,
            tyre:        tyre(a, fitting, w, vt, t),
            share:       shares[i],
            droop:       travel,
            bump:        travel,
            steered:     w.steered,
            brake:       w.brake,
            drive_share: if leg == vehicle::NONE { 0.0 } else { v.legs[leg].share / wheels_on(v, leg) },
            final_drive: if leg == vehicle::NONE { 0.0 } else { v.legs[leg].final_drive },
        };
    }
    for c in CORNERS {
        guard r.corners[c].steered == (c < REAR_LEFT) else {
            exception::throw(str(a.vehicle, ": a rig steers its front wheels and no other"));
        }
    }
}

// How far a suspension lets a wheel travel, end to end.
fn articulation(s: vehicle::Suspension) -> f32 {
    match s {
        Solid solid => { return solid.articulation; },
        Bogie bogie => { return bogie.articulation; },
    }
}

fn wheels_on(v: vehicle::Vehicle&, leg: i64) -> f32 {
    var n = 0;
    for w in v.wheels { if w.leg == leg { n++; } }
    return n;
}

// The tyre: the export's wheel, its mass on its hub with the inertia its boxes give about the hub, and
// Box3D's one friction the mean of skelly's two grips (multiplied by the ground's, sim::FRICTION_MIXING).
fn tyre(a: assembly::Assembly&, fitting: assembly::Fitting, w: vehicle::Wheel, vt: vehicle_tuning::VehicleTuning,
        t: tuning::Vehicle) -> wheel::Tyre {
    let own = mass::assembled([fitting.body], a.boxes);
    return wheel::Tyre {
        mass:               w.mass,
        inertia:            own.inertia + mass::cuboid(own.mass, float3_0, own.centre - w.axle),
        radius:             w.radius,
        width:              w.width,
        friction:           0.5 * (w.tyre.longitudinal.friction + w.tyre.lateral.friction),
        rolling_resistance: vt.rolling_resistance,
        sides:              t.tyre_sides,
    };
}

// The span of the collision boxes of every fitting, wheels included, across the car and up it: the frontal
// area skelly takes its drag from (`driveline.ts:37–41`, over `carModel.ts:243`'s `boxes`).
fn frontal_area(a: assembly::Assembly&) -> f32 {
    var low = float2 { INF, INF };
    var high = float2 { -INF, -INF };
    for f in a.fittings {
        for i in f.body.boxes.count {
            let b = a.boxes[f.body.boxes.first + i];
            low = float2 { min(low.x, b.min.x), min(low.y, b.min.y) };
            high = float2 { max(high.x, b.max.x), max(high.y, b.max.y) };
        }
    }
    guard high.x > low.x && high.y > low.y else {
        exception::throw(str(a.vehicle, ": has no collision boxes to give it a frontal area"));
    }
    return (high.x - low.x) * (high.y - low.y);
}

fn drive(v: vehicle::Vehicle&) -> Drive {
    guard v.curve.len <= MAX_CURVE && v.ratios.len <= MAX_GEARS else {
        exception::throw(str("a rig holds up to ", MAX_CURVE, " torque points and ", MAX_GEARS, " gears"));
    }
    var d = Drive { idle: v.engine.idle, redline: v.engine.redline, curve: [], ratios: [], reverse: v.gearbox.reverse };
    d.curve.append(v.curve);
    d.ratios.append(v.ratios);
    return d;
}

// --- the geometry the steering and the tests follow -------------------------------------------------

fn front_z(r: Rig) -> f32 { 0.5 * (r.corners[FRONT_LEFT].site.z + r.corners[FRONT_RIGHT].site.z) }

fn rear_z(r: Rig) -> f32 { 0.5 * (r.corners[REAR_LEFT].site.z + r.corners[REAR_RIGHT].site.z) }

fn wheelbase(r: Rig) -> f32 { front_z(r) - rear_z(r) }

// Half the steered axle's track.
fn half_track(r: Rig) -> f32 { 0.5 * (r.corners[FRONT_LEFT].site.x - r.corners[FRONT_RIGHT].site.x) }

// The whole car's mass, its wheels with it.
fn total_mass(r: Rig) -> f32 {
    var m = r.chassis.mass;
    for c in r.corners { m += c.tyre.mass; }
    return m;
}

// The angles of the left and right front wheels for a steer command from -1 (right lock) to 1 (left
// lock): Ackermann, both tangent to circles about one point on the rear axle's line, the command scaling
// the tangent of the centreline wheel's angle, so half a command is about half the turn at any speed.
fn steering_angles(r: Rig, steer: f32) -> f32, f32 {
    let turn = abs(clamp(steer, -1.0, 1.0)) * tan(r.steering.centre_lock);
    let l = wheelbase(r);
    let h = half_track(r);
    let inner = atan(l * turn / (l - h * turn));
    let outer = atan(l * turn / (l + h * turn));
    if steer >= 0.0 { return inner, outer; }
    return -outer, -inner;
}
