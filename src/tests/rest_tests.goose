// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// W1: the box car at rest on its wheel joints: that it stands where the spring theory says, rings down
// at the ride it was given, sleeps and wakes, and holds or rolls on a slope.

namespace rest_tests;

import car;
import carspec;
import math;
import physics;
import tests.fixtures;
import tests.harness;
import tests.motion;
import tests.scenario;
import vec;
import wheel;

// How far the ring-down starts above rest.
let RING_OFFSET:  f32 = 0.05;
let SLOPE:        f32 = 0.2617994; // 15 degrees
let HOLD_SECONDS: f32 = 5.0;
let ROLL_SECONDS: f32 = 3.0;

fn run() {
    let spec = fixtures::read_boxcar();
    stands_on_its_springs(spec);
    rings_down_at_its_ride(spec);
    sleeps_and_wakes(spec);
    holds_on_a_slope(spec);
    rolls_down_a_slope(spec);
}

fn weight(spec: carspec::Spec, gravity: f32) -> f32 {
    return (spec.chassis.mass + 4.0 * spec.tyre.mass) * gravity;
}

// The share of the whole car's weight on the front axle, from the chassis's centre and the wheels' masses.
fn front_share(spec: carspec::Spec) -> f32 {
    let chassis_front = spec.chassis.mass * (spec.chassis.center.z - spec.rear.z) / car::wheelbase(spec);
    return (chassis_front + 2.0 * spec.tyre.mass) / (spec.chassis.mass + 4.0 * spec.tyre.mass);
}

fn stands_on_its_springs(spec: carspec::Spec) {
    var s = scenario::at_rest(spec, scenario::Config {});
    defer scenario::destroy(s);
    let trace = scenario::run_held(s, car::COASTING, 5.0);
    let last = trace[trace.len - 1];
    let rest = s.car.corners.front.spring.rest_travel;
    harness::within("W1.1 chassis height drift", abs(last.at.p.y), 0.0, 0.005);
    var load:              f32 = 0.0;
    var front:             f32 = 0.0;
    var worst_separation:  f32 = 0.0;
    var worst_angle:       f32 = 0.0;
    var worst_penetration: f32 = 0.0;
    var worst_travel:      f32 = 0.0;
    for i in car::WHEELS {
        let w = last.wheels[i];
        load += w.normal_force;
        if i < 2 { front += w.normal_force; }
        worst_separation = max(worst_separation, w.linear_separation);
        worst_angle = max(worst_angle, w.angular_separation);
        worst_travel = max(worst_travel, abs(w.travel - rest) / rest);
        worst_penetration = max(worst_penetration, abs(physics::position(s.car.wheels[i].body).y - spec.tyre.radius));
    }
    harness::within("W1.1 largest travel error against the spring theory, as a share", worst_travel, 0.0, 0.2);
    harness::within("W1.1 largest tyre penetration", worst_penetration, 0.0, 0.005);
    harness::near("W1.1 wheel loads sum to the car's weight", load, weight(spec, s.config.gravity), 0.02);
    harness::within("W1.1 front share of the load", front / load, front_share(spec) - 0.01, front_share(spec) + 0.01);
    harness::within("W1.1 largest joint linear separation", worst_separation, 0.0, 0.001);
    harness::within("W1.1 largest joint angular separation", worst_angle, 0.0, 0.005);
    var touched = false;
    for sample in trace {
        for w in sample.wheels { touched = touched || w.touches_chassis; }
    }
    harness::check("W1.1: no wheel touches the chassis", !touched);
}

