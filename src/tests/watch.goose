// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// What a run's driveline did, watched step by step, so that every scenario that drives the car holds the same
// invariants and none can pass with the check left out. Two kinds of watch share one step: the couplings' (the
// front and rear axles' locks and the centre's: their speed differences, the work they did and the energy their
// twists hold) and the torques' (what the wheels were given against what the gearbox, the couplings and the
// differentials say they are given). The unit's DESIGN.md (G4b, G5) holds the reason for every bound.

namespace watch;

import car;
import coupling;
import math;
import rig;
import tests.harness;
import tests.scenario;
import tuning;

// The couplings watched: the front axle's lock, the rear axle's, and the centre's.
let FRONT_LOCK = 0;
let REAR_LOCK = 1;
let CENTRE = 2;
let COUPLINGS = 3;
let COUPLING_NAMES = ["f", "r", "c"];
let AXLE_NAMES = ["front", "rear"];

// The most torque a step's sums may be off by, N m: the torques are single floats of a few thousand N m.
let TORQUE_TOLERANCE: f32 = 0.01;

// The most net energy (work done plus the twist's energy now) a coupling may have given, J: it only dissipates.
let NET_ENERGY_BOUND: f32 = 0.01;

// The most a single step's estimated work plus change of stored energy may be, J, away from an impact.
let STEP_ENERGY_BOUND: f32 = 0.01;

// The speed difference across coupling `k` of `c`, rad/s, from the wheels' speeds as they are now: an axle
// lock's two wheels, the centre's two prop shafts (the wheels' speeds through their gains).
fn mismatch(c: car::Car, k: i64) -> f32 {
    let spin = car::spins(c);
    if k == CENTRE {
        let link = c.rig.links[0];
        return abs(car::shaft_speed_of(link.b, spin) - car::shaft_speed_of(link.a, spin));
    }
    return abs(spin[car::AXLE_RIGHT[k]] - spin[car::AXLE_LEFT[k]]);
}

// The energy the twist of coupling `k` holds, J.
fn twist_energy(c: car::Car, k: i64, dt: f32) -> f32 {
    if k == CENTRE {
        return coupling::energy(c.links[0], car::link_inertia(c.rig, c.rig.links[0]), dt);
    }
    return coupling::energy(c.locks[k], car::axle_inertia(c.rig, k), dt);
}

// The work coupling `k`'s last finished step did, J.
fn work_of(c: car::Car, k: i64) -> f32 {
    return if k == CENTRE { c.links[0].work } else { c.locks[k].work };
}

// What the wheels of axle `a` are given in the last step, N m, from what the driveline says it gave them before
// the differential divides it: the gearbox's output through each wheel's share and final drive, and each
// coupling's torque on its two shafts through the gains to this axle's wheels (the first shaft's positive).
fn axle_input(c: car::Car, a: i64) -> f32 {
    let d = c.delivered;
    var sum: f32 = 0.0;
    for i in [car::AXLE_LEFT[a], car::AXLE_RIGHT[a]] {
        sum += d.shaft * rig::output_gain(c.rig, i);
        for k in c.rig.links.len {
            sum += (rig::gain_to(c.rig.links[k].a, i) - rig::gain_to(c.rig.links[k].b, i)) * d.links[k];
        }
    }
    return sum;
}

// What the wheels' torques add up to at the gearbox: each wheel's torque through its final drive. The couplings
// pass torque from one shaft to the other and the locks from one wheel to the other, and neither adds any, so
// this is the gearbox's output on every step, in either differential.
fn shaft_side_torque(c: car::Car) -> f32 {
    var sum: f32 = 0.0;
    for i in rig::CORNERS {
        if c.rig.corners[i].final_drive > 0.0 { sum += c.delivered.wheels[i] / c.rig.corners[i].final_drive; }
    }
    return sum;
}

// What a run's driveline did, over every completed step including the last:
//  - the couplings': the largest speed difference and the last, the work they did and, with the energy their
//    twists hold, `E_net` (negative while the pair dissipates), and the largest single step's work plus change of
//    stored energy;
//  - the torques': the most the wheels' torques were off the gearbox's output in all, and off what each axle is
//    given, on any step; the largest difference between an open axle's two torques; and the most a locked axle's
//    two torques differed from twice its lock's.
struct Watch {
    dt:          f32,
    locked:      bool,
    steps:       i64,
    max_dw:      f32[COUPLINGS],
    end_dw:      f32[COUPLINGS],
    work:        f64[COUPLINGS],
    max_step_e:  f32[COUPLINGS],
    last_step_e: f32[COUPLINGS],
    total_error: f32,
    axle_error:  f32[car::AXLES],
    open_diff:   f32[car::AXLES],
    lock_error:  f32[car::AXLES],
}

