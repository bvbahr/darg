// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The documents the tests own. content/ is the designers', and an edit there to a value or to the
// layout must never fail a test that is about behaviour; the tests only check that it loads.

namespace fixtures;

import carspec;
import os;
import tuning;

let TUNING_PATH = "src/tests/fixtures/tuning.json";
let LOOK_PATH = "src/tests/fixtures/look.json";
let TRIANGLE_PATH = "src/tests/fixtures/triangle.gltf.json";
let GOLDEN_PATH = "src/tests/fixtures/classic_4x4_golden.json";
let CART_PATH = "src/tests/fixtures/cart.json";
let VEHICLE_TUNING_PATH = "src/tests/fixtures/vehicle_tuning.json";
let SHOWROOM_PATH = "src/tests/fixtures/showroom.json";
// The box car: a diagnostic car for the wheel-joint scenarios, deleted once the 4x4's spec replaces it.
let BOXCAR_PATH = "src/tests/fixtures/boxcar.json";

// The fixture at `path` as text, for a test to mutate.
fn text(path: const u8[:]) -> u8[] {
    var read: u8[>..] = [];
    guard read_file(path, read) else { abort(str("cannot read ", path)); }
    return read;
}

fn read_tuning() -> tuning::Tuning {
    let t, err = tuning::read(TUNING_PATH);
    guard err.len == 0 else { abort(err); }
    return t;
}

fn read_boxcar() -> carspec::Spec {
    let spec, err = carspec::read(BOXCAR_PATH);
    guard err.len == 0 else { abort(err); }
    return spec;
}
