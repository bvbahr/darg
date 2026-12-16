// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// How an assembled vehicle drives, read as skelly's drive spike reads a build (`carModel.ts`,
// `carModelOf`): which wheels steer, which leg of the drive turns each, what its brakes hold it with, the
// engine and gears behind them, and what the wheels hang from. Every value is skelly's: its parts'
// `vehicle` blocks and the blueprint's support and drive links in vehicles.json, and the assembly's
// places and boxes. A role follows the links and capabilities, never a part's name, so a blueprint that
// moves a wheel to another axle moves its role with it. What skelly keeps only in code is darg's tuning
// (vehicle_tuning.goose).

namespace vehicle;

import assembly;
import content;
import exception;
import glb;
import json;
import math;
import sources;
import std;
import vec;

let NONE = -1;

// The output of a part with a final drive that goes to its own wheels (skelly's `OWN_WHEELS`).
let OWN_WHEELS = "wheels";

// The keys of a part's `vehicle` block: those darg reads, then those it leaves to skelly's game on purpose
// (what a part drops and blocks, how it sounds and opens). Another key is refused, so a skelly pin that
// adds a rating is seen rather than dropped.
let VEHICLE_KEYS = ["capabilities", "engine", "gearbox", "split", "coupled", "lowRange", "finalDrive", "brake",
                    "tyre", "suspension", "antiRoll", "drops", "obstruction", "opening", "engineVoice", "tyreVoice"];

// How far a split's shares may sum from 1, as JSON decimals sum in floating point.
let SPLIT_TOLERANCE = 0.000001;

type Name = u8[..64];

struct Span { first: i64, count: i64 }

// How a tyre grips along one axis: friction as a multiple of load at the peak slip, reached over the
// relaxation length (metres).
struct Grip { friction: f32, peak_slip: f32, relaxation: f32 }

struct Tyre { longitudinal: Grip, lateral: Grip }

// The most torque a wheel's brakes hold it back with, in N m: with the pedal down, and with the handbrake
// on (0 where no handbrake reaches it).
struct Brake { pedal: f32, handbrake: f32 }

struct Wheel {
    fitting: i64,    // into the assembly's fittings
    axle:    float3,
    radius:  f32,    // rolling radius, m
    width:   f32,    // m
    mass:    f32,    // kg
    tyre:    Tyre,
    steered: bool,
    leg:     i64,    // the leg of the drive that turns it, or NONE
    hanger:  i64,    // the suspension it hangs from, or NONE
    claims:  i64,    // the parts with a suspension or an anti-roll bar that carry it
    brake:   Brake,
}

// A part with a final drive that the engine's drive reaches, and its share of the gearbox's output torque.
struct Leg { fitting: i64, share: f32, final_drive: f32 }

// One output of a part that turns its outputs together: the legs behind it, in `Vehicle.coupled_legs`.
// The outputs of one coupling turn together.
struct Output { coupling: i64, legs: Span }

struct Engine {
    idle:          f32,   // rpm
    redline:       f32,   // rpm
    braking:       f32,   // N m at the redline with the throttle shut, none at idle
    start_seconds: f32,
    fuel:          Name,
    curve:         Span,  // torque points (rpm, N m), revs rising
}

enum Shift { Manual { shift_seconds: f32, slip_seconds: f32 }, Automatic { margin: f32 } }

struct Gearbox { ratios: Span, reverse: f32, shift: Shift }

enum Suspension { Solid { articulation: f32, spring_track: f32 }, Bogie { articulation: f32, pivot: float3 } }

// A part's suspension; the wheels resting on it hang from it.
struct Hanger { fitting: i64, suspension: Suspension }

// Two wheels a hanger's beam joins, as skelly's suspensionOf (vehicleSuspension.ts) lays it: a solid axle's
// far (+x) and near wheel, or one side of a bogie's front and back wheel. The beam turns about `pivot`;
// each end sits `offsets` from it along `along` (0, x across, for an axle; 2, z along, for a bogie), the
// first end's positive. `twist_share` is the share of the roll stiffness its springs give against springs
// at the wheels: their spacing over the track, squared, for an axle; none for a bogie, which turns freely.
struct Beam {
    hanger:       i64,
    ends:         i64[2],
    along:        i64,
    pivot:        float3,
    offsets:      float2,
    articulation: f32,
    twist_share:  f32,
}

// A part's anti-roll bar across the wheels it carries: N/m and N s/m.
struct Bar { fitting: i64, stiffness: f32, damping: f32 }

root struct Vehicle {
    wheels:       Wheel[>..]  = [],
    engine:       Engine      = default<Engine>(),
    gearbox:      Gearbox     = default<Gearbox>(),
    low_range:    f32         = 1.0, // what the low range gears every leg down by; 1 with no part that has one
    legs:         Leg[>..]    = [],
    outputs:      Output[>..] = [],  // the couplings' outputs, each coupling's together
    coupled_legs: i64[>..]    = [],
    hangers:      Hanger[>..] = [],
    bars:         Bar[>..]    = [],
    curve:        float2[>..] = [],  // the engine's torque points
    ratios:       f32[>..]    = [],  // the gearbox's forward ratios, falling
}

