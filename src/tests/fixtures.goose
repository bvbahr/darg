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
import sources;
import tuning;
import vehicle;
import vehicle_tuning;

let TUNING_PATH = "src/tests/fixtures/tuning.json";
let SHIPPED_TUNING_PATH = "content/tuning.json";
let SHIPPED_COURSE_PATH = "content/course/course.json";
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
    return tuning_at(TUNING_PATH);
}

// The tuning the game ships with.
fn shipped_tuning() -> tuning::Tuning {
    return tuning_at(SHIPPED_TUNING_PATH);
}

fn tuning_at(path: const u8[:]) -> tuning::Tuning {
    let t, err = tuning::read(path);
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

// The 4x4 with its chassis's centre of mass moved to `centre`, each corner's static share of the weight
// worked again from it as rig::derive works it, so the springs carry the moved chassis level.
fn the_4x4_with_centre(centre: float3) -> rig::Rig {
    var r = the_4x4();
    r.chassis.center = centre;
    var s = sources::Sources { .. };
    fn locate() { sources::locate(s); }
    exception::try<u8[]>(locate) { message => abort(message); };
    let vt, err = vehicle_tuning::read(vehicle_tuning::PATH, s.skelly_commit);
    guard err.len == 0 else { abort(err); }
    let shares = vehicle::static_load_shares(four_by_four_vehicle, centre, vt.min_load_share);
    for w, i in four_by_four_vehicle.wheels {
        for c in rig::CORNERS {
            if r.corners[c].fitting == w.fitting { r.corners[c].share = shares[i]; }
        }
    }
    return r;
}

// The shipped course's material `id`'s friction (content/course/surfaces.json). The course is read once and its
// materials kept; a material it does not have aborts the run, as a test cannot go on without its ground.
struct Grip { id: u8[], friction: f32 }

var shipped_grips: Grip[>..] = [];

fn material_friction(id: const u8[:]) -> f32 {
    if shipped_grips.len == 0 {
        var shipped = course::Course { .. };
        let err = course_load::read(SHIPPED_COURSE_PATH, shipped);
        guard err.len == 0 else { abort(err); }
        for m in shipped.materials { shipped_grips.push(Grip { id: str(m.id), friction: m.friction }); }
    }
    for g in shipped_grips {
        if g.id == id { return g.friction; }
    }
    abort(str("the shipped course has no material ", id));
}

// The boxes of every fitting of the 4x4, its wheels with them, in its frame: what skelly takes its frontal
// area from.
fn fitting_boxes() -> mass::Box[>..] {
    let _ = the_4x4();
    var out: mass::Box[>..] = [];
    for f in four_by_four_assembly.fittings {
        out.append(four_by_four_assembly.boxes[f.body.boxes.first..f.body.boxes.first + f.body.boxes.count]);
    }
    return out;
}

// The 4x4 with its pedal brakes set to `front` and `rear` N m a wheel, scaled from the typed vehicle's as the
// tuning's brake scale does (rig::scale_brakes): the reference balance of G5 and G6, 1000 and 600.
fn the_4x4_with_brakes(front: f32, rear: f32) -> rig::Rig {
    let r = the_4x4();
    return rig::scale_brakes(r, tuning::BrakeScale { front: front / r.corners[rig::FRONT_LEFT].brake.pedal,
                                                      rear: rear / r.corners[rig::REAR_LEFT].brake.pedal });
}

// The 4x4's chassis boxes, in its frame.
fn chassis_boxes() -> const mass::Box[:] {
    let _ = the_4x4();
    return four_by_four_boxes;
}
