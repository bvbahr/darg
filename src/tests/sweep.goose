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
let LOOK_EVERY:   f32 = 0.1;

// A ramp's record. Series `i` covers the step from `trace[i]` to `trace[i + 1]`, under command `steer[i]`; the
// lateral acceleration is to the left, the front slip the mean of the front wheels', each moving-mean filtered.
root struct Ramp {
    trace:   scenario::Sample[>..] = [],
    steer:   f32[>..]              = [],
    lateral: f32[>..]              = [],
    slip:    f32[>..]              = [],
    step:    f32                   = 0.0,
    ended:   motion::Sweep         = motion::Sweep.Running,
    peak:    motion::Peak          = motion::Peak { index: 0, value: 0.0, counts: false },
    plateau: i64                   = -1,
}

// The command whose centreline wheel angle is `seconds` into the ramp.
fn command(r: rig::Rig, seconds: f32) -> f32 {
    return tan(RAMP_DEGREES * PI / 180.0 * seconds) / tan(r.steering.centre_lock);
}

// Ramps the steer to the left on ground of `material`, holding `speed`, until the sweep ends, into the empty `out`.
fn ramp(r: rig::Rig, material: const u8[:], speed: f32, out: Ramp&) {
    var s = scenario::rolling(r, scenario::uniform(scenario::the_games(), material), speed);
    defer scenario::destroy(s);
    let dt = s.config.step;
    out.step = dt;
    out.trace.push(scenario::sample(s));
    var raw:      f32[>..] = [];
    var raw_slip: f32[>..] = [];
    let look = (LOOK_EVERY / dt + 0.5) as i64;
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
        raw_slip.push(0.5 * (motion::wheel_slip(now, rig::FRONT_LEFT) + motion::wheel_slip(now, rig::FRONT_RIGHT)));
        i++;
        guard i % look == 0 else { continue; }
        out.lateral = motion::moving_mean(raw, FILTER, dt);
        out.ended = motion::sweep_state(out.lateral, dt, HOLD, steer >= 1.0, LIMIT);
        guard out.ended == motion::Sweep.Running else { break; }
    }
    out.slip = motion::moving_mean(raw_slip, FILTER, dt);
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
