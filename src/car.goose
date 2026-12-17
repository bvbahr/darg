// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// A car on four wheel joints: its chassis and corners from a rig (rig.goose), a wheel at each corner
// (wheel.goose) sprung as the ride asks (suspension.goose), and the driver's controls turned into what
// each wheel is told through the engine and gears. Everything a car does goes through the wheel seam, so
// a different kind of wheel changes `wheel` and nothing here.

namespace car;

import command;
import coupling;
import engine;
import frame;
import gearbox;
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
    box:     gearbox::Gearbox,
    // The typed couplings' and the axle locks' states: engaged whatever the pedals do, cleared by `place`.
    links:     coupling::Coupling[rig::MAX_LINKS],
    locks:     coupling::Coupling[AXLES],
    delivered: Delivered,
    // The front axle's course at the last step a front wheel was grounded, which `place` clears (`land`).
    ground: Ground,
}

// The front axle's course, left positive in radians, at the last step a front wheel was grounded, and whether one
// has been since the car was placed.
struct Ground { course: f32, seen: bool }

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
    return Car { rig: r, corners: corners, chassis: chassis, wheels: wheels, box: gearbox::start(r.drive),
                 links: [coupling::IDLE; rig::MAX_LINKS], locks: [coupling::IDLE; AXLES], delivered: default<Delivered>(),
                 ground: Ground { course: 0.0, seen: false } };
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

