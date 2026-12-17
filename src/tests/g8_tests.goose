// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// G8, the steering aid (DESIGN): a held key for four seconds and its release on uniform ground, the aid against
// today's key, each way, under both pipelines, all through the shipped bindings, `sim::controls` and the sim.

namespace g8_tests;

import bindings;
import car;
import command;
import math;
import rig;
import tests.fixtures;
import tests.harness;
import tests.motion;
import tests.scenario;
import tests.sweep;
import tuning;

let REFERENCE_FRONT: f32 = 1000.0;
let REFERENCE_REAR:  f32 = 600.0;

let MATERIALS = ["asphalt_dry", "asphalt_wet", "ice"];
let SPEEDS_KMH: f32[3] = [36.0, 72.0, 100.0];

// The key goes down at 0 and up at RELEASE seconds; the run goes on for AFTER more, to see the car settle.
let RELEASE: f32 = 4.0;
let AFTER:   f32 = 4.0;
let FRAME_HZ = 60;

// DESIGN's windows and bounds.
let FRONT_SLIP_FROM:    f32 = 0.5;
let STEADY_SECONDS:     f32 = 1.0;
let AT_ONE_FROM:        f32 = 0.9;
let AT_ONE_TO:          f32 = 1.1;
let YAW_SETTLED:        f32 = 0.02;
let YAW_SETTLED_HOLD:   f32 = 0.5;
let ACCELERATION_SHARE: f32 = 0.95;
let SLIP_LIMIT_DEGREES: f32 = 5.0;

fn run() {
    let r = fixtures::the_4x4_with_brakes(REFERENCE_FRONT, REFERENCE_REAR);
    for material in MATERIALS {
        for kmh in SPEEDS_KMH { uniform_road(r, material, kmh / 3.6); }
    }
    grip_drop_and_countersteer(r);
    stick_cases(r);
    frame_rates(r);
}

// What a held key and its release came to, read from a trace and the aid's frames.
struct Held { slip: f32, steady: f32, at_one: f32, settle: motion::Settling, finite: bool, speed_error: f32 }

fn setting(aid: tuning::SteeringAid) -> tuning::Tuning {
    var t = fixtures::shipped_tuning();
    t.input.steering_aid = aid;
    return t;
}

fn key(left: bool) -> bindings::Readings {
    return bindings::Readings { left: left, right: !left, .. };
}

fn name_of(aid: tuning::SteeringAid) -> u8[] {
    if aid == tuning::SteeringAid.Off { return "today's key"; }
    return if aid == tuning::SteeringAid.Keys { "(a)" } else { "(b)" };
}

// The key held for RELEASE seconds from `speed` on `material`, then let go, the speed held throughout.
fn held_key(r: rig::Rig, material: const u8[:], speed: f32, left: bool, aid: tuning::SteeringAid, frame_hz: i64,
            frames: scenario::Frame[>..]&) -> scenario::Sample[>..] {
    var s = scenario::rolling(r, scenario::uniform(scenario::the_games(), material), speed);
    defer scenario::destroy(s);
    var drive = scenario::Drive { hold: speed, frame_hz: frame_hz, seconds: RELEASE + AFTER, .. };
    drive.presses.push(scenario::Press { at: 0.0, readings: key(left) });
    drive.presses.push(scenario::Press { at: RELEASE, readings: bindings::Readings { .. } });
    return scenario::run_driven(s, setting(aid), drive, frames);
}

fn read_held(trace: scenario::Sample[:], speed: f32) -> Held {
    var slip: f32 = 0.0;
    for s in trace {
        guard s.time >= FRONT_SLIP_FROM - 1.0e-4 && s.time <= RELEASE + 1.0e-4 else { continue; }
        slip = max(slip, abs(0.5 * (motion::wheel_slip(s, rig::FRONT_LEFT) + motion::wheel_slip(s, rig::FRONT_RIGHT))));
    }
    let lateral = sweep::lateral_series(trace, trace[1].time - trace[0].time);
    return Held {
        slip:        motion::degrees(slip),
        steady:      sweep::mean_abs(lateral[..], trace, RELEASE - STEADY_SECONDS, RELEASE),
        at_one:      sweep::mean_abs(lateral[..], trace, AT_ONE_FROM, AT_ONE_TO),
        settle:      motion::settling(trace, RELEASE, YAW_SETTLED, YAW_SETTLED_HOLD),
        finite:      motion::all_finite(trace),
        speed_error: motion::speed_error(trace, speed, 0.0, RELEASE + AFTER),
    };
}

