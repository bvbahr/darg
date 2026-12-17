// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// How a vehicle drives, read from skelly's content: the roles and ratings of a hand-made cart, refusals of
// unsound drives and bad ratings in it, the classic 4x4 against what skelly's own drive spike reads at
// the pin (tools/skelly-golden), and the tuning that stands in for skelly's code constants.

namespace vehicle_tests;

import assembly;
import content;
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
import vehicle;
import vehicle_tuning;

let CART = "cart";
let VEHICLE = "classic_4x4";
// The cart's wheels: one box each, a 0.5 m disc 0.2 m wide about its axle.
let WHEEL_HALF = float3 { 0.1, 0.25, 0.25 };
let PART_MASS:        f32 = 10.0;
let EXACT:            f32 = 0.00001;
let CENTRE_TOLERANCE: f32 = 0.001; // m
// skelly sums the shares in f64, darg in f32.
let SHARE_TOLERANCE: f32 = 0.00001;

fn run() {
    the_cart_takes_its_roles_from_its_links();
    an_unsound_cart_is_refused();
    a_wheel_on_two_suspensions_is_coupled_by_neither();
    the_classic_4x4_drives_as_in_skelly();
    the_tuning_cites_skelly();
}

// --- the cart ------------------------------------------------------------------------------------

fn the_cart_takes_its_roles_from_its_links() {
    let text = fixtures::text(fixtures::CART_PATH);
    var registry_doc:     json::Node[>..] = [];
    var registry_decoded: u8[>..]         = [];
    var a = assembly::Assembly { .. };
    var v = vehicle::Vehicle { .. };
    var refusal: u8[>..] = [];
    fn read() {
        let registry .= parsed(text, registry_doc, registry_decoded);
        assembled(a, registry);
        vehicle::read(v, a, registry, CART);
    }
    exception::try<u8[]>(read) { message => refusal.append(message); };
    harness::check("vehicle: the cart reads", refusal.len == 0);
    guard refusal.len == 0 else {
        print("     ", refusal);
        return;
    }

    harness::check("vehicle: the cart has its four road wheels", v.wheels.len == 4);
    guard v.wheels.len == 4 else { return; }
    for w in v.wheels {
        let id = a.fittings[w.fitting].id;
        let front = id == "front_left" || id == "front_right";
        harness::check(str("vehicle: ", id, " rolls on its box's radius and width"),
                       abs(w.radius - WHEEL_HALF.y) < EXACT && abs(w.width - 2.0 * WHEEL_HALF.x) < EXACT && w.mass == PART_MASS);
        harness::check(str("vehicle: ", id, " is steered exactly when it rests on the steered axle"), w.steered == front);
        harness::check(str("vehicle: ", id, " is driven by its own axle's leg"), w.leg >= 0 && a.fittings[v.legs[w.leg].fitting].id == (if front { "front_axle" } else { "rear_axle" }));
        let brake = if front { vehicle::Brake { 500.0, 0.0 } } else { vehicle::Brake { 400.0, 600.0 } };
        harness::check(str("vehicle: ", id, " takes half its axle's brakes"),
                       abs(w.brake.pedal - brake.pedal) < EXACT && abs(w.brake.handbrake - brake.handbrake) < EXACT);
        harness::check(str("vehicle: ", id, " grips by its tyre"), w.tyre.longitudinal.friction == 0.9 && w.tyre.lateral.peak_slip == 0.2);
    }

    harness::check("vehicle: the split shares the drive between the legs, the rear first as the links come",
                   v.legs.len == 2 && abs(v.legs[0].share - 0.6) < EXACT && v.legs[0].final_drive == 5.0
                   && abs(v.legs[1].share - 0.4) < EXACT && v.legs[1].final_drive == 4.0);
    harness::check("vehicle: the coupled transfer turns its two outputs together",
                   v.outputs.len == 2 && v.outputs[0].coupling == 0 && v.outputs[1].coupling == 0
                   && v.outputs[0].legs.count == 1 && v.coupled_legs[v.outputs[0].legs.first] == 0
                   && v.outputs[1].legs.count == 1 && v.coupled_legs[v.outputs[1].legs.first] == 1);
    harness::check("vehicle: the low range is the transfer's", v.low_range == 2.0);
    harness::check("vehicle: the engine is the cart's", v.engine.idle == 800.0 && v.engine.redline == 4000.0
                   && v.engine.fuel == "diesel" && v.engine.curve.count == 3 && v.curve[v.engine.curve.first + 1] == float2 { 2500.0, 150.0 });
    var manual = false;
    match v.gearbox.shift {
        Manual m => { manual = m.shift_seconds == 0.2 && m.slip_seconds == 1.0; },
        Automatic => {},
    }
    harness::check("vehicle: the gearbox is the cart's", manual && v.gearbox.reverse == 3.5 && v.gearbox.ratios.count == 3
                   && v.ratios[v.gearbox.ratios.first + 2] == 1.0);
    harness::check("vehicle: each axle's suspension and anti-roll bar are read", v.hangers.len == 2 && v.bars.len == 1
                   && a.fittings[v.bars[0].fitting].id == "front_axle" && v.bars[0].stiffness == 5000.0);
    // Its wheels' axles are 0.3 m up and roll on 0.25 m, so they hang 0.05 m clear of y = 0.
    harness::check("vehicle: the cart stands with its wheels on the ground", abs(vehicle::standing_height(v) + 0.05) < EXACT);
    var claimed_once = true;
    for w in v.wheels { claimed_once = claimed_once && w.claims == 1; }
    let beams = vehicle::beams(v);
    harness::check("vehicle: each wheel rests on one suspension part, and the front axle makes the one beam",
                   claimed_once && beams.len == 1 && a.fittings[v.hangers[beams[0].hanger].fitting].id == "front_axle");
}