fn watch_for(config: scenario::Config) -> Watch {
    return Watch { dt: config.step, locked: false, steps: 0,
                   max_dw:      [default<f32>(); COUPLINGS], end_dw: [default<f32>(); COUPLINGS],
                   work:        [default<f64>(); COUPLINGS], max_step_e: [-1.0e9; COUPLINGS],
                   last_step_e: [default<f32>(); COUPLINGS], total_error: 0.0,
                   axle_error:  [default<f32>(); car::AXLES], open_diff: [default<f32>(); car::AXLES],
                   lock_error: [default<f32>(); car::AXLES] };
}

// Steps the scenario once under `c` and watches the driveline through it.
fn watched_step(s: scenario::Scenario&, w: Watch&, c: car::Controls) {
    var before = [default<f32>(); COUPLINGS];
    for k in COUPLINGS { before[k] = twist_energy(s.car, k, w.dt); }
    scenario::step(s, c);
    w.steps++;
    for k in COUPLINGS {
        let dw = mismatch(s.car, k);
        w.max_dw[k] = max(w.max_dw[k], dw);
        w.end_dw[k] = dw;
        let work = work_of(s.car, k);
        w.work[k] += work;
        w.last_step_e[k] = work + twist_energy(s.car, k, w.dt) - before[k];
        w.max_step_e[k] = max(w.max_step_e[k], w.last_step_e[k]);
    }
    let d = s.car.delivered;
    w.locked = s.car.rig.driveline.differential == tuning::Differential.Locked;
    w.total_error = max(w.total_error, abs(shaft_side_torque(s.car) - d.shaft));
    for a in car::AXLES {
        let left = d.wheels[car::AXLE_LEFT[a]];
        let right = d.wheels[car::AXLE_RIGHT[a]];
        w.axle_error[a] = max(w.axle_error[a], abs(left + right - axle_input(s.car, a)));
        guard car::axle_driven(s.car.rig, a) else { continue; }
        if w.locked {
            w.lock_error[a] = max(w.lock_error[a], abs(left - right - 2.0 * d.locks[a]));
        } else {
            w.open_diff[a] = max(w.open_diff[a], abs(left - right));
        }
    }
}

// The cumulative estimated work done by coupling `k` plus the energy its twist holds now: its net energy.
fn e_net(s: scenario::Scenario, w: Watch, k: i64) -> f64 {
    return w.work[k] + twist_energy(s.car, k, w.dt);
}

// Checks what holds on every step of every scenario, whatever its tyre or its rate: the wheels' torques add up to
// the gearbox's output, each axle's to what it is given (so a front error cancelling a rear one is seen), and the
// differential does as its mode says: an open axle's two torques are equal and a locked axle's differ by twice its
// lock's. `name` says which scenario.
fn expect_torques(name: const u8[:], w: Watch) {
    harness::check(str("G4b: ", name, ": steps were watched"), w.steps > 0);
    harness::within(str("G4b: ", name, ": the wheels' torques add up to the gearbox's on every step, N m"), w.total_error, 0.0, TORQUE_TOLERANCE);
    for a in car::AXLES {
        harness::within(str("G4b: ", name, ": the ", AXLE_NAMES[a], " axle's wheels are given what it is given on every step, N m"),
                        w.axle_error[a], 0.0, TORQUE_TOLERANCE);
        if w.locked {
            harness::within(str("G4b: ", name, ": the ", AXLE_NAMES[a], " lock's torque is half the wheels' difference on every step, N m"),
                            w.lock_error[a], 0.0, TORQUE_TOLERANCE);
        } else {
            harness::check(str("G4b: ", name, ": the ", AXLE_NAMES[a], " open differential's torques are equal on every step"),
                           w.open_diff[a] == 0.0);
        }
    }
}

// Every coupling's net energy now, J.
fn nets(s: scenario::Scenario, w: Watch) -> f32[COUPLINGS] {
    var out = [default<f32>(); COUPLINGS];
    for k in COUPLINGS { out[k] = e_net(s, w, k) as f32; }
    return out;
}

// Checks the couplings only dissipate over the run: each one's net energy `net` is under the bound, in J.
fn expect_net_energy(name: const u8[:], net: f32[COUPLINGS]) {
    for k in COUPLINGS {
        harness::within(str("G4b: ", name, ": coupling ", COUPLING_NAMES[k], "'s net energy, J"), net[k], -1.0e6, NET_ENERGY_BOUND);
    }
}

// Checks no single step of the run gave any coupling more than `bound` J (its work plus its change of stored energy).
fn expect_steps_under(name: const u8[:], w: Watch, bound: f32) {
    for k in COUPLINGS {
        harness::within(str("G4b: ", name, ": coupling ", COUPLING_NAMES[k], "'s largest single step's estimated work, J"),
                        w.max_step_e[k], -1.0e9, bound);
    }
}
