// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The documents the tests own. content/ is the designers', and an edit there to a value or to the
// layout must never fail a test that is about behaviour; the tests only check that it loads.

namespace fixtures;

import assembly;
import course;
import course_load;
import exception;
import glb;
import mass;
import os;
import rig;
import tuning;
import vehicle;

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
// A 3 by 3 grid of tiles without its centre and its north-east tile (+z is north, -x east): the north
// and the east tile touch only at a corner on the region's edge.
let RING_PATH = "src/tests/fixtures/paving/ring.json";
// A target run out and back along an L: a quarter turn at its corner and a half turn at either end.
let TURNS_PATH = "src/tests/fixtures/turns/course.json";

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

// The 4x4 the wheel scenarios drive: skelly's, from the pinned sources and the stand-ins for its code
// constants, with the tests' own tuning of darg's joints. It is read once; its chassis's boxes stay here.
var four_by_four_vehicle = vehicle::Vehicle { .. };
var four_by_four_assembly = assembly::Assembly { .. };
var four_by_four_meshes = glb::Meshes { .. };
var four_by_four_boxes: mass::Box[>..] = [];
var four_by_four:       rig::Rig;
var four_by_four_read = false;

fn the_4x4() -> rig::Rig {
    guard !four_by_four_read else { return four_by_four; }
    let r, refusal = rig::read(four_by_four_vehicle, four_by_four_assembly, four_by_four_meshes, four_by_four_boxes,
                               read_tuning().vehicle);
    guard refusal.len == 0 else { abort(refusal); }
    four_by_four = r;
    four_by_four_read = true;
    return four_by_four;
}

// The 4x4's chassis boxes, in its frame.
fn chassis_boxes() -> const mass::Box[:] {
    let _ = the_4x4();
    return four_by_four_boxes;
}