// Records a settling time under `name`, marked as censored where the trace ended first: its seconds are then only the
// longest the trace could show.
fn measure_settling(name: const u8[:], s: motion::Settling) {
    if s.settled {
        harness::measure(str(name, ", s"), s.seconds);
    } else {
        harness::measure(str(name, ", s, CENSORED: not settled by the trace's end"), s.seconds);
    }
}

// The uniform-road bounds (DESIGN): the aid against today's key in the same direction.
// A reference that is not finite is no baseline: the comparisons below fail on it, and it is not a censored settling.
fn meets_the_uniform_bounds(name: const u8[:], aided: Held, unaided: Held) {
    harness::check(str("G8: today's key's reference is finite in every sample, ", name), unaided.finite);
    harness::check(str("G8: front slip within the slip limit, ", name), aided.slip <= SLIP_LIMIT_DEGREES);
    harness::check(str("G8: steady |a_lat| at least ", ACCELERATION_SHARE, " of today's key, ", name), unaided.finite && aided.steady >= ACCELERATION_SHARE * unaided.steady);
    harness::check(str("G8: |a_lat| at 1 s at least ", ACCELERATION_SHARE, " of today's key, ", name), unaided.finite && aided.at_one >= ACCELERATION_SHARE * unaided.at_one);
    harness::check(str("G8: the aided car settles within the trace, ", name), aided.settle.settled);
    harness::check(str("G8: settling no longer than today's key, which a car that never settles is censored for, ", name),
                   unaided.finite && aided.settle.settled && (!unaided.settle.settled || aided.settle.seconds <= unaided.settle.seconds));
    harness::check(str("G8: every sample finite and the speed held, ", name), aided.finite && aided.speed_error <= motion::HELD_SPEED_TOLERANCE);
}

// Uniform ground, `speed` held: each way, each pipeline against today's key.
fn uniform_road(r: rig::Rig, material: const u8[:], speed: f32) {
    for left in [true, false] {
        let way: u8[>..] = if left { "left" } else { "right" };
        var f: scenario::Frame[>..] = [];
        let unaided_trace = held_key(r, material, speed, left, tuning::SteeringAid.Off, FRAME_HZ, f);
        let unaided = read_held(unaided_trace[..], speed);
        for aid in [tuning::SteeringAid.Keys, tuning::SteeringAid.Both] {
            var g: scenario::Frame[>..] = [];
            let trace = held_key(r, material, speed, left, aid, FRAME_HZ, g);
            let aided = read_held(trace[..], speed);
            let name = str(material, " at ", speed * 3.6, " km/h, ", way, ", ", name_of(aid));
            harness::measure(str("G8: front slip, ", name, ", degrees"), aided.slip);
            harness::measure(str("G8: today's key's front slip, ", name, ", degrees"), unaided.slip);
            harness::measure(str("G8: steady |a_lat|, ", name, ", m/s^2"), aided.steady);
            harness::measure(str("G8: today's key's steady |a_lat|, ", name, ", m/s^2"), unaided.steady);
            harness::measure(str("G8: |a_lat| at 1 s, ", name, ", m/s^2"), aided.at_one);
            harness::measure(str("G8: today's key's |a_lat| at 1 s, ", name, ", m/s^2"), unaided.at_one);
            measure_settling(str("G8: settling, ", name), aided.settle);
            measure_settling(str("G8: today's key's settling, ", name), unaided.settle);
            harness::measure(str("G8: held speed error, ", name), aided.speed_error);
            harness::measure(str("G8: today's key's held speed error, ", name), unaided.speed_error);
            meets_the_uniform_bounds(name, aided, unaided);
        }
    }
}

// --- the law, frame by frame ------------------------------------------------------------------------------------

