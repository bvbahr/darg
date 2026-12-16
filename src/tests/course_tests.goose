// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// A bad course is refused whole at load, with a message naming the file, the record and the cause.
// The mutations are made to the tests' own fixture course; the shipped course is only checked to load.

namespace course_tests;

import course;
import course_load;
import math;
import os;
import paving;
import physics;
import target;
import tests.fixtures;
import tests.harness;

let SHIPPED_PATH = "content/course/course.json";
// A wide band around the shipped course's size: a check that every part loaded, not a pin on the layout.
let SHIPPED_MIN_ELEMENTS = 100;
let SHIPPED_MAX_ELEMENTS = 400;

let SLAB_SIZE = "\"half_extents\": [20.0, 0.5, 20.0]";
let SLAB_POSITION = "\"position\": [0.0, -0.5, 0.0]";
let RAMP_SHAPE = "{ \"kind\": \"profile\", \"width\": 4.0, \"points\": [[0.0, -0.5], [6.0, -0.5], [6.0, 1.0], [0.0, 0.0]] }";
let RAMP_POSITION = "\"position\": [10.0, 0.0, 0.0]";
// A box whose top is at the slab's when it is set 0.25 m down, and whose bottom is not.
let LEVEL_BOX = "{ \"kind\": \"box\", \"half_extents\": [2.0, 0.25, 2.0] }";
// goose_physics' own limit on a mesh shape's materials (src/physics_shape.c at the pin), written
// here so the test holds course_world::MAX_MESH_MATERIALS to it.
let BINDING_MESH_MATERIALS = 255;
// The end of the first material; materials inserted here come before concrete, the ramp's.
let DIRT_MATERIAL_END = "\"color\": [0.45, 0.33, 0.22] }";
let RAMP_ELEMENT = "{ \"kind\": \"profile\", \"width\": 4.0, \"points\": [[0.0, -0.5], [6.0, -0.5], [6.0, 1.0], [0.0, 0.0]] },\n      \"position\": [10.0, 0.0, 0.0]";
// The ramp replaced by a box butted to the slab's +x edge, as thick: the two are one paved region.
let SLAB_NEIGHBOUR = "{ \"kind\": \"box\", \"half_extents\": [2.0, 0.5, 2.0] },\n      \"position\": [22.0, -0.5, 0.0]";
let MARKER_POSITION = "\"position\": [0.0, 0.0025, -5.0] }";
let START_POSITION = "\"position\": [0.0, 0.0, -10.0]";
let SECOND_WAYPOINT = ",\n        { \"position\": [-12.0, 0.52, 10.0], \"speed\": 2.0 }";

fn run() {
    shipped_course_loads();
    fixture_reads_back();
    refuses_files();
    refuses_keys_and_types();
    refuses_ids_and_parts();
    refuses_materials();
    refuses_shapes();
    refuses_placements();
    refuses_starts();
    refuses_targets();
    reads_props();
    refuses_props();
}

fn shipped_course_loads() {
    var c = course::Course { .. };
    let err = course_load::read(SHIPPED_PATH, c);
    harness::check(str("the shipped course loads ", err), err.len == 0);
    harness::check("the shipped course has its parts' elements",
                   c.elements.len >= SHIPPED_MIN_ELEMENTS && c.elements.len <= SHIPPED_MAX_ELEMENTS);
}