// The ride a car is given is the ride it has: released 5 cm too high, the chassis's first undershoot and
// the time it takes say its damping ratio and body frequency. A ratio of 0.7 leaves a second peak a
// thousandth of the first, so the first undershoot is what there is to measure (a log decrement over two
// peaks is not).
fn rings_down_at_its_ride(spec: carspec::Spec) {
    var s = scenario::create(spec, scenario::Config {}, float3 { 0.0, RING_OFFSET, 0.0 }, RING_OFFSET);
    defer scenario::destroy(s);
    let trace = scenario::run_held(s, car::COASTING, 3.0);
    var low:      f32 = 0.0;
    var low_time: f32 = 0.0;
    for sample in trace {
        if sample.at.p.y < low { low = sample.at.p.y; low_time = sample.time; }
    }
    let undershoot = -low / RING_OFFSET;
    let decrement = log(1.0 / max(undershoot, 1.0e-4));
    let damping = decrement / sqrt(PI * PI + decrement * decrement);
    let hertz = 1.0 / (2.0 * low_time * sqrt(1.0 - damping * damping));
    harness::measure("W1.2 first undershoot as a share of the release height", undershoot);
    harness::measure("W1.2 time of the first minimum", low_time);
    harness::near("W1.2 body damping ratio", damping, spec.ride.damping_ratio, 0.15 / spec.ride.damping_ratio);
    harness::near("W1.2 body frequency", hertz, spec.ride.body_hertz, 0.2);
    let last = trace[trace.len - 1];
    harness::within("W1.2 height 3 s after release", last.at.p.y, -0.005, 0.005);
}

fn sleeps_and_wakes(spec: carspec::Spec) {
    var s = scenario::at_rest(spec, scenario::Config { sleep: true });
    defer scenario::destroy(s);
    let _ = scenario::run_held(s, car::COASTING, 3.0);
    harness::check("W1.3: a car left alone falls asleep within 3 s", !physics::is_awake(s.car.chassis));
    // Box3D's own setters change the joint and nothing wakes: the seam wakes the island itself.
    for w in s.car.wheels {
        physics::set_max_spin_torque(w.joint, spec.drive.torque_per_wheel);
        physics::set_spin_motor_speed(w.joint, spec.drive.target_speed);
    }
    for _ in 30 { physics::step(s.world, s.config.step, s.config.sub_steps); }
    harness::check("W1.3: finding, a motor set through the joint's setters does not wake a sleeping car",
                   !physics::is_awake(s.car.chassis));
    let pushed = scenario::run_held(s, car::Controls { throttle: 1.0, .. }, 0.5);
    harness::within("W1.3 speed 0.5 s after a throttle to a sleeping car", motion::speed(pushed[pushed.len - 1]), 0.5, 100.0);
}

fn holds_on_a_slope(spec: carspec::Spec) {
    var s = scenario::at_rest(spec, scenario::Config { tilt: SLOPE });
    defer scenario::destroy(s);
    let trace = scenario::run_held(s, car::Controls { handbrake: 1.0, .. }, HOLD_SECONDS);
    let moved = length(trace[trace.len - 1].at.p - trace[0].at.p);
    harness::within("W1.4 distance moved on a 15 degree slope with the handbrake", moved, 0.0, 0.05);
}

// The roll down a slope that a wheel joint's free wheels give: gravity along the slope, less what the
// wheels' spin takes as inertia.
fn free_roll_distance(spec: carspec::Spec, gravity: f32, seconds: f32) -> f32 {
    let wheels = 4.0 * spec.tyre.inertia.x / (spec.tyre.radius * spec.tyre.radius);
    let mass = spec.chassis.mass + 4.0 * spec.tyre.mass;
    return 0.5 * gravity * sin(SLOPE) * mass / (mass + wheels) * seconds * seconds;
}

fn rolled_down_a_slope(spec: carspec::Spec) -> f32 {
    var s = scenario::at_rest(spec, scenario::Config { tilt: SLOPE });
    defer scenario::destroy(s);
    let trace = scenario::run_held(s, car::COASTING, ROLL_SECONDS);
    return length(trace[trace.len - 1].at.p - trace[0].at.p);
}

// On spheres the wheel joint rolls as freely as gravity says. On the 32-sided tyre every facet that lands
// takes a share of the roll's energy, and the car keeps about three quarters of its free roll: a finding
// (W10 measures the same loss at speed), bounded here from below by what the first run gave, less a margin.
fn rolls_down_a_slope(spec: carspec::Spec) {
    let free = free_roll_distance(spec, scenario::Config {}.gravity, ROLL_SECONDS);
    var round = spec;
    round.tyre.sides = 0;
    harness::near("W1.4 distance rolled down a 15 degree slope on spheres", rolled_down_a_slope(round), free, 0.05);
    harness::within("W1.4 share of the free roll the 32-sided tyre keeps", rolled_down_a_slope(spec) / free, 0.6, 1.05);
}
