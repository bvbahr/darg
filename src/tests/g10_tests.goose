// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// G10, the slip sweep: the steer ramped on uniform dry ground at 36, 72 and 100 km/h in the reference
// configuration, and what the lateral acceleration does on its way up. It gates no feel (DESIGN): the one bound is
// that it does not fall back up to its plateau; the progression is recorded as the baseline a slip-curve
// tyre has to beat.

namespace g10_tests;

import tests.fixtures;
import tests.harness;
import tests.motion;
import tests.sweep;

let REFERENCE_FRONT: f32 = 1000.0;
let REFERENCE_REAR:  f32 = 600.0;

// The speeds, in km/h, and the seconds between the samples the no-fall bound reads, and the share of the peak a
// sample may fall by from the one before.
let SPEEDS_KMH = [36.0, 72.0, 100.0];
let SAMPLE_EVERY: f32 = 0.5;
let MAX_FALL:     f32 = 0.02;

fn run() {
    let r = fixtures::the_4x4_with_brakes(REFERENCE_FRONT, REFERENCE_REAR);
    for kmh in SPEEDS_KMH {
        sweeps(r, kmh as f32);
    }
}

fn sweeps(r: rig::Rig, kmh: f32) {
    let name = str("uniform asphalt_dry at ", kmh, " km/h");
    var ramp = sweep::Ramp {};
    sweep::ramp(r, "asphalt_dry", kmh / 3.6, ramp);
    harness::check(str("G10: the sweep on ", name, " peaks, confirmed 2 s on"), ramp.peak.counts);
    guard ramp.peak.counts else { return; }
    harness::measure(str("G10: the peak lateral acceleration on ", name, ", m/s^2"), ramp.peak.value);
    harness::measure(str("G10: the seconds to the peak on ", name), sweep::time_of(ramp, ramp.peak.index));
    harness::measure(str("G10: the seconds to the plateau on ", name), sweep::time_of(ramp, ramp.plateau));
    harness::check(str("G10: the front slip, rear slip and side-slip are filtered a step each, on ", name),
                   ramp.slip.len == ramp.lateral.len && ramp.rear_slip.len == ramp.lateral.len && ramp.sideslip.len == ramp.lateral.len);
    guard ramp.slip.len == ramp.lateral.len && ramp.rear_slip.len == ramp.lateral.len && ramp.sideslip.len == ramp.lateral.len else { return; }
    let past = ramp.lateral.len - 1 - ramp.peak.index;
    harness::check(str("G10: the sweep ends exactly ", (sweep::HOLD / ramp.step + 0.5) as i64, " steps (2 s) past its peak on ", name, ": ", past),
                   past == (sweep::HOLD / ramp.step + 0.5) as i64);
    harness::within(str("G10: the speed held over the sweep on ", name, ", share off"), ramp.speed_error, 0.0, motion::HELD_SPEED_TOLERANCE);
    harness::measure(str("G10: the plateau's rear slip on ", name, ", degrees"), motion::degrees(abs(ramp.rear_slip[ramp.plateau])));
    harness::measure(str("G10: the plateau's side-slip on ", name, ", degrees"), motion::degrees(abs(ramp.sideslip[ramp.plateau])));
    harness::measure(str("G10: the plateau's front slip on ", name, ", degrees"), motion::degrees(abs(ramp.slip[ramp.plateau])));
    harness::measure(str("G10: the progression (front slip at 0.9 of the peak over the peak's) on ", name),
                     motion::progression(ramp.lateral, ramp.slip, ramp.peak.index));
    let stride = (SAMPLE_EVERY / ramp.step + 0.5) as i64;
    var worst: f32 = 0.0;
    var i = stride;
    for _ in ramp.plateau / stride {
        guard i <= ramp.plateau else { break; }
        worst = max(worst, (abs(ramp.lateral[i - stride]) - abs(ramp.lateral[i])) / ramp.peak.value);
        i += stride;
    }
    harness::within(str("G10: the largest fall of the lateral acceleration between samples on ", name, ", share of the peak"),
                    worst, 0.0, MAX_FALL);
}