// A wheel resting on two suspension parts, skelly's unique claim: neither couples it, so the front axle,
// left with one wheel of its own, makes no beam.
fn a_wheel_on_two_suspensions_is_coupled_by_neither() {
    var text: u8[>..] = [];
    format_replaced(text, fixtures::text(fixtures::CART_PATH), "[0.6, 0.3, 1], \"supportedBy\": [\"front_axle\"]",
                    "[0.6, 0.3, 1], \"supportedBy\": [\"front_axle\", \"rear_axle\"]");
    var doc:     json::Node[>..] = [];
    var decoded: u8[>..]         = [];
    var a = assembly::Assembly { .. };
    var v = vehicle::Vehicle { .. };
    fn read() {
        let registry .= parsed(text, doc, decoded);
        assembled(a, registry);
        vehicle::read(v, a, registry, CART);
    }
    var refusal: u8[>..] = [];
    exception::try<u8[]>(read) { message => refusal.append(message); };
    harness::check(str("vehicle: the cart with a wheel on both axles reads", refusal), refusal.len == 0);
    guard refusal.len == 0 else { return; }
    var claims = 0;
    for w in v.wheels {
        if a.fittings[w.fitting].id == "front_left" { claims = w.claims; }
    }
    harness::check("vehicle: the wheel on both axles is claimed by both", claims == 2);
    harness::check("vehicle: no beam couples a wheel two suspension parts claim", vehicle::beams(v).len == 0);
}

