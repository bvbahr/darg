// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// A vehicle assembled from the pinned sources as skelly builds it. skelly's blueprint (vehicles.json)
// says which parts make the vehicle and where; the release's placements, sidecars and GLB models say what
// each part is. The two are read side by side and must agree, so a pin that moves one without the other
// is refused at load rather than built from two different cars.
//
// The build is skelly's dry one: the blueprint's fittings and the kit stowed in their slots. The release
// also places the vehicle's fluids, which are not skelly parts but vessel contents, and they are left out.

namespace assembly;

import content;
import exception;
import glb;
import json;
import mass;
import math;
import os;
import sources;
import std;
import vec;

type Name = u8[..64];

// A model of the release: its mesh, and its mass and boxes in its own frame.
struct Model {
    id:     Name,
    mesh:   glb::Model,
    twin:   glb::Model, // the mesh reflected across x, for a mirrored fitting; empty until one needs it
    mass:   f32,
    centre: float3,
    boxes:  mass::Boxes,
}

// A part fitted where the blueprint puts it. A mirrored fitting is the model reflected across x, then
// moved to `at`; any other is the model moved to `at`.
struct Fitting {
    id:     Name,
    part:   Name,   // skelly's item
    model:  i64,
    at:     float3,
    mirror: bool,
    spin:   bool,   // a road wheel: it turns on its own body
    body:   mass::Body,
}

// An item seated in a slot of a fitting: its model turned by `rotation` (columns) and moved by
// `translation`, which is never a reflection, as stowed kit is a real thing.
struct Stowed {
    owner:       i64,
    slot:        Name,
    item:        Name,
    model:       i64,
    rotation:    float3[3],
    translation: float3,
    body:        mass::Body,
}

root struct Assembly {
    vehicle:     Name           = "",
    models:      Model[>..]     = [],
    model_boxes: mass::Box[>..] = [],   // each model's boxes in its own frame
    fittings:    Fitting[>..]   = [],
    stowed:      Stowed[>..]    = [],
    boxes:       mass::Box[>..] = [],   // every body's boxes in the vehicle frame
}

// The keys each document may hold. A key outside these is refused, so a release or a skelly commit that
// adds one is seen rather than dropped; the ones darg does not use are named here on purpose.
let FITTING_KEYS = ["id", "part", "at", "mirror", "spin", "stowed", "supportedBy", "drive", "finish"];
let SITE_KEYS = ["id", "part", "at", "mirror", "stowed", "rides", "swing"];
let SIDECAR_KEYS = ["id", "file", "parts", "anchors", "motion", "paintable", "stowage"];
let PART_KEYS = ["node", "massKg", "centreOfMass", "collision", "voxelGrain", "ballast"];
let FRAME_KEYS = ["position", "normal", "up"];

let VEHICLES = "vehicles.json";
let MANIFEST = "manifest.json";

// How far a manifest's model mass may stray from its sidecar's parts, summed in another order.
let MASS_TOLERANCE: f32 = 0.001;
// How far a port frame's axes may stray from unit length and from square to each other.
let AXIS_TOLERANCE: f32 = 0.0001;

let IDENTITY:   float3[3] = [float3 { 1.0, 0.0, 0.0 }, float3 { 0.0, 1.0, 0.0 }, float3 { 0.0, 0.0, 1.0 }];
let REFLECTION: float3[3] = [float3 { -1.0, 0.0, 0.0 }, float3 { 0.0, 1.0, 0.0 }, float3 { 0.0, 0.0, 1.0 }];

// What the loader reads from: skelly's registry, the release's manifest, and the vehicle's placements.
struct Library {
    sources:         sources::Sources&,
    items:           json::Node&, // vehicles.json items
    models:          json::Node&, // vehicles.json models
    manifest_models: json::Node&,
    sites:           json::Node&,
    placements:      const u8[:], // the placements file, for messages
}