fn fixture_reads_back() {
    var c = course::Course { .. };
    let err = fixtures::read_course(c);
    harness::check(str("the fixture course loads ", err), err.len == 0);
    harness::check("the fixture's name is read", c.name == "fixture");
    harness::check("the fixture's envelope is read", c.envelope.min == float3 { -1.1, 0.05, -2.6 }
                                                  && c.envelope.max == float3 { 1.1, 2.0, 2.2 });
    harness::check("the fixture's camera is read", c.camera.position == float3 { 0.0, 20.0, -30.0 }
                                                && abs(c.camera.pitch - radians(-25.0)) < 1e-6);
    harness::check("the fixture's parts are read", c.parts.len == 1 && c.parts[0] == "ground.json");
    harness::check("the fixture's materials are read", c.materials.len == 2 && c.materials[0].id == "dirt"
                   && c.materials[0].friction == 0.65 && c.materials[1].color == float3 { 0.7, 0.7, 0.68 });
    harness::check("the fixture's elements are read", c.elements.len == 2 && c.elements[0].id == "slab"
                   && c.elements[1].id == "ramp");
    harness::check("an element's material is resolved", c.elements[0].material == 0 && c.elements[1].material == 1);
    harness::check("a box is its 8 corners", c.elements[0].shape.kind == course::Kind.Box
                   && c.elements[0].shape.count == 8);
    harness::check("a profile of n points is a hull of 2n", c.elements[1].shape.kind == course::Kind.Profile
                   && c.elements[1].shape.count == 8);
    let ramp = course::points(c, c.elements[1].shape);
    harness::check("a profile spans x by its width, its points in (z, y)",
                   ramp[0] == float3 { -2.0, -0.5, 0.0 } && ramp[6] == float3 { 2.0, 1.0, 6.0 });
    harness::check("an element's position is read", c.elements[1].transform.p == float3 { 10.0, 0.0, 0.0 });
    harness::check("the fixture's marker is read", c.markers.len == 1 && c.markers[0].id == "line");
    harness::check("the fixture's start is read", c.starts.len == 1 && c.starts[0].id == "start"
                   && c.starts[0].position == float3 { 0.0, 0.0, -10.0 } && c.starts[0].speed == 0.0);
    harness::check("the fixture's target is read", c.targets.len == 1 && c.targets[0].id == "mover"
                   && c.targets[0].path.mode == target::Mode.Pingpong && c.targets[0].path.waypoints.len == 2
                   && c.targets[0].path.waypoints[1].speed == 2.0);
    harness::check("a record's origin names its file and path",
                   course::place(c, c.elements[1].origin) == "ground.json: elements[1] \"ramp\"");
}

fn refuses_files() {
    refuses("an unreadable part", "course.json", "[\"ground.json\"]", "[\"ground.json\", \"absent.json\"]",
            "course: cannot read absent.json");
    var c = course::Course { .. };
    let err = course_load::load(fixtures::COURSE_DIRECTORY, "absent.json", c, fixtures::read_text);
    harness::check("course: an unreadable root is refused", find(err, "course: cannot read absent.json") >= 0);
    refuses("a part that is not JSON", "ground.json", "\"materials\": [", "\"materials\": [[",
            "course: ground.json: json:");
    refuses("a root that is not an object", "course.json", "{\n  \"format\": 1,", "[{\n  \"format\": 1,",
            "course: course.json: json:");
    refuses("a part that is an array", "ground.json", "{\n  \"materials\"", "[], {\n  \"materials\"",
            "course: ground.json: json:");
    refuses("a record that is not an object", "ground.json", "\"markers\": [", "\"markers\": [7, ",
            "ground.json: markers[0] must be an object");
}

fn refuses_keys_and_types() {
    refuses("an unknown root key", "course.json", "\"name\": \"fixture\",", "\"name\": \"fixture\", \"version\": 2,",
            "course: course.json: version is not a known key");
    refuses("an unknown material key", "ground.json", "{ \"id\": \"dirt\", ", "{ \"id\": \"dirt\", \"grip\": 1.0, ",
            "ground.json: materials[0] \"dirt\".grip is not a known key");
    refuses("an unknown shape key", "ground.json", SLAB_SIZE, "\"half_extent\": [20.0, 0.5, 20.0]",
            "elements[0] \"slab\".shape.half_extent is not a known key");
    refuses("an unknown marker key", "ground.json", "\"color\": [0.95", "\"colour\": [0.95",
            "markers[0] \"line\".colour is not a known key");
    refuses("an unknown start key", "ground.json", "\"speed\": 0.0 }", "\"speed\": 0.0, \"sped\": 1.0 }",
            "starts[0] \"start\".sped is not a known key");
    refuses("an unknown target key", "ground.json", "\"mode\": \"pingpong\",",
            "\"mode\": \"pingpong\", \"loop\": true,", "targets[0] \"mover\".loop is not a known key");
    refuses("an unknown waypoint key", "ground.json", "\"speed\": 2.0 }", "\"speed\": 2.0, \"wait\": 1.0 }",
            "targets[0] \"mover\".waypoints[1].wait is not a known key");
    refuses("an unknown part key", "ground.json", "\"markers\": [", "\"decals\": [], \"markers\": [",
            "ground.json: decals is not a known key");
    refuses("a root key is missing", "course.json",
            "  \"envelope\": { \"min\": [-1.1, 0.05, -2.6], \"max\": [1.1, 2.0, 2.2] },\n", "", "envelope is missing");
    refuses("a material key is missing", "ground.json", "\"friction\": 0.65, ", "",
            "materials[0] \"dirt\".friction is missing");
    refuses("an element key is missing", "ground.json", ",\n      \"position\": [10.0, 0.0, 0.0] }", " }",
            "elements[1] \"ramp\".position is missing");
    refuses("a start key is missing", "ground.json", "\"note\": \"on the slab, facing +z\", ", "",
            "starts[0] \"start\".note is missing");
    refuses("a target key is missing", "ground.json", "\n      \"mode\": \"pingpong\",", "",
            "targets[0] \"mover\".mode is missing");
    refuses("an id is missing", "ground.json", "{ \"id\": \"slab\", ", "{ ", "elements[0].id is missing");
    refuses("a number is text", "ground.json", "\"friction\": 0.65", "\"friction\": \"high\"",
            "materials[0] \"dirt\".friction must be a number");
    refuses("a name is a number", "course.json", "\"name\": \"fixture\"", "\"name\": 7", "name must be a string");
    refuses("a position has two numbers", "ground.json", SLAB_POSITION, "\"position\": [0.0, -0.5]",
            "elements[0] \"slab\".position must have 3 numbers, got 2");
    refuses("a number is beyond f32", "ground.json", "\"speed\": 5.0", "\"speed\": 1e999",
            "targets[0] \"mover\".waypoints[0].speed is out of range");
    refuses("the format is another", "course.json", "\"format\": 1", "\"format\": 2", "format must be 1, got 2");
    refuses("the envelope is inside out", "course.json", "\"max\": [1.1, 2.0, 2.2]", "\"max\": [1.1, 0.0, 2.2]",
            "envelope.min must be below envelope.max on every axis");
    refuses("the camera looks straight down", "course.json", "\"pitch_deg\": -25.0", "\"pitch_deg\": -90.0",
            "camera.pitch_deg must be between -90.0 and 90.0, got -90.0");
}

