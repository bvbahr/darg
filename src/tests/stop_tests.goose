// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// G5, the dry stop, in the provisional form PLAN step 3 gives it: the 4x4 on uniform dry asphalt at 100 km/h under
// the full pedal, the reference brakes (1000 and 600 N m a wheel, the brake scale that skelly's 900 and 850
// become), drag on and, until the gearbox exists, engine braking left out of the run and of `theory`'s integral.
// The shafts are independent motors until PLAN step 4 couples them, so the centre coupling is not in the
// integral either (`centre_force` 0), and skelly's own 900/850, which spins the car uncoupled, is the parity
// regression (baseline_tests) and G5's mutation, not its subject. Step 5 reruns G5 with engine braking.

namespace stop_tests;

import car;
import math;
import rig;
import tests.fixtures;
import tests.harness;
import tests.motion;
import tests.scenario;
import tests.theory;

let GRAVITY:    f32 = 9.81;
let ROAD_SPEED: f32 = 100.0 / 3.6;
let FULL_PEDAL = car::Controls { throttle: 0.0, brake: 1.0, handbrake: 0.0, steer: 0.0 };

// The reference brakes of G5 and G6 (DESIGN), N m a wheel.
let REFERENCE_FRONT: f32 = 1000.0;
let REFERENCE_REAR:  f32 = 600.0;

// G5's bounds (DESIGN): rest before this many seconds; the path to rest within this share of the model's; the
// heading strays no more than this many degrees and the car no more than this many metres off its line; at least
// this many seconds of lock samples for each wheel.
let REST_BEFORE:      f32 = 10.0;
let DISTANCE_SHARE:   f32 = 0.07;
let MAX_HEADING:      f32 = 2.0;
let MAX_LATERAL:      f32 = 1.0;
let MIN_LOCK_SECONDS: f32 = 2.0;

fn run() {
    let r = fixtures::the_4x4_with_brakes(REFERENCE_FRONT, REFERENCE_REAR);
    harness::near("G5: the reference rig's front pedal torque, N m", r.corners[rig::FRONT_LEFT].brake.pedal, REFERENCE_FRONT, 0.0001);
    harness::near("G5: the reference rig's rear pedal torque, N m", r.corners[rig::REAR_RIGHT].brake.pedal, REFERENCE_REAR, 0.0001);
    stops_straight(r, "the reference brakes");
}

// What a stop is judged on: the course the car took from the start to rest.
struct Gate { rest: f32, path: f32, heading: f32, lateral: f32, locked: bool, short: bool }

// The full pedal from 100 km/h on dry, within G5's bounds, and the figures behind each.
fn stops_straight(r: rig::Rig, name: const u8[:]) {
    let g = measured(r);
    let dry = theory::tyre(r).friction * fixtures::material_friction("asphalt_dry");
    // Provisional: no engine braking, no centre coupling in the model.
    let stopping = theory::Stopping { mu: dry, front_pedal: 2.0 * r.corners[rig::FRONT_LEFT].brake.pedal,
                                      rear_pedal: 2.0 * r.corners[rig::REAR_LEFT].brake.pedal, braking: 0.0, gear: 0,
                                      air: r.air, centre_force: 0.0 };
    let model, refusal = theory::stop(r, GRAVITY, stopping, ROAD_SPEED);
    harness::check(str("G5: the model accepts the stop, ", name, if refusal.len == 0 { "" } else { ": " }, refusal), refusal.len == 0);
    harness::measure(str("G5: the model's path to rest, ", name, ", m"), model.distance);
    harness::check(str("G5: ", name, " comes to rest"), g.rest >= 0.0);
    harness::within(str("G5: the time to rest, ", name, ", s"), g.rest, 0.0, REST_BEFORE);
    harness::near(str("G5: the path to rest against the model's, ", name, ", m"), g.path, model.distance, DISTANCE_SHARE);
    harness::within(str("G5: the largest heading excursion, ", name, ", degrees"), g.heading, 0.0, MAX_HEADING);
    harness::within(str("G5: the largest lateral displacement, ", name, ", m"), g.lateral, 0.0, MAX_LATERAL);
    harness::check(str("G5: no wheel locks, ", name), !g.locked);
    harness::check(str("G5: every wheel has ", MIN_LOCK_SECONDS, " s of lock samples, ", name), !g.short);
    harness::check(str("G5: the model locks neither axle, ", name), !model.front_locked && !model.rear_locked);
}

fn measured(r: rig::Rig) -> Gate {
    var s = scenario::rolling(r, scenario::uniform(scenario::the_games(), "asphalt_dry"), ROAD_SPEED);
    defer scenario::destroy(s);
    let whole = scenario::run_held(s, FULL_PEDAL, REST_BEFORE + motion::REST_HELD);
    let rest = motion::rest_time(whole);
    let trace = if rest >= 0.0 { motion::until(whole, rest) } else { whole[..] };
    let locks = motion::lock_samples(r, trace);
    var out = Gate { rest: rest, path: motion::path_length(trace), heading: motion::degrees(motion::heading_excursion(trace)),
                     lateral: motion::lateral_excursion(trace), locked: false, short: false };
    for i in rig::CORNERS {
        harness::measure(str("G5: wheel ", i, "'s lock samples, s"), motion::lock_seconds(trace, locks, i));
        harness::measure(str("G5: wheel ", i, "'s locked samples"), locks.locked[i]);
        if locks.locked[i] > 0 { out.locked = true; }
        if motion::lock_seconds(trace, locks, i) < MIN_LOCK_SECONDS { out.short = true; }
    }
    return out;
}