// The documents a vehicle is assembled from, parsed: skelly's registry (vehicles.json), the release's
// manifest, and the vehicle's placements, which `placements_path` names in messages. The sidecars and
// models they name are read from the pinned packs.
struct Documents { vehicles: json::Node&, manifest: json::Node&, placements: json::Node&, placements_path: const u8[:] }

// Assembles `vehicle` of skelly's registry `vehicles` (vehicles.json, parsed) into `a`, its meshes into
// `meshes`. Throws a message naming the file and the field it refuses.
fn load(a: Assembly&, meshes: glb::Meshes&, s: sources::Sources&, vehicles: json::Node&, vehicle: const u8[:]) {
    var manifest_text: u8[>..]         = [];
    var manifest_doc:  json::Node[>..] = [];
    var manifest_dec:  u8[>..]         = [];
    let manifest .= parsed(sources::manifest_path(s), MANIFEST, manifest_text, manifest_doc, manifest_dec);
    let placements = placements_path(s, manifest, vehicle);
    var placements_text: u8[>..]         = [];
    var placements_doc:  json::Node[>..] = [];
    var placements_dec:  u8[>..]         = [];
    let site_root .= parsed(placements, "", placements_text, placements_doc, placements_dec);
    assemble(a, meshes, s, Documents { vehicles: vehicles, manifest: manifest, placements: site_root,
                                       placements_path: placements }, vehicle);
}

// Where the manifest says `vehicle`'s placements are.
fn placements_path(s: sources::Sources&, manifest: json::Node&, vehicle: const u8[:]) -> u8[] {
    let entry .= by_id(content::member(manifest, "", "vehicles"), vehicle, str(MANIFEST, ": vehicles has no ", vehicle));
    let scope = str(MANIFEST, ": vehicles[", vehicle, "].");
    return str(sources::pack_dir(s, text(entry, scope, "pack")), "/", relative(entry, scope, "path"));
}

// Assembles `vehicle` from documents already read, as `load` does.
fn assemble(a: Assembly&, meshes: glb::Meshes&, s: sources::Sources&, docs: Documents, vehicle: const u8[:]) {
    guard vehicle.len <= 64 else { exception::throw(str("vehicle id ", vehicle, " is too long")); }
    a.vehicle.append(vehicle);
    let placements_scope = str(docs.placements_path, ": ");
    content::only_keys(docs.placements, placements_scope, ["sites"]);
    let lib = Library {
        sources:         s,
        items:           content::member(docs.vehicles, str(VEHICLES, ": "), "items"),
        models:          content::member(docs.vehicles, str(VEHICLES, ": "), "models"),
        manifest_models: content::member(docs.manifest, str(MANIFEST, ": "), "models"),
        sites:           content::member(docs.placements, placements_scope, "sites"),
        placements:      docs.placements_path,
    };
    distinct_sites(lib);
    let blueprint .= blueprint_of(docs.vehicles, vehicle);
    let blueprint_scope = blueprint_scope_of(vehicle);
    content::only_keys(blueprint, blueprint_scope, ["id", "name", "fittings"]);
    json::each(content::member(blueprint, blueprint_scope, "fittings")) { f => fit(a, meshes, lib, f, blueprint_scope); };
    json::each(lib.sites) { site => check_site(a, lib, site); };
}

// skelly's registry, parsed into the caller's buffers.
fn registry(s: sources::Sources&, text: u8[>..]&, doc: json::Node[>..]&, decoded: u8[>..]&) -> json::Node& {
    parsed(sources::vehicles_path(s), VEHICLES, text, doc, decoded)
}

// Each site's id is its own, so each fitting is compared with the one site that places it: with two,
// the second would escape comparison however it differed.
fn distinct_sites(lib: Library) {
    var ids: Name[>..] = [];
    json::each(lib.sites) { site =>
        let scope = str(lib.placements, ": sites[", ids.len, "].");
        let id = name(site, scope, "id");
        for seen in ids {
            guard seen != id else { exception::throw(str(lib.placements, ": sites[", id, "] is given twice")); }
        }
        var kept: Name = "";
        kept.append(id);
        ids.push(kept);
    };
}

