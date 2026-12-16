// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The coupled driveline (S5a step 4): what the rig makes of the typed vehicle's couplings and of the
// tuning's differential, the compliant torsional coupling and the car's use of it, and the gates G4 and G4b
// that hold them. The unit's DESIGN.md (approach 5, G4, G4b) holds the reasons for every bound.

namespace driveline_tests;

import assembly;
import glb;
import mass;
import math;
import rig;
import tests.fixtures;
import tests.harness;
import tuning;
import vehicle;

fn run() {
    let r = fixtures::the_4x4();
    reads_the_typed_coupling(r);
    carries_the_differential_through_the_rig();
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

// A tuning's differential reaches the rig read from it, as an F5 reload reads one (darg::refusal_of and
// drive read the tuning through rig::read): locked where the tuning says locked, open for the shipped one,
// and the typed couplings unchanged by it.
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
