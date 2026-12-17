// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// W2: full throttle on flat ground. A constant torque at the wheels is the car's acceleration; past what
// grip can give the car gets grip's limit and no more; a wheel left to the solver's default spin clamp
// caps the car's speed; the 4x4's own engine pulls away in first and changes up; and at road speed the
// car rides on its tyres.

namespace drive_tests;

import car;
import engine;
import gearbox;
import math;
import physics;
import rig;
import tests.fixtures;
import tests.harness;
import tests.motion;
import tests.scenario;
import tests.theory;
import tuning;
import wheel;

let FULL_THROTTLE = car::Controls { throttle: 1.0, brake: 0.0, handbrake: 0.0, steer: 0.0 };
let RUN_SECONDS:      f32 = 9.0;
let TRACTION_SECONDS: f32 = 2.0;
let SPIN_SECONDS:     f32 = 6.0;
let WHEEL_TORQUE = scenario::STEADY_TORQUE;
// A torque above what any wheel's grip can pass to the road, to see what grip gives alone.
let TRACTION_TORQUE: f32 = 2760.0;
// How long the engine stays at idle revs in first from a standstill, well inside the time it takes.
let PULL_AWAY_SECONDS: f32 = 0.4;
let ROAD_SPEED:        f32 = 25.0;
let ROAD_SECONDS:      f32 = 3.0;
// Skelly's numbers for the 4x4's drive (classic_4x4_golden.json), worked by hand rather than read through
// the rig: the curve's peak torque, at 3000 rpm, which an automatic box's launch holds the engine at least at;
// first's and reverse's ratios, the final drive and each wheel's share.
let LAUNCH_TORQUE: f32 = 400.0;
let LAUNCH_REVS:   f32 = 3000.0;
let FIRST_RATIO:   f32 = 2.9;
let REVERSE_RATIO: f32 = 2.6;
let FINAL_DRIVE:   f32 = 3.5;
let WHEEL_SHARE:   f32 = 0.25;
// The gear rule's own change points are the gears' pull, so they are asked of a shaft nothing limits: an
// inertia so large that the redline limiter gives the whole drive until the redline itself.
let UNLIMITED: f32 = 1.0e9;
let STEP:      f32 = 1.0 / 60.0;

fn run() {
    let r = fixtures::the_4x4();
    let steady = scenario::constant_drive(r, WHEEL_TORQUE);
    accelerates(steady);
    spins_with_the_road(steady);
    stops_at_the_spin_clamp(steady);
    is_limited_by_grip(scenario::constant_drive(r, TRACTION_TORQUE));
    drives_by_its_numbers(r);
    pulls_away_in_first(r);
    rides_at_road_speed(r);
}

// W2.5: coasting at road speed the car stands on its tyres as it does at rest. A tyre turning far in one
// step leaves its contact behind within the step, and the solver lets it sink into the ground: at 60 Hz
// the 4x4 at 25 m/s rides about a tenth of a metre low (finding). At the game's step the drop is within
// the bound.
fn rides_at_road_speed(r: rig::Rig) {
    harness::measure("W2.5 finding: drop below the rest height at road speed, 60 Hz", road_drop(r, scenario::Config {}));
    harness::within("W2.5 drop below the rest height at road speed, the game's step", road_drop(r, scenario::the_games()), 0.0, 0.01);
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
    // The drift shrinks with the solver's sub-step, which is why the game takes 8 (sim::SUB_STEPS); the gate
    // holds at the game's step and the 60 Hz drift is measured.
    measures_drift(last, "60 Hz");
    keeps_straight(drive_end(r, scenario::the_games()), "the game's step");
    // The control: the same car with its chassis's centre on the midline, each corner's share worked again
    // for it, shows that the 60 Hz drift comes of the push about the off-centre centre of mass.
    harness::measure("W2.1 the chassis's centre of mass, left of the midline", r.chassis.center.x);
    var centre = r.chassis.center;
    centre.x = 0.0;
    let moved = fixtures::the_4x4_with_centre(centre);
    var balance: f32 = 0.0;
    for c in moved.corners { balance += c.share * c.site.x; }
    harness::within("W2.1 control: the corners' shares balance across on the moved centre, m", balance, -0.001, 0.001);
    let centred = scenario::constant_drive(moved, WHEEL_TORQUE);
    measures_drift(drive_end(centred, scenario::Config {}), "60 Hz, control: centre on the midline");
    let squat = theory::squat(r, a, s.config.gravity) * 180.0 / PI;
    let pitch = motion::mean(trace, 3.0, RUN_SECONDS, motion::pitch_of) * 180.0 / PI;
    harness::within("W2.1 steady pitch in degrees against the springs' squat", pitch, squat - 0.25, squat + 0.25);
}