fn blueprint_of(vehicles: json::Node&, vehicle: const u8[:]) -> json::Node& {
    by_id(content::member(vehicles, str(VEHICLES, ": "), "vehicleBlueprints"), vehicle,
          str(VEHICLES, ": vehicleBlueprints has no ", vehicle))
}

fn blueprint_scope_of(vehicle: const u8[:]) -> u8[] { str(VEHICLES, ": vehicleBlueprints[", vehicle, "].") }

// The whole build: every fitting and the kit stowed in them.
fn whole(a: Assembly&) -> mass::Properties { properties(a, true) }

// The body the road wheels turn on: everything but them, the stowed kit included.
fn chassis(a: Assembly&) -> mass::Properties { properties(a, false) }

// A road wheel's rolling radius: its axle's height above its lowest point, as skelly's `rollingRadius`.
fn rolling_radius(a: Assembly&, wheel: Fitting) -> f32 {
    var lowest: f32 = INF;
    for i in wheel.body.boxes.count { lowest = min(lowest, a.boxes[wheel.body.boxes.first + i].min.y); }
    return wheel.at.y - lowest;
}

fn properties(a: Assembly&, wheels: bool) -> mass::Properties {
    var bodies: mass::Body[>..] = [];
    for f in a.fittings {
        if wheels || !f.spin { bodies.push(f.body); }
    }
    for k in a.stowed { bodies.push(k.body); }
    return mass::assembled(bodies, a.boxes);
}

// --- fittings ------------------------------------------------------------------------------------

fn fit(a: Assembly&, meshes: glb::Meshes&, lib: Library, f: json::Node&, blueprint_scope: const u8[:]) {
    let id = name(f, str(blueprint_scope, "fittings[", a.fittings.len, "]."), "id");
    let scope = str(blueprint_scope, "fittings[", id, "].");
    content::only_keys(f, scope, FITTING_KEYS);
    for other in a.fittings {
        guard other.id != id else { exception::throw(str(scope, "id is given twice")); }
    }
    let part = name(f, scope, "part");
    let at = content::vector(f, scope, "at");
    let mirror = flag(f, scope, "mirror");
    let spin = flag(f, scope, "spin");

    // The release must place the same part at the same point, mirrored alike, holding the same kit.
    let site .= by_id(lib.sites, id, str(lib.placements, ": no site ", id, ", which ", scope, " fits"));
    for key in ["part", "at", "mirror", "stowed"] {
        guard same(json::member(site, key), json::member(f, key)) else {
            exception::throw(str(scope, key, " differs from the release's site in ", lib.placements));
        }
    }

    let item .= by_id(lib.items, part, str(VEHICLES, ": items has no ", part, ", which ", scope, "part names"));
    let m = model(a, meshes, lib, name(item, str(VEHICLES, ": items[", part, "]."), "model"));
    if mirror && a.models[m].twin.count == 0 { a.models[m].twin = glb::mirrored(meshes, a.models[m].mesh); }

    let columns = if mirror { REFLECTION } else { IDENTITY };
    let source = a.models[m];
    let first = a.boxes.len;
    for i in source.boxes.count { a.boxes.push(mass::placed(a.model_boxes[source.boxes.first + i], columns, at)); }
    let body = mass::Body { mass: source.mass, centre: posed(columns, at, source.centre),
                            boxes: mass::Boxes { first: first, count: source.boxes.count } };
    var fitting = Fitting { id: "", part: "", model: m, at: at, mirror: mirror, spin: spin, body: body };
    fitting.id.append(id);
    fitting.part.append(part);
    a.fittings.push(fitting);
    if spin {
        guard rolling_radius(a, fitting) > 0.0 else {
            exception::throw(str(scope, "spin: the part's collision does not reach below its axle, so it cannot roll"));
        }
    }
    if json::member(f, "stowed") {
        stow(a, meshes, lib, a.fittings.len - 1, content::object(f, scope, "stowed"), str(scope, "stowed."));
    }
}

