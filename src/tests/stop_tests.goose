// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// G5, the dry stop: the 4x4 on uniform dry asphalt at 100 km/h under the full pedal, the reference brakes (1000 and
// 600 N m a wheel, the brake scale that skelly's 900 and 850 become) and skelly's own 900/850, drag and engine
// braking on, in the gear the box has the car in at that speed, which `theory`'s integral holds. The front and rear
// shafts are coupled by the transfer case, which is in the integral (`centre_force`, the most force the coupling
// moves between the axles). The 900/850 balance, which locks a rear wheel and spins the car with the shafts
// independent (baseline_tests), stops straight with them coupled; that is the parity regression, and the coupling
// bypassed under it is G5's mutation.

namespace stop_tests;

import car;
import math;
import rig;
import tests.fixtures;
import tests.harness;
import tests.motion;
import tests.scenario;
import tests.theory;
import tests.watch;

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
    let parity = fixtures::the_4x4();
    harness::near("G5: skelly's front pedal torque, N m", parity.corners[rig::FRONT_LEFT].brake.pedal, 900.0, 0.0001);
    harness::near("G5: skelly's rear pedal torque, N m", parity.corners[rig::REAR_RIGHT].brake.pedal, 850.0, 0.0001);
    stops_straight(parity, "skelly's 900/850 with the centre coupling");
    brakes_without_locking_at_60_hz(parity, "skelly's 900/850");
    brakes_without_locking_at_60_hz(r, "the reference brakes");
}

// A stop: every step from the start to the end of the run, and what the driveline's watch made of them.
struct Stop { watch: watch::Watch, net: f32[watch::COUPLINGS], trace: scenario::Sample[>..] }

// The full pedal held for `REST_BEFORE + motion::REST_HELD` seconds from `ROAD_SPEED` on dry asphalt at `config`'s
// rate, every step watched including the last, and what the couplings did: they only dissipate, and no
// step's estimated work exceeds the bound the step size allows (the empirical largest is in the comment below).
fn watched_stop(r: rig::Rig, config: scenario::Config, name: const u8[:]) -> Stop {
    var s = scenario::rolling(r, scenario::uniform(config, "asphalt_dry"), ROAD_SPEED);
    defer scenario::destroy(s);
    var out = Stop { watch: watch::watch_for(s.config), net: [default<f32>(); watch::COUPLINGS], trace: [scenario::sample(s)] };
    for _ in ((REST_BEFORE + motion::REST_HELD) / s.config.step + 0.5) as i64 {
        watch::watched_step(s, out.watch, FULL_PEDAL);
        out.trace.push(scenario::sample(s));
    }
    out.net = watch::nets(s, out.watch);
    let label = str(name, ", ", (1.0 / s.config.step + 0.5) as i64, " Hz");
    watch::expect_torques(str("stop, ", label), out.watch);
    watch::expect_net_energy(str("stop, ", label), out.net);
    // At 60 Hz × 4 the zero-order-hold estimate of one step is coarser: 0.1 J (the largest is 0.050 J, 900/850).
    watch::expect_steps_under(str("stop, ", label), out.watch, if s.config.step > 0.01 { 0.1 } else { watch::STEP_ENERGY_BOUND });
    return out;
}

// At 60 Hz × 4 a stop is stable and rolls every wheel to rest, but the directional bounds are not applied: Box3D's
// low-substep contact drift turns the car about 22° from 100 km/h whatever the driveline does (DESIGN G5).
fn brakes_without_locking_at_60_hz(r: rig::Rig, name: const u8[:]) {
    let stop = watched_stop(r, scenario::Config {}, name);
    let whole = stop.trace;
    let rest = motion::rest_time(whole);
    harness::check(str("G5: ", name, " at 60 Hz comes to rest, finite"), rest >= 0.0 && motion::all_finite(whole));
    let trace = if rest >= 0.0 { motion::until(whole, rest) } else { whole[..] };
    let locks = motion::lock_samples(r, trace);
    var locked = 0;
    for i in rig::CORNERS { locked += locks.locked[i]; }
    harness::measure(str("G5: ", name, " at 60 Hz: time to rest, s"), rest);
    harness::measure(str("G5: ", name, " at 60 Hz: the heading excursion, degrees"), motion::degrees(motion::heading_excursion(trace)));
    harness::check(str("G5: no wheel locks, ", name, ", 60 Hz"), locked == 0);
}

// What a stop is judged on: the course the car took from the start to rest.
struct Gate { rest: f32, path: f32, heading: f32, lateral: f32, locked: bool, short: bool }

// The full pedal from 100 km/h on dry, within G5's bounds, and the figures behind each.
fn stops_straight(r: rig::Rig, name: const u8[:]) {
    let g = measured(r, name);
    let dry = theory::tyre(r).friction * fixtures::material_friction("asphalt_dry");
    // The centre coupling at its physical limit, engine braking in the gear the run starts in.
    let stopping = theory::Stopping { mu: dry, front_pedal: 2.0 * r.corners[rig::FRONT_LEFT].brake.pedal,
                                      rear_pedal: 2.0 * r.corners[rig::REAR_LEFT].brake.pedal, braking: r.drive.braking,
                                      gear:       scenario::settled_gear(r, ROAD_SPEED),
                                      air: r.air, centre_force: theory::centre_force_cap(r) };
    let model = theory::stop(r, GRAVITY, stopping, ROAD_SPEED);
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

fn measured(r: rig::Rig, name: const u8[:]) -> Gate {
    let stop = watched_stop(r, scenario::the_games(), name);
    let whole = stop.trace;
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