// The last state of the full-throttle run under `config`.
fn drive_end(r: rig::Rig, config: scenario::Config) -> scenario::Sample {
    var s = scenario::at_rest(r, config);
    defer scenario::destroy(s);
    let trace = scenario::run_held(s, FULL_THROTTLE, RUN_SECONDS);
    return trace[trace.len - 1];
}

// The design's straight line: full throttle for 9 s turns the car at most half a degree and moves it at
// most a metre sideways.
fn keeps_straight(last: scenario::Sample, name: const u8[:]) {
    measures_drift(last, name);
    harness::within(str("W2.1 heading drift in degrees, ", name), abs(motion::degrees(motion::heading(last.at))), 0.0, 0.5);
    harness::within(str("W2.1 lateral drift, ", name), abs(last.at.p.x), 0.0, 1.0);
}

fn measures_drift(last: scenario::Sample, name: const u8[:]) {
    harness::measure(str("W2.1 heading at the end in degrees, left positive, ", name), motion::degrees(motion::heading(last.at)));
    harness::measure(str("W2.1 sideways at the end, left positive, ", name), last.at.p.x);
}

// A wheel's spin runs ahead of the road by an amount that follows the size of its turn per step: at the
// 60 Hz step a wheel gets ahead of the speed it rolls at, though the car still gains speed as the torque
// says. At the game's step the lead is within the bound the design asked for.
fn spins_with_the_road(r: rig::Rig) {
    let slow = spin_lead(r, scenario::Config {});
    let fine = spin_lead(r, scenario::the_games());
    harness::within("W2.1 finding: wheel spin ahead of the road at 60 Hz", slow, 0.0, 0.15);
    harness::within("W2.1 wheel spin ahead of the road at the game's step", fine, 0.0, 0.03);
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

// Past what grip can pass, the car gets grip's limit and no more, when the wheels are held to one speed: the
// axles' differentials locked on the transfer case's coupling. With open differentials, as shipped, the wheel
// that loses its grip takes the axle's torque with it (an open differential gives both wheels the same torque)
// and the engine's redline limit, on the shafts' mean speed, closes on the wheels that spin, so the grip it
// gives is less: a tenth of grip's, bounded from 0.05 to 0.2 and explained by `explains_the_open_launch`.
fn is_limited_by_grip(r: rig::Rig) {
    harness::within("W2.3 open differentials: acceleration as a share of grip's", grip_share(r), 0.05, 0.2);
    explains_the_open_launch(r);
    harness::within("W2.3 acceleration as a share of grip's", grip_share(scenario::with_differential(r, tuning::Differential.Locked)), 0.9, 1.02);
    var s = scenario::at_rest(scenario::with_differential(r, tuning::Differential.Locked), scenario::Config {});
    defer scenario::destroy(s);
    let trace = scenario::run_held(s, FULL_THROTTLE, TRACTION_SECONDS);
    harness::within("W2.3 pitch in degrees", abs(motion::pitch(trace[trace.len - 1].at)) * 180.0 / PI, 0.0, 6.0);
}

// Why the open differentials launch at a tenth of grip's: the shafts' speed is the mean of the wheels', through
// the final drive, and the redline limiter holds it at the redline's. An open axle gives both its wheels the
// same torque, so one that loses its grip turns away at that torque, takes the mean to the limit with it, and
// the limiter cuts the drive to what keeps the mean there, which the wheels that grip are left with. Measured
// over 1 to 2 s: the fastest wheel turns well past the speed the road asks of it, the gearbox's output is a
// small part of what the throttle asks (the limiter's), and the mean of the wheels' speeds sits at the limit.
fn explains_the_open_launch(r: rig::Rig) {
    var s = scenario::at_rest(r, scenario::Config {});
    defer scenario::destroy(s);
    let asked = r.drive.curve[0].y;
    let limit = r.drive.redline / engine::RPM_PER_RADIAN_PER_SECOND / r.drive.ratios[0] / r.corners[rig::FRONT_LEFT].final_drive;
    var given:   f32 = 0.0;
    var mean:    f32 = 0.0;
    var fastest: f32 = 0.0;
    var slowest: f32 = 1.0e9;
    var n:       f32 = 0.0;
    for _ in (TRACTION_SECONDS / s.config.step + 0.5) as i64 {
        scenario::step(s, FULL_THROTTLE);
        guard scenario::time(s) >= 1.0 else { continue; }
        let spin = car::spins(s.car);
        var sum: f32 = 0.0;
        for i in rig::CORNERS {
            sum += spin[i];
            fastest = max(fastest, spin[i]);
            slowest = min(slowest, spin[i]);
        }
        mean += sum / rig::CORNERS;
        given += s.car.delivered.shaft / asked;
        n += 1.0;
    }
    harness::measure("W2.3 open: the redline's mean wheel speed, rad/s", limit);
    harness::measure("W2.3 open: the slowest wheel's speed as a share of it", slowest / limit);
    harness::within("W2.3 open: the mean of the wheels' speeds, 1 to 2 s, as a share of the redline's", mean / n / limit, 0.95, 1.02);
    harness::within("W2.3 open: the fastest wheel's speed as a share of the redline's mean", fastest / limit, 1.5, 4.0);
    harness::within("W2.3 open: the gearbox's output as a share of what the throttle asks, 1 to 2 s", given / n, 0.0, 0.1);
}

// The acceleration of the car under full throttle over the part of TRACTION_SECONDS after 0.5 s, as a share of
// grip's.
fn grip_share(r: rig::Rig) -> f32 {
    var s = scenario::at_rest(r, scenario::Config {});
    defer scenario::destroy(s);
    let trace = scenario::run_held(s, FULL_THROTTLE, TRACTION_SECONDS);
    let last = trace[trace.len - 1];
    let grip = theory::grip_acceleration(r, s.config.gravity);
    let a = (motion::speed(last) - motion::speed(motion::at_time(trace, 0.5))) / (last.time - 0.5);
    harness::measure("W2.3 predicted grip acceleration", grip);
    return a / grip;
}

// The 4x4's drive worked by hand from skelly's numbers (classic_4x4_golden.json): idle 700 and redline
// 5200 rpm, the curve (700, 280), (1800, 360), (3000, 400), (4200, 370), (5200, 290) N m, gears 2.9, 1.9,
// 1.4, 1.0, 0.8, reverse 2.6, final drive 3.5 on each axle's leg of half the drive.
fn drives_by_its_numbers(r: rig::Rig) {
    let d = r.drive;
    // Between points the curve is straight, and past its ends it holds.
    let curve_points = [float2 { 500.0, 280.0 }, float2 { 1250.0, 320.0 }, float2 { 2400.0, 380.0 }, float2 { 3600.0, 385.0 },
                        float2 { 4700.0, 330.0 }, float2 { 6000.0, 290.0 }];
    var on_curve = true;
    for p in curve_points { on_curve = on_curve && abs(engine::torque(d, p.x) - p.y) < 0.01; }
    harness::check("W2.4 the engine's torque between and past the curve's points is skelly's, worked by hand", on_curve);
    // The gearbox weighs each gear by the net torque it would put on the wheels (skelly's pullIn, the engine's
    // torque at the launch revs at least) and moves up where the next gear pulls 5 % (the bench's margin) more.
    // First to fourth each hold to the redline: the next gear's pull there, worked by hand, is under 1.05 times
    // the held one's (2nd to 3rd: 379.2 x 1.4 = 531 N m against 1.05 x 290 x 1.9 = 578; 4th to 5th would need
    // 5313 rpm, past the redline), so each gives way as the limiter closes on it. The output's speed at each
    // change, rad/s:
    let changes: f32[4] = [5200.0 / 2.9, 5200.0 / 1.9, 5200.0 / 1.4, 5200.0 / 1.0];
    var shifts = true;
    for at, gear in changes {
        let shaft = at / engine::RPM_PER_RADIAN_PER_SECOND;
        shifts = shifts && asks_for(d, gear, shaft * 0.999) == gear && asks_for(d, gear, shaft * 1.001) == gear + 1;
    }
    harness::check("W2.4 the gearbox changes up where the pull says, worked by hand", shifts);
    harness::check("W2.4 past fifth's redline the gearbox holds fifth", asks_for(d, 4, 2.0 * 5200.0 / 0.8 / engine::RPM_PER_RADIAN_PER_SECOND) == 4);
    harness::near("W2.4 the launch revs are the curve's peak, rpm", engine::launch_revs(d), LAUNCH_REVS, 0.0001);
    // Reverse: the wheels driven backwards towards the redline through 2.6 and 3.5, at the launch revs' torque
    // from a standstill, a quarter of it at each wheel.
    var s = scenario::at_rest(r, scenario::Config {});
    defer scenario::destroy(s);
    let back = car::Controls { throttle: -1.0, brake: 0.0, handbrake: 0.0, steer: 0.0 };
    let command = car::plan(s.car, back, STEP)[rig::REAR_LEFT];
    harness::check("W2.4 a reversing throttle puts the gearbox in reverse", car::gear(s.car) == gearbox::REVERSE);
    harness::near("W2.4 reverse's torque at the wheel from a standstill, backwards, N m", command.drive_torque,
                  -LAUNCH_TORQUE * REVERSE_RATIO * FINAL_DRIVE * WHEEL_SHARE, 0.001);
}

// The gear the automatic rule asks for from forward gear `gear` at full throttle with the output at `shaft` rad/s,
// of a shaft nothing limits.
fn asks_for(d: rig::Drive, gear: i64, shaft: f32) -> i64 {
    let road = gearbox::Road { output: shaft, shaft: shaft, planar: 0.0, rolling: 0.0, tread: 0.0, free: UNLIMITED };
    return gearbox::wanted(gear, d, 1.0, road, STEP);
}

// The 4x4's engine from a standstill: first gear, the engine held at its launch revs, so each wheel gets the
// peak torque through first and its leg; then, as the revs rise, the gearbox changes up and never down while
// the throttle is held.
fn pulls_away_in_first(r: rig::Rig) {
    var s = scenario::at_rest(r, scenario::Config {});
    defer scenario::destroy(s);
    let trace = scenario::run_held(s, FULL_THROTTLE, RUN_SECONDS);
    let d = r.drive;
    let torque = LAUNCH_TORQUE * FIRST_RATIO * FINAL_DRIVE * WHEEL_SHARE;
    let a = theory::drive_acceleration(r, torque, s.config.gravity);
    let measured = motion::speed(motion::at_time(trace, PULL_AWAY_SECONDS)) / PULL_AWAY_SECONDS;
    harness::measure("W2.4 predicted acceleration in first at the launch revs' torque", a);
    harness::within("W2.4 acceleration pulling away, as a share of the prediction", measured / a, 0.9, 1.05);
    harness::check("W2.4: pulls away in first", motion::at_time(trace, PULL_AWAY_SECONDS).gear == 0);
    // A change that skips a gear is one change.
    var changes = 0;
    var downshift = false;
    for i in 1..trace.len {
        if trace[i].gear > trace[i - 1].gear { changes++; }
        downshift = downshift || trace[i].gear < trace[i - 1].gear;
    }
    harness::measure("W2.4 speed after 9 s at full throttle", motion::speed(trace[trace.len - 1]));
    harness::within("W2.4 gears changed up in 9 s", changes as f32, 2.0, (d.ratios.len - 1) as f32);
    harness::check("W2.4: never changes down under a held throttle", !downshift);
}