// What the aid's selection comes to for a frame, worked here in degrees and apart from the bindings: the steer the
// held value is going to, for the keys `a` and the stick `s` under `aid` (DESIGN approach 7, "Pipeline (a)" and "(b)").
fn target_of(aid: tuning::SteeringAid, input: tuning::Input, frame: scenario::Frame, lock: f32) -> f32 {
    let a = (if frame.readings.right { 1.0 } else { 0.0 }) - (if frame.readings.left { 1.0 } else { 0.0 });
    let s = frame.readings.stick_x;
    let both = aid == tuning::SteeringAid.Both;
    let asked = if both { clamp(a + s, -1.0, 1.0) } else { a };
    guard asked != 0.0 else { return 0.0; }
    let share = 1.0 / (1.0 + abs(frame.feedback.speed) / input.half_lock_speed);
    let live = aid != tuning::SteeringAid.Off && frame.feedback.speed > input.aid_speed && frame.feedback.ground_seen;
    guard live else { return if both { clamp(a * share + s, -1.0, 1.0) } else { a * share }; }
    let course = frame.feedback.ground_course * 180.0 / PI;
    let wanted = -atan(asked * tan(lock)) * 180.0 / PI;
    let edge = clamp(clamp(wanted, course - input.aid_window, course + input.aid_window), -lock * 180.0 / PI, lock * 180.0 / PI);
    return -tan(edge * PI / 180.0) / tan(lock);
}

// The held steer a frame of `seconds` on from `before` towards `target`, one smoothing step: the centring rate where
// the target is nearer centre than the steer or across it, else the turning rate.
fn smoothed(before: f32, target: f32, input: tuning::Input, seconds: f32) -> f32 {
    let returning = abs(target) < abs(before) || target * before < 0.0;
    let reach = seconds / (if returning { input.centre_seconds } else { input.steer_seconds });
    return before + clamp(target - before, -reach, reach);
}

// The most any frame of `frames` from `from` to `to` seconds strays from the law: its held steer against the one
// smoothing step towards that frame's own target.
fn law_error(frames: scenario::Frame[:], aid: tuning::SteeringAid, input: tuning::Input, lock: f32, from: f32, to: f32,
             frame_seconds: f32) -> f32 {
    var worst: f32 = 0.0;
    for fr in frames {
        guard fr.time >= from - 1.0e-4 && fr.time < to - 1.0e-4 else { continue; }
        worst = max(worst, abs(fr.after - smoothed(fr.before, target_of(aid, input, fr, lock), input, frame_seconds)));
    }
    return worst;
}

// The grip-drop and the countersteer cases (DESIGN): dry at 72 km/h, a held key, the ground dropping to ice at 2.5 s
// with the throttle off from then, released at 4 s; and the same with the opposite key over [3 s, 4.5 s).
let DROP_AT:                 f32 = 2.5;
let COUNTER_FROM:            f32 = 3.0;
let COUNTER_TO:              f32 = 4.5;
let GRIP_DROP_SECONDS:       f32 = 6.0;
let SIDESLIP_SHARE:          f32 = 0.6;
let LAW_TOLERANCE:           f32 = 0.0001;
let ANGLE_TOLERANCE_DEGREES: f32 = 1.0;
let ANGLE_SETTLE:            f32 = 0.1;
let COMMAND_STAYS:           f32 = 0.01;

fn slide_run(r: rig::Rig, left: bool, aid: tuning::SteeringAid, counter: bool, frames: scenario::Frame[>..]&) -> scenario::Sample[>..] {
    let speed: f32 = 72.0 / 3.6;
    var s = scenario::rolling(r, scenario::uniform(scenario::the_games(), "asphalt_dry"), speed);
    defer scenario::destroy(s);
    var drive = scenario::Drive { hold: speed, hold_until: DROP_AT, drop_at: DROP_AT, drop_friction: fixtures::material_friction("ice"),
                                  frame_hz: FRAME_HZ, seconds: GRIP_DROP_SECONDS, .. };
    drive.presses.push(scenario::Press { at: 0.0, readings: key(left) });
    if counter { drive.presses.push(scenario::Press { at: COUNTER_FROM, readings: key(!left) }); }
    drive.presses.push(scenario::Press { at: if counter { COUNTER_TO } else { RELEASE }, readings: bindings::Readings { .. } });
    return scenario::run_driven(s, setting(aid), drive, frames);
}

fn largest_sideslip(trace: scenario::Sample[:]) -> f32 {
    var worst: f32 = 0.0;
    for s in trace {
        if s.time >= DROP_AT - 1.0e-4 && s.time <= DROP_AT + 3.0 + 1.0e-4 { worst = max(worst, abs(motion::sideslip_of(s))); }
    }
    return motion::degrees(worst);
}

