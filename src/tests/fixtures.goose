// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The documents the tests own. content/ is the designers', and an edit there to a value or to the
// layout must never fail a test that is about behaviour; the tests only check that it loads.

namespace fixtures;

import carspec;
import course;
import course_load;
import os;
import tuning;

let TUNING_PATH = "src/tests/fixtures/tuning.json";
let LOOK_PATH = "src/tests/fixtures/look.json";
let TRIANGLE_PATH = "src/tests/fixtures/triangle.gltf.json";
let GOLDEN_PATH = "src/tests/fixtures/classic_4x4_golden.json";
let CART_PATH = "src/tests/fixtures/cart.json";
let VEHICLE_TUNING_PATH = "src/tests/fixtures/vehicle_tuning.json";
let SHOWROOM_PATH = "src/tests/fixtures/showroom.json";
let COURSE_DIRECTORY = "src/tests/fixtures/course/";
let COURSE_ROOT = "course.json";
let LANES_PATH = "src/tests/fixtures/lanes/course.json";
// Three slabs in a row at one height: one upright, one rolled upside down, one standing on its side.
let TURNED_PATH = "src/tests/fixtures/paving/turned.json";
// The turned slabs and a profile whose toe at the end of the upright and the rolled one spans both.
let TURNED_SPANNING_PATH = "src/tests/fixtures/paving/turned_spanning.json";
// Two slabs side by side with a rise at the end of the one, 0.2 m narrower than the slab, and a descent from
// the other's start, narrower than it: both joined into the slabs' region.
let RAMPS_PATH = "src/tests/fixtures/paving/ramps.json";
// A 3 by 3 grid of tiles without its centre and its north-east tile (+z is north, -x east): the north
// and the east tile touch only at a corner on the region's edge.
let RING_PATH = "src/tests/fixtures/paving/ring.json";
// A target run out and back along an L: a quarter turn at its corner and a half turn at either end.
let TURNS_PATH = "src/tests/fixtures/turns/course.json";
// The box car: a diagnostic car for the wheel-joint scenarios, deleted once the 4x4's spec replaces it.
let BOXCAR_PATH = "src/tests/fixtures/boxcar.json";

// The fixture course: a slab with a ramp on it, a marker, a start and a target.
fn read_course(c: course::Course&) -> u8[] {
    return course_load::read(str(COURSE_DIRECTORY, COURSE_ROOT), c);
}

// Four grip lanes side by side on dirt, butted to a run-up at one end, and a kicker on an approach of
// its own.
fn read_lanes(c: course::Course&) -> u8[] {
    return course_load::read(LANES_PATH, c);
}

fn read_text(path: const u8[:], text: u8[>..]&) -> bool {
    return read_file(path, text);
}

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
