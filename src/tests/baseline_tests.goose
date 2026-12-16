// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// S5a's baselines: today's 4x4 failing as the owner's first drive found it, reproduced at the game's step
// on dry asphalt, so the slice's design rests on tests and not on a removed probe. Each S5a step that fixes
// one turns its reproduction into the gate that replaces it (the unit's PLAN.md).

namespace baseline_tests;

import bindings;
import car;
import command;
import frame;
import math;
import physics;
import rig;
import sim;
import tests.fixtures;
import tests.harness;
import tests.motion;
import tests.scenario;
import vec;

let DRY_ASPHALT: f32 = 0.9; // content/course/surfaces.json, asphalt_dry
let ROAD_SPEED:  f32 = 100.0 / 3.6;
let FULL_PEDAL = car::Controls { throttle: 0.0, brake: 1.0, handbrake: 0.0, steer: 0.0 };
let HANDBRAKE = car::Controls { throttle: 0.0, brake: 0.0, handbrake: 1.0, steer: 0.0 };
let FULL_THROTTLE = car::Controls { throttle: 1.0, brake: 0.0, handbrake: 0.0, steer: 0.0 };
// A wheel is locked while its tread moves along the road at less than this share of the car's speed.
let LOCKED_SHARE: f32 = 0.1;
// The car is at rest once slower than this, held for REST_HELD.
let REST_SPEED:   f32 = 0.05;
let REST_HELD:    f32 = 0.5;
let STOP_TIMEOUT: f32 = 8.0;

fn run() {
    let r = fixtures::the_4x4();
    drops_to_first_as_the_brakes_slow_the_wheels(r);
    spins_in_a_full_stop(r);
    drifts_under_full_throttle(r);
    coasts_on_rolling_resistance_alone(r);
    scrubs_the_front_at_half_lock(r);
    scrubs_the_front_on_a_held_key(r);
}

fn dry() -> scenario::Config {
    var c = scenario::the_games();
    c.ground_friction = DRY_ASPHALT;
    return c;
}

// How fast a wheel's tread moves along the road, as a share of the car's planar speed: 1 rolling, 0
// locked, negative spun backwards. `forward` is the sign of the wheel's spin when rolling forwards.
fn rolling_share(r: rig::Rig, sample: scenario::Sample, i: i64, forward: f32) -> f32 {
    let speed = motion::ground_speed(sample);
    guard speed > REST_SPEED else { return 1.0; }
    return forward * sample.wheels[i].spin_speed * r.corners[i].tyre.radius / speed;
}

fn rolling_sign(sample: scenario::Sample, i: i64) -> f32 {
    return sign(sample.wheels[i].spin_speed);
}

// The gearbox takes its gear from the driven wheels' spin, so wheels the brakes slow put it in first at
// road speed: the owner's "80 km/h in 1st", one way to see it. First comes before any wheel locks.
fn drops_to_first_as_the_brakes_slow_the_wheels(r: rig::Rig) {
    let pedal = first_gear_shown(r, FULL_PEDAL);
    harness::within("S5a baseline: road speed when first is first shown in a full-pedal stop from 100 km/h, km/h",
                    pedal.speed * 3.6, 80.0, 95.0);
    harness::within("S5a baseline: the slowest wheel's tread speed then, as a share of the road speed",
                    pedal.slowest, 0.2, 0.9);
    let handbrake = first_gear_shown(r, HANDBRAKE);
    harness::within("S5a baseline: road speed when first is first shown under the handbrake from 100 km/h, km/h",
                    handbrake.speed * 3.6, 90.0, 99.5);
}

struct FirstShown { speed: f32, slowest: f32 }

fn first_gear_shown(r: rig::Rig, c: car::Controls) -> FirstShown {
    var s = scenario::rolling(r, dry(), ROAD_SPEED);
    defer scenario::destroy(s);
    let start = scenario::sample(s);
    // A new car's gear is first until its first step chooses one (car.goose's create), so count from a
    // gear above first.
    var above = false;
    for sample in scenario::run_held(s, c, 2.0) {
        if sample.gear > 0 { above = true; }
        guard above && sample.gear == 0 else { continue; }
        var slowest: f32 = 1.0;
        for i in rig::CORNERS { slowest = min(slowest, rolling_share(r, sample, i, rolling_sign(start, i))); }
        return FirstShown { speed: motion::ground_speed(sample), slowest: slowest };
    }
    return FirstShown { speed: 0.0, slowest: 1.0 };
}