fn refuses_ids_and_parts() {
    refuses("an id breaks the rule", "ground.json", "\"id\": \"slab\"", "\"id\": \"Slab 1\"",
            "elements[0].id \"Slab 1\" must match ^[a-z][a-z0-9_]{0,39}$");
    refuses("an id is too long", "ground.json", "\"id\": \"slab\"",
            "\"id\": \"a_very_long_id_that_goes_on_and_on_past_forty\"", "elements[0].id must be 1 to 40 bytes long");
    refuses("an id is defined twice in a part", "ground.json", "\"id\": \"ramp\"", "\"id\": \"slab\"",
            "elements[1] \"slab\".id \"slab\" is already defined in ground.json: elements[0] \"slab\"");
    refuses("a marker takes an element's id", "ground.json", "\"id\": \"line\"", "\"id\": \"ramp\"",
            "markers[0] \"ramp\".id \"ramp\" is already defined in ground.json: elements[1] \"ramp\"");
    refuses("an id is defined again in another part", "course.json", "[\"ground.json\"]",
            "[\"ground.json\", \"duplicate.json\"]",
            "course: duplicate.json: elements[0] \"slab\".id \"slab\" is already defined in ground.json: elements[0] \"slab\"");
    refuses("a material is defined twice", "ground.json", "{ \"id\": \"concrete\"", "{ \"id\": \"dirt\"",
            "materials[1] \"dirt\".id \"dirt\" is already defined in ground.json: materials[0] \"dirt\"");
    refuses("a part is listed twice", "course.json", "[\"ground.json\"]", "[\"ground.json\", \"ground.json\"]",
            "parts: \"ground.json\" is listed twice");
    refuses("no part is listed", "course.json", "[\"ground.json\"]", "[]", "parts must have 1 to 32 elements, got 0");
    refuses("a part reaches out of the course's directory", "course.json", "[\"ground.json\"]",
            "[\"../ground.json\"]", "parts[0] \"../ground.json\" must match");
}

fn refuses_materials() {
    refuses("a material is not defined", "ground.json", "\"id\": \"ramp\", \"material\": \"concrete\"",
            "\"id\": \"ramp\", \"material\": \"tarmak\"",
            "course: ground.json: elements[1] \"ramp\".material \"tarmak\" is not defined; defined: concrete, dirt");
    refuses("friction is negative", "ground.json", "\"friction\": 0.65", "\"friction\": -1.0",
            "materials[0] \"dirt\".friction must be from 0.0 to 2.0, got -1.0");
    refuses("friction is beyond 2", "ground.json", "\"friction\": 0.65", "\"friction\": 3.0",
            "friction must be from 0.0 to 2.0, got 3.0");
    refuses("restitution is beyond 1", "ground.json", "\"friction\": 0.65, \"restitution\": 0.0",
            "\"friction\": 0.65, \"restitution\": 1.5", "materials[0] \"dirt\".restitution must be from 0 to 1");
    refuses("a colour channel is beyond 1", "ground.json", "\"color\": [0.45, 0.33, 0.22]",
            "\"color\": [1.5, 0.33, 0.22]", "materials[0] \"dirt\".color must have every channel from 0 to 1");
    mesh_material_limit();
}

