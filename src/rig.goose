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

// The engine's torque curve, points (rpm, N m) with revs rising, and the gears it drives through. `braking`
// is the engine's drag at the redline with the throttle shut (N m); `margin` the share a gear must pull over
// the held one for the automatic rule to shift to it (the box's own, or the bench's for a manual box); and
// `shift_seconds` how long a shift holds the clutch open, 0 where the tuning has shifts instant.
struct Drive {
    idle:          f32,
    redline:       f32,
    curve:         float2[..MAX_CURVE],
    ratios:        f32[..MAX_GEARS],  // forward, falling
    reverse:       f32,
    braking:       f32,
    margin:        f32,
    shift_seconds: f32,
}

// What the air does to a car (car::drag): its density, the car's drag coefficient and its frontal area.
struct Air { density: f32, coefficient: f32, area: f32 }

// The most wheels a shaft of a typed coupling turns together: all of the rig's.
let MAX_SHAFT_WHEELS = CORNERS;

// The most couplings a rig holds: room for a second beside the 4x4's one transfer case.
let MAX_LINKS = 2;

// The torque a coupling can pass at most, in N m about its own shaft (a prop shaft for the centre, a
// half-shaft for an axle's lock): what a transfer case's and a locking differential's clutches could hold,
// well above what the 4x4's engine puts through either.
let CENTRE_MAX_TORQUE:    f32 = 4000.0;
let AXLE_LOCK_MAX_TORQUE: f32 = 4000.0;

// A shaft a coupling turns: the corners it reaches and, for each, the gain from the shaft to it. A torque on
// the shaft is the gain times that torque on the wheel, and the shaft's speed is the wheels' speeds times
// the same gains, so a gain is the wheel's share of the shaft and its final drive over its wheels, as
// skelly's `couplingsOf` has it (`vehicleDriveline.ts:955–963`): torque and speed are dual, so a shaft's
// work is the wheels'.
struct Shaft { corners: i64[..MAX_SHAFT_WHEELS], gains: f32[..MAX_SHAFT_WHEELS] }

// A coupling of the typed vehicle (`Vehicle.outputs`, `Vehicle.coupled_legs`): two shafts turned together.
struct Link { a: Shaft, b: Shaft }

// How the driveline passes torque between wheels: the axles' differential, and what a mechanism test may set
// on a copy of the rig to take one mechanism out alone and see its gate fail: the coupling's or the lock's
// bypass, and an open differential's share to the left wheel (a half unless a test unbalances it).
struct Driveline {
    differential:         tuning::Differential,
    centre_max_torque:    f32,
    axle_lock_max_torque: f32,
    centre_bypass:        bool,
    lock_bypass:          bool,
    open_left_share:      f32,
}

struct Rig {
    chassis:         Chassis,
    corners:         Corner[CORNERS],
    ride:            Ride,
    steering:        Steering,
    hold:            wheel::Hold,
    drive:           Drive,
    air:             Air,
    links:           Link[..MAX_LINKS],
    driveline:       Driveline,
    anti_hunting:    tuning::AntiHunting,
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
        hold:  t.hold,
        drive: drive(v, vt, t.shift_interruption),
        air:   Air { density: vt.air_density, coefficient: vt.drag_coefficient, area: frontal_area(a) },
        links: [],
        driveline: Driveline { differential: t.differential, centre_max_torque: CENTRE_MAX_TORQUE,
                               axle_lock_max_torque: AXLE_LOCK_MAX_TORQUE, centre_bypass: false,
                               lock_bypass: false, open_left_share: 0.5 },
        anti_hunting:    t.anti_hunting,
        standing_height: vehicle::standing_height(v),
    };
    place_corners(r, v, a, vt, t, body.centre);
    couple(r, v, a);
    let unsupported = unsupported_driveline(r);
    guard unsupported.len == 0 else { exception::throw(str(a.vehicle, ": ", unsupported)); }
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