fn an_unsound_cart_is_refused() {
    let valid = fixtures::text(fixtures::CART_PATH);
    refuses(valid, "a drive round a loop", "\"drive\": { \"from\": \"engine\" }", "\"drive\": { \"from\": \"rear_axle\" }",
            "round a loop");
    refuses(valid, "a fitting resting on itself", "{ \"id\": \"engine\", \"part\": \"cart_engine\", \"at\": [0, 0.5, 1], \"supportedBy\": [\"body\"] }",
            "{ \"id\": \"engine\", \"part\": \"cart_engine\", \"at\": [0, 0.5, 1], \"supportedBy\": [\"engine\"] }",
            "fittings[engine].supportedBy: the support runs round a cycle, engine -> engine");
    refuses(valid, "supports round a cycle of fittings", "\"at\": [0, 0.6, 0], \"supportedBy\": []",
            "\"at\": [0, 0.6, 0], \"supportedBy\": [\"transfer\"]",
            "the support runs round a cycle, body -> transfer -> gearbox -> engine -> body");
    refuses(valid, "a drive from no fitting", "\"drive\": { \"from\": \"engine\" }", "\"drive\": { \"from\": \"motor\" }",
            "gearbox].drive.from names motor, which is no other fitting");
    refuses(valid, "an output the split does not have", "\"output\": \"front\"", "\"output\": \"middle\"",
            "must name one of the outputs of transfer");
    refuses(valid, "an output of a part with no split", "\"split\": { \"front\": 0.4, \"rear\": 0.6 }, ", "",
            "which has no split");
    refuses(valid, "a split that does not sum to 1", "\"rear\": 0.6", "\"rear\": 0.7", "split: the shares must sum to 1");
    refuses(valid, "a low range only one axle passes", "[\"structure\"] }", "[\"structure\"], \"lowRange\": 3 }",
            "has a low range, so every driven axle must take its drive through it");
    refuses(valid, "gear ratios that rise", "[3, 2, 1]", "[3, 4, 1]", "gearbox.ratios[1]: ratios must fall");
    refuses(valid, "a torque curve that starts above idle", "[[800, 100]", "[[900, 100]",
            "torqueCurve must span idleRevs to redlineRevs");
    refuses(valid, "an unknown rating", "\"finalDrive\": 4,", "\"finalDrive\": 4, \"diffLock\": true,",
            "items[cart_front_axle].vehicle.diffLock is not a known key");
    refuses(valid, "a tracked part", "[\"wheel\"]", "[\"wheel\", \"track\"]", "capabilities names track");
    refuses(valid, "wheels that do not spin", "\"spin\": true", "\"spin\": false", "spin must be given exactly where the part is a wheel");
    refuses(valid, "a wheel with no tyre", "\"tyre\": {", "\"opening\": {", "part cart_wheel is a wheel with no tyre");
    refuses(valid, "an unknown suspension", "\"kind\": \"solid\"", "\"kind\": \"coil\"", "suspension.kind must be solid or bogie");
    refuses(valid, "a cart without an engine", "\"engine\": {", "\"engineVoice\": {", "no part has an engine");
    refuses(valid, "an unknown rating key", "\"finalDrive\": 5,", "\"finalDrive\": 5, \"locker\": true,", "vehicle.locker is not a known key");

    var unspun: u8[>..] = [];
    format_replaced(unspun, valid, "\"spin\": true", "\"spin\": false");
    refuses(unspun, "a cart with no road wheels", "[\"wheel\"]", "[\"structure\"]", "no part is a road wheel");
}

fn refuses(valid: u8[:], name: const u8[:], from: const u8[:], to: const u8[:], mentions: const u8[:]) {
    harness::refuses(valid, str("vehicle: ", name), from, to, mentions, read_cart);
}

// Reads the cart in `text`, for a refusal test. The error is empty on success.
fn read_cart(text: u8[:]) -> bool, u8[] {
    var doc:     json::Node[>..] = [];
    var decoded: u8[>..]         = [];
    var a = assembly::Assembly { .. };
    var v = vehicle::Vehicle { .. };
    fn read() {
        let registry .= parsed(text, doc, decoded);
        assembled(a, registry);
        vehicle::read(v, a, registry, CART);
    }
    var refusal: u8[>..] = [];
    exception::try<u8[]>(read) { message => refusal.append(message); };
    return refusal.len == 0, refusal;
}

fn parsed(text: const u8[:], doc: json::Node[>..]&, decoded: u8[>..]&) -> json::Node& {
    let root, err = json::parse(text, doc, decoded);
    guard root else { exception::throw(str(fixtures::CART_PATH, ": ", err)); }
    return root;
}

