// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The coupled driveline (S5a step 4): what the rig makes of the typed vehicle's couplings and of the
// tuning's differential, the compliant torsional coupling and the car's use of it, and the gates G4 and G4b
// that hold them. The unit's DESIGN.md (approach 5, G4, G4b) holds the reasons for every bound.

namespace driveline_tests;

import assembly;
import coupling;
import glb;
import mass;
import math;
import rig;
import car;
import physics;
import tests.fixtures;
import tests.harness;
import tests.motion;
import tests.scenario;
import tuning;
import vehicle;

fn run() {
    let r = fixtures::the_4x4();
    reads_the_typed_coupling(r);
    refuses_a_skewed_driveline(r);
    carries_the_differential_through_the_rig();
    the_coupling_is_rate_safe();
    the_free_pair_is_passive_and_stable();
    the_coupling_passes_nothing_it_cannot();
    goes_straight(r);
    stays_engaged_until_reset(r);
}

// The 4x4's one coupling, skelly's transfer case with no centre differential (golden `couplings: [[[0], [1]]]`):
// the rear prop shaft against the front (the typed vehicle lists the rear's output first), each shaft its
// axle's two wheels, a gain of half the final drive 3.5 to each, which the shaft's speed and torque share
// (power duality).
fn reads_the_typed_coupling(r: rig::Rig) {
    harness::check("G4: the 4x4 has one coupling", r.links.len == 1);
    guard r.links.len == 1 else { return; }
    let link = r.links[0];
    harness::check("G4: the coupling's first shaft is the rear axle's two wheels",
                   link.a.corners.len == 2 && link.a.corners[0] == rig::REAR_LEFT && link.a.corners[1] == rig::REAR_RIGHT);
    harness::check("G4: its second shaft is the front axle's two wheels",
                   link.b.corners.len == 2 && link.b.corners[0] == rig::FRONT_LEFT && link.b.corners[1] == rig::FRONT_RIGHT);
    for i in 2 {
        harness::near("G4: a rear wheel's gain is half the final drive", link.a.gains[i], 0.5 * 3.5, 0.0001);
        harness::near("G4: a front wheel's gain is half the final drive", link.b.gains[i], 0.5 * 3.5, 0.0001);
    }
    harness::check("G4: the shipped rig's differential is open", r.driveline.differential == tuning::Differential.Open);
    harness::check("G4: no mechanism test seam is set on the shipped rig",
                   !r.driveline.centre_bypass && !r.driveline.lock_bypass && r.driveline.open_left_share == 0.5);
    harness::near("G4: the centre coupling's torque limit, N m", r.driveline.centre_max_torque, rig::CENTRE_MAX_TORQUE, 0.0001);
    harness::near("G4: the axle lock's torque limit, N m", r.driveline.axle_lock_max_torque, rig::AXLE_LOCK_MAX_TORQUE, 0.0001);
}

// The torque model carries only an axle whose two wheels have the same gain from the gearbox's output and from
// each coupled shaft (power duality through the differential), and a rig that is not so is refused, not
// driven wrongly. The shipped rig is carried; a rig whose left front wheel takes a different share of the drive,
// or that one coupled shaft turns by different gains, is refused naming the wheels.
fn refuses_a_skewed_driveline(r: rig::Rig) {
    harness::check("G4: the shipped driveline is carried", rig::unsupported_driveline(r).len == 0);
    var skewed_share = r;
    skewed_share.corners[rig::FRONT_LEFT].drive_share *= 1.5;
    let share = rig::unsupported_driveline(skewed_share);
    harness::check(str("G4: unequal shares on an axle are refused: ", share), share.len > 0);
    var skewed_gain = r;
    skewed_gain.links[0].a.gains[0] *= 1.5;
    let gain = rig::unsupported_driveline(skewed_gain);
    harness::check(str("G4: unequal gains of one shaft on an axle are refused: ", gain), gain.len > 0);
    var one_wheel = r;
    one_wheel.links[0].b.corners.pop();
    one_wheel.links[0].b.gains.pop();
    harness::check("G4: a shaft that turns one wheel of an axle is refused", rig::unsupported_driveline(one_wheel).len > 0);
}