// Assembles `vehicle` from the pinned sources into `a` and `meshes`, and reads how it drives into `v`.
// Throws a message naming the file and the field it refuses.
fn load(v: Vehicle&, a: assembly::Assembly&, meshes: glb::Meshes&, s: sources::Sources&, vehicle: const u8[:]) {
    var text:    u8[>..]         = [];
    var doc:     json::Node[>..] = [];
    var decoded: u8[>..]         = [];
    let registry .= assembly::registry(s, text, doc, decoded);
    assembly::load(a, meshes, s, registry, vehicle);
    read(v, a, registry, vehicle);
}

// Reads how `vehicle` of skelly's registry `vehicles` (vehicles.json, parsed) drives into `v`, `a` being
// its assembly. Throws a message naming the file and the field it refuses.
fn read(v: Vehicle&, a: assembly::Assembly&, vehicles: json::Node&, vehicle: const u8[:]) {
    let scope = assembly::blueprint_scope_of(vehicle);
    let fittings .= content::member(assembly::blueprint_of(vehicles, vehicle), scope, "fittings");
    let items .= content::member(vehicles, str(assembly::VEHICLES, ": "), "items");
    var p = Parts { .. };
    for i in a.fittings.len {
        let next = part(p, v, a, i, fittings, items, scope);
        p.parts.push(next);
    }
    supports_end(p, a, scope);
    admit(p, a, scope);
    plan(v, p, scope);
    roll(v, p, a, scope);
}

// How far the vehicle's frame must rise for it to stand on level ground at y = 0: until its lowest road
// wheel touches.
fn standing_height(v: Vehicle&) -> f32 {
    var lowest: f32 = INF;
    for w in v.wheels { lowest = min(lowest, w.axle.y - w.radius); }
    return -lowest;
}

// Each road wheel's share of the weight of a body with its centre of mass at `centre`, standing on
// level ground, by skelly's lever rule (`vehicleWeight.ts`, `staticLoadShares`): even, then tilted
// along x and along z until the shares balance on the centre, and none below `least`. Every road wheel
// darg rolls stands, so none is left out as skelly leaves out a track's hanging ones.
fn static_load_shares(v: Vehicle&, centre: float3, least: f32) -> f32[] {
    let n = v.wheels.len as f32;
    var mean = float3_0;
    for w in v.wheels { mean = mean + w.axle / n; }
    var spread = float3_0;
    for w in v.wheels {
        let d = w.axle - mean;
        spread = spread + d * d;
    }
    let lever_x = if spread.x > 0.0 { (centre.x - mean.x) / spread.x } else { 0.0 };
    let lever_z = if spread.z > 0.0 { (centre.z - mean.z) / spread.z } else { 0.0 };
    var shares: f32[>..] = [];
    var total:  f32      = 0.0;
    for w in v.wheels {
        let share = max(least, 1.0 / n + lever_x * (w.axle.x - mean.x) + lever_z * (w.axle.z - mean.z));
        shares.push(share);
        total += share;
    }
    for i in shares.len { shares[i] /= total; }
    return shares;
}

// The beams the hangers make of the road wheels, by skelly's suspensionOf. A hanger that carries the wrong
// wheels makes none, and its wheels hang on their own springs, as skelly leaves them; the parts riding a
// beam are not read, as darg's chassis is one rigid body. A wheel that more than one part with a
// suspension or an anti-roll bar carries is coupled by none of them, as skelly will not choose between
// them.
fn beams(v: Vehicle&) -> Beam[] {
    var out: Beam[>..] = [];
    for h, i in v.hangers {
        var carried: i64[>..] = [];
        for w, k in v.wheels { if w.hanger == i && w.claims == 1 { carried.push(k); } }
        match h.suspension {
            Solid solid => {
                guard carried.len == 2 else { continue; }
                let first_far = v.wheels[carried[0]].axle.x > v.wheels[carried[1]].axle.x;
                let far = if first_far { carried[0] } else { carried[1] };
                let near = if first_far { carried[1] } else { carried[0] };
                let left = v.wheels[far].axle;
                let right = v.wheels[near].axle;
                let track = left.x - right.x;
                guard left.x > 0.0 && right.x < 0.0 && solid.spring_track <= track else { continue; }
                let spacing = solid.spring_track / track;
                let beam = beam_of(v, i, [far, near], 0, (left + right) / 2.0, solid.articulation, spacing * spacing);
                if beam.offsets.x > 0.0 && beam.offsets.y < 0.0 { out.push(beam); }
            },
            Bogie bogie => {
                var centred = false;
                for k in carried { centred = centred || v.wheels[k].axle.x == bogie.pivot.x; }
                guard !centred else { continue; }
                for side in [1.0, -1.0] {
                    var front = NONE;
                    var back = NONE;
                    var count = 0;
                    for k in carried {
                        guard (v.wheels[k].axle.x - bogie.pivot.x) * side > 0.0 else { continue; }
                        count++;
                        if front == NONE || v.wheels[k].axle.z > v.wheels[front].axle.z { front = k; }
                        if back == NONE || v.wheels[k].axle.z < v.wheels[back].axle.z { back = k; }
                    }
                    guard count == 2 else { continue; }
                    let beam = beam_of(v, i, [front, back], 2, bogie.pivot, bogie.articulation, 0.0);
                    if beam.offsets.x > 0.0 && beam.offsets.y < 0.0 { out.push(beam); }
                }
            },
        }
    }
    return out;
}

