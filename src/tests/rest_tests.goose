// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// W1: the 4x4 at rest on its wheel joints: that it stands where the spring theory says, rings down at
// the ride it was given, sleeps and wakes, and holds or rolls on a slope.

namespace rest_tests;

import car;
import frame;
import math;
import physics;
import rig;
import tests.fixtures;
import tests.harness;
import tests.motion;
import tests.scenario;
import tests.theory;
import vec;
import wheel;

// How far the ring-down starts above rest.
let RING_OFFSET:  f32 = 0.05;
let SLOPE:        f32 = 0.2617994; // 15 degrees
let HOLD_SECONDS: f32 = 5.0;
let ROLL_SECONDS: f32 = 3.0;

fn run() {
    let r = fixtures::the_4x4();
    stands_on_its_springs(r);
    rings_down_at_its_ride(r);
    sleeps_and_wakes(r);
    holds_on_a_slope(r);
    rolls_down_a_slope(r);
}

fn stands_on_its_springs(r: rig::Rig) {
    var s = scenario::at_rest(r, scenario::Config {});
    defer scenario::destroy(s);
    let trace = scenario::run_held(s, car::COASTING, 5.0);
    let last = trace[trace.len - 1];
    harness::within("W1.1 chassis height drift", abs(last.at.p.y - r.standing_height), 0.0, 0.005);
    // The showroom stands the vehicle level at the standing height: the pose it settles to on its springs.
    let up = physics::rotate(last.at.q, frame::UP);
    harness::within("W1.1 settled lean from the showroom's level pose, degrees", degrees(asin(min(length(float2 { up.x, up.z }), 1.0))), 0.0, 0.02);
    var load:              f32 = 0.0;
    var front:             f32 = 0.0;
    var worst_separation:  f32 = 0.0;
    var worst_angle:       f32 = 0.0;
    var worst_penetration: f32 = 0.0;
    var worst_travel:      f32 = 0.0;
    var worst_share:       f32 = 0.0;
    var loads = [0.0 as f32; rig::CORNERS];
    for i in rig::CORNERS {
        let w = last.wheels[i];
        loads[i] = w.normal_force;
        load += w.normal_force;
        if i < rig::REAR_LEFT { front += w.normal_force; }
        let rest = s.car.corners[i].spring.rest_travel;
        worst_separation = max(worst_separation, w.linear_separation);
        worst_angle = max(worst_angle, w.angular_separation);
        worst_travel = max(worst_travel, abs(w.travel - rest) / rest);
        worst_penetration = max(worst_penetration, abs(physics::position(s.car.wheels[i].body).y - r.corners[i].tyre.radius));
    }
    let gravity = s.config.gravity;
    for i in rig::CORNERS {
        // Each wheel carries its share of the chassis and its own weight.
        let expected = (r.chassis.mass * r.corners[i].share + r.corners[i].tyre.mass) * gravity;
        worst_share = max(worst_share, abs(loads[i] / expected - 1.0));
    }
    harness::within("W1.1 largest travel error against the spring theory, as a share", worst_travel, 0.0, 0.2);
    harness::within("W1.1 largest tyre penetration", worst_penetration, 0.0, 0.005);
    harness::near("W1.1 wheel loads sum to the car's weight", load, rig::total_mass(r) * gravity, 0.02);
    let front_share = 1.0 - theory::rear_share(r);
    harness::within("W1.1 front share of the load", front / load, front_share - 0.01, front_share + 0.01);
    harness::within("W1.1 largest wheel load off its static share, as a share", worst_share, 0.0, 0.05);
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
fn rings_down_at_its_ride(r: rig::Rig) {
    var s = scenario::create(r, scenario::Config {}, float3 { 0.0, RING_OFFSET, 0.0 }, RING_OFFSET);
    defer scenario::destroy(s);
    let trace = scenario::run_held(s, car::COASTING, 3.0);
    var low:      f32 = 0.0;
    var low_time: f32 = 0.0;
    for sample in trace {
        let height = sample.at.p.y - r.standing_height;
        if height < low { low = height; low_time = sample.time; }
    }
    let undershoot = -low / RING_OFFSET;
    let decrement = log(1.0 / max(undershoot, 1.0e-4));
    let damping = decrement / sqrt(PI * PI + decrement * decrement);
    let hertz = 1.0 / (2.0 * low_time * sqrt(1.0 - damping * damping));
    harness::measure("W1.2 first undershoot as a share of the release height", undershoot);
    harness::measure("W1.2 time of the first minimum", low_time);
    harness::near("W1.2 body damping ratio", damping, r.ride.damping_ratio, 0.15 / r.ride.damping_ratio);
    harness::near("W1.2 body frequency", hertz, r.ride.hertz, 0.2);
    let last = trace[trace.len - 1];
    harness::within("W1.2 height 3 s after release", last.at.p.y - r.standing_height, -0.005, 0.005);
}

fn sleeps_and_wakes(r: rig::Rig) {
    var s = scenario::at_rest(r, scenario::Config { sleep: true });
    defer scenario::destroy(s);
    let _ = scenario::run_held(s, car::COASTING, 3.0);
    harness::check("W1.3: a car left alone falls asleep within 3 s", !physics::is_awake(s.car.chassis));
    // Box3D's own setters change the joint and nothing wakes: the seam wakes the island itself.
    for w in s.car.wheels {
        physics::set_max_spin_torque(w.joint, 500.0);
        physics::set_spin_motor_speed(w.joint, 100.0);
    }
    for _ in 30 { physics::step(s.world, s.config.step, s.config.sub_steps); }
    harness::check("W1.3: finding, a motor set through the joint's setters does not wake a sleeping car",
                   !physics::is_awake(s.car.chassis));
    let pushed = scenario::run_held(s, car::Controls { throttle: 1.0, .. }, 0.5);
    harness::within("W1.3 speed 0.5 s after a throttle to a sleeping car", motion::speed(pushed[pushed.len - 1]), 0.5, 100.0);
}

fn holds_on_a_slope(r: rig::Rig) {
    var s = scenario::at_rest(r, scenario::Config { tilt: SLOPE });
    defer scenario::destroy(s);
    let trace = scenario::run_held(s, car::Controls { handbrake: 1.0, .. }, HOLD_SECONDS);
    let moved = length(trace[trace.len - 1].at.p - trace[0].at.p);
    harness::within("W1.4 distance moved on a 15 degree slope with the handbrake", moved, 0.0, 0.05);
}

// The roll down a slope that a wheel joint's free wheels give: gravity along the slope, less the tyres'
// rolling drag, over the car's mass and what the wheels' spin takes as inertia.
fn free_roll_distance(r: rig::Rig, gravity: f32, seconds: f32) -> f32 {
    let mass = rig::total_mass(r);
    let pull = mass * gravity * sin(SLOPE) - theory::rolling_drag(r, gravity) * cos(SLOPE);
    return 0.5 * pull / theory::effective_mass(r) * seconds * seconds;
}

fn rolled_down_a_slope(r: rig::Rig) -> f32 {
    var s = scenario::at_rest(r, scenario::Config { tilt: SLOPE });
    defer scenario::destroy(s);
    let trace = scenario::run_held(s, car::COASTING, ROLL_SECONDS);
    return length(trace[trace.len - 1].at.p - trace[0].at.p);
}

// The 4x4's wheels roll as freely as gravity and their rolling resistance say. A 32-sided tyre does not:
// every facet that lands takes a share of the roll's energy, and the car keeps about three quarters of
// its free roll (W10 measures it at speed), which is why the tyres are spheres.
fn rolls_down_a_slope(r: rig::Rig) {
    let free = free_roll_distance(r, scenario::Config {}.gravity, ROLL_SECONDS);
    harness::near("W1.4 distance rolled down a 15 degree slope", rolled_down_a_slope(r), free, 0.05);
    var faceted = r;
    for i in rig::CORNERS { faceted.corners[i].tyre.sides = 32; }
    harness::within("W1.4 finding: share of the free roll a 32-sided tyre keeps", rolled_down_a_slope(faceted) / free, 0.6, 0.9);
}