// A site of the release that the blueprint does not fit must name no skelly part: the fluids, which skelly
// counts as vessel contents. One that names a part is a fitting the two sources disagree on. With site ids
// distinct and each fitting compared with its own site, fittings and skelly's sites pair one to one.
fn check_site(a: Assembly&, lib: Library, site: json::Node&) {
    let scope = str(lib.placements, ": sites[", text(site, str(lib.placements, ": a site's "), "id"), "].");
    content::only_keys(site, scope, SITE_KEYS);
    let id = text(site, scope, "id");
    for f in a.fittings {
        if f.id == id { return; }
    }
    let part = text(site, scope, "part");
    guard !find_by_id(lib.items, part) else {
        exception::throw(str(scope, "part ", part, " is a skelly part, but vehicles.json's blueprint does not fit it"));
    }
}

// --- stowed kit ----------------------------------------------------------------------------------

// Seats each item `stowed` names in its slot of fitting `owner`, as skelly's `seatedPose` does: the item's
// seat meets the slot as ports mate, its normal against the slot's and its up along the slot's.
fn stow(a: Assembly&, meshes: glb::Meshes&, lib: Library, owner: i64, stowed: json::Node&, scope: const u8[:]) {
    let fitting = a.fittings[owner];
    json::each(stowed) { entry =>
        let slot_id = entry.key;
        let item_id = text(stowed, scope, slot_id);
        let owner_model .= vehicles_model(lib, a.models[fitting.model].id);
        let slot .= port(owner_model, "slots", "id", slot_id, a.models[fitting.model].id);
        let item .= by_id(lib.items, item_id, str(VEHICLES, ": items has no ", item_id, ", which ", scope, slot_id, " names"));
        let m = model(a, meshes, lib, name(item, str(VEHICLES, ": items[", item_id, "]."), "model"));
        let seat .= accepted_seat(vehicles_model(lib, a.models[m].id), slot, a.models[m].id, slot_id);

        var slot_frame = frame(slot, str(VEHICLES, ": models[", a.models[fitting.model].id, "].stowage.slots[", slot_id, "]."));
        if fitting.mirror { slot_frame = far(slot_frame); }
        let seat_frame = frame(seat, str(VEHICLES, ": models[", a.models[m].id, "].stowage.seats[", slot_id, "'s]."));
        let into: float3[3] = [-slot_frame.normal, slot_frame.up, -cross(slot_frame.normal, slot_frame.up)];
        let from: float3[3] = [seat_frame.normal, seat_frame.up, cross(seat_frame.normal, seat_frame.up)];
        var rotation: float3[3] = [float3_0, float3_0, float3_0];
        rotation[0] = into[0] * from[0].x + into[1] * from[1].x + into[2] * from[2].x;
        rotation[1] = into[0] * from[0].y + into[1] * from[1].y + into[2] * from[2].y;
        rotation[2] = into[0] * from[0].z + into[1] * from[1].z + into[2] * from[2].z;
        let translation = slot_frame.position - posed(rotation, float3_0, seat_frame.position) + fitting.at;

        let source = a.models[m];
        let first = a.boxes.len;
        for i in source.boxes.count {
            a.boxes.push(mass::placed(a.model_boxes[source.boxes.first + i], rotation, translation));
        }
        var kit = Stowed { owner: owner, slot: "", item: "", model: m, rotation: rotation, translation: translation,
                           body: mass::Body { mass: source.mass, centre: posed(rotation, translation, source.centre),
                                              boxes: mass::Boxes { first: first, count: source.boxes.count } } };
        kit.slot.append(slot_id);
        kit.item.append(item_id);
        a.stowed.push(kit);
    };
}

// A stowage port's frame: its point, the normal out of its surface, and its up.
struct Frame { position: float3, normal: float3, up: float3 }