fn beam_of(v: Vehicle&, hanger: i64, ends: i64[2], along: i64, pivot: float3, articulation: f32, twist_share: f32) -> Beam {
    let offsets = float2 { on_axis(v.wheels[ends[0]].axle - pivot, along), on_axis(v.wheels[ends[1]].axle - pivot, along) };
    return Beam { hanger: hanger, ends: ends, along: along, pivot: pivot, offsets: offsets, articulation: articulation,
                  twist_share: twist_share };
}

// The component of `p` on axis 0 (x), 1 (y) or 2 (z).
fn on_axis(p: float3, axis: i64) -> f32 {
    return if axis == 0 { p.x } else if axis == 1 { p.y } else { p.z };
}

// --- each part's links and ratings ---------------------------------------------------------------

// A fitting's links and its part's ratings, as read; a rating that is positive by skelly's schema is 0
// where the part has none.
struct Part {
    supports:    Span,  // the fittings it rests on, in `Parts.supports`
    from:        i64,   // the fitting its drive comes from, or NONE
    output:      Name,  // the output of `from` it takes, or empty
    steered:     bool,  // carries the `steered` capability
    wheel:       bool,  // carries the `wheel` capability
    engine:      i64,   // in `Parts.engines`, or NONE
    gearbox:     i64,   // in `Parts.gearboxes`, or NONE
    final_drive: f32,
    split:       Span,  // the outputs it divides the drive between, in `Parts.splits`
    coupled:     bool,
    low_range:   f32,
    brake:       Brake,
    tyre:        Tyre,
    has_tyre:    bool,
}

struct Share { output: Name, share: f32 }

root struct Parts {
    parts:     Part[>..]    = [],
    supports:  i64[>..]     = [],
    splits:    Share[>..]   = [],
    engines:   Engine[>..]  = [],
    gearboxes: Gearbox[>..] = [],
    curve:     float2[>..]  = [],
    ratios:    f32[>..]     = [],
}

fn part(p: Parts&, v: Vehicle&, a: assembly::Assembly&, i: i64, fittings: json::Node&, items: json::Node&,
        blueprint_scope: const u8[:]) -> Part {
    let f = a.fittings[i];
    let fitting .= assembly::by_id(fittings, f.id, str(blueprint_scope, "fittings has no ", f.id));
    let scope = str(blueprint_scope, "fittings[", f.id, "].");
    var result = Part { supports: Span { p.supports.len, 0 }, from: NONE, output: "", steered: false, wheel: false,
                        engine:  NONE, gearbox: NONE, final_drive: 0.0, split: Span { p.splits.len, 0 },
                        coupled: false, low_range: 0.0, brake: Brake { 0.0, 0.0 }, tyre: default<Tyre>(),
                        has_tyre: false };
    if json::member(fitting, "supportedBy") {
        json::each(array(fitting, scope, "supportedBy")) { s =>
            let support, ok = json::as_string(s);
            guard ok else { exception::throw(str(scope, "supportedBy must hold fitting ids")); }
            p.supports.push(index_of(a, support, str(scope, "supportedBy names ", support, ", which is no fitting")));
        };
        result.supports.count = p.supports.len - result.supports.first;
    }
    if json::member(fitting, "drive") {
        let drive .= content::object(fitting, scope, "drive");
        let drive_scope = str(scope, "drive.");
        content::only_keys(drive, drive_scope, ["from", "output"]);
        let from = assembly::text(drive, drive_scope, "from");
        let missing = str(drive_scope, "from names ", from, ", which is no other fitting");
        result.from = index_of(a, from, missing);
        guard result.from != i else { exception::throw(copy(missing)); }
        if json::member(drive, "output") { result.output.append(assembly::name(drive, drive_scope, "output")); }
    }

    let item .= assembly::by_id(items, f.part, str(assembly::VEHICLES, ": items has no ", f.part));
    let ratings = json::member(item, "vehicle");
    guard ratings else { return result; }
    let at = str(assembly::VEHICLES, ": items[", f.part, "].vehicle.");
    content::only_keys(ratings, at, VEHICLE_KEYS);
    json::each(array(ratings, at, "capabilities")) { c =>
        let capability, ok = json::as_string(c);
        guard ok else { exception::throw(str(at, "capabilities must hold names")); }
        guard capability != "track" else { exception::throw(str(at, "capabilities names track, which darg does not run")); }
        if capability == "steered" { result.steered = true; }
        if capability == "wheel" { result.wheel = true; }
    };
    if json::member(ratings, "engine") {
        result.engine = p.engines.len;
        let read = engine(p, content::object(ratings, at, "engine"), str(at, "engine."));
        p.engines.push(read);
    }
    if json::member(ratings, "gearbox") {
        result.gearbox = p.gearboxes.len;
        let read = gearbox(p, content::object(ratings, at, "gearbox"), str(at, "gearbox."));
        p.gearboxes.push(read);
    }
    if json::member(ratings, "split") { result.split = split(p, content::object(ratings, at, "split"), str(at, "split.")); }
    result.coupled = assembly::flag(ratings, at, "coupled");
    if json::member(ratings, "lowRange") { result.low_range = content::positive(ratings, at, "lowRange"); }
    if json::member(ratings, "finalDrive") { result.final_drive = content::positive(ratings, at, "finalDrive"); }
    if json::member(ratings, "brake") {
        let brake .= content::object(ratings, at, "brake");
        let brake_scope = str(at, "brake.");
        content::only_keys(brake, brake_scope, ["torqueNewtonMetres", "handbrakeNewtonMetres"]);
        result.brake.pedal = content::positive(brake, brake_scope, "torqueNewtonMetres");
        if json::member(brake, "handbrakeNewtonMetres") {
            result.brake.handbrake = content::positive(brake, brake_scope, "handbrakeNewtonMetres");
        }
    }
    if json::member(ratings, "tyre") {
        let tyre .= content::object(ratings, at, "tyre");
        let tyre_scope = str(at, "tyre.");
        content::only_keys(tyre, tyre_scope, ["longitudinal", "lateral"]);
        result.tyre = Tyre { longitudinal: grip(tyre, tyre_scope, "longitudinal"), lateral: grip(tyre, tyre_scope, "lateral") };
        result.has_tyre = true;
    }
    if json::member(ratings, "suspension") {
        v.hangers.push(Hanger { fitting: i, suspension: suspension(content::object(ratings, at, "suspension"), str(at, "suspension.")) });
    }
    if json::member(ratings, "antiRoll") {
        let bar .= content::object(ratings, at, "antiRoll");
        let bar_scope = str(at, "antiRoll.");
        content::only_keys(bar, bar_scope, ["stiffnessNewtonsPerMetre", "dampingNewtonSimSecondsPerMetre"]);
        v.bars.push(Bar { fitting: i, stiffness: content::positive(bar, bar_scope, "stiffnessNewtonsPerMetre"),
                          damping: content::positive(bar, bar_scope, "dampingNewtonSimSecondsPerMetre") });
    }
    return result;
}

