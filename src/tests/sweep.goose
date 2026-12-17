// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The steer ramp G7, G9 and G10 read the car's cornering by (DESIGN G10): uniform ground, the speed held, the
// centreline wheel's angle ramped slowly against the car's yaw response, and the lateral acceleration and the front
// slip read through a short moving mean until the peak of the lateral acceleration is confirmed.

namespace sweep;

import car;
import math;
import rig;
import tests.motion;
import tests.scenario;

// The ramp's rate, the moving mean the series are read through, the seconds a peak must stand unbeaten, the
// longest a ramp runs, and how often (in seconds) it looks whether it has peaked.
let RAMP_DEGREES: f32 = 0.5;
let FILTER:       f32 = 0.25;
let HOLD:         f32 = 2.0;
let LIMIT:        f32 = 60.0;

// A ramp's record. Series `i` covers the step from `trace[i]` to `trace[i + 1]`, under command `steer[i]`; the
// lateral acceleration is to the left, the front and rear slips the means of each axle's wheels', and the side-slip
// the chassis's, each moving-mean filtered.
root struct Ramp {
    trace:     scenario::Sample[>..] = [],
    steer:     f32[>..]              = [],
    lateral:   f32[>..]              = [],
    slip:      f32[>..]              = [],
    rear_slip: f32[>..]              = [],
    sideslip:  f32[>..]              = [],
    // The largest share the planar speed strayed from the held speed over the whole ramp.
    speed_error: f32           = 0.0,
    step:        f32           = 0.0,
    ended:       motion::Sweep = motion::Sweep.Running,
    peak:        motion::Peak  = motion::Peak { index: 0, value: 0.0, counts: false },
    plateau:     i64           = -1,
}

// The command whose centreline wheel angle is `seconds` into the ramp.
fn command(r: rig::Rig, seconds: f32) -> f32 {
    return tan(RAMP_DEGREES * PI / 180.0 * seconds) / tan(r.steering.centre_lock);
}

// The mean of the last `window` values of `series`, as `motion::moving_mean` has its newest sample.
fn trailing_mean(series: f32[:], window: i64) -> f32 {
    let n = min(series.len, window);
    var total: f32 = 0.0;
    for k in n { total += series[series.len - 1 - k]; }
    return total / n;
}

// Ramps the steer to the left on ground of `material`, holding `speed`, until the sweep ends, into the empty `out`.
fn ramp(r: rig::Rig, material: const u8[:], speed: f32, out: Ramp&) {
    var s = scenario::rolling(r, scenario::uniform(scenario::the_games(), material), speed);
    defer scenario::destroy(s);
    let dt = s.config.step;
    out.step = dt;
    out.trace.push(scenario::sample(s));
    var raw:       f32[>..] = [];
    var raw_front: f32[>..] = [];
    var raw_rear:  f32[>..] = [];
    var raw_side:  f32[>..] = [];
    let window = max(1, (FILTER / dt + 0.5) as i64);
    var i = 0;
    for _ in ((LIMIT + 1.0) / dt) as i64 {
        let steer = command(r, i * dt);
        scenario::step(s, car::Controls { throttle: scenario::held_throttle(speed, scenario::planar_speed(s)),
                                          brake: 0.0, handbrake: 0.0, steer: steer });
        let before = out.trace[out.trace.len - 1];
        let now = scenario::sample(s);
        out.trace.push(now);
        out.steer.push(steer);
        raw.push(motion::across_step(before, now));
        raw_front.push(0.5 * (motion::wheel_slip(now, rig::FRONT_LEFT) + motion::wheel_slip(now, rig::FRONT_RIGHT)));
        raw_rear.push(0.5 * (motion::wheel_slip(now, rig::REAR_LEFT) + motion::wheel_slip(now, rig::REAR_RIGHT)));
        raw_side.push(motion::sideslip_of(now));
        i++;
        // The sweep is looked at every step: its stop, a peak held, the lock or the limit, falls on the sample it is met at.
        out.lateral.push(trailing_mean(raw, window));
        out.ended = motion::sweep_state(out.lateral, dt, HOLD, steer >= 1.0, LIMIT);
        guard out.ended == motion::Sweep.Running else { break; }
    }
    out.slip = motion::moving_mean(raw_front, FILTER, dt);
    out.rear_slip = motion::moving_mean(raw_rear, FILTER, dt);
    out.sideslip = motion::moving_mean(raw_side, FILTER, dt);
    out.speed_error = motion::speed_error(out.trace[..], speed, 0.0, out.trace[out.trace.len - 1].time);
    out.peak = motion::peak(out.lateral, dt, HOLD);
    out.plateau = motion::plateau_start(out.lateral, out.peak.value);
}

// The seconds into the run the series' sample `i` ends.
fn time_of(ramp: const Ramp&, i: i64) -> f32 {
    return ramp.trace[i + 1].time;
}

// The first index at which the ramp's filtered |lateral acceleration| reaches `level`, -1 never.
fn reaching(ramp: const Ramp&, level: f32) -> i64 {
    return motion::first_reaching(ramp.lateral, level, 1.0);
}

// The ramp replayed up to its plateau and held there for `seconds`, from the same start. The run is the ramp's own
// to the plateau, as the world is deterministic, and holds the plateau's command after.
fn held(r: rig::Rig, material: const u8[:], speed: f32, ramp: const Ramp&, seconds: f32) -> scenario::Sample[>..] {
    var s = scenario::rolling(r, scenario::uniform(scenario::the_games(), material), speed);
    defer scenario::destroy(s);
    var trace: scenario::Sample[>..] = [scenario::sample(s)];
    let steps = ramp.plateau + (seconds / ramp.step + 0.5) as i64;
    for i in steps {
        let steer = ramp.steer[min(i, ramp.plateau)];
        scenario::step(s, car::Controls { throttle: scenario::held_throttle(speed, scenario::planar_speed(s)),
                                          brake: 0.0, handbrake: 0.0, steer: steer });
        trace.push(scenario::sample(s));
    }
    return trace;
}

// The lateral acceleration of a trace, to the left, one value a step and read through a `window` second moving mean:
// series `i` ends at `trace[i + 1]`.
fn lateral_series(trace: scenario::Sample[:], window: f32) -> f32[>..] {
    var raw: f32[>..] = [];
    for i in trace.len - 1 { raw.push(motion::across_step(trace[i], trace[i + 1])); }
    return motion::moving_mean(raw, window, trace[1].time - trace[0].time);
}

// The mean of |series| over the values that end from `from` to `to` seconds, `series` being a trace's own (the mean of
// the magnitudes, which differs from the magnitude of the mean wherever the series changes sign).
fn mean_abs(series: f32[:], trace: scenario::Sample[:], from: f32, to: f32) -> f32 {
    var total: f32 = 0.0;
    var count = 0;
    for i in series.len {
        let at = trace[i + 1].time;
        if at >= from - 1.0e-4 && at <= to + 1.0e-4 {
            total += abs(series[i]);
            count++;
        }
    }
    return total / max(count, 1);
}
