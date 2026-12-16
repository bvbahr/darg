// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// A car on four wheel joints: its chassis and corners from a rig (rig.goose), a wheel at each corner
// (wheel.goose) sprung as the ride asks (suspension.goose), and the driver's controls turned into what
// each wheel is told through the engine and gears. Everything a car does goes through the wheel seam, so
// a different kind of wheel changes `wheel` and nothing here.

namespace car;

import coupling;
import frame;
import mass;
import math;
import physics;
import rig;
import suspension;
import tuning;
import vec;
import wheel;

// What the driver asks, each from its rest: throttle from -1 (reverse) to 1, the pedal brake and the
// handbrake from 0 to 1, and steer from -1 (right lock) to 1 (left lock). A brake beats the throttle.
struct Controls { throttle: f32, brake: f32, handbrake: f32, steer: f32 }

let COASTING = Controls { throttle: 0.0, brake: 0.0, handbrake: 0.0, steer: 0.0 };

// Where a car starts: the vehicle frame's origin and rotation, and how far below the loaded rest the
// wheels hang (0 is the loaded rest; the spring-free hub is `rest_travel` below it; negative presses them in).
struct Spawn { position: float3, rotation: physics::Quat, hang: f32 }

// The gear the drive is in: an index into the rig's forward ratios, or REVERSE.
let REVERSE = -1;

// The two axles a differential joins: the front wheels, then the rear.
let AXLES = 2;
let AXLE_LEFT:  i64[AXLES] = [rig::FRONT_LEFT, rig::REAR_LEFT];
let AXLE_RIGHT: i64[AXLES] = [rig::FRONT_RIGHT, rig::REAR_RIGHT];

// What the driveline put on the wheels over the last step it planned, in N m about each wheel's spin axis,
// for the tests that hold its conservation: the gearbox's output, each coupling's torque on its first
// shaft (the second has the opposite), each axle lock's torque on its left wheel (the right has the
// opposite), and each wheel's whole drive.
struct Delivered {
    shaft:  f32,
    links:  f32[rig::MAX_LINKS],
    locks:  f32[AXLES],
    wheels: f32[rig::CORNERS],
}

struct Car {
    rig:     rig::Rig,
    corners: suspension::Corner[rig::CORNERS],
    chassis: physics::Body,
    wheels:  wheel::Wheel[rig::CORNERS],
    gear:    i64,
    // The typed couplings' and the axle locks' states: engaged whatever the pedals do, cleared by `place`.
    links:     coupling::Coupling[rig::MAX_LINKS],
    locks:     coupling::Coupling[AXLES],
    delivered: Delivered,
}

// A car of rig `r` in `world`, its chassis's collision boxes `boxes` in the vehicle frame.
fn create(world: physics::World, r: rig::Rig, boxes: const mass::Box[:], spawn: Spawn) -> Car {
    let c = r.chassis;
    let chassis = physics::create_body(world, physics::BodyDef {
        body_type: physics::DYNAMIC,
        position:  spawn.position,
        rotation:  spawn.rotation,
        ..
    });
    add_shapes(chassis, c.friction, boxes);
    physics::set_mass_data(chassis, physics::MassData {
        mass:   c.mass,
        center: c.center,
        inertia: physics::Mat3 { cx: float3 { c.inertia.x, 0.0, 0.0 }, cy: float3 { 0.0, c.inertia.y, 0.0 },
                                 cz: float3 { 0.0, 0.0, c.inertia.z } },
    });
    let gravity = length(physics::gravity(world));
    var corners = [default<suspension::Corner>(); rig::CORNERS];
    var wheels = [default<wheel::Wheel>(); rig::CORNERS];
    for i in rig::CORNERS {
        corners[i] = suspension::corner(r, i, gravity);
        wheels[i] = wheel::build(world, chassis, wheel_def(r, corners[i], i), spawn.hang);
    }
    return Car { rig: r, corners: corners, chassis: chassis, wheels: wheels, gear: 0,
                 links: [coupling::IDLE; rig::MAX_LINKS], locks: [coupling::IDLE; AXLES], delivered: default<Delivered>() };
}