// The cart as an assembly: each fitting a 10 kg part at its place, each spinning one a wheel's box.
fn assembled(a: assembly::Assembly&, registry: json::Node&) {
    let scope = assembly::blueprint_scope_of(CART);
    json::each(content::member(assembly::blueprint_of(registry, CART), scope, "fittings")) { f =>
        let at = content::vector(f, scope, "at");
        let spin = assembly::flag(f, scope, "spin");
        let first = a.boxes.len;
        if spin { a.boxes.push(mass::Box { min: at - WHEEL_HALF, max: at + WHEEL_HALF }); }
        var fitting = assembly::Fitting { id: "", part: "", model: 0, at: at, mirror: false, spin: spin,
                                          body: mass::Body { mass: PART_MASS, centre: at,
                                                             boxes: mass::Boxes { first, a.boxes.len - first } } };
        fitting.id.append(assembly::text(f, scope, "id"));
        fitting.part.append(assembly::text(f, scope, "part"));
        a.fittings.push(fitting);
    };
}

// --- the classic 4x4 -----------------------------------------------------------------------------

fn the_classic_4x4_drives_as_in_skelly() {
    var s = sources::Sources { .. };
    var a = assembly::Assembly { .. };
    var meshes = glb::Meshes { .. };
    var v = vehicle::Vehicle { .. };
    fn load() {
        sources::locate(s);
        vehicle::load(v, a, meshes, s, VEHICLE);
    }
    var refusal: u8[>..] = [];
    exception::try<u8[]>(load) { message => refusal.append(message); };
    harness::check("vehicle: the classic 4x4 reads from the pinned sources", refusal.len == 0);
    guard refusal.len == 0 else {
        print("     ", refusal);
        return;
    }

    let golden_text = fixtures::text(fixtures::GOLDEN_PATH);
    var doc:     json::Node[>..] = [];
    var decoded: u8[>..]         = [];
    let golden_root, _ = json::parse(golden_text, doc, decoded);
    let golden = json::member(golden_root, "driving");
    guard golden else { abort(str(fixtures::GOLDEN_PATH, " has no driving")); }

    var w = 0;
    json::each(content_member(golden, "wheels")) { expected =>
        let id, _ = json::as_string(json::member(expected, "id"));
        guard w < v.wheels.len else {
            harness::check(str("vehicle: ", id, " is a road wheel"), false);
            return;
        }
        let wheel = v.wheels[w];
        let brake = json::member(expected, "brake");
        let tyre = json::member(expected, "tyre");
        harness::check(str("vehicle: road wheel ", id, " stands, rolls and weighs as in skelly"),
                       a.fittings[wheel.fitting].id == id && length(wheel.axle - vector(expected, "axle")) < CENTRE_TOLERANCE
                       && abs(wheel.radius - number(expected, "rollingRadius")) < CENTRE_TOLERANCE
                       && abs(wheel.width - number(expected, "width")) < CENTRE_TOLERANCE
                       && abs(wheel.mass - number(expected, "massKg")) < CENTRE_TOLERANCE);
        harness::check(str("vehicle: road wheel ", id, " steers, is driven and brakes as in skelly"),
                       wheel.steered == flag(expected, "steered") && wheel.leg == integer(expected, "leg")
                       && abs(wheel.brake.pedal - number(brake, "pedal")) < CENTRE_TOLERANCE
                       && abs(wheel.brake.handbrake - number(brake, "handbrake")) < CENTRE_TOLERANCE);
        harness::check(str("vehicle: road wheel ", id, " grips as in skelly"),
                       same_grip(wheel.tyre.longitudinal, json::member(tyre, "longitudinal"))
                       && same_grip(wheel.tyre.lateral, json::member(tyre, "lateral")));
        w++;
    };
    harness::check("vehicle: the 4x4 has skelly's road wheels and no other", w == v.wheels.len);

    let engine = json::member(golden, "engine");
    let fuel, _ = json::as_string(json::member(engine, "fuel"));
    var curve_same = true;
    var c = 0;
    json::each(content_member(engine, "torqueCurve")) { point =>
        curve_same = curve_same && c < v.engine.curve.count && v.curve[v.engine.curve.first + c] == float2 { number_at(point, 0), number_at(point, 1) };
        c++;
    };
    harness::check("vehicle: the engine is skelly's", v.engine.idle == number(engine, "idleRevs")
                   && v.engine.redline == number(engine, "redlineRevs") && v.engine.braking == number(engine, "brakingNm")
                   && v.engine.start_seconds == number(engine, "startSimSeconds") && v.engine.fuel == fuel
                   && curve_same && c == v.engine.curve.count);

    let gearbox = json::member(golden, "gearbox");
    var ratios_same = true;
    var r = 0;
    json::each(content_member(gearbox, "ratios")) { ratio =>
        let expected, _ = json::as_f64(ratio);
        ratios_same = ratios_same && r < v.gearbox.ratios.count && v.ratios[v.gearbox.ratios.first + r] == expected as f32;
        r++;
    };
    var shift_same = false;
    match v.gearbox.shift {
        Manual m => {
            shift_same = m.shift_seconds == number(gearbox, "shiftSimSeconds") && m.slip_seconds == number(gearbox, "slipSimSeconds");
        },
        Automatic => {},
    }
    harness::check("vehicle: the gearbox is skelly's", ratios_same && r == v.gearbox.ratios.count && shift_same
                   && v.gearbox.reverse == number(gearbox, "reverseRatio"));
    harness::check("vehicle: the low range is skelly's", abs(v.low_range - number(golden, "lowRange")) < EXACT);

    var l = 0;
    var legs_same = true;
    json::each(content_member(golden, "legs")) { expected =>
        let id, _ = json::as_string(json::member(expected, "id"));
        legs_same = legs_same && l < v.legs.len && a.fittings[v.legs[l].fitting].id == id
                    && abs(v.legs[l].share - number(expected, "share")) < EXACT
                    && v.legs[l].final_drive == number(expected, "finalDrive");
        l++;
    };
    harness::check("vehicle: the drive's legs are skelly's", legs_same && l == v.legs.len);

    // skelly's couplings are lists of outputs, each a list of legs.
    var o = 0;
    var coupling = 0;
    var couplings_same = true;
    json::each(content_member(golden, "couplings")) { outputs =>
        json::each(outputs) { legs =>
            var k = 0;
            json::each(legs) { leg =>
                let expected, _ = json::as_i64(leg);
                couplings_same = couplings_same && o < v.outputs.len && v.outputs[o].coupling == coupling
                                 && k < v.outputs[o].legs.count && v.coupled_legs[v.outputs[o].legs.first + k] == expected;
                k++;
            };
            couplings_same = couplings_same && o < v.outputs.len && k == v.outputs[o].legs.count;
            o++;
        };
        coupling++;
    };
    harness::check("vehicle: the drive's couplings are skelly's", couplings_same && o == v.outputs.len);

    let t, tuning_err = vehicle_tuning::read(vehicle_tuning::PATH, s.skelly_commit);
    harness::check(str("vehicle: the shipped tuning loads for the shares: ", tuning_err), tuning_err.len == 0);
    let shares = vehicle::static_load_shares(v, vector(json::member(golden_root, "whole"), "centreOfMass"), t.min_load_share);
    var k = 0;
    var shares_same = true;
    json::each(content_member(golden, "staticLoadShares")) { expected =>
        let share, _ = json::as_f64(expected);
        shares_same = shares_same && k < shares.len && abs(shares[k] - share as f32) < SHARE_TOLERANCE;
        k++;
    };
    harness::check("vehicle: each road wheel's static load share is skelly's", shares_same && k == shares.len);

    var hung = true;
    for wheel in v.wheels {
        let axle = if wheel.axle.z > 0.0 { "front_axle" } else { "rear_axle" };
        hung = hung && wheel.hanger >= 0 && a.fittings[v.hangers[wheel.hanger].fitting].id == axle;
    }
    harness::check("vehicle: each road wheel hangs from its own axle's suspension", hung);

    let beams = vehicle::beams(v);
    var b = 0;
    var beams_same = true;
    json::each(content_member(golden, "suspensionBeams")) { expected =>
        let id, _ = json::as_string(json::member(expected, "fittingId"));
        let ends .= content_member(expected, "ends");
        let offsets .= content_member(expected, "offsets");
        beams_same = beams_same && b < beams.len && a.fittings[v.hangers[beams[b].hanger].fitting].id == id
                     && beams[b].ends[0] == number_at(ends, 0) as i64 && beams[b].ends[1] == number_at(ends, 1) as i64
                     && beams[b].along == integer(expected, "along") && length(beams[b].pivot - vector(expected, "pivot")) < EXACT
                     && abs(beams[b].offsets.x - number_at(offsets, 0)) < EXACT && abs(beams[b].offsets.y - number_at(offsets, 1)) < EXACT
                     && beams[b].articulation == number(expected, "articulationMetres")
                     && abs(beams[b].twist_share - number(expected, "twistShare")) < SHARE_TOLERANCE;
        b++;
    };
    harness::check("vehicle: each axle's beam is skelly's", beams_same && b == beams.len);
}