// Skelly's 900/850 N m locks a rear wheel first in a full stop from 100 km/h, while the car is nearly
// straight, and the car spins; no front wheel locks before it has turned well past that. It spins with its centre of mass
// on the midline too, so the off-centre centre is not needed for it.
fn spins_in_a_full_stop(r: rig::Rig) {
    let off = full_stop(r);
    harness::check("S5a baseline: the full-pedal stop from 100 km/h comes to rest", off.rest > 0.0);
    harness::within("S5a baseline: its time to rest, s", off.rest, 4.0, 6.0);
    harness::within("S5a baseline: its path to rest, m", off.path, 60.0, 75.0);
    harness::within("S5a baseline: its largest distance off its line, m", off.off_line, 5.0, 12.0);
    harness::within("S5a baseline: its heading at rest, degrees", off.heading, 150.0, 180.0);
    for i in rig::CORNERS {
        harness::check(str("S5a baseline: wheel ", i, " locks before rest"), off.locks[i] > 0.0);
        harness::measure(str("S5a baseline: when wheel ", i, " first locks, s"), off.locks[i]);
        harness::measure(str("S5a baseline: the heading when wheel ", i, " first locks, degrees"), off.lock_headings[i]);
    }
    let rear = first_lock(off, rig::REAR_LEFT, rig::REAR_RIGHT);
    let front = first_lock(off, rig::FRONT_LEFT, rig::FRONT_RIGHT);
    harness::within("S5a baseline: when the first rear wheel locks, s", off.locks[rear], 0.6, 1.1);
    harness::within("S5a baseline: the heading then, degrees", off.lock_headings[rear], 0.0, 5.0);
    harness::check("S5a baseline: no front wheel locks before the first rear one", off.locks[front] > off.locks[rear]);
    harness::within("S5a baseline: the heading when the first front wheel locks, degrees", off.lock_headings[front], 10.0, 180.0);
    var centre = r.chassis.center;
    centre.x = 0.0;
    let centred = full_stop(fixtures::the_4x4_with_centre(centre));
    harness::check("S5a baseline: the same stop with the centre of mass on the midline comes to rest", centred.rest > 0.0);
    harness::within("S5a baseline: its heading at rest with the centre of mass on the midline, degrees", centred.heading, 90.0, 180.0);
}

// Of wheels `a` and `b`, the one that locked first.
fn first_lock(s: Stop, a: i64, b: i64) -> i64 {
    return if s.locks[a] <= s.locks[b] { a } else { b };
}

// A stop's record: when the car came to rest (0 if not within the timeout), the path it ran, how far off
// its starting line it went, its heading at the end, and when each wheel first locked (0 if never) with
// the car's heading then.
struct Stop {
    rest:          f32,
    path:          f32,
    off_line:      f32,
    heading:       f32,
    locks:         f32[rig::CORNERS],
    lock_headings: f32[rig::CORNERS],
}

fn full_stop(r: rig::Rig) -> Stop {
    var s = scenario::rolling(r, dry(), ROAD_SPEED);
    defer scenario::destroy(s);
    let trace = scenario::run_held(s, FULL_PEDAL, STOP_TIMEOUT);
    var out = Stop { rest: 0.0, path: 0.0, off_line: 0.0, heading: 0.0, locks: [0.0; rig::CORNERS], lock_headings: [0.0; rig::CORNERS] };
    var still_since: f32 = -1.0;
    for k in 1..trace.len {
        let sample = trace[k];
        let speed = motion::ground_speed(sample);
        out.path += speed * (sample.time - trace[k - 1].time);
        out.off_line = max(out.off_line, abs(sample.at.p.x - trace[0].at.p.x));
        for i in rig::CORNERS {
            guard out.locks[i] == 0.0 && rolling_share(r, sample, i, rolling_sign(trace[0], i)) < LOCKED_SHARE else { continue; }
            out.locks[i] = sample.time;
            out.lock_headings[i] = abs(motion::degrees(motion::heading(sample.at)));
        }
        if speed >= REST_SPEED { still_since = -1.0; continue; }
        if still_since < 0.0 { still_since = sample.time; }
        if sample.time - still_since >= REST_HELD {
            out.rest = still_since;
            out.heading = abs(motion::degrees(motion::heading(sample.at)));
            return out;
        }
    }
    out.heading = abs(motion::degrees(motion::heading(trace[trace.len - 1].at)));
    return out;
}

// The production drivetrain at full throttle drifts right while its tyres spin; W2.1's constant drive,
// with no gears and no wheelspin, drifts far less; at part throttle the drift is gone.
fn drifts_under_full_throttle(r: rig::Rig) {
    let full = drive_end(r, FULL_THROTTLE);
    harness::within("S5a baseline: heading after 9 s at full throttle, left positive, degrees", motion::degrees(motion::heading(full.at)), -1.2, -0.75);
    harness::within("S5a baseline: sideways after 9 s at full throttle, left positive, m", full.at.p.x, -2.7, -1.8);
    let constant = drive_end(scenario::constant_drive(r, 490.0), FULL_THROTTLE);
    harness::within("S5a baseline: heading after 9 s of W2.1's constant drive, degrees", motion::degrees(motion::heading(constant.at)), -0.3, -0.15);
    let part = drive_end(r, car::Controls { throttle: 0.3, brake: 0.0, handbrake: 0.0, steer: 0.0 });
    harness::within("S5a baseline: heading after 9 s at throttle 0.3, left positive, degrees", motion::degrees(motion::heading(part.at)), -0.1, 0.1);
}