// The speed held up to the drop, after which the throttle is off: asserted for an aided run, recorded for today's key's.
fn held_to_the_drop(name: const u8[:], trace: scenario::Sample[:], asserted: bool) {
    let error = motion::speed_error(trace, 72.0 / 3.6, 0.0, DROP_AT);
    harness::measure(str("G8: ", name, ", held speed error up to the drop"), error);
    if asserted { harness::check(str("G8: ", name, ", the speed is held up to the drop"), error <= motion::HELD_SPEED_TOLERANCE); }
}

fn grip_drop_and_countersteer(r: rig::Rig) {
    let lock = r.steering.centre_lock;
    for left in [true, false] {
        let way: u8[>..] = if left { "left" } else { "right" };
        var ff: scenario::Frame[>..] = [];
        let unaided = slide_run(r, left, tuning::SteeringAid.Off, false, ff);
        let unaided_slide = largest_sideslip(unaided[..]);
        let unaided_finite = motion::all_finite(unaided[..]);
        harness::check(str("G8: grip drop, ", way, ", today's key's reference is finite in every sample"), unaided_finite);
        harness::measure(str("G8: grip drop, ", way, ", today's key's largest side-slip, degrees"), unaided_slide);
        held_to_the_drop(str("grip drop, ", way, ", today's key"), unaided[..], false);
        var cf: scenario::Frame[>..] = [];
        let counter_unaided = slide_run(r, left, tuning::SteeringAid.Off, true, cf);
        countersteer_law(str(way, ", today's key"), counter_unaided[..], cf[..], tuning::SteeringAid.Off, r.steering.centre_lock);
        held_to_the_drop(str("countersteer, ", way, ", today's key"), counter_unaided[..], false);
        for aid in [tuning::SteeringAid.Keys, tuning::SteeringAid.Both] {
            let name = str(way, ", ", name_of(aid));
            var f: scenario::Frame[>..] = [];
            let trace = slide_run(r, left, aid, false, f);
            let slide = largest_sideslip(trace[..]);
            harness::measure(str("G8: grip drop, ", name, ", largest side-slip, degrees"), slide);
            harness::check(str("G8: grip drop, ", name, ", side-slip at most ", SIDESLIP_SHARE, " of today's key's"), unaided_finite && slide <= SIDESLIP_SHARE * unaided_slide);
            harness::check(str("G8: grip drop, ", name, ", every sample finite"), motion::all_finite(trace[..]));

            var c: scenario::Frame[>..] = [];
            let counter = slide_run(r, left, aid, true, c);
            harness::measure(str("G8: countersteer, ", name, ", largest side-slip, degrees"), largest_sideslip(counter[..]));
            countersteer_law(name, counter[..], c[..], aid, lock);
            held_to_the_drop(str("grip drop, ", name), trace[..], true);
            held_to_the_drop(str("countersteer, ", name), counter[..], true);
        }
    }
}

// The countersteer run's frames against the law: while the opposite key is held and after its release each is one
// smoothing step towards its target, and where the command stands still the wheels are at its angle.
fn countersteer_law(name: const u8[:], trace: scenario::Sample[:], frames: scenario::Frame[:], aid: tuning::SteeringAid, lock: f32) {
    harness::check(str("G8: countersteer, ", name, ", every sample finite"), motion::all_finite(trace));
    let input = setting(aid).input;
    let seconds = 1.0 / FRAME_HZ as f32;
    let held = law_error(frames, aid, input, lock, COUNTER_FROM, COUNTER_TO, seconds);
    let freed = law_error(frames, aid, input, lock, COUNTER_TO, GRIP_DROP_SECONDS, seconds);
    harness::measure(str("G8: countersteer, ", name, ", largest frame's departure from the law while held"), held);
    harness::measure(str("G8: countersteer, ", name, ", largest frame's departure from the law after release"), freed);
    harness::check(str("G8: countersteer, ", name, ", each held frame is one smoothing step towards its target"), held <= LAW_TOLERANCE);
    harness::check(str("G8: countersteer, ", name, ", each frame after the release is one step towards centre"), freed <= LAW_TOLERANCE);
    wheels_follow_a_steady_command(name, trace, frames, lock);
}