// The chassis's boxes, which carry no mass of their own: the assembly's mass data is set whole.
fn add_shapes(chassis: physics::Body, friction: f32, boxes: const mass::Box[:]) {
    let def = physics::ShapeDef {
        material:         physics::SurfaceMaterial { friction: friction, .. },
        update_body_mass: false,
        ..
    };
    for b in boxes {
        let at = physics::Transform { p: (b.min + b.max) * 0.5, q: physics::quat_identity };
        physics::create_box_shape(chassis, def, (b.max - b.min) * 0.5, at);
    }
}

fn wheel_def(r: rig::Rig, corner: suspension::Corner, i: i64) -> wheel::Def {
    let s = r.steering;
    return wheel::Def {
        tyre:     r.corners[i].tyre,
        spring:   corner.spring,
        steered:  r.corners[i].steered,
        steering: wheel::Steering { hertz: s.hertz, damping_ratio: s.damping_ratio, max_torque: s.max_torque, limit: s.limit },
        hold:     r.hold,
    };
}

// --- the drive -----------------------------------------------------------------------------------

let RPM_PER_RADIAN_PER_SECOND: f32 = 60.0 / (2.0 * PI as f32);

// The engine's torque at `rpm`, along its curve, held at the curve's ends past them.
fn engine_torque(d: rig::Drive, rpm: f32) -> f32 {
    let first = d.curve[0];
    if rpm <= first.x { return first.y; }
    for i in 1..d.curve.len {
        let a = d.curve[i - 1];
        let b = d.curve[i];
        if rpm <= b.x { return a.y + (b.y - a.y) * (rpm - a.x) / (b.x - a.x); }
    }
    return d.curve[d.curve.len - 1].y;
}

// The engine's revs at gear `ratio` with the gearbox's output at `shaft` rad/s, held at idle below it,
// as a slipping clutch holds it.
fn revs(d: rig::Drive, ratio: f32, shaft: f32) -> f32 {
    return max(d.idle, abs(shaft) * ratio * RPM_PER_RADIAN_PER_SECOND);
}

// The gearbox's output speed at which gear `ratio` has the engine at its redline.
fn redline_speed(d: rig::Drive, ratio: f32) -> f32 {
    return if ratio > 0.0 { d.redline / RPM_PER_RADIAN_PER_SECOND / ratio } else { 0.0 };
}

// The share of the throttle's drive that keeps the engine at or under its redline at the end of the step.
// `raw` is the drive torque at the gearbox's output, `headroom` the output speed left under the redline's in
// the direction of drive, and `free` the inertia the driven wheels give the shaft when nothing holds them
// (the drive is cut as the shaft reaches the headroom within a step). With nothing to drive, no headroom, no
// inertia to push or no step, there is nothing to share, so the share is 0 and no division is made.
fn limiter_share(raw: f32, headroom: f32, free: f32, dt: f32) -> f32 {
    guard raw > 0.0 && headroom > 0.0 && free > 0.0 && dt > 0.0 else { return 0.0; }
    return clamp(headroom * free / (raw * dt), 0.0, 1.0);
}

// The forward gear for the gearbox's output at `shaft` rad/s: of the gears that keep the engine below its
// redline, the one that pulls most at the output, its torque scaled by the redline limiter's share (the
// drive the wheels' inertia `free` lets the engine put into the step `dt`); the top gear if none does.
fn best_gear(d: rig::Drive, shaft: f32, free: f32, dt: f32) -> i64 {
    var best = d.ratios.len - 1;
    var most: f32 = -1.0;
    for ratio, i in d.ratios {
        let rpm = revs(d, ratio, shaft);
        if rpm > d.redline { continue; }
        let torque = engine_torque(d, rpm) * ratio;
        let pull = torque * limiter_share(torque, redline_speed(d, ratio) - abs(shaft), free, dt);
        if pull > most { most = pull; best = i; }
    }
    return best;
}