fn same_grip(g: vehicle::Grip, expected: json::Node?) -> bool {
    g.friction == number(expected, "friction") && g.peak_slip == number(expected, "peakSlip")
    && g.relaxation == number(expected, "relaxationMetres")
}

// A member the golden fixture always has.
fn content_member(parent: json::Node?, key: const u8[:]) -> json::Node& {
    let found = json::member(parent, key);
    guard found else { abort(str(fixtures::GOLDEN_PATH, " has no ", key)); }
    return found;
}

fn number(n: json::Node?, key: const u8[:]) -> f32 {
    let v, _ = json::as_f64(json::member(n, key));
    return v as f32;
}

fn number_at(array: json::Node&, i: i64) -> f32 {
    let v, _ = json::as_f64(assembly::nth(array, i));
    return v as f32;
}

fn integer(n: json::Node?, key: const u8[:]) -> i64 {
    let v, _ = json::as_i64(json::member(n, key));
    return v;
}

fn flag(n: json::Node?, key: const u8[:]) -> bool {
    let v, _ = json::as_bool(json::member(n, key));
    return v;
}

fn vector(n: json::Node?, key: const u8[:]) -> float3 {
    let array = json::member(n, key);
    guard array else { return float3 { NAN, NAN, NAN }; }
    return float3 { number_at(array, 0), number_at(array, 1), number_at(array, 2) };
}

