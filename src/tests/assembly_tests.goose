// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// skelly's mass rule on hand-made bodies, and the classic 4x4 assembled from the pinned sources against
// the golden skelly's own code gives at the pin (tools/skelly-golden).

namespace assembly_tests;

import assembly;
import exception;
import glb;
import json;
import mass;
import math;
import sources;
import std;
import tests.fixtures;
import tests.harness;
import vec;

let VEHICLE = "classic_4x4";
// The golden's tolerances: f32 sums of 750 boxes against skelly's f64 stay far inside them, and a
// change of rule, a box or a part moves a figure well past them.
let MASS_TOLERANCE:   f32 = 0.1;    // kg
let CENTRE_TOLERANCE: f32 = 0.001;  // m
let INERTIA_SHARE:    f32 = 0.005;  // of each diagonal entry
let EXACT:            f32 = 0.00001;

fn run() {
    the_rule_spreads_mass_over_boxes_by_volume();
    a_body_without_boxes_is_a_point_mass();
    values_compare_as_json();
    the_classic_4x4_matches_skelly();
}

fn the_rule_spreads_mass_over_boxes_by_volume() {
    // One body of 12 kg over two unit cubes either side of the origin along x: the centre is between them.
    let boxes: mass::Box[2] = [mass::Box { min: float3 { -2.0, -0.5, -0.5 }, max: float3 { -1.0, 0.5, 0.5 } },
                               mass::Box { min: float3 { 1.0, -0.5, -0.5 }, max: float3 { 2.0, 0.5, 0.5 } }];
    let bodies: mass::Body[1] = [mass::Body { mass: 12.0, centre: float3_0, boxes: mass::Boxes { 0, 2 } }];
    let p = mass::assembled(bodies, boxes);
    // Each cube: 6 kg, own inertia 6/12 (1 + 1) = 1 on every axis, and 6 x 1.5^2 = 13.5 off the y and z axes.
    harness::check("mass: two cubes add their own inertia and their distance from the centre",
                   near(p.inertia, float3 { 2.0, 29.0, 29.0 }) && near(p.centre, float3_0) && p.mass == 12.0);

    // A box of twice the volume takes twice the share: 3 kg over a unit cube and a 2 x 1 x 1 box, both
    // centred on the origin, is 1 kg and 2 kg. About y: 1/12 (1 + 1) + 2/12 (1 + 4) = 1, where an even
    // split would give 0.875.
    let uneven: mass::Box[2] = [mass::Box { min: float3 { -0.5, -0.5, -0.5 }, max: float3 { 0.5, 0.5, 0.5 } },
                                mass::Box { min: float3 { -1.0, -0.5, -0.5 }, max: float3 { 1.0, 0.5, 0.5 } }];
    let shared: mass::Body[1] = [mass::Body { mass: 3.0, centre: float3_0, boxes: mass::Boxes { 0, 2 } }];
    harness::check("mass: a body's mass is shared by box volume",
                   abs(mass::assembled(shared, uneven).inertia.y - 1.0) < EXACT);
}

fn a_body_without_boxes_is_a_point_mass() {
    let none: mass::Box[0] = [];
    let bodies: mass::Body[2] = [mass::Body { mass: 1.0, centre: float3 { 0.0, 0.0, 1.0 }, boxes: mass::Boxes { 0, 0 } },
                                 mass::Body { mass: 3.0, centre: float3 { 0.0, 0.0, -1.0 }, boxes: mass::Boxes { 0, 0 } }];
    let p = mass::assembled(bodies, none);
    // The centre is at z = -0.5: 1 kg 1.5 m away and 3 kg 0.5 m away, about x and y alike.
    harness::check("mass: bodies without boxes are point masses about the shared centre",
                   near(p.centre, float3 { 0.0, 0.0, -0.5 }) && near(p.inertia, float3 { 3.0, 3.0, 0.0 }));
}

fn values_compare_as_json() {
    let text: u8[] = "{\"a\": [1, 2.0, {\"x\": true, \"y\": null}], \"b\": [1, 2, {\"y\": null, \"x\": true}], \"c\": [1, 2, {\"x\": false, \"y\": null}], \"d\": [1, 2]}";
    var doc:     json::Node[>..] = [];
    var decoded: u8[>..]         = [];
    let root, _ = json::parse(text, doc, decoded);
    harness::check("assembly: equal values compare equal whatever the member order and number form",
                   assembly::same(json::member(root, "a"), json::member(root, "b")));
    harness::check("assembly: a value differing deep inside compares unequal",
                   !assembly::same(json::member(root, "a"), json::member(root, "c")));
    harness::check("assembly: a shorter array compares unequal", !assembly::same(json::member(root, "a"), json::member(root, "d")));
    harness::check("assembly: absent compares equal only to absent", assembly::same(json::member(root, "z"), json::member(root, "q"))
                   && !assembly::same(json::member(root, "a"), json::member(root, "z")));
}