fn engine(p: Parts&, e: json::Node&, scope: const u8[:]) -> Engine {
    content::only_keys(e, scope, ["idleRevs", "redlineRevs", "torqueCurve", "brakingNm", "startSimSeconds", "fuel"]);
    var result = Engine { idle: content::positive(e, scope, "idleRevs"), redline: content::positive(e, scope, "redlineRevs"),
                          braking:       content::non_negative(e, scope, "brakingNm"),
                          start_seconds: content::positive(e, scope, "startSimSeconds"), fuel: "",
                          curve: Span { p.curve.len, 0 } };
    result.fuel.append(assembly::name(e, scope, "fuel"));
    guard result.idle < result.redline else { exception::throw(str(scope, "idleRevs must be below redlineRevs")); }
    json::each(array(e, scope, "torqueCurve")) { point =>
        let point_scope = str(scope, "torqueCurve[", result.curve.count, "]");
        let revs_torque = pair(point, point_scope);
        guard revs_torque.x > 0.0 && revs_torque.y >= 0.0 else {
            exception::throw(str(point_scope, " must be revs above 0 and a torque not below 0"));
        }
        guard result.curve.count == 0 || revs_torque.x > p.curve[p.curve.len - 1].x else {
            exception::throw(str(point_scope, ": revs must rise"));
        }
        p.curve.push(revs_torque);
        result.curve.count++;
    };
    guard result.curve.count >= 2 else { exception::throw(str(scope, "torqueCurve needs at least two points")); }
    guard p.curve[result.curve.first].x <= result.idle && p.curve[p.curve.len - 1].x >= result.redline else {
        exception::throw(str(scope, "torqueCurve must span idleRevs to redlineRevs"));
    }
    return result;
}

fn gearbox(p: Parts&, g: json::Node&, scope: const u8[:]) -> Gearbox {
    let shift = assembly::text(g, scope, "shift");
    var result = Gearbox { ratios: Span { p.ratios.len, 0 }, reverse: 0.0, shift: Shift.Automatic { margin: 0.0 } };
    if shift == "manual" {
        content::only_keys(g, scope, ["shift", "ratios", "reverseRatio", "shiftSimSeconds", "slipSimSeconds"]);
        result.shift = Shift.Manual { shift_seconds: content::non_negative(g, scope, "shiftSimSeconds"),
                                      slip_seconds: content::positive(g, scope, "slipSimSeconds") };
    } else if shift == "automatic" {
        content::only_keys(g, scope, ["shift", "ratios", "reverseRatio", "shiftMargin"]);
        result.shift = Shift.Automatic { margin: content::non_negative(g, scope, "shiftMargin") };
    } else {
        exception::throw(str(scope, "shift must be manual or automatic"));
    }
    result.reverse = content::positive(g, scope, "reverseRatio");
    json::each(array(g, scope, "ratios")) { r =>
        let ratio_scope = str(scope, "ratios[", result.ratios.count, "]");
        let ratio = number(r, ratio_scope);
        guard ratio > 0.0 else { exception::throw(str(ratio_scope, " must be greater than 0")); }
        guard result.ratios.count == 0 || ratio < p.ratios[p.ratios.len - 1] else {
            exception::throw(str(ratio_scope, ": ratios must fall"));
        }
        p.ratios.push(ratio);
        result.ratios.count++;
    };
    guard result.ratios.count > 0 else { exception::throw(str(scope, "ratios needs at least one gear")); }
    return result;
}