fn drive_end(r: rig::Rig, c: car::Controls) -> scenario::Sample {
    var s = scenario::at_rest(r, dry());
    defer scenario::destroy(s);
    let trace = scenario::run_held(s, c, 9.0);
    return trace[trace.len - 1];
}

// Coasting from 100 km/h loses only rolling resistance: no air drag, no engine braking.
fn coasts_on_rolling_resistance_alone(r: rig::Rig) {
    var s = scenario::rolling(r, dry(), ROAD_SPEED);
    defer scenario::destroy(s);
    let trace = scenario::run_held(s, car::COASTING, 1.5);
    let from = motion::at_time(trace, 0.5);
    let to = motion::at_time(trace, 1.5);
    let deceleration = (motion::ground_speed(from) - motion::ground_speed(to)) / (to.time - from.time);
    harness::within("S5a baseline: coasting deceleration at 100 km/h, m/s2", deceleration, 0.12, 0.17);
}

let CORNER_SPEED:   f32 = 20.0; // 72 km/h
let CORNER_SECONDS: f32 = 3.0;
let SPEED_GAIN:     f32 = 0.6; // throttle per m/s short of the corner speed
// The corners hold their signed forward speed (motion::speed), which a steady corner's small side-slip
// leaves within a fraction of a percent of the planar speed; the gates' held-speed helper uses planar speed.

// Half the lock at 72 km/h, given straight to the car, asks for a 9.3 m turn; the car turns as wide as its
// grip allows, the front tyres scrubbing far past the slip at which their force stops rising.
fn scrubs_the_front_at_half_lock(r: rig::Rig) {
    var s = scenario::rolling(r, dry(), CORNER_SPEED);
    defer scenario::destroy(s);
    var last = scenario::sample(s);
    for _ in (CORNER_SECONDS / s.config.step) as i64 {
        let err = CORNER_SPEED - motion::speed(last);
        scenario::step(s, car::Controls { throttle: clamp(SPEED_GAIN * err, 0.0, 1.0), brake: 0.0, handbrake: 0.0, steer: 0.5 });
        last = scenario::sample(s);
    }
    let front = 0.5 * (slip(s, rig::FRONT_LEFT) + slip(s, rig::FRONT_RIGHT));
    harness::within("S5a baseline: front slip angle at half lock at 72 km/h, degrees", abs(motion::degrees(front)), 10.0, 20.0);
    let radius = motion::ground_speed(last) / abs(motion::yaw_rate(last));
    harness::within("S5a baseline: turn radius at half lock at 72 km/h, m", radius, 55.0, 70.0);
}

// The same corner through the keyboard's own path: the right key held through the shipped bindings, a
// frame a step, and the simulation's command-to-controls step. The key reaches half the lock at 72 km/h
// (the input tuning's half-lock speed), so the front scrubs as it does at half lock, the turn to the right.
fn scrubs_the_front_on_a_held_key(r: rig::Rig) {
    let t = fixtures::shipped_tuning();
    var s = scenario::rolling(r, dry(), CORNER_SPEED);
    defer scenario::destroy(s);
    var held = bindings::KeySteer { value: 0.0 };
    var last = scenario::sample(s);
    for _ in (CORNER_SECONDS / s.config.step) as i64 {
        var cmd = bindings::to_command(bindings::Readings { right: true, .. }, t.input, held, car::speed(s.car), s.config.step);
        cmd.throttle = clamp(SPEED_GAIN * (CORNER_SPEED - motion::speed(last)), 0.0, 1.0);
        scenario::step(s, sim::controls(cmd, car::speed(s.car), t.vehicle.reverse_below));
        last = scenario::sample(s);
    }
    let front = 0.5 * (slip(s, rig::FRONT_LEFT) + slip(s, rig::FRONT_RIGHT));
    harness::within("S5a baseline: front slip angle on a held right key at 72 km/h, degrees", abs(motion::degrees(front)), 10.0, 20.0);
    harness::check("S5a baseline: the held right key turns the car right", motion::yaw_rate(last) < 0.0);
    let radius = motion::ground_speed(last) / abs(motion::yaw_rate(last));
    harness::within("S5a baseline: turn radius on a held right key at 72 km/h, m", radius, 55.0, 70.0);
}

// A wheel's slip angle: its velocity's angle from where it rolls, in the chassis's plane. The axle is
// projected into that plane, so camber leaves the pair square.
fn slip(s: scenario::Scenario, i: i64) -> f32 {
    let up = physics::rotate(physics::transform(s.car.chassis).q, frame::UP);
    let axle = physics::rotate(physics::transform(s.car.wheels[i].body).q, frame::LEFT);
    let across = normalize(axle - up * dot(axle, up));
    let rolls = cross(across, up);
    let v = physics::linear_velocity(s.car.wheels[i].body);
    return atan2(dot(v, across), dot(v, rolls));
}