// The frame of `port`, which `port_scope` names.
fn frame(port: json::Node&, port_scope: const u8[:]) -> Frame {
    let f .= content::object(port, port_scope, "frame");
    let scope = str(port_scope, "frame.");
    content::only_keys(f, scope, FRAME_KEYS);
    let result = Frame { position: content::vector(f, scope, "position"), normal: content::vector(f, scope, "normal"),
                         up: content::vector(f, scope, "up") };
    guard abs(length(result.normal) - 1.0) < AXIS_TOLERANCE && abs(length(result.up) - 1.0) < AXIS_TOLERANCE
          && abs(dot(result.normal, result.up)) < AXIS_TOLERANCE else {
        exception::throw(str(scope, "normal and up must be unit length and square to each other"));
    }
    return result;
}

// A far-side twin's slot: its point reflected across x, its axes turned half a turn about y.
fn far(f: Frame) -> Frame {
    return Frame { position: float3 { -f.position.x, f.position.y, f.position.z },
                   normal: float3 { -f.normal.x, f.normal.y, -f.normal.z }, up: float3 { -f.up.x, f.up.y, -f.up.z } };
}

// The port of `kind` ("slots" or "seats") whose `key` is `value` in a model's stowage.
fn port(model: json::Node&, kind: const u8[:], key: const u8[:], value: const u8[:], model_id: const u8[:]) -> json::Node& {
    let scope = str(VEHICLES, ": models[", model_id, "].stowage.");
    let ports .= content::member(content::object(model, str(VEHICLES, ": models[", model_id, "]."), "stowage"), scope, kind);
    json::each(ports) { p =>
        let found, ok = json::as_string(json::member(p, key));
        if ok && found == value { return p; }
    };
    exception::throw(str(scope, kind, " has none with ", key, " ", value));
}

// The first of the item model's seats whose standard the slot accepts.
fn accepted_seat(model: json::Node&, slot: json::Node&, model_id: const u8[:], slot_id: const u8[:]) -> json::Node& {
    let scope = str(VEHICLES, ": models[", model_id, "].stowage.");
    let seats .= content::member(content::object(model, str(VEHICLES, ": models[", model_id, "]."), "stowage"), scope, "seats");
    let accepts .= content::member(slot, str("slot ", slot_id, "."), "accepts");
    json::each(seats) { seat =>
        let standard, ok = json::as_string(json::member(seat, "standard"));
        if ok {
            json::each(accepts) { word =>
                let w, w_ok = json::as_string(word);
                if w_ok && w == standard { return seat; }
            };
        }
    };
    exception::throw(str(scope, "seats has none that slot ", slot_id, " accepts"));
}

// --- models --------------------------------------------------------------------------------------

