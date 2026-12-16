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
// The golden's tolerances, a few times the rounding of f32 sums of 750 boxes against skelly's f64 (at most
// 0.00025 kg, 0.0000002 m and 0.0000017 of an inertia entry): a change to the build that moves a figure by
// less than they allow passes unseen.
let MASS_TOLERANCE:   f32 = 0.001;    // kg
let CENTRE_TOLERANCE: f32 = 0.000001; // m
let INERTIA_SHARE:    f32 = 0.00001;  // of each diagonal entry
let EXACT:            f32 = 0.00001;

fn run() {
    the_rule_spreads_mass_over_boxes_by_volume();
    a_body_without_boxes_is_a_point_mass();
    values_compare_as_json();
    the_classic_4x4_matches_skelly();
    the_parity_refusals_hold_on_mutated_sources();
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

// --- the two sources' parity, on mutated copies --------------------------------------------------

// The pinned documents as compact JSON, each mutated in turn where it describes the blueprint's first
// fitting, its site, its item's model or the manifest's entry for that model. The anchors are taken from
// the documents themselves, so the cases follow the pin rather than naming its parts.
root struct Pinned {
    vehicles:        u8[>..] = [],
    manifest:        u8[>..] = [],
    placements:      u8[>..] = [],
    placements_path: u8[>..] = [],
}

fn the_parity_refusals_hold_on_mutated_sources() {
    var s = sources::Sources { .. };
    var pinned = Pinned { .. };
    fn read() {
        sources::locate(s);
        compact(pinned.vehicles, sources::vehicles_path(s));
        compact(pinned.manifest, sources::manifest_path(s));
        var doc:     json::Node[>..] = [];
        var decoded: u8[>..]         = [];
        let manifest, _ = json::parse(pinned.manifest, doc, decoded);
        guard manifest else { exception::throw("the manifest does not parse"); }
        pinned.placements_path.append(assembly::placements_path(s, manifest, VEHICLE));
        compact(pinned.placements, pinned.placements_path);
    }
    var refusal: u8[>..] = [];
    exception::try<u8[]>(read) { message => refusal.append(message); };
    harness::check("assembly: the pinned documents read for mutation", refusal.len == 0);
    guard refusal.len == 0 else {
        print("     ", refusal);
        return;
    }
    harness::check("assembly: the pinned documents assemble unmutated",
                   assembles(s, pinned.vehicles, pinned.manifest, pinned.placements, pinned.placements_path).len == 0);

    // The anchors: the first fitting, its site, its item's model in skelly's registry and in the manifest.
    var vehicles_doc: json::Node[>..] = [];
    var vehicles_dec: u8[>..]         = [];
    let vehicles, _ = json::parse(pinned.vehicles, vehicles_doc, vehicles_dec);
    var sites_doc: json::Node[>..] = [];
    var sites_dec: u8[>..]         = [];
    let site_root, _ = json::parse(pinned.placements, sites_doc, sites_dec);
    var manifest_doc: json::Node[>..] = [];
    var manifest_dec: u8[>..]         = [];
    let manifest, _ = json::parse(pinned.manifest, manifest_doc, manifest_dec);
    guard vehicles && site_root && manifest else { abort("the compact documents do not parse"); }
    let fitting .= first(json::member(found(json::member(vehicles, "vehicleBlueprints"), VEHICLE), "fittings"));
    let id = string(fitting, "id");
    let part = string(fitting, "part");
    let site .= found(json::member(site_root, "sites"), id);
    let model_id = string(found(json::member(vehicles, "items"), part), "model");
    let registered .= found(json::member(vehicles, "models"), model_id);
    let listed .= found(json::member(manifest, "models"), model_id);

    let fitting_text = formatted(fitting);
    let site_text = formatted(site);
    let registered_text = formatted(registered);
    let listed_text = formatted(listed);
    let open = site_text[0..site_text.len - 1];
    let scope = str("fittings[", id, "].");

    // skelly's blueprint against the release's placements.
    refuses(s, pinned, PLACEMENTS, "a site given twice", site_text, str(site_text, ",", site_text),
            str("sites[", id, "] is given twice"));
    refuses(s, pinned, PLACEMENTS, "a site of another part", site_text,
            replaced(site_text, str("\"part\":\"", part, "\""), str("\"part\":\"", part, "_elsewhere\"")),
            str(scope, "part differs"));
    refuses(s, pinned, PLACEMENTS, "a site at another point", site_text, replaced(site_text, "\"at\":[", "\"at\":[1,"),
            str(scope, "at differs"));
    if find(site_text, "\"mirror\"") < 0 {
        refuses(s, pinned, PLACEMENTS, "a site mirrored alone", site_text, str(open, ",\"mirror\":true}"),
                str(scope, "mirror differs"));
    }
    if find(site_text, "\"stowed\"") < 0 {
        refuses(s, pinned, PLACEMENTS, "a site stowing alone", site_text, str(open, ",\"stowed\":{\"slot\":\"kit\"}}"),
                str(scope, "stowed differs"));
    }
    refuses(s, pinned, PLACEMENTS, "a fitting with no site", site_text,
            replaced(site_text, str("\"id\":\"", id, "\""), str("\"id\":\"", id, "_elsewhere\"")), str("no site ", id));
    refuses(s, pinned, PLACEMENTS, "a skelly part placed but not fitted", site_text,
            str(site_text, ",{\"at\":[0,0,0],\"id\":\"unfitted\",\"part\":\"", part, "\"}"),
            str("sites[unfitted].part ", part, " is a skelly part"));
    refuses(s, pinned, VEHICLES, "a fitting given twice", fitting_text, str(fitting_text, ",", fitting_text),
            str(scope, "id is given twice"));

    // skelly's registry against the release's sidecar, and the manifest against both.
    let model_scope = str("models[", model_id, "].");
    refuses(s, pinned, VEHICLES, "a registered model of another file", registered_text,
            replaced(registered_text, "\"file\":\"", "\"file\":\"elsewhere/"), str(model_scope, "file differs"));
    refuses(s, pinned, VEHICLES, "a registered model of other parts", registered_text,
            replaced(registered_text, "\"massKg\":", "\"massKg\":1"), str(model_scope, "parts differs"));
    refuses(s, pinned, MANIFEST, "a listed model at another path", listed_text,
            replaced(listed_text, "\"path\":\"", "\"path\":\"elsewhere/"), str(model_scope, "path differs"));
    refuses(s, pinned, MANIFEST, "a listed model of another mass", listed_text,
            replaced(listed_text, "\"massKg\":", "\"massKg\":1"), str(model_scope, "massKg differs"));
}

// Which document a case mutates.
let VEHICLES = 0;
let MANIFEST = 1;
let PLACEMENTS = 2;

// Replaces `anchor`, which must occur once in the document `which`, by `mutation`, and expects the
// assembly to refuse naming `mentions`.
fn refuses(s: sources::Sources&, pinned: Pinned&, which: i64, name: const u8[:], anchor: const u8[:], mutation: const u8[:],
           mentions: const u8[:]) {
    let text = document(pinned, which);
    let at = find(text, anchor);
    let once = at >= 0 && find(text[at + 1..], anchor) < 0 && mutation != anchor;
    harness::check(str("assembly: ", name, ": the mutation applies once"), once);
    guard once else { return; }
    var mutated: u8[>..] = [];
    mutated.append(text[0..at]);
    mutated.append(mutation);
    mutated.append(text[at + anchor.len..]);
    let err = assembles(s, if which == VEHICLES { mutated } else { pinned.vehicles },
                        if which == MANIFEST { mutated } else { pinned.manifest },
                        if which == PLACEMENTS { mutated } else { pinned.placements }, pinned.placements_path);
    harness::check(str("assembly: ", name, ": refused naming ", mentions), find(err, mentions) >= 0);
    if find(err, mentions) < 0 { print("     got: ", err); }
}

fn document(pinned: Pinned&, which: i64) -> const u8[:] {
    if which == VEHICLES { return pinned.vehicles; }
    if which == MANIFEST { return pinned.manifest; }
    return pinned.placements;
}

// Assembles the vehicle from the documents' texts; the refusal, empty on success.
fn assembles(s: sources::Sources&, vehicles_text: const u8[:], manifest_text: const u8[:], placements_text: const u8[:],
             placements_path: const u8[:]) -> u8[] {
    var vehicles_doc:   json::Node[>..] = [];
    var vehicles_dec:   u8[>..]         = [];
    var manifest_doc:   json::Node[>..] = [];
    var manifest_dec:   u8[>..]         = [];
    var placements_doc: json::Node[>..] = [];
    var placements_dec: u8[>..]         = [];
    let vehicles, vehicles_err = json::parse(vehicles_text, vehicles_doc, vehicles_dec);
    let manifest, manifest_err = json::parse(manifest_text, manifest_doc, manifest_dec);
    let placements, placements_err = json::parse(placements_text, placements_doc, placements_dec);
    guard vehicles && manifest && placements else {
        return str("a mutation does not parse: ", vehicles_err, manifest_err, placements_err);
    }
    var a = assembly::Assembly { .. };
    var meshes = glb::Meshes { .. };
    var refusal: u8[>..] = [];
    fn assemble() {
        assembly::assemble(a, meshes, s, assembly::Documents { vehicles: vehicles, manifest: manifest, placements: placements,
                                                                placements_path: placements_path }, VEHICLE);
    }
    exception::try<u8[]>(assemble) { message => refusal.append(message); };
    return refusal;
}

// Appends the JSON document at `path`, written again compactly, so a mutation's anchor has one spelling.
fn compact(out: u8[>..]&, path: const u8[:]) {
    var text: u8[>..] = [];
    guard read_file(path, text) else { abort(str("cannot read ", path)); }
    var doc:     json::Node[>..] = [];
    var decoded: u8[>..]         = [];
    let root, err = json::parse(text, doc, decoded);
    guard root else { abort(str(path, ": ", err)); }
    json::format_node(out, root);
}

fn formatted(node: json::Node&) -> u8[] {
    var out: u8[>..] = [];
    json::format_node(out, node);
    return out;
}

fn replaced(text: const u8[:], from: const u8[:], to: const u8[:]) -> u8[] {
    guard find(text, from) >= 0 else { abort(str("the anchor ", from, " is not in ", text)); }
    var out: u8[>..] = [];
    format_replaced(out, text, from, to);
    return out;
}

fn first(array: json::Node?) -> json::Node& {
    guard array else { abort("an anchor array is missing"); }
    json::each(array) { child => return child; };
    abort("an anchor array is empty");
}

fn found(array: json::Node?, id: const u8[:]) -> json::Node& {
    let node = assembly::find_by_id(array, id);
    guard node else { abort(str("no anchor ", id)); }
    return node;
}

fn string(node: json::Node&, key: const u8[:]) -> u8[] {
    let value, ok = json::as_string(json::member(node, key));
    guard ok else { abort(str("an anchor has no ", key)); }
    return value;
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