// The centreline wheel's angle against the angle the command gives, at the end of each frame whose command has stayed
// within COMMAND_STAYS of one value for ANGLE_SETTLE seconds: the span in which it moves is left out.
fn wheels_follow_a_steady_command(name: const u8[:], trace: scenario::Sample[:], frames: scenario::Frame[:], lock: f32) {
    let steps = (trace.len - 1) / frames.len;
    let back = round(ANGLE_SETTLE * FRAME_HZ) as i64;
    var worst: f32 = 0.0;
    var checked = 0;
    for k in back..frames.len {
        var steady = true;
        for j in k - back..k { steady = steady && abs(frames[j].command.steer - frames[k].command.steer) <= COMMAND_STAYS; }
        guard steady else { continue; }
        // The command is to the right and the wheel's angle to the left.
        let given = atan(-frames[k].command.steer * tan(lock));
        worst = max(worst, abs(motion::centreline_angle(trace[(k + 1) * steps]) - given));
        checked++;
    }
    harness::measure(str("G8: countersteer, ", name, ", frames with a steady command"), checked);
    harness::check(str("G8: countersteer, ", name, ", at least one span was steady, so the wheel angle was compared"), checked >= 1);
    harness::within(str("G8: countersteer, ", name, ", largest centreline wheel angle error over steady spans, degrees"),
                    motion::degrees(worst), 0.0, ANGLE_TOLERANCE_DEGREES);
}

// The stick, at 72 km/h on dry, the speed held, the devices' readings held for RELEASE seconds then let go.
fn pressed(r: rig::Rig, readings: bindings::Readings, aid: tuning::SteeringAid, frames: scenario::Frame[>..]&) -> scenario::Sample[>..] {
    let speed: f32 = 72.0 / 3.6;
    var s = scenario::rolling(r, scenario::uniform(scenario::the_games(), "asphalt_dry"), speed);
    defer scenario::destroy(s);
    var drive = scenario::Drive { hold: speed, frame_hz: FRAME_HZ, seconds: RELEASE + AFTER, .. };
    drive.presses.push(scenario::Press { at: 0.0, readings: readings });
    drive.presses.push(scenario::Press { at: RELEASE, readings: bindings::Readings { .. } });
    return scenario::run_driven(s, setting(aid), drive, frames);
}

// The most any frame's command strays from `expected(frame)`, over the frames from `from` to `to` seconds.
fn raw_error(frames: scenario::Frame[:], from: f32, to: f32, aid: tuning::SteeringAid) -> f32 {
    var worst: f32 = 0.0;
    for fr in frames {
        guard fr.time >= from - 1.0e-4 && fr.time < to - 1.0e-4 else { continue; }
        let stick = fr.readings.stick_x;
        let want = if aid == tuning::SteeringAid.Keys { clamp(fr.after + stick, -1.0, 1.0) } else { fr.after };
        worst = max(worst, abs(fr.command.steer - want));
    }
    return worst;
}

// The speed held over a whole run: asserted where the run is the aid's windowed one, recorded for pipeline (a)'s raw
// stick, which the owner has yet to rule on.
fn held_through(name: const u8[:], error: f32, asserted: bool) {
    harness::measure(str("G8: ", name, ", held speed error"), error);
    if asserted { harness::check(str("G8: ", name, ", the speed is held"), error <= motion::HELD_SPEED_TOLERANCE); }
}