// The outputs a part divides the drive between, and the share of each.
fn split(p: Parts&, s: json::Node&, scope: const u8[:]) -> Span {
    let result = Span { p.splits.len, 0 };
    var sum: f64 = 0.0;
    json::each(s) { output =>
        guard output.key.len > 0 && output.key.len <= 64 else { exception::throw(str(scope, "an output name must be 1 to 64 bytes")); }
        for k in p.splits.len - result.first {
            guard p.splits[result.first + k].output != output.key else { exception::throw(str(scope, output.key, " is given twice")); }
        }
        var share = Share { output: "", share: content::share(s, scope, output.key) };
        share.output.append(output.key);
        p.splits.push(share);
        let exact, _ = json::as_f64(output);
        sum += exact;
    };
    let count = p.splits.len - result.first;
    guard count >= 2 else { exception::throw(str(scope[..scope.len - 1], " needs at least two outputs")); }
    guard abs(sum - 1.0) < SPLIT_TOLERANCE else { exception::throw(str(scope[..scope.len - 1], ": the shares must sum to 1")); }
    return Span { result.first, count };
}

fn grip(tyre: json::Node&, scope: const u8[:], axis: const u8[:]) -> Grip {
    let g .= content::object(tyre, scope, axis);
    let at = str(scope, axis, ".");
    content::only_keys(g, at, ["friction", "peakSlip", "relaxationMetres"]);
    return Grip { friction: content::positive(g, at, "friction"), peak_slip: content::positive(g, at, "peakSlip"),
                  relaxation: content::positive(g, at, "relaxationMetres") };
}

fn suspension(s: json::Node&, scope: const u8[:]) -> Suspension {
    let kind = assembly::text(s, scope, "kind");
    if kind == "solid" {
        content::only_keys(s, scope, ["kind", "articulationMetres", "springTrackMetres"]);
        return Suspension.Solid { articulation: content::positive(s, scope, "articulationMetres"),
                                  spring_track: content::positive(s, scope, "springTrackMetres") };
    }
    guard kind == "bogie" else { exception::throw(str(scope, "kind must be solid or bogie")); }
    content::only_keys(s, scope, ["kind", "articulationMetres", "pivot"]);
    return Suspension.Bogie { articulation: content::positive(s, scope, "articulationMetres"),
                              pivot: content::vector(s, scope, "pivot") };
}

// --- the support graph, checked as skelly checks it (`vehicleBlueprint.ts`, `supportProblems`) -----

// A fitting on the depth-first walk of the support graph, and the next of its supports to follow.
struct Climb { fitting: i64, next: i64 }

// Every chain of supports ends: no fitting rests, however far down its chain, on itself. The roles that
// pass down the chains (`rest_on`) would otherwise settle on a build skelly refuses. A support that names
// no fitting was refused as it was read.
fn supports_end(p: Parts&, a: assembly::Assembly&, scope: const u8[:]) {
    var climbing: bool[>..] = [];
    var ended:    bool[>..] = [];
    for i in p.parts.len {
        climbing.push(false);
        ended.push(false);
    }
    var path: Climb[>..] = [];
    for start in p.parts.len {
        guard !ended[start] else { continue; }
        climbing[start] = true;
        path.push(Climb { fitting: start, next: 0 });
        while path.len > 0 {
            let top = path.len - 1;
            let at = path[top];
            let supports = p.parts[at.fitting].supports;
            if at.next == supports.count {
                climbing[at.fitting] = false;
                ended[at.fitting] = true;
                path.pop();
                continue;
            }
            path[top].next++;
            let on = p.supports[supports.first + at.next];
            if climbing[on] {
                var cycle: u8[>..] = [];
                var from = top;
                while path[from].fitting != on { from--; }
                for k in from..path.len { cycle.append(str(a.fittings[path[k].fitting].id, " -> ")); }
                cycle.append(a.fittings[on].id);
                exception::throw(str(scope, "fittings[", a.fittings[on].id, "].supportedBy: the support runs round a cycle, ",
                                     cycle));
            }
            if !ended[on] {
                climbing[on] = true;
                path.push(Climb { fitting: on, next: 0 });
            }
        }
    }
}

// --- the drive's links, admitted as skelly admits them (`vehicleDriveline.ts`, `admitDrive`) -------