fn ratio_of(d: rig::Drive, gear: i64) -> f32 {
    return if gear == REVERSE { d.reverse } else { d.ratios[gear] };
}

// The gearbox's output speed the wheels show: each driven wheel's spin through its final drive, weighted by
// its share of the output, which for the 4x4 is the mean of its four wheels' through their final drives.
fn shaft_speed(car: Car) -> f32 {
    var sum: f32 = 0.0;
    for c, i in car.rig.corners {
        sum += c.drive_share * c.final_drive * physics::spin_speed(car.wheels[i].joint);
    }
    return sum;
}

// What the free driven wheels give the gearbox's output as inertia: the output is a shaft that turns each wheel
// by its share times its final drive, and a shaft's inertia is the wheels' through those gains (`shaft_inertia`).
fn free_inertia(r: rig::Rig) -> f32 {
    var output = rig::Shaft { corners: [], gains: [] };
    for i in rig::CORNERS {
        guard rig::output_gain(r, i) > 0.0 else { continue; }
        output.corners.push(i);
        output.gains.push(rig::output_gain(r, i));
    }
    return shaft_inertia(r, output);
}

// The gearbox's one signed output torque for the controls `c`: the throttle's share of the engine's torque
// at its revs, through the gear, directed by the throttle's sign and cut by the redline limiter. A brake
// beats the throttle.
fn shaft_torque(car: Car, c: Controls, dt: f32) -> f32 {
    let throttle = if c.brake > 0.0 || c.handbrake > 0.0 { 0.0 } else { clamp(c.throttle, -1.0, 1.0) };
    let d = car.rig.drive;
    let shaft = shaft_speed(car);
    let ratio = ratio_of(d, car.gear);
    let dir = if throttle > 0.0 { 1.0 } else if throttle < 0.0 { -1.0 } else { 0.0 };
    let raw = abs(throttle) * engine_torque(d, revs(d, ratio, shaft)) * ratio;
    let share = limiter_share(raw, redline_speed(d, ratio) - dir * shaft, free_inertia(car.rig), dt);
    return dir * raw * share;
}

// The wheels' spin speeds, rad/s.
fn spins(car: Car) -> f32[rig::CORNERS] {
    var out = [default<f32>(); rig::CORNERS];
    for i in rig::CORNERS { out[i] = physics::spin_speed(car.wheels[i].joint); }
    return out;
}

// A shaft's speed from the wheels' speeds: each wheel's speed times its gain (the wheels turn it together).
fn shaft_speed_of(shaft: rig::Shaft, spin: f32[rig::CORNERS]) -> f32 {
    var sum: f32 = 0.0;
    for k in shaft.corners.len { sum += shaft.gains[k] * spin[shaft.corners[k]]; }
    return sum;
}

// A shaft's inertia as the wheels give it, kg m²: what a torque on it accelerates, the wheels' inertias
// each through the square of its gain; 0 for a shaft that turns nothing.
fn shaft_inertia(r: rig::Rig, shaft: rig::Shaft) -> f32 {
    var admittance: f32 = 0.0;
    for k in shaft.corners.len {
        admittance += shaft.gains[k] * shaft.gains[k] / r.corners[shaft.corners[k]].tyre.inertia.x;
    }
    return if admittance > 0.0 { 1.0 / admittance } else { 0.0 };
}

// The inertia a coupling turns against itself: its two shafts' reduced.
fn link_inertia(r: rig::Rig, link: rig::Link) -> f32 {
    return coupling::reduced(shaft_inertia(r, link.a), shaft_inertia(r, link.b));
}

