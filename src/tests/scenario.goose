// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// A scenario is a car on a ground in a world, driven by controls held from one time to the next and read
// back as one sample per step. The tests above it state what must hold; this makes the world, steps it and
// records it, and does no judging.

namespace scenario;

import car;
import carspec;
import frame;
import math;
import physics;
import sim;
import tests.probes;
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

// A car spawned at `position` in the ground's frame, on a ground whose top is y = 0 there, wheels
// hanging `hang` below rest.
fn create(spec: carspec::Spec, config: Config, position: float3, hang: f32) -> Scenario {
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
    let car = car::create(world, spec, car::Spawn { position: physics::rotate(at, position), rotation: at, hang: hang });
    probes::attach(car.chassis, spec, probes::read());
    return Scenario { config: config, world: world, ground: ground, car: car, tick: 0 };
}

fn destroy(s: Scenario&) {
    physics::destroy(s.world);
}

// The car at the origin at its loaded rest, wheels just touching.
fn at_rest(spec: carspec::Spec, config: Config) -> Scenario {
    return create(spec, config, float3_0, 0.0);
}

// The car at rest with every wheel turning to match `speed` forward, so no slip has to settle first.
fn rolling(spec: carspec::Spec, config: Config, speed: f32) -> Scenario {
    let s = at_rest(spec, config);
    car::set_velocity(s.car, physics::rotate(ground_frame(config), frame::FORWARD) * speed);
    return s;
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
    wheels:   wheel::State[4],
    // The wheel bodies themselves, which a replay's bits and a blown-up world show in.
    wheel_at:       physics::Transform[4],
    wheel_velocity: float3[4],
    wheel_spin:     float3[4],
}

fn sample(s: Scenario) -> Sample {
    return Sample {
        time:     time(s),
        at:       physics::transform(s.car.chassis),
        velocity: physics::linear_velocity(s.car.chassis),
        spin:     physics::angular_velocity(s.car.chassis),
        wheels:   car::read(s.car, sub_step(s)),
        wheel_at: [physics::transform(s.car.wheels[0].body), physics::transform(s.car.wheels[1].body),
                   physics::transform(s.car.wheels[2].body), physics::transform(s.car.wheels[3].body)],
        wheel_velocity: [physics::linear_velocity(s.car.wheels[0].body), physics::linear_velocity(s.car.wheels[1].body),
                         physics::linear_velocity(s.car.wheels[2].body), physics::linear_velocity(s.car.wheels[3].body)],
        wheel_spin: [physics::angular_velocity(s.car.wheels[0].body), physics::angular_velocity(s.car.wheels[1].body),
                     physics::angular_velocity(s.car.wheels[2].body), physics::angular_velocity(s.car.wheels[3].body)],
    };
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
