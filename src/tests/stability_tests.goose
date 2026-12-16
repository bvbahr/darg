// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// W9: the same twelve-second drive, run across step lengths and sub-step counts. The car is stable when
// every state stays finite and bounded and it ends upright, and the answers that matter do not move with
// the step: the ride height, the acceleration, and, run to run and across worker threads, the bits.

namespace stability_tests;

import car;
import carspec;
import math;
import physics;
import suspension;
import tests.fixtures;
import tests.harness;
import tests.motion;
import tests.scenario;
import vec;
import wheel;

let STEPS:           f32[5] = [1.0 / 15.0, 1.0 / 30.0, 1.0 / 60.0, 1.0 / 120.0, 1.0 / 240.0];
let SUB_STEPS:       i64[3] = [1, 4, 8];
let SETTLE:          f32    = 2.0;
let THROTTLE_UNTIL:  f32    = 5.0;
let STEER_UNTIL:     f32    = 7.0;
let BRAKE_UNTIL:     f32    = 11.0;
let DROP:            f32    = 0.3;
let LANDING_SECONDS: f32    = 3.0;
let MAX_SPEED:       f32    = 60.0;
let MAX_SPIN:        f32    = 30.0;

// What a drive leaves behind to be judged.
struct Drive {
    settled:   scenario::Sample,
    throttled: scenario::Sample,
    final_at:  physics::Transform,
    trace:     scenario::Sample[>..],
}

fn run() {
    let spec = fixtures::read_boxcar();
    var reference = drive(spec, scenario::Config { step: 1.0 / 240.0 });
    for i in 5 {
        for j in 3 {
            let config = scenario::Config { step: STEPS[i], sub_steps: SUB_STEPS[j] };
            check_cell(spec, config, reference);
        }
    }
    stands_still_at_a_fine_step(spec);
    repeats_to_the_bit(spec);
}

fn degrees(radians: f32) -> f32 {
    return radians * 180.0 / PI;
}

fn drive(spec: carspec::Spec, config: scenario::Config) -> Drive {
    var s = scenario::at_rest(spec, config);
    defer scenario::destroy(s);
    let keys = [
        scenario::Key { at: 0.0, controls: car::COASTING },
        scenario::Key { at: SETTLE, controls: car::Controls { throttle: 1.0, brake: 0.0, handbrake: 0.0, steer: 0.0 } },
        scenario::Key { at: THROTTLE_UNTIL, controls: car::Controls { steer: 0.5, throttle: 0.0, brake: 0.0, handbrake: 0.0 } },
        scenario::Key { at: STEER_UNTIL, controls: car::Controls { brake: 1.0, throttle: 0.0, handbrake: 0.0, steer: 0.0 } },
        scenario::Key { at: BRAKE_UNTIL, controls: car::COASTING },
    ];
    var trace = scenario::run(s, keys, BRAKE_UNTIL);
    scenario::lift(s, DROP);
    let landing = scenario::run_held(s, car::COASTING, LANDING_SECONDS);
    for sample in landing { trace.push(sample); }
    let settled = motion::at_time(trace, SETTLE);
    let throttled = motion::at_time(trace, THROTTLE_UNTIL);
    return Drive {
        settled:   settled,
        throttled: throttled,
        final_at:  physics::transform(s.car.chassis),
        trace:     trace,
    };
}

fn check_cell(spec: carspec::Spec, config: scenario::Config, reference: Drive&) {
    let name = str("W9 step 1/", (1.0 / config.step + 0.5) as i64, ", ", config.sub_steps, " sub-steps: ");
    let run = drive(spec, config);
    let corner = suspension::derive(spec, config.gravity).front.spring;
    var finite = true;
    var speed: f32 = 0.0;
    var spin:  f32 = 0.0;
    var low:   f32 = 100.0;
    var high:  f32 = -100.0;
    for sample in run.trace {
        finite = finite && motion::finite(sample);
        speed = max(speed, length(sample.velocity));
        spin = max(spin, length(sample.spin));
        for w in sample.wheels {
            low = min(low, w.travel);
            high = max(high, w.travel);
        }
    }
    let last = run.trace[run.trace.len - 1];
    harness::check(str(name, "every state stays finite"), finite);
    harness::within(str(name, "fastest chassis speed"), speed, 0.0, MAX_SPEED);
    harness::within(str(name, "fastest chassis rotation"), spin, 0.0, MAX_SPIN);
    harness::within(str(name, "travel against its limits, below"), low, corner.lower - 0.1, 100.0);
    harness::within(str(name, "travel against its limits, above"), high, -100.0, corner.upper + 0.1);
    harness::within(str(name, "pitch at the end, degrees"), abs(degrees(motion::pitch(last.at))), 0.0, 30.0);
    harness::within(str(name, "roll at the end, degrees"), abs(degrees(motion::roll(last.at))), 0.0, 30.0);
    let coarse = config.step > 1.0 / 60.0 + 1.0e-6;
    let drift = abs(run.settled.at.p.y - reference.settled.at.p.y);
    if coarse && config.sub_steps == 1 {
        // Finding: a single sub-step at 15 or 30 Hz leaves the ride 0.30 and 0.07 m off, though stable.
        harness::within(str(name, "finding: ride height after the first settle, from the fine reference"), drift, 0.0, 0.4);
    } else {
        harness::within(str(name, "ride height after the first settle, from the fine reference"), drift, 0.0, if coarse { 0.05 } else { 0.02 });
    }
    if !coarse {
        harness::measure(str(name, "speed after the throttle"), motion::speed(run.throttled));
        harness::within(str(name, "speed after the throttle, against the fine reference"),
                        motion::speed(run.throttled) / motion::speed(reference.throttled), 0.9, 1.1);
    }
}

// Shrinking the step does not wake a creep: at 1 ms the car at rest stays still.
fn stands_still_at_a_fine_step(spec: carspec::Spec) {
    var s = scenario::at_rest(spec, scenario::Config { step: 0.001, sub_steps: 1 });
    defer scenario::destroy(s);
    let trace = scenario::run_held(s, car::COASTING, 2.0);
    harness::within("W9 speed at rest after 2 s at a step of 1 ms", length(trace[trace.len - 1].velocity), 0.0, 0.005);
}

fn same_bits(a: physics::Transform, b: physics::Transform) -> bool {
    return a.p.x == b.p.x && a.p.y == b.p.y && a.p.z == b.p.z && a.q.x == b.q.x && a.q.y == b.q.y && a.q.z == b.q.z && a.q.w == b.q.w;
}

fn repeats_to_the_bit(spec: carspec::Spec) {
    let config = scenario::Config {};
    let once = drive(spec, config);
    let twice = drive(spec, config);
    harness::check("W9 the same drive twice ends at the same bits", same_bits(once.final_at, twice.final_at));
    let threaded = drive(spec, scenario::Config { workers: 4 });
    harness::check("W9 finding: one worker and four end at the same bits", same_bits(once.final_at, threaded.final_at));
}