// The paved region's mesh takes every material of the course: as many as the physics binding allows
// build, with its last on the region, and one more is refused at load rather than by the binding.
fn mesh_material_limit() {
    let most = BINDING_MESH_MATERIALS;
    var c = course::Course { .. };
    let err = load_mutated(c, "ground.json", DIRT_MATERIAL_END, str(DIRT_MATERIAL_END, many_materials(most - 2)),
                           RAMP_ELEMENT, SLAB_NEIGHBOUR);
    var p = paving::Paving { .. };
    harness::check(str("course: ", most, " materials load, the last on a paved region ", err), err.len == 0
                   && c.materials.len == most && paving::pave(c, p).len == 0 && p.regions.len == 1
                   && c.elements[1].material == most - 1);
    refuses("a material more than a mesh takes", "ground.json", DIRT_MATERIAL_END,
            str(DIRT_MATERIAL_END, many_materials(most - 1)),
            str("course: the course has ", most + 1, " materials; a paved region's mesh takes at most ", most));
}

// `count` materials, each with a comma before it, as JSON.
fn many_materials(count: i64) -> u8[] {
    var text: u8[>..] = [];
    for i in count {
        text.append(str(",\n    { \"id\": \"m", i, "\", \"friction\": 0.5, \"restitution\": 0.0, ",
                        "\"rolling_resistance\": 0.0, \"color\": [0.5, 0.5, 0.5] }"));
    }
    return text;
}

