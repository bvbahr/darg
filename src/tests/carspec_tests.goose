// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// A car's document is refused at load with the key named, and the suspension derived from it follows
// the spring theory it states. The mutations are made to the tests' own box car.

namespace carspec_tests;

import carspec;
import suspension;
import tests.fixtures;
import tests.harness;

fn run() {
    let valid = fixtures::text(fixtures::BOXCAR_PATH);
    let spec, err = carspec::load(valid);
    harness::check("the box car loads", err.len == 0);

    refuses(valid, "a section has no source", "\"source\": \"skelly's raycast model", "\"note\": \"skelly's raycast model", "ride");
    refuses(valid, "the chassis has mass no more", "\"mass\": 1678.6", "\"mass\": 0.0", "chassis.mass");
    refuses(valid, "the chassis is off the middle", "\"center\": [0.0, 0.65, 0.034]", "\"center\": [0.1, 0.65, 0.034]", "chassis.center");
    refuses(valid, "the front is behind the rear", "\"z\": 1.34", "\"z\": -2.0", "axles");
    refuses(valid, "the tyre has too many sides", "\"sides\": 0", "\"sides\": 64", "tyre.sides");
    refuses(valid, "the steering lock is a half turn", "\"limit_degrees\": 40.0", "\"limit_degrees\": 180.0", "steering.limit_degrees");
    refuses(valid, "the centreline lock is nothing", "\"centre_lock_radians\": 0.5", "\"centre_lock_radians\": 0.0", "steering.centre_lock_radians");
    refuses(valid, "the wheels stop short of the lock", "\"limit_degrees\": 40.0", "\"limit_degrees\": 20.0", "steering.limit_degrees");
    refuses(valid, "a key is unknown", "\"bump\": 0.2", "\"bump\": 0.2, \"bounce\": 1.0", "bounce");

    // Each corner's spring carries its share of the chassis at the body frequency asked for: the
    // joint's own frequency is the body's, scaled by the reduced mass the solver sees.
    let corners = suspension::derive(spec, 9.81);
    let share = corners.front.sprung_mass + corners.rear.sprung_mass;
    harness::near("front and rear sprung masses make half the chassis", share, spec.chassis.mass / 2.0, 0.5 * 2.0 / spec.chassis.mass);
    harness::check("the reduced mass is below the sprung mass", corners.front.reduced_mass < corners.front.sprung_mass);
    harness::check("the spring's travel limits straddle its rest", corners.front.spring.lower < corners.front.spring.rest_travel
                   && corners.front.spring.rest_travel < corners.front.spring.upper);
}

fn refuses(valid: u8[:], name: const u8[:], from: const u8[:], to: const u8[:], mentions: const u8[:]) {
    harness::refuses(valid, str("car: ", name), from, to, mentions, carspec::load);
}