fn the_classic_4x4_matches_skelly() {
    var s = sources::Sources { .. };
    var a = assembly::Assembly { .. };
    var meshes = glb::Meshes { .. };
    var registry_text:    u8[>..]         = [];
    var registry_doc:     json::Node[>..] = [];
    var registry_decoded: u8[>..]         = [];
    fn load() {
        sources::locate(s);
        assembly::load(a, meshes, s, assembly::registry(s, registry_text, registry_doc, registry_decoded), VEHICLE);
    }
    var refusal: u8[>..] = [];
    exception::try<u8[]>(load) { message => refusal.append(message); };
    harness::check("assembly: the classic 4x4 loads from the pinned sources", refusal.len == 0);
    guard refusal.len == 0 else {
        print("     ", refusal);
        return;
    }

    let golden_text = fixtures::text(fixtures::GOLDEN_PATH);
    var doc:     json::Node[>..] = [];
    var decoded: u8[>..]         = [];
    let golden, _ = json::parse(golden_text, doc, decoded);
    let commit, _ = json::as_string(json::member(json::member(golden, "produced"), "skelly_commit"));
    harness::check("assembly: the golden was taken at the pinned skelly commit", commit == s.skelly_commit);

    matches("whole", assembly::whole(a), json::member(golden, "whole"));
    matches("chassis", assembly::chassis(a), json::member(golden, "chassis"));
    var fittings = 0;
    var chassis_fittings = 0;
    for f in a.fittings {
        fittings++;
        if !f.spin { chassis_fittings++; }
    }
    harness::check("assembly: the blueprint's fittings and the stowed kit are the build",
                   fittings == integer(golden, "whole", "fittings") && chassis_fittings == integer(golden, "chassis", "fittings")
                   && a.stowed.len == integer(golden, "whole", "stowed") && a.boxes.len == integer(golden, "whole", "boxes"));

    json::each(golden_member(golden, "wheels")) { expected =>
        let id, _ = json::as_string(json::member(expected, "id"));
        var found = false;
        for f in a.fittings {
            if f.id == id {
                found = f.spin;
                harness::check(str("assembly: road wheel ", id, " weighs and sits as in skelly"),
                               abs(f.body.mass - number(expected, "massKg")) < MASS_TOLERANCE
                               && length(f.body.centre - vector(expected, "centreOfMass")) < CENTRE_TOLERANCE);
                harness::check(str("assembly: road wheel ", id, " rolls on skelly's radius"),
                               abs(assembly::rolling_radius(a, f) - number(expected, "rollingRadius")) < CENTRE_TOLERANCE);
            }
        }
        harness::check(str("assembly: ", id, " is a road wheel"), found);
    };
    json::each(golden_member(golden, "stowed")) { expected =>
        let item, _ = json::as_string(json::member(expected, "item"));
        var found = false;
        for k in a.stowed {
            if k.item == item {
                found = true;
                harness::check(str("assembly: the stowed ", item, " weighs and sits as in skelly"),
                               abs(k.body.mass - number(expected, "massKg")) < MASS_TOLERANCE
                               && length(k.body.centre - vector(expected, "centreOfMass")) < CENTRE_TOLERANCE);
            }
        }
        harness::check(str("assembly: ", item, " is stowed"), found);
    };
}

fn matches(name: const u8[:], p: mass::Properties, expected: json::Node?) {
    harness::check(str("assembly: the ", name, " weighs as in skelly"), abs(p.mass - number(expected, "massKg")) < MASS_TOLERANCE);
    harness::check(str("assembly: the ", name, "'s centre is skelly's"),
                   length(p.centre - vector(expected, "centreOfMass")) < CENTRE_TOLERANCE);
    let i = vector(expected, "inertiaDiagonal");
    let ok = abs(p.inertia.x - i.x) < i.x * INERTIA_SHARE && abs(p.inertia.y - i.y) < i.y * INERTIA_SHARE
             && abs(p.inertia.z - i.z) < i.z * INERTIA_SHARE;
    harness::check(str("assembly: the ", name, "'s inertia is skelly's"), ok);
    if !ok { print("     got ", p.inertia, ", skelly ", i); } }

// A member the golden fixture always has.
fn golden_member(golden: json::Node?, key: const u8[:]) -> json::Node& {
    let found = json::member(golden, key);
    guard found else { abort(str(fixtures::GOLDEN_PATH, " has no ", key)); }
    return found;
}

fn number(n: json::Node?, key: const u8[:]) -> f32 {
    let v, _ = json::as_f64(json::member(n, key));
    return v as f32;
}

fn integer(n: json::Node?, member: const u8[:], key: const u8[:]) -> i64 {
    let v, _ = json::as_i64(json::member(json::member(n, member), key));
    return v;
}

fn vector(n: json::Node?, key: const u8[:]) -> float3 {
    var parts: f32[3] = [0.0, 0.0, 0.0];
    var k = 0;
    let array = json::member(n, key);
    guard array else { return float3 { NAN, NAN, NAN }; }
    json::each(array) { c =>
        let v, _ = json::as_f64(c);
        if k < 3 { parts[k] = v as f32; }
        k++;
    };
    return float3 { parts[0], parts[1], parts[2] };
}

fn near(a: float3, b: float3) -> bool { length(a - b) < EXACT }