// A tuning's differential reaches the rig read from it through `rig::read`, the path an F5 reload takes
// (darg::refusal_of and drive read the tuning through it; no host reload is run here): locked where the tuning
// says locked, open for the shipped one, and the typed couplings unchanged by it.
fn carries_the_differential_through_the_rig() {
    let valid = fixtures::text(fixtures::TUNING_PATH);
    let t, err = tuning::load_overridden(valid, "{\"vehicle\": {\"differential\": \"locked\"}}");
    harness::check(str("G4: the locked tuning loads: ", err), err.len == 0);
    var v = vehicle::Vehicle { .. };
    var a = assembly::Assembly { .. };
    var meshes = glb::Meshes { .. };
    var boxes: mass::Box[>..] = [];
    let locked, refusal = rig::read(v, a, meshes, boxes, t.vehicle);
    harness::check(str("G4: the rig is read from the locked tuning: ", refusal), refusal.len == 0);
    harness::check("G4: the rig read from it has the locked differential", locked.driveline.differential == tuning::Differential.Locked);
    harness::check("G4: its coupling is the typed one", locked.links.len == 1);
}

// The rates the coupling is checked at: the game's 240 Hz, 60 Hz, and rates below that the tuning accepts.
let RATES: f32[6] = [240.0, 120.0, 60.0, 30.0, 10.0, 1.0];

// ω_n is the 15 Hz target at the game's step and 0.40 / dt below it, with ω_n·dt under both of Jury's limits
// at every rate (0.8284 for the pair's stability, 0.5 for the damper not to overshoot).
fn the_coupling_is_rate_safe() {
    harness::near("G4b: ω_n at 240 Hz is 2π·15, rad/s", coupling::natural_frequency(1.0 / 240.0), 2.0 * PI as f32 * 15.0, 0.0001);
    harness::near("G4b: ω_n at 60 Hz is 0.40 / dt, rad/s", coupling::natural_frequency(1.0 / 60.0), 24.0, 0.0001);
    harness::near("G4b: ω_n·dt at 240 Hz", coupling::natural_frequency(1.0 / 240.0) / 240.0, 0.3927, 0.001);
    for hz in RATES {
        let product = coupling::natural_frequency(1.0 / hz) / hz;
        harness::check(str("G4b: ω_n·dt at ", hz, " Hz is under Jury's 0.8284 and the damper's 0.5: ", product), product <= 0.4001);
    }
    harness::check("G4b: no step has no frequency", coupling::natural_frequency(0.0) == 0.0);
}

// The pair's reduced inertia, kg m²: shafts of 0.3 and 0.5 (the 4x4's prop shafts are 0.25 and 0.25).
let I_A: f32 = 0.3;
let I_B: f32 = 0.5;

