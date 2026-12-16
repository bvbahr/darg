// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// W2: full throttle on flat ground. A constant torque at the wheels is the car's acceleration; past what
// grip can give the car gets grip's limit and no more; a wheel left to the solver's default spin clamp
// caps the car's speed; the 4x4's own engine pulls away in first and changes up; and at road speed the
// car rides on its tyres.

namespace drive_tests;

import car;
import math;
import physics;
import rig;
import tests.fixtures;
import tests.harness;
import tests.motion;
import tests.scenario;
import tests.theory;
import wheel;

let FULL_THROTTLE = car::Controls { throttle: 1.0, brake: 0.0, handbrake: 0.0, steer: 0.0 };
let RUN_SECONDS:      f32 = 9.0;
let TRACTION_SECONDS: f32 = 2.0;
let SPIN_SECONDS:     f32 = 6.0;
// The torque at each wheel the constant-torque runs drive with: skelly's peak 400 N m through third gear
// 1.4 and final drive 3.5 over four wheels, a middling pull the spin clamp's speed is reached under.
let WHEEL_TORQUE: f32 = 490.0;
// A torque above what any wheel's grip can pass to the road, to see what grip gives alone.
let TRACTION_TORQUE: f32 = 2760.0;
// How long the engine stays at idle revs in first from a standstill, well inside the time it takes.
let PULL_AWAY_SECONDS: f32 = 0.4;
let ROAD_SPEED:        f32 = 25.0;
let ROAD_SECONDS:      f32 = 3.0;

fn run() {
    let r = fixtures::the_4x4();
    let steady = scenario::constant_drive(r, WHEEL_TORQUE);
    accelerates(steady);
    spins_with_the_road(steady);
    stops_at_the_spin_clamp(steady);
    is_limited_by_grip(scenario::constant_drive(r, TRACTION_TORQUE));
    pulls_away_in_first(r);
    rides_at_road_speed(r);
}

// W2.5: coasting at road speed the car stands on its tyres as it does at rest. A tyre turning far in one
// step leaves its contact behind within the step, and the solver lets it sink into the ground: at 60 Hz
// the 4x4 at 25 m/s rides about a tenth of a metre low (finding). The game steps at 240 Hz, where the
// drop is within the bound.
fn rides_at_road_speed(r: rig::Rig) {
    harness::measure("W2.5 finding: drop below the rest height at road speed, 60 Hz", road_drop(r, scenario::Config {}));
    harness::within("W2.5 drop below the rest height at road speed, 240 Hz", road_drop(r, scenario::Config { step: 1.0 / 240.0 }), 0.0, 0.01);
}

// How far the chassis sinks below its height at rest while coasting at road speed.
fn road_drop(r: rig::Rig, config: scenario::Config) -> f32 {
    var rest = scenario::at_rest(r, config);
    defer scenario::destroy(rest);
    let standing = scenario::run_held(rest, car::COASTING, 1.0);
    var s = scenario::rolling(r, config, ROAD_SPEED);
    defer scenario::destroy(s);
    var lowest: f32 = 100.0;
    for sample in scenario::run_held(s, car::COASTING, ROAD_SECONDS) {
        if sample.time >= 0.5 { lowest = min(lowest, sample.at.p.y); }
    }
    return standing[standing.len - 1].at.p.y - lowest;
}

fn accelerates(r: rig::Rig) {
    var s = scenario::at_rest(r, scenario::Config {});
    defer scenario::destroy(s);
    let trace = scenario::run_held(s, FULL_THROTTLE, RUN_SECONDS);
    let a = theory::drive_acceleration(r, WHEEL_TORQUE, s.config.gravity);
    harness::measure("W2 predicted acceleration", a);
    var worst: f32 = 0.0;
    for sample in trace {
        if sample.time >= 2.0 {
            worst = max(worst, abs(motion::speed(sample) - a * sample.time) / (a * sample.time));
        }
    }
    harness::within("W2.1 largest speed error against a t, as a share of a t", worst, 0.0, 0.08);
    let last = trace[trace.len - 1];
    harness::within("W2.1 speed at the end passes the spin clamp's", motion::speed(last), spin_clamp(r, s.config), 100.0);
    harness::within("W2.1 largest rear wheel steering angle under full throttle, degrees", motion::rear_steering_error(trace), 0.0, 0.05);
    // skelly's centre of mass sits 2.5 cm left of the midline, so the same push at four wheels turns the
    // car a little: that pull is the 4x4's own and is measured. The straight-line bound holds for the
    // same car with its centre on the midline, which nothing but the solver can turn.
    harness::measure("W2.1 finding: heading drift of the 4x4 in degrees", motion::degrees(motion::heading(last.at)));
    harness::measure("W2.1 finding: lateral drift of the 4x4", last.at.p.x);
    var centred = r;
    centred.chassis.center.x = 0.0;
    var c = scenario::at_rest(centred, scenario::Config {});
    defer scenario::destroy(c);
    let straight = scenario::run_held(c, FULL_THROTTLE, RUN_SECONDS);
    let end = straight[straight.len - 1];
    harness::within("W2.1 heading drift in degrees, centre on the midline", abs(motion::degrees(motion::heading(end.at))), 0.0, 0.5);
    harness::within("W2.1 lateral drift, centre on the midline", abs(end.at.p.x), 0.0, 1.0);
    let squat = theory::squat(r, a, s.config.gravity) * 180.0 / PI;
    let pitch = motion::mean(trace, 3.0, RUN_SECONDS, motion::pitch_of) * 180.0 / PI;
    harness::within("W2.1 steady pitch in degrees against the springs' squat", pitch, squat - 0.25, squat + 0.25);
}