fn refuses_shapes() {
    refuses("a box has a zero half extent", "ground.json", SLAB_SIZE, "\"half_extents\": [20.0, 0.0, 20.0]",
            "elements[0] \"slab\".shape.half_extents must be greater than 0 on every axis");
    refuses("an element is thinner than 0.2 m", "ground.json", SLAB_SIZE, "\"half_extents\": [20.0, 0.05, 20.0]",
            "elements[0] \"slab\".shape.smallest size 0.1 m is under 0.2 m (it could be tunnelled; bury it deeper)");
    refuses("a shape is of an unknown kind", "ground.json", "\"kind\": \"box\", \"half_extents\": [20.0",
            "\"kind\": \"cylinder\", \"half_extents\": [20.0", "shape.kind must be box, hull or profile, got \"cylinder\"");
    refuses("a marker is not a box", "ground.json", "\"kind\": \"box\", \"half_extents\": [2.0",
            "\"kind\": \"hull\", \"half_extents\": [2.0", "markers[0] \"line\".shape.kind must be box for a marker");
    refuses("a hull has 3 points", "ground.json", RAMP_SHAPE,
            "{ \"kind\": \"hull\", \"points\": [[0.0, 0.0, 0.0], [1.0, 0.0, 0.0], [0.0, 1.0, 0.0]] }",
            "elements[1] \"ramp\".shape.points must have 4 to 128 elements, got 3");
    refuses("a hull has 129 points", "ground.json", RAMP_SHAPE, str("{ \"kind\": \"hull\", \"points\": [",
            many_points(129), "] }"), "shape.points must have 4 to 128 elements, got 129");
    refuses("a hull point has two numbers", "ground.json", RAMP_SHAPE,
            "{ \"kind\": \"hull\", \"points\": [[0.0, 0.0, 0.0], [1.0, 0.0, 0.0], [0.0, 1.0, 0.0], [0.0, 0.0]] }",
            "elements[1] \"ramp\".shape.points[3] must have 3 numbers, got 2");
    refuses("a profile is clockwise", "ground.json", RAMP_SHAPE,
            "{ \"kind\": \"profile\", \"width\": 4.0, \"points\": [[0.0, 0.0], [6.0, 1.0], [6.0, -0.5], [0.0, -0.5]] }",
            "elements[1] \"ramp\".shape.profile must be convex and counter-clockwise (turn at point 0");
    refuses("a profile is concave", "ground.json", RAMP_SHAPE,
            "{ \"kind\": \"profile\", \"width\": 4.0, \"points\": [[0.0, -0.5], [6.0, -0.5], [6.0, 1.0], [3.0, 0.0], [0.0, 0.0]] }",
            "profile must be convex and counter-clockwise (turn at point 3 goes the wrong way)");
    refuses("a profile repeats a point", "ground.json", RAMP_SHAPE,
            "{ \"kind\": \"profile\", \"width\": 4.0, \"points\": [[0.0, -0.5], [6.0, -0.5], [6.0, -0.5], [6.0, 1.0], [0.0, 0.0]] }",
            "profile must be convex and counter-clockwise (turn at point 1 goes the wrong way)");
    refuses("a profile winds round twice", "ground.json", RAMP_SHAPE,
            "{ \"kind\": \"profile\", \"width\": 4.0, \"points\": [[0.0, 0.0], [6.0, 0.0], [1.0, 4.0], [3.0, -2.0], [5.0, 4.0]] }",
            "profile must be convex and counter-clockwise (it winds round more than once)");
    refuses("a hull's points are coplanar", "ground.json", RAMP_SHAPE,
            "{ \"kind\": \"hull\", \"points\": [[0.0, 0.0, 0.0], [1.0, 1.0, 0.0], [0.0, 0.0, 1.0], [1.0, 1.0, 1.0]] }",
            "elements[1] \"ramp\".shape points do not form a solid hull: ");
    refuses("a hull's point is inside it", "ground.json", RAMP_SHAPE,
            str("{ \"kind\": \"hull\", \"points\": [[0.0, 0.0, 0.0], [1.0, 0.0, 0.0], [0.0, 1.0, 0.0], [1.0, 1.0, 0.0], ",
                "[0.0, 0.0, 1.0], [1.0, 0.0, 1.0], [0.0, 1.0, 1.0], [1.0, 1.0, 1.0], [0.5, 0.5, 0.5]] }"),
            "elements[1] \"ramp\".shape.points[8] is not a vertex of the hull (interior or coplanar)");
    refuses("a hull's point is on a face", "ground.json", RAMP_SHAPE,
            str("{ \"kind\": \"hull\", \"points\": [[0.0, 0.0, 0.0], [1.0, 0.0, 0.0], [0.0, 1.0, 0.0], [1.0, 1.0, 0.0], ",
                "[0.0, 0.0, 1.0], [1.0, 0.0, 1.0], [0.5, 1.0, 0.5], [0.0, 1.0, 1.0], [1.0, 1.0, 1.0]] }"),
            "elements[1] \"ramp\".shape.points[6] is not a vertex of the hull (interior or coplanar)");
    refuses_both("a box meets another at its top but not its bottom", "ground.json", RAMP_SHAPE, LEVEL_BOX,
                 RAMP_POSITION, "\"position\": [22.0, -0.25, 0.0]",
                 "elements[0] \"slab\": meets element \"ramp\" edge to edge at its top, but its bottom is at -1.0 m");
    refuses_both("a box overlaps another at the height of its top", "ground.json", RAMP_SHAPE, LEVEL_BOX,
                 RAMP_POSITION, "\"position\": [10.0, -0.25, 0.0]",
                 "elements[0] \"slab\": overlaps element \"ramp\" at the height of its top");
    refuses("a profile is too narrow", "ground.json", "\"width\": 4.0", "\"width\": 0.1",
            "elements[1] \"ramp\".shape.width must be at least 0.2, got 0.1");
    refuses("a profile has 2 points", "ground.json", RAMP_SHAPE,
            "{ \"kind\": \"profile\", \"width\": 4.0, \"points\": [[0.0, -0.5], [6.0, -0.5]] }",
            "shape.points must have 3 to 32 elements, got 2");
}