fn stick_cases(r: rig::Rig) {
    let lock = r.steering.centre_lock;
    let seconds = 1.0 / FRAME_HZ as f32;
    let stick = bindings::Readings { stick_x: 1.0, .. };
    let against = bindings::Readings { right: true, stick_x: -1.0, .. };
    for aid in [tuning::SteeringAid.Keys, tuning::SteeringAid.Both] {
        let input = setting(aid).input;
        let name = name_of(aid);
        var f: scenario::Frame[>..] = [];
        let trace = pressed(r, stick, aid, f);
        let alone = read_held(trace[..], 72.0 / 3.6);
        held_through(str("the stick alone, ", name), alone.speed_error, aid == tuning::SteeringAid.Both);
        harness::measure(str("G8: the stick alone at full right, ", name, ", front slip, degrees"), alone.slip);
        harness::check(str("G8: the stick alone, ", name, ", every sample finite"), alone.finite);
        if aid == tuning::SteeringAid.Keys {
            var raw = true;
            for fr in f { if fr.time < RELEASE - 1.0e-4 && fr.command.steer != 1.0 { raw = false; } }
            harness::check("G8: the stick alone under (a) is raw: full right on every frame", raw);
            harness::check("G8: the stick alone under (a) is not windowed: its front slip is far over the slip limit", alone.slip > SLIP_LIMIT_DEGREES);
        } else {
            harness::check("G8: the stick alone under (b) is smoothed: the first frame turns one frame's share of the lock",
                           abs(f[0].command.steer - seconds / input.steer_seconds) <= LAW_TOLERANCE);
            harness::check("G8: the stick alone under (b) has its front slip within the slip limit", alone.slip <= SLIP_LIMIT_DEGREES);
            harness::check("G8: the stick alone under (b) is the law frame by frame",
                           law_error(f[..], aid, input, lock, 0.0, RELEASE + AFTER, seconds) <= LAW_TOLERANCE);
        }
        var g: scenario::Frame[>..] = [];
        let opposed = pressed(r, against, aid, g);
        held_through(str("the right key against the full left stick, ", name), motion::speed_error(opposed[..], 72.0 / 3.6, 0.0, RELEASE + AFTER),
                     aid == tuning::SteeringAid.Both);
        harness::check(str("G8: the right key against the full left stick, ", name, ", every sample finite"), motion::all_finite(opposed[..]));
        let held = law_error(g[..], aid, input, lock, 0.0, RELEASE + AFTER, seconds);
        harness::measure(str("G8: the right key against the full left stick, ", name, ", largest departure of the held steer from the law"), held);
        harness::check(str("G8: the right key against the full left stick, ", name, ", the held steer is the law frame by frame"), held <= LAW_TOLERANCE);
        if aid == tuning::SteeringAid.Keys {
            harness::check("G8: the right key against the stick under (a) is the assisted key plus the raw stick",
                           raw_error(g[..], 0.0, RELEASE + AFTER, aid) <= LAW_TOLERANCE);
            harness::check("G8: and the stick wins: the car steers left", g[2 * FRAME_HZ].command.steer < 0.0);
        } else {
            harness::check("G8: the right key against the stick under (b) asks nothing, so the steer centres and stays there",
                           abs(g[g.len - 1].command.steer) <= LAW_TOLERANCE && abs(g[2 * FRAME_HZ].command.steer) <= LAW_TOLERANCE);
        }
    }
}

// The dry 72 km/h case at frame rates against the step (DESIGN): each meets the uniform-road bounds, and the proposed
// bound that the steady lateral acceleration is within 3 % of the frame-per-step case's.
let FRAME_RATES = [240, 144, 60, 30];
let FRAME_RATE_SHARE: f32 = 0.03;

fn frame_rates(r: rig::Rig) {
    let speed: f32 = 72.0 / 3.6;
    for left in [true, false] {
        let way: u8[>..] = if left { "left" } else { "right" };
        for aid in [tuning::SteeringAid.Keys, tuning::SteeringAid.Both] {
            var reference: f32 = 0.0;
            for hz in FRAME_RATES {
                var f: scenario::Frame[>..] = [];
                let unaided = read_held(held_key(r, "asphalt_dry", speed, left, tuning::SteeringAid.Off, hz, f)[..], speed);
                var g: scenario::Frame[>..] = [];
                let aided = read_held(held_key(r, "asphalt_dry", speed, left, aid, hz, g)[..], speed);
                let name = str("dry at 72 km/h, ", way, ", ", name_of(aid), ", ", hz, " Hz frames");
                harness::measure(str("G8: today's key's held speed error, ", name), unaided.speed_error);
                measure_settling(str("G8: today's key's settling, ", name), unaided.settle);
                if hz == FRAME_RATES[0] { reference = aided.steady; }
                harness::measure(str("G8: steady |a_lat|, ", name, ", m/s^2"), aided.steady);
                harness::measure(str("G8: front slip, ", name, ", degrees"), aided.slip);
                measure_settling(str("G8: settling, ", name), aided.settle);
                harness::measure(str("G8: steady |a_lat| against the 240 Hz frames', ", name, ", share off"), abs(aided.steady - reference) / reference);
                meets_the_uniform_bounds(name, aided, unaided);
                harness::check(str("G8: steady |a_lat| within ", FRAME_RATE_SHARE, " of the 240 Hz frames', ", name),
                               abs(aided.steady - reference) <= FRAME_RATE_SHARE * reference);
            }
        }
    }
}