// The gearbox's one signed output torque under `throttle` (negative for reverse), `free` the inertia the free
// driven wheels give it: the throttle's share of the engine's drive through the gear, directed by the
// throttle's sign and cut by the redline limiter, with the engine's braking against the output's rotation.
// With the clutch open, in a shift, there is neither.
fn shaft_torque(car: Car, throttle: f32, free: f32, dt: f32) -> f32 {
    guard !gearbox::open(car.box) else { return 0.0; }
    let d = car.rig.drive;
    let shaft = shaft_speed(car);
    let ratio = gearbox::ratio_of(d, car.box.gear);
    let dir = if throttle > 0.0 { 1.0 } else if throttle < 0.0 { -1.0 } else { 0.0 };
    let raw = abs(throttle) * engine::drive_torque(d, ratio, shaft);
    let share = engine::limiter_share(raw, engine::redline_speed(d, ratio) - dir * shaft, free, dt);
    return dir * raw * share + engine::braking_torque(d, abs(throttle), ratio, shaft);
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

// The torque each wheel's driveline puts on it for the gearbox's output torque `output` over a step of `dt`
// seconds, from the wheels' speeds `spin`, and what each coupling and lock does to it:
//   - the gearbox's output torque goes to each wheel by its share of the output and its final drive;
//   - each typed coupling passes `τ` from the shaft that runs ahead to the one that lags, on its first shaft's
//     wheels by their gains and the opposite on its second's, so the two shafts' torques sum to what they
//     were (a coupling's `τ` is zero while the gearbox's output is the same on both, as at an even grip);
//   - each driven axle's differential then divides the axle's torque, in halves if open, or in halves with a
//     lock's `τ` between its wheels if locked.
// The couplings' states move (`coupling::begin`), and the torques are kept in `car.delivered`.
fn driveline(car: Car&, output: f32, dt: f32, spin: f32[rig::CORNERS]) -> f32[rig::CORNERS] {
    let r = car.rig;
    let dl = r.driveline;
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

// The throttle the drive works under for the controls `c`: a brake beats the throttle.
fn driven_throttle(c: Controls) -> f32 {
    return if c.brake > 0.0 || c.handbrake > 0.0 { 0.0 } else { clamp(c.throttle, -1.0, 1.0) };
}

// What the gearbox reads of the wheels and the road at this step. It chooses its gear from the wheels on the
// ground, as a transmission that detects wheelspin does; with none on the ground it takes every driven wheel's.
fn road_of(car: Car, spin: f32[rig::CORNERS], free: f32) -> gearbox::Road {
    let r = car.rig;
    var all:          f32 = 0.0;
    var all_share:    f32 = 0.0;
    var ground:       f32 = 0.0;
    var ground_share: f32 = 0.0;
    var rolling:      f32 = 0.0;
    var tread:        f32 = 0.0;
    var driven:       f32 = 0.0;
    for c, i in r.corners {
        guard c.drive_share > 0.0 && c.final_drive > 0.0 else { continue; }
        let turned = c.drive_share * c.final_drive * spin[i];
        all += turned;
        all_share += c.drive_share;
        if wheel::read(car.wheels[i], 1.0).grounded {
            ground += turned;
            ground_share += c.drive_share;
        }
        rolling += c.drive_share * c.final_drive / c.tyre.radius;
        tread += spin[i] * c.tyre.radius;
        driven += 1.0;
    }
    return gearbox::Road {
        output:  if ground_share > 0.0 { ground / ground_share } else if all_share > 0.0 { all / all_share } else { 0.0 },
        shaft:   shaft_speed(car),
        planar:  planar_speed(car),
        rolling: rolling,
        tread:   if driven > 0.0 { tread / driven } else { 0.0 },
        free:    free,
    };
}

// What every wheel is told for the controls `c` over a step of `dt` seconds, the gearbox taken through the
// step first from where the wheels turn now. Each wheel's brake is its axle's pedal torque and its handbrake's;
// its drive is the driveline's (`driveline`).
fn plan(car: Car&, c: Controls, dt: f32) -> wheel::Command[rig::CORNERS] {
    let spin = spins(car);
    let throttle = driven_throttle(c);
    let free = free_inertia(car.rig);
    // The gear's direction is the sim's latch (`sim::controls`) and not the drive's throttle, which a handbrake or
    // brake cuts: pulled while reversing, or held with the brake at rest, it must not turn the gear forward.
    gearbox::advance_toward(car.box, car.rig.drive, car.rig.anti_hunting, c.throttle < 0.0, throttle, road_of(car, spin, free), dt);
    let drive = driveline(car, shaft_torque(car, gearbox::directed(car.box, throttle), free, dt), dt, spin);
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

// --- the gearbox's interface -----------------------------------------------------------------------

// The gear held: an index into the rig's forward ratios, or gearbox::REVERSE.
fn gear(car: Car) -> i64 {
    return car.box.gear;
}

// The seconds the clutch stays open for the shift in progress, 0 with the clutch closed.
fn shift_left(car: Car) -> f32 {
    return car.box.shift_left;
}

fn inhibited(car: Car) -> bool {
    return car.box.inhibit;
}

// While set the gear is held and no shift starts; a reset clears it.
fn set_inhibit(car: Car&, inhibit: bool) {
    car.box.inhibit = inhibit;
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
    car.box = gearbox::start(car.rig.drive);
    car.links = [coupling::IDLE; rig::MAX_LINKS];
    car.locks = [coupling::IDLE; AXLES];
    car.ground = Ground { course: 0.0, seen: false };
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

// How fast the chassis moves over the ground, whichever way it points.
fn planar_speed(car: Car) -> f32 {
    let v = physics::linear_velocity(car.chassis);
    return length(float3 { v.x, 0.0, v.z });
}

fn read(car: Car, sub_step: f32) -> wheel::State[rig::CORNERS] {
    var states = [default<wheel::State>(); rig::CORNERS];
    for i in rig::CORNERS { states[i] = wheel::read(car.wheels[i], sub_step); }
    return states;
}

// The front axle's course: the angle of the velocity of the point midway between the front wheels from the chassis's
// forward, in the chassis's ground plane, left positive. The wheels' hubs stand for the point.
fn front_course(car: Car) -> f32 {
    let v = (physics::linear_velocity(car.wheels[rig::FRONT_LEFT].body) + physics::linear_velocity(car.wheels[rig::FRONT_RIGHT].body)) * 0.5;
    let q = physics::transform(car.chassis).q;
    let up = physics::rotate(q, frame::UP);
    let planar = v - up * dot(v, up);
    return atan2(dot(planar, physics::rotate(q, frame::LEFT)), dot(planar, physics::rotate(q, frame::FORWARD)));
}

// Notes the front axle's course if a front wheel is grounded after the step the world has just taken, with solver
// sub-steps of `sub_step` seconds: the memory the aid holds its window on through the air.
fn land(car: Car&, sub_step: f32) {
    let states = read(car, sub_step);
    if states[rig::FRONT_LEFT].grounded || states[rig::FRONT_RIGHT].grounded {
        car.ground = Ground { course: front_course(car), seen: true };
    }
}

// What the car tells the input side after a step: its speed, the front axle's course when a front wheel was last
// grounded (and whether one has been since it was placed) and the lock.
fn feedback(car: Car) -> command::Feedback {
    return command::Feedback {
        speed:         speed(car),
        ground_course: car.ground.course,
        ground_seen:   car.ground.seen,
        lock:          car.rig.steering.centre_lock,
    };
}