fn refuses_placements() {
    refuses("an element reaches 600 m out", "ground.json", SLAB_POSITION, "\"position\": [600.0, -0.5, 0.0]",
            "elements[0] \"slab\".reaches 620.3");
    refuses("an element beyond 500 m names the limit", "ground.json", SLAB_POSITION,
            "\"position\": [600.0, -0.5, 0.0]", "the course must stay within 500.0 m");
    refuses("a repeat of one", "ground.json", MARKER_POSITION,
            "\"position\": [0.0, 0.0025, -5.0], \"repeat\": { \"count\": 1, \"step\": [0.0, 0.0, 1.0] } }",
            "markers[0] \"line\".repeat.count must be from 2 to 200, got 1");
    refuses("a repeat of 201", "ground.json", MARKER_POSITION,
            "\"position\": [0.0, 0.0025, -5.0], \"repeat\": { \"count\": 201, \"step\": [0.0, 0.0, 1.0] } }",
            "repeat.count must be from 2 to 200, got 201");
    refuses("a repeat that does not move", "ground.json", MARKER_POSITION,
            "\"position\": [0.0, 0.0025, -5.0], \"repeat\": { \"count\": 3, \"step\": [0.0, 0.0, 0.0] } }",
            "markers[0] \"line\".repeat.step must not be zero");
    refuses_both("a repeat's instance takes another's id", "ground.json", "\"id\": \"ramp\"", "\"id\": \"line_02\"",
                 MARKER_POSITION,
                 "\"position\": [0.0, 0.0025, -5.0], \"repeat\": { \"count\": 3, \"step\": [0.0, 0.0, 1.0] } }",
                 "markers[0] \"line\".id \"line_02\" is already defined in ground.json: elements[1] \"line_02\"");
    refuses("a repeat steps out past 500 m", "ground.json", MARKER_POSITION,
            "\"position\": [0.0, 0.0025, -5.0], \"repeat\": { \"count\": 3, \"step\": [0.0, 0.0, 300.0] } }",
            "markers[0] \"line\".reaches");

    var c = course::Course { .. };
    let err = load_mutated(c, "ground.json", MARKER_POSITION,
                           "\"position\": [0.0, 0.0025, -5.0], \"repeat\": { \"count\": 12, \"step\": [0.0, 0.0, 1.0] } }",
                           "", "");
    harness::check("course: a repeated marker loads", err.len == 0);
    harness::check("course: a repeat gives numbered instances a step apart", c.markers.len == 12
                   && c.markers[0].id == "line_01" && c.markers[11].id == "line_12"
                   && c.markers[11].transform.p == float3 { 0.0, 0.0025, 6.0 });

    let turned = load_mutated(c, "ground.json", MARKER_POSITION,
                              "\"position\": [0.0, 0.0025, -5.0], \"rotation_deg\": [10.0, 90.0, 0.0] }", "", "");
    let q = c.markers[0].transform.q;
    let x = physics::rotate(q, float3 { 1.0, 0.0, 0.0 });
    let z = physics::rotate(q, float3 { 0.0, 0.0, 1.0 });
    harness::check("course: a rotation is pitch, then yaw", turned.len == 0
                   && abs(x.z + 1.0) < 1e-5 && abs(z.y + sin(radians(10.0))) < 1e-5);
}

fn refuses_starts() {
    refuses("a start is too fast", "ground.json", "\"yaw_deg\": 0.0, \"speed\": 0.0", "\"yaw_deg\": 0.0, \"speed\": 80.0",
            "starts[0] \"start\".speed must be from 0.0 to 60.0, got 80.0");
    refuses("a start's note is empty", "ground.json", "\"note\": \"on the slab, facing +z\"", "\"note\": \"\"",
            "starts[0] \"start\".note must be 1 to 80 bytes long");
    refuses("a start is defined twice", "ground.json", "\"starts\": [\n    { \"id\": \"start\"",
            "\"starts\": [\n    { \"id\": \"start\", \"note\": \"n\", \"position\": [0.0, 0.0, -15.0], \"yaw_deg\": 0.0, \"speed\": 0.0 },\n    { \"id\": \"start\"",
            "starts[1] \"start\".id \"start\" is already defined in ground.json: starts[0] \"start\"");
    refuses("the course has no start", "ground.json",
            "    { \"id\": \"start\", \"note\": \"on the slab, facing +z\", \"position\": [0.0, 0.0, -10.0], \"yaw_deg\": 0.0, \"speed\": 0.0 }\n",
            "", "course: course has no start");
    refuses("a start floats", "ground.json", START_POSITION, "\"position\": [0.0, 0.1, -10.0]",
            "starts[0] \"start\": start \"start\": ground at (0.0, -10.0) is 0.0 m, not y 0.1");
    refuses("a start is buried", "ground.json", START_POSITION, "\"position\": [0.0, -0.1, -10.0]",
            "start \"start\": ground at (0.0, -10.0) is 0.0 m, not y -0.1");
    refuses("a start is on a slope", "ground.json", START_POSITION, "\"position\": [10.0, 0.5, 3.0]",
            "start \"start\": the ground there slopes 9.46");
    refuses("a start's vehicle overlaps an element", "ground.json", START_POSITION, "\"position\": [10.0, 0.0, -1.0]",
            "start \"start\": the vehicle envelope overlaps element \"ramp\"");
    refuses("a start over no ground", "ground.json", START_POSITION, "\"position\": [100.0, 0.0, -10.0]",
            "start \"start\": no ground below (100.0, -10.0)");
}