// Two free shafts coupled, no torque on them but the coupling's, stepped as the car steps them (the torque
// begun, held over the step, the shafts' speeds at its end, the twist finished): every step's work done on the
// pair plus the change of the twist's energy is at most zero, so the pair's energy never grows; the torque on
// the two is equal and opposite; the angular momentum is conserved; and the speed difference falls to nothing,
// crossing zero once at most (counted outside a deadband of a thousandth of where it began, past which it is
// the float's noise) and by no more than the critically damped spring's e^-2 (0.135) of where it began.
fn the_free_pair_is_passive_and_stable() {
    let i_red = coupling::reduced(I_A, I_B);
    for hz in RATES {
        let dt = 1.0 / hz;
        var c = coupling::IDLE;
        var wa: f32 = 0.0;
        var wb: f32 = 12.0;
        let momentum = I_A * wa + I_B * wb;
        var worst_step:             f32 = -1000.0;
        var worst_total:            f32 = -1000.0;
        var worst_momentum:         f32 = 0.0;
        var largest_after_crossing: f32 = 0.0;
        var crossed = false;
        var crossings = 0;
        var energy = 0.5 * I_A * wa * wa + 0.5 * I_B * wb * wb;
        let start = energy;
        let first = wb - wa;
        for _ in max((hz * 4.0) as i64, 40) {
            let before = energy + coupling::energy(c, i_red, dt);
            let tau = coupling::begin(c, wa, wb, i_red, 1.0e9, dt, false);
            wa += tau / I_A * dt;
            wb -= tau / I_B * dt;
            coupling::finish(c, wa, wb, i_red, 1.0e9, dt);
            energy = 0.5 * I_A * wa * wa + 0.5 * I_B * wb * wb;
            let after = energy + coupling::energy(c, i_red, dt);
            worst_step = max(worst_step, after - before);
            worst_total = max(worst_total, after - (start + 0.0));
            worst_momentum = max(worst_momentum, abs(I_A * wa + I_B * wb - momentum));
            let across = (wb - wa) * first < 0.0;
            if abs(wb - wa) > 0.001 * abs(first) && across != crossed { crossings++; }
            if abs(wb - wa) > 0.001 * abs(first) { crossed = across; }
            if crossed { largest_after_crossing = max(largest_after_crossing, abs(wb - wa)); }
        }
        harness::within(str("G4b: free pair, the most energy a step adds to the shafts and the twist at ", hz, " Hz, J"), worst_step, -1000.0, 0.001);
        harness::within(str("G4b: free pair, the energy above the start at ", hz, " Hz, J"), worst_total, -1000.0, 0.001);
        harness::within(str("G4b: free pair, the angular momentum drift at ", hz, " Hz, N m s"), worst_momentum, 0.0, 0.0005);
        harness::within(str("G4b: free pair, the speed difference past its zero crossing at ", hz, " Hz, as a share of the start's"),
                        largest_after_crossing / abs(first), 0.0, 0.14);
        harness::within(str("G4b: free pair, the times the speed difference crosses zero at ", hz, " Hz"), crossings, 0, 1);
        harness::within(str("G4b: free pair, the speed difference at the end at ", hz, " Hz, rad/s"), abs(wb - wa), 0.0, 0.01);
    }
}

// Nothing passes where nothing can: a bypass, a pair with no inertia and a step of no time give no torque and
// no NaN; a coupling that passes nothing leaves its twist where it was; a torque past the limit is held to it.
fn the_coupling_passes_nothing_it_cannot() {
    var c = coupling::IDLE;
    harness::check("G4b: a bypassed coupling passes no torque", coupling::begin(c, 0.0, 10.0, 0.1, 4000.0, 1.0 / 240.0, true) == 0.0 && !c.active);
    harness::check("G4b: a pair with no inertia passes no torque", coupling::begin(c, 0.0, 10.0, 0.0, 4000.0, 1.0 / 240.0, false) == 0.0);
    harness::check("G4b: a step of no time passes no torque", coupling::begin(c, 0.0, 10.0, 0.1, 4000.0, 0.0, false) == 0.0);
    coupling::finish(c, 0.0, 10.0, 0.1, 4000.0, 1.0 / 240.0);
    harness::check("G4b: finishing a step that passed nothing leaves the twist at nothing", c.twist == 0.0 && c.work == 0.0);
    harness::check("G4b: no inertia reduces to none", coupling::reduced(0.0, 0.5) == 0.0 && coupling::reduced(0.5, 0.0) == 0.0);
    let tau = coupling::begin(c, 0.0, 500.0, 0.1, 300.0, 1.0 / 240.0, false);
    harness::near("G4b: a torque past the limit is held to it, N m", tau, 300.0, 0.0001);
    let down = coupling::begin(c, 500.0, 0.0, 0.1, 300.0, 1.0 / 240.0, false);
    harness::near("G4b: and the other way", down, -300.0, 0.0001);
    harness::check("G4b: a coupling that passed torque is active", c.active);
}

// --- G4: the straight line ------------------------------------------------------------------------------

let FULL_THROTTLE = car::Controls { throttle: 1.0, brake: 0.0, handbrake: 0.0, steer: 0.0 };
let PART_THROTTLE = car::Controls { throttle: 0.3, brake: 0.0, handbrake: 0.0, steer: 0.0 };
let STRAIGHT_SECONDS: f32 = 9.0;

// What a straight run is judged on: the heading and sideways at its end, left positive, and the largest yaw
// rate after the first second.
struct Drift { heading: f32, sideways: f32, yaw_rate: f32 }