// Whether both wheels of axle `a` are driven, so a differential joins them.
fn axle_driven(r: rig::Rig, a: i64) -> bool {
    return r.corners[AXLE_LEFT[a]].drive_share > 0.0 && r.corners[AXLE_LEFT[a]].final_drive > 0.0
        && r.corners[AXLE_RIGHT[a]].drive_share > 0.0 && r.corners[AXLE_RIGHT[a]].final_drive > 0.0;
}

// The reduced inertia of an axle's two wheels turned against one another: half a wheel's for a pair.
fn axle_inertia(r: rig::Rig, a: i64) -> f32 {
    return coupling::reduced(r.corners[AXLE_LEFT[a]].tyre.inertia.x, r.corners[AXLE_RIGHT[a]].tyre.inertia.x);
}

// The torque each wheel's driveline puts on it for the controls `c` over a step of `dt` seconds, from the
// wheels' speeds `spin`, and what each coupling and lock does to it:
//   - the gearbox's output torque goes to each wheel by its share of the output and its final drive;
//   - each typed coupling passes `τ` from the shaft that runs ahead to the one that lags, on its first shaft's
//     wheels by their gains and the opposite on its second's, so the two shafts' torques sum to what they
//     were (a coupling's `τ` is zero while the gearbox's output is the same on both, as at an even grip);
//   - each driven axle's differential then divides the axle's torque, in halves if open, or in halves with a
//     lock's `τ` between its wheels if locked.
// The couplings' states move (`coupling::begin`), and the torques are kept in `car.delivered`.
fn driveline(car: Car&, c: Controls, dt: f32, spin: f32[rig::CORNERS]) -> f32[rig::CORNERS] {
    let r = car.rig;
    let dl = r.driveline;
    let output = shaft_torque(car, c, dt);
    var torque = [default<f32>(); rig::CORNERS];
    for i in rig::CORNERS { torque[i] = output * r.corners[i].drive_share * r.corners[i].final_drive; }
    var delivered = Delivered { shaft: output, links: [default<f32>(); rig::MAX_LINKS], locks: [default<f32>(); AXLES], wheels: [default<f32>(); rig::CORNERS] };
    for k in r.links.len {
        let link = r.links[k];
        let tau = coupling::begin(car.links[k], shaft_speed_of(link.a, spin), shaft_speed_of(link.b, spin),
                                  link_inertia(r, link), dl.centre_max_torque, dt, dl.centre_bypass);
        delivered.links[k] = tau;
        for j in link.a.corners.len { torque[link.a.corners[j]] += link.a.gains[j] * tau; }
        for j in link.b.corners.len { torque[link.b.corners[j]] -= link.b.gains[j] * tau; }
    }
    for a in AXLES {
        guard axle_driven(r, a) else { continue; }
        let left = AXLE_LEFT[a];
        let right = AXLE_RIGHT[a];
        let axle = torque[left] + torque[right];
        if dl.differential == tuning::Differential.Locked {
            let tau = coupling::begin(car.locks[a], spin[left], spin[right], axle_inertia(r, a), dl.axle_lock_max_torque, dt, dl.lock_bypass);
            delivered.locks[a] = tau;
            torque[left] = 0.5 * axle + tau;
            torque[right] = 0.5 * axle - tau;
        } else {
            torque[left] = dl.open_left_share * axle;
            torque[right] = axle - torque[left];
        }
    }
    delivered.wheels = torque;
    car.delivered = delivered;
    return torque;
}

// What every wheel is told for the controls `c` over a step of `dt` seconds, the gear chosen first from where
// the wheels turn now. Each wheel's brake is its axle's pedal torque and its handbrake's; its drive is the
// driveline's (`driveline`).
fn plan(car: Car&, c: Controls, dt: f32) -> wheel::Command[rig::CORNERS] {
    let spin = spins(car);
    car.gear = if c.throttle < 0.0 { REVERSE } else { best_gear(car.rig.drive, shaft_speed(car), free_inertia(car.rig), dt) };
    let drive = driveline(car, c, dt, spin);
    let left, right = rig::steering_angles(car.rig, c.steer);
    var commands = [wheel::FREE; rig::CORNERS];
    for i in rig::CORNERS {
        let corner = car.rig.corners[i];
        commands[i] = wheel::Command {
            drive_torque: drive[i],
            brake_torque: clamp(c.brake, 0.0, 1.0) * corner.brake.pedal + clamp(c.handbrake, 0.0, 1.0) * corner.brake.handbrake,
            steer_angle:  if !corner.steered { 0.0 } else if i == rig::FRONT_LEFT { left } else { right },
        };
    }
    return commands;
}