fn refuses_targets() {
    refuses("a target has one waypoint", "ground.json", SECOND_WAYPOINT, "",
            "targets[0] \"mover\".waypoints must have 2 to 64 elements, got 1");
    refuses("a target's waypoints are one point", "ground.json", "[-12.0, 0.52, 10.0]", "[-12.0, 0.52, -10.0]",
            "targets[0] \"mover\".waypoints[1] is the same point as waypoints[0]");
    refuses("a target stands still", "ground.json", "\"speed\": 5.0", "\"speed\": 0.0",
            "targets[0] \"mover\".waypoints[0].speed must be above 0 and at most 60.0, got 0.0");
    refuses("a target is too fast", "ground.json", "\"speed\": 5.0", "\"speed\": 61.0",
            "waypoints[0].speed must be above 0 and at most 60.0, got 61.0");
    refuses("a target bounces", "ground.json", "\"mode\": \"pingpong\"", "\"mode\": \"bounce\"",
            "targets[0] \"mover\".mode must be once, loop or pingpong, got \"bounce\"");
    refuses_both("a looping target ends where it starts", "ground.json", "\"mode\": \"pingpong\"", "\"mode\": \"loop\"",
                 SECOND_WAYPOINT,
                 ",\n        { \"position\": [-14.0, 0.52, 0.0], \"speed\": 5.0 },\n        { \"position\": [-12.0, 0.52, -10.0], \"speed\": 5.0 }",
                 "targets[0] \"mover\".waypoints[0] is the same point as waypoints[2]");
    refuses("a target is thin", "ground.json", "\"half_extents\": [0.5, 0.5, 1.0]", "\"half_extents\": [0.5, 0.05, 1.0]",
            "targets[0] \"mover\".shape.smallest size");
    refuses("a target's material is not defined", "ground.json", "\"id\": \"mover\", \"material\": \"concrete\"",
            "\"id\": \"mover\", \"material\": \"steel\"", "targets[0] \"mover\".material \"steel\" is not defined");
    refuses("a target drives off the course", "ground.json", "[-12.0, 0.52, 10.0]", "[-12.0, 0.52, 499.9]",
            "targets[0] \"mover\".reaches");
}

fn reads_props() {
    var c = course::Course { .. };
    let err = fixtures::read_course(c);
    harness::check(str("the fixture course loads with its props ", err), err.len == 0);
    harness::check("a prop's id, material and place are read", c.props.len == 3 && c.props[0].id == "crate"
                   && c.props[0].material == 0 && c.props[1].material == 1
                   && c.props[0].transform.p == float3 { -12.0, 0.3, 0.0 });
    harness::check("a prop's weight is the one of mass and density it gave", c.props[0].mass == 20.0
                   && c.props[0].density == 0.0 && c.props[1].mass == 0.0 && c.props[1].density == 400.0);
    harness::check("a prop's origin names its file and path", course::place(c, c.props[1].origin) == "ground.json: props[1] \"cone\"");

    var lanes = course::Course { .. };
    harness::check("a part that leaves out props has none", fixtures::read_lanes(lanes).len == 0 && lanes.props.len == 0);

    let repeated = load_mutated(c, "ground.json", "\"position\": [-5.0, 0.0, 8.0]",
                                "\"position\": [-5.0, 0.0, 8.0], \"repeat\": { \"count\": 3, \"step\": [1.0, 0.0, 0.0] }",
                                "", "");
    harness::check("course: a repeated prop loads as numbered instances a step apart", repeated.len == 0
                   && c.props.len == 5 && c.props[1].id == "cone_01" && c.props[3].id == "cone_03"
                   && c.props[3].transform.p == float3 { -3.0, 0.0, 8.0 });
}