// The rig's couplings from the typed vehicle's: each coupling joins two shafts, each shaft the driven wheels
// of the legs behind one output. A leg that drives no wheel takes no part, and the legs' shares among those
// that do are worked again between them, as skelly's `shaftOf` does. Throws for a coupling of more than two
// shafts, which a rig does not hold.
fn couple(r: Rig&, v: vehicle::Vehicle&, a: assembly::Assembly&) {
    var coupling = 0;
    while coupling < v.outputs.len {
        let id = v.outputs[coupling].coupling;
        var shafts = [default<Shaft>(); MAX_LINKS];
        var count = 0;
        var last = coupling;
        for o in coupling..v.outputs.len {
            guard v.outputs[o].coupling == id else { break; }
            guard count < 2 else { exception::throw(str(a.vehicle, ": a rig couples two shafts at a time, coupling ", id, " has more")); }
            shafts[count] = shaft_of(r, v, v.outputs[o]);
            count++;
            last = o;
        }
        coupling = last + 1;
        guard count == 2 && shafts[0].corners.len > 0 && shafts[1].corners.len > 0 else { continue; }
        guard r.links.len < MAX_LINKS else { exception::throw(str(a.vehicle, ": a rig holds ", MAX_LINKS, " couplings")); }
        r.links.push(Link { a: shafts[0], b: shafts[1] });
    }
}

// The gain from `shaft` to `corner`: 0 for a wheel it does not turn.
fn gain_to(shaft: Shaft, corner: i64) -> f32 {
    for k in shaft.corners.len {
        if shaft.corners[k] == corner { return shaft.gains[k]; }
    }
    return 0.0;
}

// The gearbox's output reaches `corner` with this gain: its share of the output times its final drive.
fn output_gain(r: Rig, corner: i64) -> f32 {
    return r.corners[corner].drive_share * r.corners[corner].final_drive;
}

// Why the rig's driveline is one the car's torque model does not carry, or empty if it is carried. An axle's
// differential averages (open) or splits (locked) the torque its two wheels are given, and the shafts' speeds and
// inertias are worked from the gains as they are, so power duality and the shaft's reflected inertia hold only
// where the two wheels of every axle have the same gain from the gearbox's output and from each coupled
// shaft. A rig whose axle is skewed is refused here and not driven wrongly.
fn unsupported_driveline(r: Rig) -> u8[] {
    for left in [FRONT_LEFT, REAR_LEFT] {
        let right = left + 1;
        guard output_gain(r, left) == output_gain(r, right) else {
            return str("the ", CORNER_NAMES[left], " and ", CORNER_NAMES[right], " wheels take different shares of the drive");
        }
        for link in r.links {
            for shaft in [link.a, link.b] {
                guard gain_to(shaft, left) == gain_to(shaft, right) else {
                    return str("a coupled shaft turns the ", CORNER_NAMES[left], " and ", CORNER_NAMES[right], " wheels by different gains");
                }
            }
        }
    }
    return "";
}

// The shaft that `output` turns: the corners of the wheels on its legs that drive any, in the corners' order,
// each with the gain from the shaft to it.
fn shaft_of(r: Rig&, v: vehicle::Vehicle&, output: vehicle::Output) -> Shaft {
    var shaft = Shaft { corners: [], gains: [] };
    var shares: f32 = 0.0;
    for k in output.legs.count {
        let leg = v.coupled_legs[output.legs.first + k];
        if wheels_on(v, leg) > 0.0 { shares += v.legs[leg].share; }
    }
    guard shares > 0.0 else { return shaft; }
    for c in CORNERS {
        for w in v.wheels {
            guard w.fitting == r.corners[c].fitting && w.leg != vehicle::NONE else { continue; }
            var behind = false;
            for k in output.legs.count {
                if v.coupled_legs[output.legs.first + k] == w.leg { behind = true; }
            }
            guard behind else { continue; }
            let leg = v.legs[w.leg];
            shaft.corners.push(c);
            shaft.gains.push((leg.share / shares) * leg.final_drive / wheels_on(v, w.leg));
        }
    }
    return shaft;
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

fn drive(v: vehicle::Vehicle&, vt: vehicle_tuning::VehicleTuning, interrupts: bool) -> Drive {
    guard v.curve.len <= MAX_CURVE && v.ratios.len <= MAX_GEARS else {
        exception::throw(str("a rig holds up to ", MAX_CURVE, " torque points and ", MAX_GEARS, " gears"));
    }
    var d = Drive { idle: v.engine.idle, redline: v.engine.redline, curve: [], ratios: [], reverse: v.gearbox.reverse,
                    braking: v.engine.braking, margin: vt.bench_shift_margin, shift_seconds: 0.0 };
    match v.gearbox.shift {
        Manual m => { if interrupts { d.shift_seconds = m.shift_seconds; } },
        Automatic a => { d.margin = a.margin; },
    }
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