// The index of model `id`, read from its pack the first time a fitting names it.
fn model(a: Assembly&, meshes: glb::Meshes&, lib: Library, id: const u8[:]) -> i64 {
    for i in a.models.len {
        if a.models[i].id == id { return i; }
    }
    let entry .= by_id(lib.manifest_models, id, str(MANIFEST, ": models has no ", id));
    let entry_scope = str(MANIFEST, ": models[", id, "].");
    let dir = sources::pack_dir(lib.sources, text(entry, entry_scope, "pack"));
    let sidecar_path = str(dir, "/things/", id, ".model.json");
    var sidecar_text: u8[>..]         = [];
    var sidecar_doc:  json::Node[>..] = [];
    var sidecar_dec:  u8[>..]         = [];
    let sidecar .= parsed(sidecar_path, "", sidecar_text, sidecar_doc, sidecar_dec);
    let scope = str(sidecar_path, ": ");
    content::only_keys(sidecar, scope, SIDECAR_KEYS);
    guard text(sidecar, scope, "id") == id else { exception::throw(str(scope, "id is not ", id)); }

    // skelly's registry carries the release's sidecar; the two must be one model.
    let registered .= vehicles_model(lib, id);
    for key in ["parts", "stowage", "file"] {
        guard same(json::member(sidecar, key), json::member(registered, key)) else {
            exception::throw(str(VEHICLES, ": models[", id, "].", key, " differs from the release's ", sidecar_path));
        }
    }
    let file = relative(sidecar, scope, "file");
    guard same(json::member(entry, "path"), json::member(sidecar, "file")) else {
        exception::throw(str(entry_scope, "path differs from the release's ", sidecar_path));
    }

    var m = Model { id: "", mesh: glb::Model { 0, 0 }, twin: glb::Model { 0, 0 }, mass: 0.0, centre: float3_0,
                    boxes: mass::Boxes { first: a.model_boxes.len, count: 0 } };
    m.id.append(id);
    var moment = float3_0;
    json::each(content::object(sidecar, scope, "parts")) { part =>
        let part_scope = str(scope, "parts.", part.key, ".");
        content::only_keys(part, part_scope, PART_KEYS);
        let part_mass = content::positive(part, part_scope, "massKg");
        m.mass += part_mass;
        moment += content::vector(part, part_scope, "centreOfMass") * part_mass;
        if json::member(part, "collision") {
            var b = 0;
            json::each(content::member(part, part_scope, "collision")) { box =>
                let box_scope = str(part_scope, "collision[", b, "].");
                content::only_keys(box, box_scope, ["min", "max"]);
                let lo = content::vector(box, box_scope, "min");
                let hi = content::vector(box, box_scope, "max");
                guard lo.x <= hi.x && lo.y <= hi.y && lo.z <= hi.z else {
                    exception::throw(str(box_scope, "min must not be past max"));
                }
                a.model_boxes.push(mass::Box { min: lo, max: hi });
                b++;
            };
        }
    };
    guard m.mass > 0.0 else { exception::throw(str(scope, "parts must weigh something")); }
    m.centre = moment / m.mass;
    m.boxes.count = a.model_boxes.len - m.boxes.first;
    guard abs(content::number(entry, entry_scope, "massKg") - m.mass) <= MASS_TOLERANCE else {
        exception::throw(str(entry_scope, "massKg differs from the parts of ", sidecar_path));
    }

    let glb_path = str(dir, "/", file);
    var bytes: u8[>..] = [];
    guard read_file(glb_path, bytes) else { exception::throw(str("cannot read ", glb_path)); }
    fn read_mesh() { m.mesh = glb::read(meshes, bytes); }
    var refusal: u8[>..] = [];
    exception::try<u8[]>(read_mesh) { message => refusal.append(message); };
    guard refusal.len == 0 else { exception::throw(str(glb_path, ": ", refusal)); }
    guard m.mesh.count > 0 else { exception::throw(str(glb_path, ": there is no mesh to draw")); }
    a.models.push(m);
    return a.models.len - 1;
}

fn vehicles_model(lib: Library, id: const u8[:]) -> json::Node& {
    by_id(lib.models, id, str(VEHICLES, ": models has no ", id))
}

// --- reading -------------------------------------------------------------------------------------

// The JSON document at `path`, parsed into the caller's buffers. `label` names it in messages, or the
// path does when it is empty.
fn parsed(path: const u8[:], label: const u8[:], text: u8[>..]&, doc: json::Node[>..]&, decoded: u8[>..]&) -> json::Node& {
    guard read_file(path, text) else { exception::throw(str("cannot read ", path, ": run `mise run vehicle-sources`")); }
    let root, err = json::parse(text, doc, decoded);
    guard root else { exception::throw(str(if label.len > 0 { label } else { path }, ": ", err)); }
    return root;
}

// The element of `array` whose "id" is `id`; throws `missing` if there is none.
fn by_id(array: json::Node&, id: const u8[:], missing: const u8[:]) -> json::Node& {
    let found = find_by_id(array, id);
    guard found else { exception::throw(str(missing)); }
    return found;
}