fn refuses_props() {
    refuses("a prop with both a mass and a density", "ground.json", "\"mass\": 20.0,", "\"mass\": 20.0, \"density\": 5.0,",
            "props[0] \"crate\".give exactly one of mass and density, got both");
    refuses("a prop with neither", "ground.json", "\"mass\": 20.0,", "",
            "props[0] \"crate\".give exactly one of mass and density, got neither");
    refuses("a prop that weighs nothing", "ground.json", "\"mass\": 20.0", "\"mass\": 0.0",
            "props[0] \"crate\".mass must be from 0.05 to 5000.0, got 0.0");
    refuses("a prop made of nothing", "ground.json", "\"density\": 400.0", "\"density\": 5.0",
            "props[1] \"cone\".density must be from 10.0 to 20000.0, got 5.0");
    refuses("a prop's mass is not a number", "ground.json", "\"mass\": 20.0", "\"mass\": \"heavy\"",
            "props[0] \"crate\".mass must be a number");
    refuses("an unknown prop key", "ground.json", "\"mass\": 20.0,", "\"mass\": 20.0, \"bounce\": 1.0,",
            "props[0] \"crate\".bounce is not a known key");
    refuses("a prop's material is not defined", "ground.json", "\"id\": \"crate\", \"material\": \"dirt\"",
            "\"id\": \"crate\", \"material\": \"steel\"", "props[0] \"crate\".material \"steel\" is not defined");
    refuses("a prop is thin", "ground.json", "\"half_extents\": [0.3, 0.3, 0.3]", "\"half_extents\": [0.3, 0.05, 0.3]",
            "props[0] \"crate\".shape.smallest size");
    refuses("a prop's hull is flat", "ground.json", "[-0.1, 0.6, -0.1], [0.1, 0.6, -0.1], [-0.1, 0.6, 0.1], [0.1, 0.6, 0.1]",
            "[-0.1, 0.0, -0.1], [0.1, 0.0, -0.1], [-0.1, 0.0, 0.1], [0.1, 0.0, 0.1]", "props[1] \"cone\".");
    refuses("a prop is off the course", "ground.json", "\"position\": [-12.0, 0.3, 0.0]", "\"position\": [-612.0, 0.3, 0.0]",
            "props[0] \"crate\".reaches");
    refuses("a prop takes an element's id", "ground.json", "\"id\": \"crate\"", "\"id\": \"slab\"",
            "props[0] \"slab\".id \"slab\" is already defined in ground.json: elements[0] \"slab\"");
    refuses("a prop takes a target's id", "ground.json", "\"id\": \"crate\"", "\"id\": \"mover\"",
            "props[0] \"mover\".id \"mover\" is already defined in ground.json: targets[0] \"mover\"");
    refuses("a prop takes another prop's id", "ground.json", "\"id\": \"cone\"", "\"id\": \"crate\"",
            "props[1] \"crate\".id \"crate\" is already defined in ground.json: props[0] \"crate\"");
    refuses_both("more props than a course holds", "ground.json", "\"position\": [-12.0, 0.3, 0.0]",
                 "\"position\": [-12.0, 0.3, 0.0], \"repeat\": { \"count\": 200, \"step\": [0.0, 0.0, 0.1] }",
                 "\"position\": [-5.0, 0.0, 8.0]",
                 "\"position\": [-5.0, 0.0, 8.0], \"repeat\": { \"count\": 57, \"step\": [0.1, 0.0, 0.0] }",
                 "props[1] \"cone\".would make the course have more than 256 props");
}

// `count` distinct points on a ring, as JSON.
fn many_points(count: i64) -> u8[] {
    var text: u8[>..] = [];
    for i in count {
        if i > 0 { text.append(", "); }
        let angle = 2.0 * PI * i / count;
        text.append(str("[", cos(angle), ", ", (i % 2) as f32, ", ", sin(angle), "]"));
    }
    return text;
}

// Replaces `from` with `to` in the fixture course's `file` and expects the load to be refused with an
// error naming `mentions`.
fn refuses(name: const u8[:], file: const u8[:], from: const u8[:], to: const u8[:], mentions: const u8[:]) {
    refuses_both(name, file, from, to, "", "", mentions);
}

// As `refuses`, with a second replacement in the same file that sets up what the first needs.
fn refuses_both(name: const u8[:], file: const u8[:], from: const u8[:], to: const u8[:], also_from: const u8[:],
                also_to: const u8[:], mentions: const u8[:]) {
    var c = course::Course { .. };
    let err = load_mutated(c, file, from, to, also_from, also_to);
    harness::check(str("course: ", name, ": the mutation applies"), err != NOT_APPLIED);
    harness::check(str("course: ", name, ": refused naming ", mentions), find(err, mentions) >= 0);
    if find(err, mentions) < 0 { print("     got: ", err); }
}

let NOT_APPLIED = "the mutation does not apply";

// Loads the fixture course with `from` replaced by `to` (and `also_from` by `also_to`, if given) in
// `file`. The error is NOT_APPLIED if a replacement found nothing to replace.
fn load_mutated(c: course::Course&, file: const u8[:], from: const u8[:], to: const u8[:], also_from: const u8[:],
                also_to: const u8[:]) -> u8[] {
    var applied = true;
    fn mutated(path: const u8[:], text: u8[>..]&) -> bool {
        guard read_file(path, text) else { return false; }
        guard path == str(fixtures::COURSE_DIRECTORY, file) else { return true; }
        var once: u8[>..] = [];
        applied = applied && find(text, from) >= 0;
        format_replaced(once, text, from, to);
        text.clear();
        if also_from.len > 0 {
            applied = applied && find(once, also_from) >= 0;
            format_replaced(text, once, also_from, also_to);
        } else {
            text.append(once);
        }
        return true;
    }
    let err = course_load::load(fixtures::COURSE_DIRECTORY, fixtures::COURSE_ROOT, c, mutated);
    guard applied else { return NOT_APPLIED; }
    return err;
}
