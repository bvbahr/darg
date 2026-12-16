// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// A scenario is a car on a ground in a world, driven by controls held from one time to the next and read
// back as one sample per step. The tests above it state what must hold; this makes the world, steps it and
// records it, and does no judging.

namespace scenario;

import car;
import frame;
import math;
import physics;
import rig;
import sim;
import tests.fixtures;
import vec;
import wheel;

// How the world is made and stepped. Gravity is a magnitude, pulling down. The ground may be tilted about x
// by `tilt` radians, rising ahead for a positive angle, with the car spawned in its frame.
struct Config {
    step:            f32  = 1.0 / 60.0,
    sub_steps:       i64  = 4,
    gravity:         f32  = 9.81,
    ground_friction: f32  = 1.0,
    friction_mixing: i32  = sim::FRICTION_MIXING,
    sleep:           bool = false,
    continuous:      bool = true,
    contact_hertz:   f32  = 30.0,
    workers:         i32  = 1,
    tilt:            f32  = 0.0,
    bank:            f32  = 0.0, // the ground tipped about the car's long axis, its left side rising
}

// The step and sub-steps the game ships with; the W scenarios' own default is the design's 60 Hz.
fn the_games() -> Config {
    return Config { step: 1.0 / fixtures::shipped_tuning().step_hz, sub_steps: sim::SUB_STEPS };
}

struct Scenario {
    config: Config,
    world:  physics::World,
    ground: physics::Body,
    car:    car::Car,
    tick:   i64,
}

// The ground's frame: the world's, turned about x so that a tilt rises ahead, then about z so that a bank
// raises the left.
fn ground_frame(config: Config) -> physics::Quat {
    let slope = physics::quat_axis_angle(frame::LEFT, -config.tilt);
    return physics::mul(physics::quat_axis_angle(frame::FORWARD, config.bank), slope);
}

// A car of rig `r` with the 4x4's chassis boxes, spawned `position` in the ground's frame from where it
// stands at rest on a ground whose top is y = 0 there, wheels hanging `hang` below rest.
fn create(r: rig::Rig, config: Config, position: float3, hang: f32) -> Scenario {
    let world = physics::create_world(physics::WorldDef {
        gravity:           float3 { 0.0, -config.gravity, 0.0 },
        enable_sleep:      config.sleep,
        enable_continuous: config.continuous,
        contact_hertz:     config.contact_hertz,
        friction_mixing:   config.friction_mixing,
        workers:           config.workers,
        ..
    });
    let at = ground_frame(config);
    let ground = physics::create_body(world, physics::BodyDef {
        position: physics::rotate(at, float3 { 0.0, -1.0, 300.0 }),
        rotation: at,
        ..
    });
    physics::create_box_shape(ground, physics::ShapeDef {
        material: physics::SurfaceMaterial { friction: config.ground_friction, .. },
        ..
    }, float3 { 400.0, 1.0, 800.0 });
    let standing = position + frame::UP * r.standing_height;
    let car = car::create(world, r, fixtures::chassis_boxes(),
                          car::Spawn { position: physics::rotate(at, standing), rotation: at, hang: hang });
    return Scenario { config: config, world: world, ground: ground, car: car, tick: 0 };
}

fn destroy(s: Scenario&) {
    physics::destroy(s.world);
}

// The car at the origin at its loaded rest, wheels just touching.
fn at_rest(r: rig::Rig, config: Config) -> Scenario {
    return create(r, config, float3_0, 0.0);
}

// The car at rest with every wheel turning to match `speed` forward, so no slip has to settle first.
fn rolling(r: rig::Rig, config: Config, speed: f32) -> Scenario {
    let s = at_rest(r, config);
    car::set_velocity(s.car, physics::rotate(ground_frame(config), frame::FORWARD) * speed);
    return s;
}

// The road speed the constant drive's wheels are driven towards: above any the scenarios reach, and low
// enough that a wheel spinning free of the road turns well under a radian a sub-step. A tyre spun at
// the engine's redline through no gearing (2.3 rad a sub-step) sinks into the ground, as the contact's
// anchors turn away from the ground within the step.
let CONSTANT_DRIVE_TOP_SPEED: f32 = 40.0;

// The torque at each wheel the constant-drive runs drive with: skelly's peak 400 N m through third gear
// 1.4 and final drive 3.5 over four wheels, a middling pull the spin clamp's speed is reached under.
let STEADY_TORQUE: f32 = 490.0;

// The rig with its engine and gears replaced by one that gives every wheel `torque` at full throttle
// whatever its speed, towards a spin it never reaches: the drive the wheel scenarios predict a car's
// response to, as a torque the engine's curve and gear changes would only blur.
fn constant_drive(r: rig::Rig, torque: f32) -> rig::Rig {
    var out = r;
    out.drive.redline = CONSTANT_DRIVE_TOP_SPEED / r.corners[rig::FRONT_LEFT].tyre.radius * car::RPM_PER_RADIAN_PER_SECOND;
    out.drive.curve.clear();
    out.drive.curve.push(float2 { r.drive.idle, torque });
    out.drive.ratios.clear();
    out.drive.ratios.push(1.0);
    out.drive.reverse = 1.0;
    for i in rig::CORNERS {
        out.corners[i].drive_share = 1.0;
        out.corners[i].final_drive = 1.0;
    }
    return out;
}