// A wheel's spin runs ahead of the road by an amount that follows the size of its turn per step: at the
// 60 Hz step a wheel gets ahead of the speed it rolls at, though the car still gains speed as the torque
// says. At a quarter of the step the lead is within the bound the design asked for.
fn spins_with_the_road(r: rig::Rig) {
    let slow = spin_lead(r, scenario::Config {});
    let fine = spin_lead(r, scenario::Config { step: 1.0 / 240.0 });
    harness::within("W2.1 finding: wheel spin ahead of the road at 60 Hz", slow, 0.0, 0.15);
    harness::within("W2.1 wheel spin ahead of the road at 240 Hz", fine, 0.0, 0.03);
}

fn spin_lead(r: rig::Rig, config: scenario::Config) -> f32 {
    var s = scenario::at_rest(r, config);
    defer scenario::destroy(s);
    let trace = scenario::run_held(s, FULL_THROTTLE, SPIN_SECONDS);
    let last = trace[trace.len - 1];
    var worst: f32 = 0.0;
    for w, i in last.wheels {
        worst = max(worst, abs(w.spin_speed * r.corners[i].tyre.radius / motion::speed(last) - 1.0));
    }
    return worst;
}

fn spin_clamp(r: rig::Rig, config: scenario::Config) -> f32 {
    return 0.25 * PI * theory::tyre(r).radius / config.step;
}

fn stops_at_the_spin_clamp(r: rig::Rig) {
    var s = scenario::at_rest(r, scenario::Config {});
    defer scenario::destroy(s);
    for w in s.car.wheels { physics::allow_fast_rotation(w.body, false); }
    let trace = scenario::run_held(s, FULL_THROTTLE, RUN_SECONDS);
    let cap = spin_clamp(r, s.config);
    let last = trace[trace.len - 1];
    harness::measure("W2.2 predicted clamp speed without allow_fast_rotation", cap);
    harness::within("W2.2 speed at the end without allow_fast_rotation", motion::speed(last), 0.0, cap * 1.05);
}

fn is_limited_by_grip(r: rig::Rig) {
    var s = scenario::at_rest(r, scenario::Config {});
    defer scenario::destroy(s);
    let trace = scenario::run_held(s, FULL_THROTTLE, TRACTION_SECONDS);
    let last = trace[trace.len - 1];
    let grip = theory::grip_acceleration(r, s.config.gravity);
    let a = (motion::speed(last) - motion::speed(motion::at_time(trace, 0.5))) / (last.time - 0.5);
    harness::measure("W2.3 predicted grip acceleration", grip);
    harness::within("W2.3 acceleration as a share of grip's", a / grip, 0.9, 1.02);
    harness::within("W2.3 pitch in degrees", abs(motion::pitch(last.at)) * 180.0 / PI, 0.0, 6.0);
}

// The 4x4's engine from a standstill: first gear, the clutch holding the engine at idle, so each wheel
// gets idle torque through first and its leg; then, as the revs rise, the gearbox changes up a gear at a
// time and never down while the throttle is held.
fn pulls_away_in_first(r: rig::Rig) {
    var s = scenario::at_rest(r, scenario::Config {});
    defer scenario::destroy(s);
    let trace = scenario::run_held(s, FULL_THROTTLE, RUN_SECONDS);
    let d = r.drive;
    let c = r.corners[rig::FRONT_LEFT];
    let torque = car::engine_torque(d, d.idle) * d.ratios[0] * c.final_drive * c.drive_share;
    let a = theory::drive_acceleration(r, torque, s.config.gravity);
    let measured = motion::speed(motion::at_time(trace, PULL_AWAY_SECONDS)) / PULL_AWAY_SECONDS;
    harness::measure("W2.4 predicted acceleration in first at idle torque", a);
    harness::within("W2.4 acceleration pulling away, as a share of the prediction", measured / a, 0.9, 1.05);
    harness::check("W2.4: pulls away in first", motion::at_time(trace, PULL_AWAY_SECONDS).gear == 0);
    var changes = 0;
    var downshift = false;
    for i in 1..trace.len {
        if trace[i].gear > trace[i - 1].gear { changes += trace[i].gear - trace[i - 1].gear; }
        downshift = downshift || trace[i].gear < trace[i - 1].gear;
    }
    harness::measure("W2.4 speed after 9 s at full throttle", motion::speed(trace[trace.len - 1]));
    harness::within("W2.4 gears changed up in 9 s", changes as f32, 2.0, (d.ratios.len - 1) as f32);
    harness::check("W2.4: never changes down under a held throttle", !downshift);
}