// --- the tuning ----------------------------------------------------------------------------------

// The commit the fixture's citations name.
let FIXTURE_COMMIT = "0123456789abcdef0123456789abcdef01234567";

fn the_tuning_cites_skelly() {
    var s = sources::Sources { .. };
    fn locate() { sources::locate(s); }
    var refusal: u8[>..] = [];
    exception::try<u8[]>(locate) { message => refusal.append(message); };
    let _, shipped_err = vehicle_tuning::read(vehicle_tuning::PATH, s.skelly_commit);
    harness::check("vehicle tuning: the shipped tuning loads, citing the pinned skelly commit",
                   refusal.len == 0 && shipped_err.len == 0);

    let valid = fixtures::text(fixtures::VEHICLE_TUNING_PATH);
    let t, err = vehicle_tuning::load(valid, FIXTURE_COMMIT);
    harness::check("vehicle tuning: the fixture loads", err.len == 0);
    harness::check("vehicle tuning: the fixture's values are read", t.steering_lock == 0.6 && t.spring_hz == 1.5
                   && t.damping_ratio == 0.5 && t.parked_length == 0.2 && t.drag_coefficient == 0.3
                   && t.air_density == 1.0 && t.rolling_resistance == 0.02 && t.min_load_share == 0.05 && t.bench_shift_margin == 0.07);
    let _, other_err = vehicle_tuning::load(valid, "fedcba9876543210fedcba9876543210fedcba98");
    harness::check("vehicle tuning: citations of another commit than the pinned one are refused",
                   find(other_err, "steering_lock.skelly.commit must be the skelly commit the vehicle sources pin") >= 0);

    let lock_citation = "\"skelly\": { \"commit\": \"0123456789abcdef0123456789abcdef01234567\", \"file\": \"fixture/lock.ts\", \"symbol\": \"LOCK\" }";
    tuning_refuses(valid, "a value without its source", str(",\n    ", lock_citation), "", "steering_lock.skelly is missing");
    tuning_refuses(valid, "a source as one string", lock_citation, "\"skelly\": \"fixture/lock.ts LOCK\"",
                   "steering_lock.skelly must be an object");
    tuning_refuses(valid, "a source without its commit",
                   "\"skelly\": { \"commit\": \"0123456789abcdef0123456789abcdef01234567\", \"file\": \"fixture/lock.ts\"",
                   "\"skelly\": { \"file\": \"fixture/lock.ts\"", "steering_lock.skelly.commit is missing");
    tuning_refuses(valid, "a commit cut short",
                   "\"commit\": \"0123456789abcdef0123456789abcdef01234567\", \"file\": \"fixture/lock.ts\"",
                   "\"commit\": \"01234567\", \"file\": \"fixture/lock.ts\"", "steering_lock.skelly.commit must be");
    tuning_refuses(valid, "a source without its file", "\"file\": \"fixture/lock.ts\", ", "",
                   "steering_lock.skelly.file is missing");
    tuning_refuses(valid, "an empty file", "\"fixture/lock.ts\"", "\"\"", "steering_lock.skelly.file must be a path");
    tuning_refuses(valid, "a file outside the repository", "\"fixture/lock.ts\"", "\"../lock.ts\"",
                   "steering_lock.skelly.file must be a path");
    tuning_refuses(valid, "an absolute file", "\"fixture/lock.ts\"", "\"/fixture/lock.ts\"",
                   "steering_lock.skelly.file must be a path");
    tuning_refuses(valid, "a file and a symbol in one", "\"fixture/lock.ts\"", "\"fixture/lock.ts LOCK\"",
                   "steering_lock.skelly.file must be a path");
    tuning_refuses(valid, "a source without its symbol", ", \"symbol\": \"LOCK\"", "",
                   "steering_lock.skelly.symbol is missing");
    tuning_refuses(valid, "an empty symbol", "\"symbol\": \"LOCK\"", "\"symbol\": \"\"",
                   "steering_lock.skelly.symbol must be a name");
    tuning_refuses(valid, "a symbol with an empty part", "\"SPRING.hz\"", "\"SPRING..hz\"",
                   "spring_hz.skelly.symbol must be a name");
    tuning_refuses(valid, "a symbol starting with a digit", "\"symbol\": \"LOCK\"", "\"symbol\": \"9LOCK\"",
                   "steering_lock.skelly.symbol must be a name");
    tuning_refuses(valid, "an unknown key in a source", "\"symbol\": \"LOCK\"", "\"symbol\": \"LOCK\", \"line\": 3",
                   "steering_lock.skelly.line is not a known key");
    tuning_refuses(valid, "a lock past a right angle", "\"value\": 0.6", "\"value\": 1.6", "steering_lock.value must be between");
    tuning_refuses(valid, "a spring that does not spring", "\"value\": 1.5", "\"value\": 0", "spring_hz.value must be greater than 0");
    tuning_refuses(valid, "a least share of the whole weight", "\"value\": 0.05", "\"value\": 1.0",
                   "min_load_share.value must be from 0 up to but not including 1");
    tuning_refuses(valid, "a negative shift margin", "\"value\": 0.07", "\"value\": -0.01", "bench_shift_margin.value must not be negative");
    tuning_refuses(valid, "an unknown key", "\"rolling_resistance\"", "\"rolling\"", "rolling is not a known key");
}

fn tuning_refuses(valid: u8[:], name: const u8[:], from: const u8[:], to: const u8[:], mentions: const u8[:]) {
    fn load_fixture(text: u8[:]) -> vehicle_tuning::VehicleTuning, u8[] {
        return vehicle_tuning::load(text, FIXTURE_COMMIT);
    }
    harness::refuses(valid, str("vehicle tuning: ", name), from, to, mentions, load_fixture);
}