fn drift_of(r: rig::Rig, c: car::Controls) -> Drift {
    var s = scenario::at_rest(r, scenario::uniform(scenario::the_games(), "asphalt_dry"));
    defer scenario::destroy(s);
    let trace = scenario::run_held(s, c, STRAIGHT_SECONDS);
    var yaw: f32 = 0.0;
    for sample in trace {
        if sample.time > 1.0 { yaw = max(yaw, abs(motion::yaw_rate(sample))); }
    }
    let last = trace[trace.len - 1];
    return Drift { heading: motion::degrees(motion::heading(last.at)), sideways: last.at.p.x, yaw_rate: yaw };
}

// G4: the coupled driveline drives straight on dry at the game's step, with the car's centre of mass off the
// midline (D-DU42U7DAXOV6LMZ7): full throttle and throttle 0.3 for 9 s from rest, in each differential. The
// drift builds while the tyres spin, and the budgets are Coulomb-tyre calibrations (DESIGN G4), measured by
// the probe at -0.56 degrees and -1.10 m (open) and -0.48 degrees and -0.67 m (locked) at full throttle.
fn goes_straight(r: rig::Rig) {
    let open_full = drift_of(r, FULL_THROTTLE);
    let open_part = drift_of(r, PART_THROTTLE);
    let locked = scenario::with_differential(r, tuning::Differential.Locked);
    let locked_full = drift_of(locked, FULL_THROTTLE);
    let locked_part = drift_of(locked, PART_THROTTLE);
    harness::within("G4: open, full throttle, heading after 9 s, degrees", open_full.heading, -0.75, 0.75);
    harness::within("G4: open, full throttle, sideways after 9 s, m", open_full.sideways, -1.4, 1.4);
    harness::within("G4: open, throttle 0.3, heading after 9 s, degrees", open_part.heading, -0.1, 0.1);
    harness::within("G4: locked, full throttle, heading after 9 s, degrees", locked_full.heading, -0.65, 0.65);
    harness::within("G4: locked, full throttle, sideways after 9 s, m", locked_full.sideways, -0.9, 0.9);
    harness::within("G4: locked, throttle 0.3, heading after 9 s, degrees", locked_part.heading, -0.05, 0.05);
    harness::check("G4: locked full throttle drifts less than open's in heading", abs(locked_full.heading) < abs(open_full.heading));
    harness::check("G4: locked full throttle drifts less than open's sideways", abs(locked_full.sideways) < abs(open_full.sideways));
    for yaw in [open_full.yaw_rate, open_part.yaw_rate, locked_full.yaw_rate, locked_part.yaw_rate] {
        harness::within("G4: the largest yaw rate after 1 s, rad/s", yaw, 0.0, 0.01);
    }
}

// The couplings are mechanical: they stay engaged under the pedal and the handbrake, and only `car::place`, a
// reset's placing of the car, clears them (twist, remembered torque and engagement), as it clears the wheels' speed.
fn stays_engaged_until_reset(r: rig::Rig) {
    var s = scenario::rolling(scenario::with_differential(r, tuning::Differential.Locked), scenario::the_games(), 16.0);
    defer scenario::destroy(s);
    for _ in 240 { scenario::step(s, car::Controls { throttle: 0.0, brake: 1.0, handbrake: 1.0, steer: 0.3 }); }
    harness::check("G4: the centre coupling is engaged under the pedal and the handbrake", s.car.links[0].active);
    harness::check("G4: the axle locks are engaged under the pedal and the handbrake", s.car.locks[0].active && s.car.locks[1].active);
    harness::check("G4: a coupling holds a twist after braking a turning car", s.car.links[0].twist != 0.0 || s.car.locks[0].twist != 0.0 || s.car.locks[1].twist != 0.0);
    car::place(s.car, float3_0, physics::quat_identity);
    harness::check("G4: a reset clears the centre coupling", s.car.links[0].twist == 0.0 && s.car.links[0].last_tau == 0.0 && !s.car.links[0].active);
    harness::check("G4: a reset clears the axle locks", s.car.locks[0].twist == 0.0 && s.car.locks[1].twist == 0.0 && !s.car.locks[0].active && !s.car.locks[1].active);
}