fn admit(p: Parts&, a: assembly::Assembly&, scope: const u8[:]) {
    // The links first: the part rules follow them back towards the engine, which ends only on sound ones.
    for i in p.parts.len {
        let part = p.parts[i];
        guard part.from != NONE else { continue; }
        let at = str(scope, "fittings[", a.fittings[i].id, "].drive.");
        var on = part.from;
        var steps = 0;
        while on != NONE {
            guard on != i && steps <= p.parts.len else { exception::throw(str(at, "from: the drive runs round a loop")); }
            on = p.parts[on].from;
            steps++;
        }
        guard part.output != OWN_WHEELS else {
            exception::throw(str(at, "output names ", OWN_WHEELS, ", which is the part's own wheels and no output to a fitting"));
        }
        let source = p.parts[part.from];
        if source.split.count > 0 {
            guard split_has(p, source, part.output) else {
                exception::throw(str(at, "output must name one of the outputs of ", a.fittings[part.from].id));
            }
        } else {
            guard part.output.len == 0 else {
                exception::throw(str(at, "output names an output of ", a.fittings[part.from].id, ", which has no split"));
            }
        }
    }
    for i in p.parts.len {
        let part = p.parts[i];
        let at = str(scope, "fittings[", a.fittings[i].id, "].");
        var fed = 0;
        var fed_without_final_drive = false;
        for child in p.parts {
            if child.from == i {
                fed++;
                fed_without_final_drive = fed_without_final_drive || child.final_drive == 0.0;
            }
        }
        if part.final_drive > 0.0 && (part.split.count > 0 || fed > 0) {
            guard split_has(p, part, OWN_WHEELS) else {
                exception::throw(str(at, "shares the drive with its own wheels, so its split needs a \"", OWN_WHEELS, "\" output"));
            }
        }
        // Only the wheel ends sharing an axle are divided by an open differential; any other division is the
        // part's to declare.
        guard part.split.count > 0 || fed <= 1 || !fed_without_final_drive else {
            exception::throw(str(at, "divides the drive between fittings and needs a split to say how"));
        }
    }
    // The plan has one low range for the whole drive, so a part that geared down only the axles behind it
    // would be taken for one that gears them all.
    for i in p.parts.len {
        guard p.parts[i].low_range > 0.0 else { continue; }
        for j in p.parts.len {
            guard p.parts[j].final_drive > 0.0 else { continue; }
            var on = j;
            var engine = false;
            var through = false;
            while on != NONE {
                engine = engine || p.parts[on].engine != NONE;
                through = through || on == i;
                on = p.parts[on].from;
            }
            guard !engine || through else {
                exception::throw(str(scope, "fittings[", a.fittings[i].id, "] has a low range, so every driven axle must take its drive through it"));
            }
        }
    }
}

fn split_has(p: Parts&, part: Part, output: const u8[:]) -> bool {
    for k in part.split.count {
        if p.splits[part.split.first + k].output == output { return true; }
    }
    return false;
}

fn split_share(p: Parts&, part: Part, output: const u8[:]) -> f32 {
    for k in part.split.count {
        if p.splits[part.split.first + k].output == output { return p.splits[part.split.first + k].share; }
    }
    return 0.0;
}

// --- the plan: what the engine drives, as skelly's `drivePlanOf` ---------------------------------------

// The plan's working state: the outputs of each coupling as made, the legs each output reaches, and what
// gears the drive.
struct Member { output: i64, leg: i64 }

// A fitting a part feeds: its weight in the part's division of the drive, and where its legs go.
struct Child { node: i64, weight: f32, within: Span, joins: i64 }

root struct Plan {
    output_couplings: i64[>..]    = [], // the coupling each output made belongs to
    members:          Member[>..] = [],
    reached:          i64[>..]    = [], // lists of outputs a visit's legs belong to
    children:         Child[>..]  = [], // each visited part's feeds, as the walk works them out
    couplings:        i64         = 0,
    gearbox:          i64         = NONE,
    low_range:        f32         = 1.0,
}

fn plan(v: Vehicle&, p: Parts&, scope: const u8[:]) {
    // The first engine in the build is the one that drives it.
    var engine = NONE;
    for i in p.parts.len {
        if engine == NONE && p.parts[i].engine != NONE { engine = i; }
    }
    guard engine != NONE else { exception::throw(str(scope, "fittings: no part has an engine, so nothing drives the wheels")); }
    var pl = Plan { .. };
    walk(p, pl, v, engine);
    guard pl.gearbox != NONE && v.legs.len > 0 else {
        exception::throw(str(scope, "fittings: the engine's drive reaches no final drive through a gearbox"));
    }

    let driving = p.engines[p.parts[engine].engine];
    v.engine = driving;
    v.engine.curve = Span { v.curve.len, driving.curve.count };
    v.curve.append(p.curve[driving.curve.first..driving.curve.first + driving.curve.count]);
    let box = p.gearboxes[pl.gearbox];
    v.gearbox = box;
    v.gearbox.ratios = Span { v.ratios.len, box.ratios.count };
    v.ratios.append(p.ratios[box.ratios.first..box.ratios.first + box.ratios.count]);
    v.low_range = pl.low_range;

    // A coupling joins only outputs that reach a leg, and only one with two or more such outputs couples
    // anything.
    var kept_couplings = 0;
    for c in pl.couplings {
        var reaching = 0;
        for o in pl.output_couplings.len {
            if pl.output_couplings[o] == c && legs_behind(pl, o) > 0 { reaching++; }
        }
        guard reaching > 1 else { continue; }
        for o in pl.output_couplings.len {
            guard pl.output_couplings[o] == c && legs_behind(pl, o) > 0 else { continue; }
            let first = v.coupled_legs.len;
            for m in pl.members {
                if m.output == o { v.coupled_legs.push(m.leg); }
            }
            v.outputs.push(Output { coupling: kept_couplings, legs: Span { first, v.coupled_legs.len - first } });
        }
        kept_couplings++;
    }
}

fn legs_behind(pl: Plan&, output: i64) -> i64 {
    var count = 0;
    for m in pl.members {
        if m.output == output { count++; }
    }
    return count;
}

// A part the walk has still to visit: the share of the gearbox's output it takes, whether a gearbox stands
// ahead of it, the coupling outputs its legs belong to (in `Plan.reached`), and the coupling whose output
// it is fed alone from, or NONE (skelly's `DriveReach`).
struct Visit { node: i64, share: f32, past: bool, within: Span, joins: i64 }