// Whole steps over their length, so time never drifts.
fn time(s: Scenario) -> f32 {
    return s.tick * s.config.step;
}

// The length of a solver sub-step, which contact impulses are per.
fn sub_step(s: Scenario) -> f32 {
    return s.config.step / s.config.sub_steps;
}

// A static box in the world, flat on the ground unless turned.
fn add_slab(s: Scenario, center: float3, half_extents: float3, friction: f32, rotation: physics::Quat) -> physics::Body {
    let body = physics::create_body(s.world, physics::BodyDef { position: center, rotation: rotation, .. });
    physics::create_box_shape(body, physics::ShapeDef {
        material: physics::SurfaceMaterial { friction: friction, .. },
        ..
    }, half_extents);
    return body;
}

// A static ridge across the road: a triangular prism `length` along z from `z`, `height` high at the middle
// and `half_width` either side of x = 0. Its base is sunk a little so it never meets the ground edge on.
fn add_ridge(s: Scenario, z: f32, length: f32, height: f32, half_width: f32) -> physics::Body {
    let sunk: f32 = -0.05;
    let points = [
        float3 { -half_width, sunk, z }, float3 { half_width, sunk, z },
        float3 { -half_width, sunk, z + length }, float3 { half_width, sunk, z + length },
        float3 { -half_width, height, z + 0.5 * length }, float3 { half_width, height, z + 0.5 * length },
    ];
    let body = physics::create_body(s.world, physics::BodyDef { .. });
    let hull = physics::create_hull(points);
    defer physics::destroy(hull);
    physics::create_hull_shape(body, physics::ShapeDef {
        material: physics::SurfaceMaterial { friction: s.config.ground_friction, .. },
        ..
    }, hull);
    return body;
}

// Lifts the whole car straight up by `height` and holds it still there, as a drop starts.
fn lift(s: Scenario, height: f32) {
    var bodies: physics::Body[>..] = [s.car.chassis];
    for w in s.car.wheels { bodies.push(w.body); }
    for body in bodies {
        let at = physics::transform(body);
        physics::set_transform(body, at.p + float3 { 0.0, height, 0.0 }, at.q);
        physics::set_linear_velocity(body, float3_0);
        physics::set_angular_velocity(body, float3_0);
    }
}

fn step(s: Scenario&, controls: car::Controls) {
    car::apply(s.car, controls);
    physics::step(s.world, s.config.step, s.config.sub_steps);
    s.tick++;
}

// One step's record: time, the chassis, and each wheel.
struct Sample {
    time:     f32,
    at:       physics::Transform,
    velocity: float3,
    spin:     float3, // the chassis's angular velocity
    wheels:   wheel::State[rig::CORNERS],
    // The wheel bodies themselves, which a replay's bits and a blown-up world show in.
    wheel_at:       physics::Transform[rig::CORNERS],
    wheel_velocity: float3[rig::CORNERS],
    wheel_spin:     float3[rig::CORNERS],
    gear:           i64,
}

fn sample(s: Scenario) -> Sample {
    var out = Sample {
        time:           time(s),
        at:             physics::transform(s.car.chassis),
        velocity:       physics::linear_velocity(s.car.chassis),
        spin:           physics::angular_velocity(s.car.chassis),
        wheels:         car::read(s.car, sub_step(s)),
        wheel_at:       [default<physics::Transform>(); rig::CORNERS],
        wheel_velocity: [float3_0; rig::CORNERS],
        wheel_spin:     [float3_0; rig::CORNERS],
        gear:           s.car.gear,
    };
    for w, i in s.car.wheels {
        out.wheel_at[i] = physics::transform(w.body);
        out.wheel_velocity[i] = physics::linear_velocity(w.body);
        out.wheel_spin[i] = physics::angular_velocity(w.body);
    }
    return out;
}

// Controls from `at` seconds until the next key.
struct Key { at: f32, controls: car::Controls }

fn controls_at(keys: Key[:], seconds: f32) -> car::Controls {
    var held = car::COASTING;
    for k in keys {
        if k.at <= seconds { held = k.controls; }
    }
    return held;
}

// Steps for `seconds` under the keys and records every step, the starting state first.
fn run(s: Scenario&, keys: Key[:], seconds: f32) -> Sample[>..] {
    var trace: Sample[>..] = [];
    trace.push(sample(s));
    let steps = (seconds / s.config.step + 0.5) as i64;
    for _ in steps {
        step(s, controls_at(keys, time(s)));
        trace.push(sample(s));
    }
    return trace;
}

// The same, with the controls held throughout.
fn run_held(s: Scenario&, controls: car::Controls, seconds: f32) -> Sample[>..] {
    return run(s, [Key { at: 0.0, controls: controls }], seconds);
}
