// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// G9, lean: the roll of the body in steady corners of rising lateral acceleration on uniform dry ground at 72 km/h,
// turning left and right, against what the springs and the anti-roll bars give (`theory::roll`, DESIGN G9). The
// steers that make each step's lateral acceleration come from the ramp of `sweep`, the first time its filtered
// lateral acceleration reaches the level.

namespace g9_tests;

import car;
import math;
import rig;
import tests.fixtures;
import tests.harness;
import tests.motion;
import tests.scenario;
import tests.sweep;
import tests.theory;

let REFERENCE_FRONT: f32 = 1000.0;
let REFERENCE_REAR:  f32 = 600.0;
let GRAVITY:         f32 = 9.81;
let SPEED:           f32 = 72.0 / 3.6;

// The levels, in g, a step corners at, how long each is held, and how much of the end of it is measured; the
// straight run that comes first is held for the same.
let LEVELS_G = [0.1, 0.2, 0.3, 0.4, 0.5, 0.6];
let STEP_SECONDS:    f32 = 2.0;
let MEASURED:        f32 = 1.0;

// A step's roll is within this share of the prediction, or this many degrees of it where the prediction is under
// SMALL_DEGREES.
let ROLL_SHARE:    f32 = 0.15;
let ROLL_SMALL:    f32 = 0.1;
let SMALL_DEGREES: f32 = 0.3;

fn run() {
    let r = fixtures::the_4x4_with_brakes(REFERENCE_FRONT, REFERENCE_REAR);
    var ramp = sweep::Ramp {};
    sweep::ramp(r, "asphalt_dry", SPEED, ramp);
    harness::check("G9: the 72 km/h ramp peaks", ramp.peak.counts);
    guard ramp.peak.counts else { return; }
    var steers: f32[6] = [0.0; 6];
    for level, k in LEVELS_G {
        let at = sweep::reaching(ramp, level as f32 * GRAVITY);
        harness::check(str("G9: the ramp reaches ", level, " g"), at >= 0);
        guard at >= 0 else { return; }
        steers[k] = ramp.steer[at];
    }
    lean(r, steers, 1.0, "left");
    lean(r, steers, -1.0, "right");
}

// The straight run and then each step's steer, `sign` to the left, in one run.
fn lean(r: rig::Rig, steers: f32[6], sign: f32, side: const u8[:]) {
    var s = scenario::rolling(r, scenario::uniform(scenario::the_games(), "asphalt_dry"), SPEED);
    defer scenario::destroy(s);
    var trace: scenario::Sample[>..] = [scenario::sample(s)];
    for phase in 1 + LEVELS_G.len {
        let steer = if phase == 0 { 0.0 } else { sign * steers[phase - 1] };
        for _ in (STEP_SECONDS / s.config.step + 0.5) as i64 {
            scenario::step(s, car::Controls { throttle: scenario::held_throttle(SPEED, scenario::planar_speed(s)),
                                              brake: 0.0, handbrake: 0.0, steer: steer });
            trace.push(scenario::sample(s));
        }
    }
    harness::check(str("G9: the speed holds turning ", side), motion::speed_error(trace[..], SPEED, 0.0, STEP_SECONDS * (1 + LEVELS_G.len) as f32) <= motion::HELD_SPEED_TOLERANCE);
    let straight = measured_roll(trace[..], 0);
    harness::measure(str("G9: the roll of the straight run, degrees"), motion::degrees(straight));
    var before = straight;
    for k in LEVELS_G.len {
        let level = LEVELS_G[k];
        let name = str("turning ", side, " at ", level, " g");
        let from = (STEP_SECONDS * (k + 1) as f32) + (STEP_SECONDS - MEASURED);
        let lateral = motion::mean_acceleration(trace[..], from, from + MEASURED).chassis_lateral;
        let roll = measured_roll(trace[..], k + 1);
        let predicted = theory::roll(r, lateral, GRAVITY);
        let tolerance = if abs(motion::degrees(predicted)) < SMALL_DEGREES { ROLL_SMALL } else { ROLL_SHARE * abs(motion::degrees(predicted)) };
        harness::measure(str("G9: the lateral acceleration ", name, ", g"), lateral / GRAVITY);
        harness::measure(str("G9: the roll ", name, ", degrees"), motion::degrees(roll));
        harness::near(str("G9: the roll less the straight run's ", name, ", degrees"), motion::degrees(roll - straight), motion::degrees(predicted), tolerance / max(abs(motion::degrees(predicted)), 1.0e-6));
        harness::check(str("G9: the roll rises with the lateral acceleration ", name), sign * (roll - before) > 0.0);
        before = roll;
    }
}

// The mean roll over the last MEASURED seconds of phase `phase`.
fn measured_roll(trace: scenario::Sample[:], phase: i64) -> f32 {
    let from = STEP_SECONDS * (phase + 1) as f32 - MEASURED;
    return motion::mean(trace, from, from + MEASURED, motion::roll_of);
}