// Walks the drive from the engine depth first, each part's feeds in the order the blueprint lists them, as
// skelly's recursive walk does. Admission refused loops, so the walk ends.
fn walk(p: Parts&, pl: Plan&, v: Vehicle&, engine: i64) {
    var visits: Visit[>..<] = [];
    visits.push(Visit { node: engine, share: 1.0, past: false, within: Span { 0, 0 }, joins: NONE });
    while visits.len > 0 {
        let visit = visits.pop();
        let part = p.parts[visit.node];
        if !visit.past && part.gearbox != NONE { pl.gearbox = part.gearbox; }
        // Reductions one behind another multiply, as a box with one built in ahead of a two-speed case would.
        if part.low_range > 0.0 { pl.low_range *= part.low_range; }
        let geared = visit.past || part.gearbox != NONE;

        // What it passes to each fitting it feeds and to its own wheels: by its split, or else equally, which
        // is an open differential. An output nothing is fed from gives its share to the others.
        let children = pl.children.len;
        for j in p.parts.len {
            if p.parts[j].from == visit.node { pl.children.push(Child { node: j, weight: 0.0, within: Span { 0, 0 }, joins: NONE }); }
        }
        var own: f32 = 0.0;
        if geared && part.final_drive > 0.0 { own = if part.split.count > 0 { split_share(p, part, OWN_WHEELS) } else { 1.0 }; }
        var total = own;
        for k in children..pl.children.len {
            let output = p.parts[pl.children[k].node].output;
            var on_output = 0;
            for d in children..pl.children.len {
                if p.parts[pl.children[d].node].output == output { on_output++; }
            }
            pl.children[k].weight = if part.split.count > 0 { split_share(p, part, output) / on_output } else { 1.0 };
            total += pl.children[k].weight;
        }
        let own_share = if total > 0.0 { own / total } else { 0.0 };

        if !part.coupled && own_share == 0.0 && pl.children.len - children == 1 {
            // A part that only carries the drive on has no place of its own: the fitting it feeds stands where
            // it does.
            pl.children[children].within = visit.within;
            pl.children[children].joins = visit.joins;
        } else {
            let outputs = if !part.coupled { NONE } else if visit.joins != NONE { visit.joins } else { new_coupling(pl) };
            var placed = visit.within;
            if !part.coupled && visit.joins != NONE { placed = reached_with(pl, placed, new_output(pl, visit.joins)); }
            if visit.share * own_share > 0.0 && part.final_drive > 0.0 {
                let leg = v.legs.len;
                v.legs.push(Leg { fitting: visit.node, share: visit.share * own_share, final_drive: part.final_drive });
                for o in placed.count { pl.members.push(Member { output: pl.reached[placed.first + o], leg: leg }); }
                if outputs != NONE { pl.members.push(Member { output: new_output(pl, outputs), leg: leg }); }
            }
            // Where each fed fitting's legs go: a fitting alone on its output of a coupling joins that output
            // with its own; those sharing an output share one new output of it.
            for k in children..pl.children.len {
                let output = p.parts[pl.children[k].node].output;
                var alone = true;
                var earlier = NONE;
                for e in children..pl.children.len {
                    if e != k && p.parts[pl.children[e].node].output == output { alone = false; }
                    if e < k && earlier == NONE && p.parts[pl.children[e].node].output == output { earlier = e; }
                }
                if outputs == NONE || alone {
                    pl.children[k].within = placed;
                    pl.children[k].joins = outputs;
                } else if earlier != NONE {
                    pl.children[k].within = pl.children[earlier].within;
                } else {
                    pl.children[k].within = reached_with(pl, placed, new_output(pl, outputs));
                }
            }
        }
        // Pushed last first, so the first fed is walked first and whole.
        var k = pl.children.len;
        while k > children {
            k--;
            let child = pl.children[k];
            visits.push(Visit { node: child.node, share: if total > 0.0 { visit.share * child.weight / total } else { 0.0 },
                                past: geared, within: child.within, joins: child.joins });
        }
    }
}

// The outputs in `within` and one more, as a new list in `Plan.reached`.
fn reached_with(pl: Plan&, within: Span, output: i64) -> Span {
    let first = pl.reached.len;
    for o in within.count { pl.reached.push(pl.reached[within.first + o]); }
    pl.reached.push(output);
    return Span { first, within.count + 1 };
}

fn new_coupling(pl: Plan&) -> i64 {
    pl.couplings++;
    return pl.couplings - 1;
}

fn new_output(pl: Plan&, coupling: i64) -> i64 {
    pl.output_couplings.push(coupling);
    return pl.output_couplings.len - 1;
}

// --- the road wheels -------------------------------------------------------------------------------