fn find_by_id(array: json::Node?, id: const u8[:]) -> json::Node? {
    guard array else { return null; }
    json::each(array) { child =>
        let found, ok = json::as_string(json::member(child, "id"));
        if ok && found == id { return child; }
    };
    return null;
}

// Whether two JSON values are equal: numbers by value, objects whatever the order of their members.
// Two absent values are equal.
recursive fn same(a: json::Node?, b: json::Node?) -> bool {
    guard a && b else { return !a && !b; }
    let x, x_number = json::as_f64(a);
    let y, y_number = json::as_f64(b);
    if x_number || y_number { return x_number && y_number && x == y; }
    match a.val {
        Null => match b.val {
            Null => true,
            _ => false,
        },
        Bool p => {
            let q, ok = json::as_bool(b);
            return ok && p.v == q;
        },
        Str s => {
            let t, ok = json::as_string(b);
            return ok && s.s == t;
        },
        Arr n => {
            let m = match b.val {
                Arr m => m.count,
                _ => -1,
            };
            guard m == n.count else { return false; }
            var i = 0;
            json::each(a) { element =>
                guard same(element, nth(b, i)) else { return false; }
                i++;
            };
            return true;
        },
        Obj n => {
            let m = match b.val {
                Obj m => m.count,
                _ => -1,
            };
            guard m == n.count else { return false; }
            json::each(a) { member =>
                guard same(member, json::member(b, member.key)) else { return false; }
            };
            return true;
        },
        _ => false,
    }
}

// Element `i` of an array, or null past its end.
fn nth(array: json::Node&, i: i64) -> json::Node? {
    var at = 0;
    json::each(array) { element =>
        if at == i { return element; }
        at++;
    };
    return null;
}

fn text(parent: json::Node&, scope: const u8[:], key: const u8[:]) -> const u8[:] {
    let value, ok = json::as_string(content::member(parent, scope, key));
    guard ok else { exception::throw(str(scope, key, " must be a string")); }
    return value;
}

// An id that names a file or a record: letters, digits, '_', '-' and '.', not starting with '.', so a
// path built from it stays in its directory.
fn name(parent: json::Node&, scope: const u8[:], key: const u8[:]) -> const u8[:] {
    let value = text(parent, scope, key);
    var ok = value.len > 0 && value.len <= 64 && value[0] != '.';
    for c in value {
        ok = ok && ((c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') || (c >= '0' && c <= '9') || c == '_' || c == '-' || c == '.');
    }
    guard ok else { exception::throw(str(scope, key, " must be an id of up to 64 letters, digits, _, - and .")); }
    return value;
}

// A path inside a pack: '/'-separated names, none of them "." or "..".
fn relative(parent: json::Node&, scope: const u8[:], key: const u8[:]) -> const u8[:] {
    let value = text(parent, scope, key);
    var ok = value.len > 0;
    var segment_start = 0;
    for i in value.len + 1 {
        if i == value.len || value[i] == '/' {
            let segment = value[segment_start..i];
            ok = ok && segment.len > 0 && segment != "." && segment != "..";
            segment_start = i + 1;
        } else {
            let c = value[i];
            ok = ok && ((c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') || (c >= '0' && c <= '9') || c == '_' || c == '-' || c == '.');
        }
    }
    guard ok else { exception::throw(str(scope, key, " must be a path inside its pack")); }
    return value;
}

// An optional boolean: absent is false.
fn flag(parent: json::Node&, scope: const u8[:], key: const u8[:]) -> bool {
    let node = json::member(parent, key);
    guard node else { return false; }
    let value, ok = json::as_bool(node);
    guard ok else { exception::throw(str(scope, key, " must be true or false")); }
    return value;
}

// `p` turned by the matrix `columns`, then moved by `move`.
fn posed(columns: float3[3], move: float3, p: float3) -> float3 {
    columns[0] * p.x + columns[1] * p.y + columns[2] * p.z + move
}