// Finishes the step the world has just taken `dt` seconds of, from the wheels' speeds it ended at: each
// coupling's twist moves on, whatever the pedals did, including after the last step of a run.
fn finish(car: Car&, dt: f32) {
    let r = car.rig;
    let dl = r.driveline;
    let spin = spins(car);
    for k in r.links.len {
        let link = r.links[k];
        coupling::finish(car.links[k], shaft_speed_of(link.a, spin), shaft_speed_of(link.b, spin),
                         link_inertia(r, link), dl.centre_max_torque, dt);
    }
    for a in AXLES {
        guard axle_driven(r, a) && dl.differential == tuning::Differential.Locked else { continue; }
        coupling::finish(car.locks[a], spin[AXLE_LEFT[a]], spin[AXLE_RIGHT[a]], axle_inertia(r, a), dl.axle_lock_max_torque, dt);
    }
}

// The air's pull on the car as skelly applies it (`raycastModel.ts:636–639`): half the density, the drag
// coefficient and the frontal area, against the whole velocity and its size, so it holds in the air too.
fn drag(car: Car) -> float3 {
    let air = car.rig.air;
    let v = physics::linear_velocity(car.chassis);
    return v * (-0.5 * air.density * air.coefficient * air.area * length(v));
}

// Sets every wheel's command from the controls over a step of `dt` seconds, and puts the air's drag on the
// chassis's centre of mass.
fn apply(car: Car&, c: Controls, dt: f32) {
    physics::apply_force_to_center(car.chassis, drag(car), false);
    let commands = plan(car, c, dt);
    for i in rig::CORNERS { wheel::apply(car.wheels[i], commands[i]); }
}

// --- placing and reading -------------------------------------------------------------------------

// Gives the whole car this velocity with every wheel rolling along with it.
fn set_velocity(car: Car, velocity: float3) {
    physics::set_linear_velocity(car.chassis, velocity);
    for w, i in car.wheels { wheel::roll_with(w, car.rig.corners[i].tyre, velocity); }
}

// Puts the car at `position` and `rotation` at its loaded rest, still: its chassis and every wheel
// moved and their velocities cleared, as a reset needs.
fn place(car: Car&, position: float3, rotation: physics::Quat) {
    car.links = [coupling::IDLE; rig::MAX_LINKS];
    car.locks = [coupling::IDLE; AXLES];
    let at = physics::Transform { p: position, q: rotation };
    physics::set_transform(car.chassis, position, rotation);
    physics::set_linear_velocity(car.chassis, float3_0);
    physics::set_angular_velocity(car.chassis, float3_0);
    for w, i in car.wheels {
        let hub = car.corners[i].spring.anchor + frame::UP * car.corners[i].spring.rest_travel;
        physics::set_transform(w.body, physics::transform_point(at, hub), rotation);
        physics::set_linear_velocity(w.body, float3_0);
        physics::set_angular_velocity(w.body, float3_0);
    }
}

// Speed along the chassis's own forward.
fn speed(car: Car) -> f32 {
    return dot(physics::linear_velocity(car.chassis), physics::rotate(physics::transform(car.chassis).q, frame::FORWARD));
}

fn read(car: Car, sub_step: f32) -> wheel::State[rig::CORNERS] {
    var states = [default<wheel::State>(); rig::CORNERS];
    for i in rig::CORNERS { states[i] = wheel::read(car.wheels[i], sub_step); }
    return states;
}