fn roll(v: Vehicle&, p: Parts&, a: assembly::Assembly&, scope: const u8[:]) {
    // A wheel takes its roles down its support chain: one resting on a steered part is steered, one
    // resting on a leg's part is driven by that leg, and one resting on a part with a suspension hangs
    // from it.
    var steered: bool[>..] = [];
    for part in p.parts { steered.push(part.steered); }
    rest_on(p, steered);
    let carried = resting_on(p, v.legs.len) { l => v.legs[l].fitting };
    let hung = resting_on(p, v.hangers.len) { h => v.hangers[h].fitting };
    let claimants = claimants_of(v);
    let claimed = resting_on(p, claimants.len) { c => claimants[c] };

    for i in p.parts.len {
        let part = p.parts[i];
        let f = a.fittings[i];
        let at = str(scope, "fittings[", f.id, "].");
        guard part.wheel == f.spin else {
            exception::throw(str(at, "spin must be given exactly where the part is a wheel: darg rolls road wheels alone"));
        }
        guard part.wheel else { continue; }
        guard part.has_tyre else { exception::throw(str(at, "part ", f.part, " is a wheel with no tyre")); }
        let leg = first_resting(carried, v.legs.len, p.parts.len, i);
        let hanger = first_resting(hung, v.hangers.len, p.parts.len, i);
        var lowest:  f32 = INF;
        var highest: f32 = -INF;
        for b in f.body.boxes.count {
            lowest = min(lowest, a.boxes[f.body.boxes.first + b].min.x);
            highest = max(highest, a.boxes[f.body.boxes.first + b].max.x);
        }
        v.wheels.push(Wheel { fitting: i, axle: f.at, radius: assembly::rolling_radius(a, f), width: highest - lowest,
                              mass: f.body.mass, tyre: part.tyre, steered: steered[i], leg: leg, hanger: hanger,
                              claims: count_resting(claimed, claimants.len, p.parts.len, i), brake: Brake { 0.0, 0.0 } });
    }
    guard v.wheels.len > 0 else { exception::throw(str(scope, "fittings: no part is a road wheel, so nothing rolls")); }

    // A brake works at the hub: it holds the wheels resting on its own part, and nothing further down the
    // chain, shared evenly among them (skelly's `brakesOf`).
    for j in p.parts.len {
        let brake = p.parts[j].brake;
        guard brake.pedal > 0.0 else { continue; }
        var held = 0;
        for w in v.wheels {
            if rests_directly(p, w.fitting, j) { held++; }
        }
        for w in v.wheels.len {
            if rests_directly(p, v.wheels[w].fitting, j) {
                v.wheels[w].brake.pedal += brake.pedal / held;
                v.wheels[w].brake.handbrake += brake.handbrake / held;
            }
        }
    }
}

// For each of `count` roots, the fitting `Root(k)` names, which fittings rest on it however far down
// their chain: a row of the parts' length per root.
fn resting_on<Root>(p: Parts&, count: i64) -> bool[>..] {
    var carried: bool[>..] = [];
    for k in count {
        let first = carried.len;
        for i in p.parts.len { carried.push(i == Root(k)); }
        rest_on(p, carried[first..first + p.parts.len]);
    }
    return carried;
}

// The fittings whose part has a suspension or an anti-roll bar, each once: skelly's suspension parts.
fn claimants_of(v: Vehicle&) -> i64[] {
    var out: i64[>..] = [];
    for h in v.hangers { out.push(h.fitting); }
    for b in v.bars {
        var listed = false;
        for f in out { listed = listed || f == b.fitting; }
        if !listed { out.push(b.fitting); }
    }
    return out;
}

// How many of `count` roots' rows of `carried` hold fitting `i`.
fn count_resting(carried: bool[:], count: i64, parts: i64, i: i64) -> i64 {
    var n = 0;
    for k in count {
        if carried[k * parts + i] { n++; }
    }
    return n;
}

// The first of `count` roots whose row of `carried` holds fitting `i`, or NONE.
fn first_resting(carried: bool[:], count: i64, parts: i64, i: i64) -> i64 {
    for k in count {
        if carried[k * parts + i] { return k; }
    }
    return NONE;
}

// Grows `carried` to every fitting resting, however far down its chain, on one it already holds.
fn rest_on(p: Parts&, carried: bool[:]) {
    var grown = true;
    while grown {
        grown = false;
        for i in p.parts.len {
            if !carried[i] {
                let s = p.parts[i].supports;
                for k in s.count {
                    if !carried[i] && carried[p.supports[s.first + k]] {
                        carried[i] = true;
                        grown = true;
                    }
                }
            }
        }
    }
}

fn rests_directly(p: Parts&, fitting: i64, on: i64) -> bool {
    let s = p.parts[fitting].supports;
    for k in s.count {
        if p.supports[s.first + k] == on { return true; }
    }
    return false;
}

// --- reading -------------------------------------------------------------------------------------

fn index_of(a: assembly::Assembly&, id: const u8[:], missing: const u8[:]) -> i64 {
    for i in a.fittings.len {
        if a.fittings[i].id == id { return i; }
    }
    exception::throw(str(missing));
}

fn array(parent: json::Node&, scope: const u8[:], key: const u8[:]) -> json::Node& {
    let node .= content::member(parent, scope, key);
    match node.val {
        Arr a => node,
        _ => exception::throw(str(scope, key, " must be an array")),
    }
}

fn number(node: json::Node&, scope: const u8[:]) -> f32 {
    let value, ok = json::as_f64(node);
    guard ok else { exception::throw(str(scope, " must be a number")); }
    return content::narrowed(value, scope, "");
}

// A JSON array of exactly two numbers.
fn pair(node: json::Node&, scope: const u8[:]) -> float2 {
    var values: f32[2] = [0.0, 0.0];
    var count = 0;
    match node.val {
        Arr n => {
            json::each(node) { element =>
                if count < 2 { values[count] = number(element, scope); }
                count++;
            };
        },
        _ => {},
    }
    guard count == 2 else { exception::throw(str(scope, " must be an array of two numbers")); }
    return float2 { values[0], values[1] };
}
