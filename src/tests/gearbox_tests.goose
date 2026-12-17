// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The gearbox (S5a step 5): what the rig takes of the typed vehicle and the tuning for it, the box's own
// state and rule, the engine's braking, and the gates G1, G2 and G3 that hold them. The unit's DESIGN.md
// holds the reasons for every bound.

namespace gearbox_tests;

import assembly;
import glb;
import mass;
import rig;
import tests.fixtures;
import tests.harness;
import tuning;
import vehicle;

fn run() {
    carries_the_tuning_through_the_rig(fixtures::the_4x4());
}

// The typed engine's braking, the shipped margin of the bench (the 4x4's box is manual and has none of its own), the
// manual box's shift time and the tuning's anti-hunting reach the rig through `rig::read`, the path an F5
// reload takes; a tuning that has shifts instant gives the rig a shift time of nothing.
fn carries_the_tuning_through_the_rig(r: rig::Rig) {
    harness::near("G2: the rig's engine braking is skelly's 70 N m", r.drive.braking, 70.0, 0.0001);
    harness::near("G2: the rig's shift margin is the bench's 0.05", r.drive.margin, 0.05, 0.0001);
    harness::near("G2: the rig's shift time is the manual box's 0.25 s", r.drive.shift_seconds, 0.25, 0.0001);
    harness::check("G2: the rig's anti-hunting is the fixture tuning's", r.anti_hunting.wheelspin_ratio == 1.15
                   && r.anti_hunting.wheelspin_margin_ms == 1.0 && r.anti_hunting.post_upshift_hold_s == 0.5
                   && r.anti_hunting.wheelspin_inhibit_max_s == 2.0);
    let valid = fixtures::text(fixtures::TUNING_PATH);
    let t, err = tuning::load_overridden(valid, "{\"vehicle\": {\"shift_interruption\": false, \"anti_hunting\": {\"wheelspin_ratio\": 1.3}}}");
    harness::check(str("G2: the override loads: ", err), err.len == 0);
    var v = vehicle::Vehicle { .. };
    var a = assembly::Assembly { .. };
    var meshes = glb::Meshes { .. };
    var boxes: mass::Box[>..] = [];
    let instant, refusal = rig::read(v, a, meshes, boxes, t.vehicle);
    harness::check(str("G2: the rig is read from it: ", refusal), refusal.len == 0);
    harness::check("G2: a tuning without shift interruption gives the rig an instant shift", instant.drive.shift_seconds == 0.0);
    harness::near("G2: the override's wheelspin ratio is the rig's", instant.anti_hunting.wheelspin_ratio, 1.3, 0.0001);
    harness::near("G2: the rest of the anti-hunting stays", instant.anti_hunting.post_upshift_hold_s, 0.5, 0.0001);
    harness::near("G2: the engine's braking is the same", instant.drive.braking, 70.0, 0.0001);
}
