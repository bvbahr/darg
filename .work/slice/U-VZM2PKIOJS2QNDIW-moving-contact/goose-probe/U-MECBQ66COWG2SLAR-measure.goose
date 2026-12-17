// Throwaway S5c measurements, design round 2 (U-MECBQ66COWG2SLAR): never committed. Production worlds
// (sim::create on the shipped course and tuning) with the proposed collision categories, contact hull and
// bullet chassis applied after construction.

import physics from "github.com/aardappel/goose_physics@805ad8698593e2f7fb05d7b3f62d8cf75b6e435f";

import car;
import command;
import course;
import course_load;
import frame;
import look;
import mass;
import math;
import os;
import rig;
import sim;
import stepper;
import tests.fixtures;
import tuning;
import vec;
import wheel;

let WORLD: u64 = 1;
let DETAIL: u64 = 2;
let HULL: u64 = 4;
let WHEEL: u64 = 8;
let ALL: u64 = 0xFFFFFFFFFFFFFFFF;
let HULL_VERTICES = 40;
let HULL_SCALE: f32 = 1.03;
let HULL_MARGIN: f32 = 0.0;
let G: f32 = 9.81;

struct Setup { world_filters: bool, filters: bool, bullet: bool, hull: bool, detail_meets_detail: bool, hull_friction: f32,
               hull_top: f32, hull_scale: f32, hull_vertices: i64, hull_margin: f32, wheel_mask: u64 }

fn shipping() -> Setup {
    return Setup { world_filters: true, filters: true, bullet: true, hull: true, detail_meets_detail: false, hull_friction: -1.0,
                   hull_top: INF, hull_scale: HULL_SCALE, hull_vertices: HULL_VERTICES, hull_margin: HULL_MARGIN,
                   wheel_mask: WORLD };
}

// Round 2's configuration, in which wheels also met hulls and wheels.
fn wheels_meet_cars() -> Setup {
    var s = shipping();
    s.wheel_mask = WORLD | HULL | WHEEL;
    return s;
}

fn today() -> Setup {
    return Setup { world_filters: false, filters: false, bullet: false, hull: false, detail_meets_detail: true, hull_friction: -1.0,
                   hull_top: INF, hull_scale: 1.0, hull_vertices: HULL_VERTICES, hull_margin: 0.0, wheel_mask: WORLD | HULL | WHEEL };
}

struct Candidate { vertices: i64, scale: f32, margin: f32 }

fn candidate(k: Candidate) -> Setup {
    var s = shipping();
    s.hull_vertices = k.vertices;
    s.hull_scale = k.scale;
    s.hull_margin = k.margin;
    return s;
}

fn filter(cat: u64, mask: u64) -> physics::Filter {
    return physics::Filter { category_bits: cat, mask_bits: mask, group_index: 0 };
}

fn set_body(b: physics::Body, f: physics::Filter) {
    for sh in physics::shapes(b) { physics::set_shape_filter(sh, f, false); }
}

fn corner_of(b: mass::Box, k: i64) -> float3 {
    return float3 { if (k & 1) != 0 { b.max.x } else { b.min.x },
                    if (k & 2) != 0 { b.max.y } else { b.min.y },
                    if (k & 4) != 0 { b.max.z } else { b.min.z } };
}

struct Fit { hull: physics::Shape, has_hull: bool, outside: f32, inside_probe: f32, mass_same: bool }

fn same3(a: float3, b: float3) -> bool { return length(a - b) == 0.0; }

// The proposed vehicle contact: bullet chassis, detail boxes meeting only the world, wheels meeting the world,
// hulls and wheels, and a massless hull meeting hulls and wheels.
fn fit(c: car::Car, t: tuning::Tuning, setup: Setup) -> Fit {
    let m0 = physics::mass(c.chassis);
    let c0 = physics::local_center(c.chassis);
    let i0 = physics::rotational_inertia(c.chassis);
    if setup.bullet { physics::set_bullet(c.chassis, true); }
    var out = Fit { hull: default<physics::Shape>(), has_hull: false, outside: 0.0, inside_probe: 0.0, mass_same: true };
    if setup.filters {
        set_body(c.chassis, filter(DETAIL, if setup.detail_meets_detail { WORLD | DETAIL } else { WORLD }));
        for w in c.wheels { set_body(w.body, filter(WHEEL, setup.wheel_mask)); }
    }
    guard setup.hull else { return out; }
    var points: float3[>..] = [];
    for b in fixtures::chassis_boxes() {
        for k in 8 {
            let p = corner_of(b, k);
            points.push(float3 { p.x, min(p.y, setup.hull_top), p.z });
        }
    }
    let hull = physics::create_hull(points, setup.hull_vertices);
    guard physics::is_valid(hull) else { abort(str("hull of ", setup.hull_vertices, ": ", physics::error())); }
    defer physics::destroy(hull);
    let friction = if setup.hull_friction >= 0.0 { setup.hull_friction } else { t.vehicle.chassis_friction };
    var lo = float3 { INF, INF, INF };
    var hi = float3 { -INF, -INF, -INF };
    for p in points {
        lo = float3 { min(lo.x, p.x), min(lo.y, p.y), min(lo.z, p.z) };
        hi = float3 { max(hi.x, p.x), max(hi.y, p.y), max(hi.z, p.z) };
    }
    let middle = (lo + hi) * 0.5;
    let half = (hi - lo) * 0.5;
    let s = if setup.hull_margin > 0.0 {
        float3 { 1.0 + setup.hull_margin / half.x, 1.0 + setup.hull_margin / half.y, 1.0 + setup.hull_margin / half.z }
    } else {
        float3 { setup.hull_scale, setup.hull_scale, setup.hull_scale }
    };
    out.hull = physics::create_transformed_hull_shape(c.chassis, physics::ShapeDef {
        material: physics::SurfaceMaterial { friction: friction, .. },
        density: 0.0,
        filter: filter(HULL, if (setup.wheel_mask & HULL) != 0 { HULL | WHEEL } else { HULL }),
        update_body_mass: false,
        ..
    }, hull, physics::Transform { p: middle - middle * s, q: physics::quat_identity }, s);
    out.has_hull = true;
    let at = physics::transform(c.chassis);
    for p in points {
        let q = physics::transform_point(at, p);
        out.outside = max(out.outside, length(physics::closest_point(out.hull, q) - q));
    }
    let centre = physics::world_center(c.chassis);
    out.inside_probe = length(physics::closest_point(out.hull, centre) - centre);
    let i1 = physics::rotational_inertia(c.chassis);
    out.mass_same = physics::mass(c.chassis) == m0 && same3(physics::local_center(c.chassis), c0)
                    && same3(i1.cx, i0.cx) && same3(i1.cy, i0.cy) && same3(i1.cz, i0.cz);
    return out;
}

fn world_filters(s: sim::Sim&) {
    for b in s.bodies { set_body(b, filter(WORLD, ALL)); }
}

fn owns(c: car::Car, b: physics::Body) -> bool {
    if b.id == c.chassis.id { return true; }
    for w in c.wheels { if w.body.id == b.id { return true; } }
    return false;
}

fn car_mass(c: car::Car) -> f32 {
    var m = physics::mass(c.chassis);
    for w in c.wheels { m += physics::mass(w.body); }
    return m;
}

fn momentum(c: car::Car) -> float3 {
    var p = physics::linear_velocity(c.chassis) * physics::mass(c.chassis);
    for w in c.wheels { p += physics::linear_velocity(w.body) * physics::mass(w.body); }
    return p;
}

fn flat(v: float3) -> float3 { return float3 { v.x, 0.0, v.z }; }

fn body_energy(b: physics::Body) -> f32 {
    let m = physics::mass(b);
    let v = physics::linear_velocity(b);
    let w = physics::inv_rotate(physics::transform(b).q, physics::angular_velocity(b));
    let i = physics::rotational_inertia(b);
    let iw = i.cx * w.x + i.cy * w.y + i.cz * w.z;
    return 0.5 * m * dot(v, v) + 0.5 * dot(w, iw) + m * G * physics::world_center(b).y;
}

// Kinetic and gravitational energy of the chassis and wheels, plus each suspension spring's.
fn energy(c: car::Car, sub: f32) -> f32 {
    var e = body_energy(c.chassis);
    for w in c.wheels { e += body_energy(w.body); }
    let states = car::read(c, sub);
    for i in rig::CORNERS { e += 0.5 * c.corners[i].stiffness * states[i].travel * states[i].travel; }
    return e;
}

fn finite3(v: float3) -> bool { return is_finite(v.x) && is_finite(v.y) && is_finite(v.z); }

fn body_finite(b: physics::Body) -> bool {
    let q = physics::transform(b).q;
    return finite3(physics::position(b)) && finite3(physics::linear_velocity(b)) && finite3(physics::angular_velocity(b))
           && is_finite(q.x) && is_finite(q.y) && is_finite(q.z) && is_finite(q.w);
}

fn car_finite(c: car::Car) -> bool {
    var ok = body_finite(c.chassis);
    for w in c.wheels { ok = ok && body_finite(w.body) && is_finite(physics::spin_speed(w.joint)); }
    return ok;
}

fn lean(c: car::Car) -> f32 {
    return acos(clamp(physics::rotate(physics::transform(c.chassis).q, frame::UP).y, -1.0, 1.0)) * 180.0 / PI;
}

fn hub_error(c: car::Car, sub: f32) -> f32 {
    var worst: f32 = 0.0;
    for s in car::read(c, sub) { worst = max(worst, s.linear_separation); }
    return worst;
}

fn grounded(c: car::Car, sub: f32) -> i64 {
    var n = 0;
    for s in car::read(c, sub) { if s.grounded { n++; } }
    return n;
}

fn point_velocity(b: physics::Body, v: float3, w: float3, p: float3) -> float3 {
    return v + cross(w, p - physics::world_center(b));
}

struct Timing { mean: f64, p99: f64, max: f64 }

fn timing(ms: f64[>..]&) -> Timing {
    guard ms.len > 0 else { return Timing { mean: 0.0, p99: 0.0, max: 0.0 }; }
    var sum: f64 = 0.0;
    for x in ms { sum += x; }
    var sorted = copy(ms);
    sort(sorted) { a, b => a < b };
    return Timing { mean: sum / ms.len, p99: sorted[min(sorted.len - 1, sorted.len * 99 / 100)], max: sorted[sorted.len - 1] };
}

// Sustained cost: the worst 1 s (240-step) mean, and the 60 Hz frames (4 steps each) whose steps took over
// half a frame (8.33 ms) and over a whole frame (16.67 ms).
struct Sustained { worst_second: f64, frames: i64, over_half: i64, over_frame: i64, worst_frame: f64 }

fn sustained(ms: const f64[>..]&) -> Sustained {
    var out = Sustained { worst_second: 0.0, frames: 0, over_half: 0, over_frame: 0, worst_frame: 0.0 };
    var run: f64 = 0.0;
    for x, i in ms {
        run += x;
        if i >= 240 { run -= ms[i - 240]; }
        if i >= 239 { out.worst_second = max(out.worst_second, run / 240.0); }
    }
    var f = 0;
    while f + 4 <= ms.len {
        let sum = ms[f] + ms[f + 1] + ms[f + 2] + ms[f + 3];
        out.frames++;
        if sum > 1000.0 / 120.0 { out.over_half++; }
        if sum > 1000.0 / 60.0 { out.over_frame++; }
        out.worst_frame = max(out.worst_frame, sum);
        f += 4;
    }
    return out;
}

fn cost_line(label: const u8[:], ms: f64[>..]&) -> u8[>..] {
    let tm = timing(ms);
    let su = sustained(ms);
    return str(label, " steps ", ms.len, " ms mean ", tm.mean, " p99 ", tm.p99, " max ", tm.max, " worst 1 s mean ", su.worst_second,
               " 60 Hz frames ", su.frames, " over 8.33 ms ", su.over_half, " over 16.67 ms ", su.over_frame, " worst frame ", su.worst_frame);
}

fn ground_friction(c: const course::Course&, id: const u8[:]) -> f32 {
    for e in c.elements { if e.id == id { return c.materials[e.material].friction; } }
    abort(str("no element ", id));
    return 0.0;
}

fn read_course(c: course::Course&) {
    let err = course_load::read("content/course/course.json", c);
    guard err.len == 0 else { abort(err); }
}

fn front_extent() -> f32 {
    var z: f32 = -INF;
    for b in fixtures::chassis_boxes() { z = max(z, b.max.z); }
    return z;
}

// --- props -----------------------------------------------------------------------------------------

// A segment from a to b against the box min..max shrunk by `slop` a side (never below its mid-plane).
fn crosses(a: float3, b: float3, lo: float3, hi: float3, slop: f32) -> bool {
    let c = (lo + hi) * 0.5;
    let h = (hi - lo) * 0.5;
    let s = float3 { max(h.x - slop, 0.0), max(h.y - slop, 0.0), max(h.z - slop, 0.0) };
    var t0: f32 = 0.0;
    var t1: f32 = 1.0;
    let d = b - a;
    for axis in 3 {
        let o = if axis == 0 { a.x - c.x } else if axis == 1 { a.y - c.y } else { a.z - c.z };
        let dd = if axis == 0 { d.x } else if axis == 1 { d.y } else { d.z };
        let e = if axis == 0 { s.x } else if axis == 1 { s.y } else { s.z };
        if abs(dd) < 1.0e-9 {
            if abs(o) > e { return false; }
        } else {
            var ta = (-e - o) / dd;
            var tb = (e - o) / dd;
            if ta > tb { let tmp = ta; ta = tb; tb = tmp; }
            t0 = max(t0, ta);
            t1 = min(t1, tb);
            if t0 > t1 { return false; }
        }
    }
    return true;
}

let SLOP: f32 = 0.005;
// The thinnest a shrunk box gets: its mid-plane, kept as a 0.1 mm slab so the hull is not degenerate.
let MID_PLANE: f32 = 0.00005;

// A box shrunk by the slop on every side, clamped at its mid-plane so a box thinner than twice the slop
// does not turn inside out.
fn shrunk(b: mass::Box, slop: f32) -> mass::Box {
    let c = (b.min + b.max) * 0.5;
    let h = (b.max - b.min) * 0.5;
    let s = float3 { max(h.x - slop, MID_PLANE), max(h.y - slop, MID_PLANE), max(h.z - slop, MID_PLANE) };
    return mass::Box { min: c - s, max: c + s };
}

fn shrunk_hulls(boxes: const mass::Box[:], slop: f32) -> physics::Hull[>..] {
    var out: physics::Hull[>..] = [];
    for b in boxes {
        let k = shrunk(b, slop);
        var pts: float3[>..] = [];
        for i in 8 { pts.push(corner_of(k, i)); }
        let h = physics::create_hull(pts, 8);
        guard physics::is_valid(h) else { abort(str("shrunk box hull: ", physics::error())); }
        out.push(h);
    }
    return out;
}

// The prop's points at the step's start and end, each in the chassis frame of the same moment.
fn swept_points(local: const float3[:], pb: physics::Transform, cb: physics::Transform, pa: physics::Transform,
                ca: physics::Transform) -> float3[>..] {
    var out: float3[>..] = [];
    for q in local {
        out.push(physics::inv_transform_point(cb, physics::transform_point(pb, q)));
        out.push(physics::inv_transform_point(ca, physics::transform_point(pa, q)));
    }
    return out;
}

struct Hits { hits: i64, thinnest: f32 }

fn swept_hits(pts: const float3[:], boxes: const mass::Box[:], hulls: const physics::Hull[:], slop: f32) -> Hits {
    var lo = float3 { INF, INF, INF };
    var hi = float3 { -INF, -INF, -INF };
    for p in pts {
        lo = float3 { min(lo.x, p.x), min(lo.y, p.y), min(lo.z, p.z) };
        hi = float3 { max(hi.x, p.x), max(hi.y, p.y), max(hi.z, p.z) };
    }
    var out = Hits { hits: 0, thinnest: INF };
    let id = physics::Transform { p: float3_0, q: physics::quat_identity };
    for b, k in boxes {
        let s = shrunk(b, slop);
        guard s.max.x >= lo.x && s.max.y >= lo.y && s.max.z >= lo.z && s.min.x <= hi.x && s.min.y <= hi.y && s.min.z <= hi.z else { continue; }
        if physics::overlap(hulls[k], id, pts, 0.0) {
            out.hits++;
            out.thinnest = min(out.thinnest, min(b.max.x - b.min.x, min(b.max.y - b.min.y, b.max.z - b.min.z)));
        }
    }
    return out;
}

// The face of an axis-aligned box that a convex point set leaves by in the least distance, and that distance:
// 0..5 for -x, +x, -y, +y, -z, +z. The solver pushes a shallow overlap out that way, so a prop whose least
// exit turns to the face opposite the one it entered by would be pushed out the far side: it has tunnelled.
struct Exit { face: i64, depth: f32 }

fn least_exit(pts: const float3[:], b: mass::Box) -> Exit {
    var lo = float3 { INF, INF, INF };
    var hi = float3 { -INF, -INF, -INF };
    for p in pts {
        lo = float3 { min(lo.x, p.x), min(lo.y, p.y), min(lo.z, p.z) };
        hi = float3 { max(hi.x, p.x), max(hi.y, p.y), max(hi.z, p.z) };
    }
    let d = [hi.x - b.min.x, b.max.x - lo.x, hi.y - b.min.y, b.max.y - lo.y, hi.z - b.min.z, b.max.z - lo.z];
    var out = Exit { face: 0, depth: d[0] };
    for k in 6 { if d[k] < out.depth { out = Exit { face: k, depth: d[k] }; } }
    return out;
}

fn opposite(face: i64) -> i64 { return if face % 2 == 0 { face + 1 } else { face - 1 }; }

// A 6-bit mask of every face of `b` that `pts` lies wholly beyond: bits 0..5 for -x, +x, -y, +y, -z, +z.
fn beyond_mask(pts: const float3[:], b: mass::Box) -> i64 {
    var lo = float3 { INF, INF, INF };
    var hi = float3 { -INF, -INF, -INF };
    for p in pts {
        lo = float3 { min(lo.x, p.x), min(lo.y, p.y), min(lo.z, p.z) };
        hi = float3 { max(hi.x, p.x), max(hi.y, p.y), max(hi.z, p.z) };
    }
    var m = 0;
    if hi.x <= b.min.x { m |= 1; }
    if lo.x >= b.max.x { m |= 2; }
    if hi.y <= b.min.y { m |= 4; }
    if lo.y >= b.max.y { m |= 8; }
    if hi.z <= b.min.z { m |= 16; }
    if lo.z >= b.max.z { m |= 32; }
    return m;
}

fn face_gap(lo: float3, hi: float3, b: mass::Box, f: i64) -> f32 {
    if f == 0 { return b.min.x - hi.x; }
    if f == 1 { return lo.x - b.max.x; }
    if f == 2 { return b.min.y - hi.y; }
    if f == 3 { return lo.y - b.max.y; }
    if f == 4 { return b.min.z - hi.z; }
    return lo.z - b.max.z;
}

fn face_pen(lo: float3, hi: float3, b: mass::Box, f: i64) -> f32 {
    return -face_gap(lo, hi, b, f);
}

fn bounds_of(pts: const float3[:]) -> mass::Box {
    var lo = float3 { INF, INF, INF };
    var hi = float3 { -INF, -INF, -INF };
    for p in pts {
        lo = float3 { min(lo.x, p.x), min(lo.y, p.y), min(lo.z, p.z) };
        hi = float3 { max(hi.x, p.x), max(hi.y, p.y), max(hi.z, p.z) };
    }
    return mass::Box { min: lo, max: hi };
}

struct Box64 { min_x: f64, min_y: f64, min_z: f64, max_x: f64, max_y: f64, max_z: f64 }

fn box_to_64(b: mass::Box) -> Box64 {
    let cx = 0.5 * ((b.min.x as f64) + (b.max.x as f64));
    let cy = 0.5 * ((b.min.y as f64) + (b.max.y as f64));
    let cz = 0.5 * ((b.min.z as f64) + (b.max.z as f64));
    let hx = max(5.0e-5 as f64, 0.5 * ((b.max.x as f64) - (b.min.x as f64)));
    let hy = max(5.0e-5 as f64, 0.5 * ((b.max.y as f64) - (b.min.y as f64)));
    let hz = max(5.0e-5 as f64, 0.5 * ((b.max.z as f64) - (b.min.z as f64)));
    return Box64 { min_x: cx - hx, min_y: cy - hy, min_z: cz - hz,
                   max_x: cx + hx, max_y: cy + hy, max_z: cz + hz };
}

fn bounds_of_64(pts: const float3[:]) -> Box64 {
    var lo_x: f64 = 1.0e30;
    var lo_y: f64 = 1.0e30;
    var lo_z: f64 = 1.0e30;
    var hi_x: f64 = -1.0e30;
    var hi_y: f64 = -1.0e30;
    var hi_z: f64 = -1.0e30;
    for p in pts {
        let x = p.x as f64;
        let y = p.y as f64;
        let z = p.z as f64;
        if x < lo_x { lo_x = x; }
        if y < lo_y { lo_y = y; }
        if z < lo_z { lo_z = z; }
        if x > hi_x { hi_x = x; }
        if y > hi_y { hi_y = y; }
        if z > hi_z { hi_z = z; }
    }
    return Box64 { min_x: lo_x, min_y: lo_y, min_z: lo_z, max_x: hi_x, max_y: hi_y, max_z: hi_z };
}

fn lerp_box64(a0: Box64, a1: Box64, t: f64) -> Box64 {
    return Box64 {
        min_x: a0.min_x + t * (a1.min_x - a0.min_x),
        min_y: a0.min_y + t * (a1.min_y - a0.min_y),
        min_z: a0.min_z + t * (a1.min_z - a0.min_z),
        max_x: a0.max_x + t * (a1.max_x - a0.max_x),
        max_y: a0.max_y + t * (a1.max_y - a0.max_y),
        max_z: a0.max_z + t * (a1.max_z - a0.max_z),
    };
}

fn box64_lo(b: Box64, u: i64) -> f64 {
    if u == 0 { return b.min_x; }
    if u == 1 { return b.min_y; }
    return b.min_z;
}

fn box64_hi(b: Box64, u: i64) -> f64 {
    if u == 0 { return b.max_x; }
    if u == 1 { return b.max_y; }
    return b.max_z;
}

fn face_pen64(a: Box64, b: Box64, f: i64) -> f64 {
    if f == 0 { return a.max_x - b.min_x; }
    if f == 1 { return b.max_x - a.min_x; }
    if f == 2 { return a.max_y - b.min_y; }
    if f == 3 { return b.max_y - a.min_y; }
    if f == 4 { return a.max_z - b.min_z; }
    return b.max_z - a.min_z;
}

fn delta_axis64(a: Box64, b: Box64, u: i64) -> f64 {
    return 0.5 * (box64_lo(a, u) + box64_hi(a, u)) - 0.5 * (box64_lo(b, u) + box64_hi(b, u));
}

fn sign64(v: f64) -> i64 {
    if v > 1.0e-12 { return 1; }
    if v < -1.0e-12 { return -1; }
    return 0;
}

fn margin_axis64(a: Box64, b: Box64, u: i64) -> f64 {
    let ah = 0.5 * (box64_hi(a, u) - box64_lo(a, u));
    let bh = 0.5 * (box64_hi(b, u) - box64_lo(b, u));
    return min(SLOP as f64, min(ah, bh));
}

// Deep-overlap signed penetration on face f (0..5 for -x, +x, -y, +y, -z, +z):
// positive when overlapping beyond the graze margin m_u = min(SLOP, min(a_h_u, b_h_u)).
fn deep_pen64(a: Box64, b: Box64, f: i64) -> f64 {
    return face_pen64(a, b, f) - margin_axis64(a, b, f / 2);
}

let P2A_DEPTH_BOUND: f64 = 0.100;  // 100 mm continuous penetration-depth ceiling (exact convex SAT MTD against physical box B)
let P2A_ROT_TOL: f64 = 2.5e-4;     // 0.25 mm max vertex displacement per substep from frozen midpoint orientation
let P2A_PLANE_EPS: f64 = 1.0e-12;  // floating-point boundary tolerance

fn neg3d(a: Vec3d) -> Vec3d { return Vec3d { x: -a.x, y: -a.y, z: -a.z }; }
fn lerp3d(a: Vec3d, b: Vec3d, t: f64) -> Vec3d {
    return Vec3d { x: a.x + t * (b.x - a.x), y: a.y + t * (b.y - a.y), z: a.z + t * (b.z - a.z) };
}
fn qd_id() -> Quatd { return Quatd { x: 0.0, y: 0.0, z: 0.0, w: 1.0 }; }
fn qd_dot(a: Quatd, b: Quatd) -> f64 { return a.x * b.x + a.y * b.y + a.z * b.z + a.w * b.w; }
fn qd_neg(q: Quatd) -> Quatd { return Quatd { x: -q.x, y: -q.y, z: -q.z, w: -q.w }; }
fn qd_norm(q: Quatd) -> Quatd {
    let l = sqrt(qd_dot(q, q));
    if l <= 0.0 { return qd_id(); }
    return Quatd { x: q.x / l, y: q.y / l, z: q.z / l, w: q.w / l };
}
fn qd_same(q0: Quatd, q1: Quatd) -> bool {
    return (q0.x == q1.x && q0.y == q1.y && q0.z == q1.z && q0.w == q1.w) ||
           (q0.x == -q1.x && q0.y == -q1.y && q0.z == -q1.z && q0.w == -q1.w);
}
fn qd_angle(q0: Quatd, q1: Quatd) -> f64 {
    if qd_same(q0, q1) { return 0.0; }
    let dq = qd_mul(qd_conj(q0), q1);
    let vlen = sqrt(dq.x * dq.x + dq.y * dq.y + dq.z * dq.z);
    return 2.0 * atan2(vlen, abs(dq.w));
}
fn qd_slerp(q0: Quatd, q1_in: Quatd, t: f64) -> Quatd {
    var q1 = q1_in;
    var d = qd_dot(q0, q1);
    if d < 0.0 {
        q1 = qd_neg(q1);
        d = -d;
    }
    if d > 0.999999999999 {
        return qd_norm(Quatd {
            x: q0.x + t * (q1.x - q0.x),
            y: q0.y + t * (q1.y - q0.y),
            z: q0.z + t * (q1.z - q0.z),
            w: q0.w + t * (q1.w - q0.w),
        });
    }
    let theta = acos(min(1.0 as f64, d));
    let s = sin(theta);
    let w0 = sin((1.0 - t) * theta) / s;
    let w1 = sin(t * theta) / s;
    return qd_norm(Quatd {
        x: w0 * q0.x + w1 * q1.x,
        y: w0 * q0.y + w1 * q1.y,
        z: w0 * q0.z + w1 * q1.z,
        w: w0 * q0.w + w1 * q1.w,
    });
}
// Shortest-arc normalized linear interpolation, matching Box3D's b3NLerp (distance.c:1178, solver.c:558).
fn qd_nlerp(q0: Quatd, q1_in: Quatd, t: f64) -> Quatd {
    var q1 = q1_in;
    if qd_dot(q0, q1) < 0.0 { q1 = qd_neg(q1); }
    return qd_norm(Quatd {
        x: q0.x + t * (q1.x - q0.x),
        y: q0.y + t * (q1.y - q0.y),
        z: q0.z + t * (q1.z - q0.z),
        w: q0.w + t * (q1.w - q0.w),
    });
}
fn qd_axis_angle(axis: Vec3d, rad: f64) -> Quatd {
    let l = len3d(axis);
    if l <= 1.0e-12 { return qd_id(); }
    let h = 0.5 * rad;
    let s = sin(h) / l;
    return qd_norm(Quatd { x: axis.x * s, y: axis.y * s, z: axis.z * s, w: cos(h) });
}
fn qd_euler(yaw: f64, pitch: f64, roll: f64) -> Quatd {
    let qy = qd_axis_angle(Vec3d { x: 0.0, y: 1.0, z: 0.0 }, yaw);
    let qp = qd_axis_angle(Vec3d { x: 1.0, y: 0.0, z: 0.0 }, pitch);
    let qr = qd_axis_angle(Vec3d { x: 0.0, y: 0.0, z: 1.0 }, roll);
    return qd_mul(qd_mul(qy, qp), qr);
}

struct RelPose { c: Vec3d, q: Quatd }

fn rel_pose(chassis: physics::Transform, prop: physics::Transform, local_center: Vec3d) -> RelPose {
    let qc = qd_of(chassis.q);
    let qp = qd_of(prop.q);
    let qc_inv = qd_conj(qc);
    let q_rel = qd_norm(qd_mul(qc_inv, qp));
    let p_rel = qd_rot(qc_inv, sub3d(v3d(prop.p), v3d(chassis.p)));
    let c = add3d(p_rel, qd_rot(q_rel, local_center));
    return RelPose { c: c, q: q_rel };
}

root struct PropGeo {
    rel_verts: Vec3d[>..],
    center: Vec3d,
    radius: f64,
    norms: Vec3d[>..],
    edges: Vec3d[>..],
}

fn build_prop_geo(pts: const float3[:], out: PropGeo&) {
    let h = physics::create_hull(pts, pts.len);
    guard physics::is_valid(h) else { abort(str("prop hull: ", physics::error())); }
    defer physics::destroy(h);
    let vs = physics::vertices(h);
    let tris = physics::triangles(h);
    var lo = Vec3d { x: 1.0e30, y: 1.0e30, z: 1.0e30 };
    var hi = Vec3d { x: -1.0e30, y: -1.0e30, z: -1.0e30 };
    var raw: Vec3d[>..] = [];
    for v in vs {
        let p = v3d(v);
        raw.push(p);
        lo = Vec3d { x: min(lo.x, p.x), y: min(lo.y, p.y), z: min(lo.z, p.z) };
        hi = Vec3d { x: max(hi.x, p.x), y: max(hi.y, p.y), z: max(hi.z, p.z) };
    }
    out.center = scale3d(add3d(lo, hi), 0.5);
    out.radius = 0.0;
    for p in raw {
        let rv = sub3d(p, out.center);
        out.rel_verts.push(rv);
        out.radius = max(out.radius, len3d(rv));
    }
    var seen_a: i64[>..] = [];
    var seen_b: i64[>..] = [];
    for tri in tris {
        let a = raw[tri.x];
        let b = raw[tri.y];
        let c = raw[tri.z];
        let cr = cross3d(sub3d(b, a), sub3d(c, a));
        let l = len3d(cr);
        if l > 1.0e-12 {
            out.norms.push(scale3d(cr, 1.0 / l));
        }
        let idx = [tri.x, tri.y, tri.z];
        for k in 3 {
            let i0 = idx[k];
            let i1 = idx[(k + 1) % 3];
            let p0 = if i0 < i1 { i0 } else { i1 };
            let p1 = if i0 < i1 { i1 } else { i0 };
            var edge_seen = false;
            for j in seen_a.len { if seen_a[j] == p0 && seen_b[j] == p1 { edge_seen = true; break; } }
            if edge_seen { continue; }
            seen_a.push(p0);
            seen_b.push(p1);
            let d = sub3d(raw[p1], raw[p0]);
            let el = len3d(d);
            if el > 1.0e-12 {
                out.edges.push(scale3d(d, 1.0 / el));
            }
        }
    }
}

fn prop_aabb64(prop: const PropGeo&, c: Vec3d, q: Quatd) -> Box64 {
    var lo_x: f64 = 1.0e30;
    var lo_y: f64 = 1.0e30;
    var lo_z: f64 = 1.0e30;
    var hi_x: f64 = -1.0e30;
    var hi_y: f64 = -1.0e30;
    var hi_z: f64 = -1.0e30;
    for rv in prop.rel_verts {
        let p = add3d(c, qd_rot(q, rv));
        if p.x < lo_x { lo_x = p.x; }
        if p.y < lo_y { lo_y = p.y; }
        if p.z < lo_z { lo_z = p.z; }
        if p.x > hi_x { hi_x = p.x; }
        if p.y > hi_y { hi_y = p.y; }
        if p.z > hi_z { hi_z = p.z; }
    }
    return Box64 { min_x: lo_x, min_y: lo_y, min_z: lo_z, max_x: hi_x, max_y: hi_y, max_z: hi_z };
}

fn inflate_box64(b: Box64, margin: f64) -> Box64 {
    return Box64 {
        min_x: b.min_x - margin, min_y: b.min_y - margin, min_z: b.min_z - margin,
        max_x: b.max_x + margin, max_y: b.max_y + margin, max_z: b.max_z + margin,
    };
}

fn box64_center(b: Box64) -> Vec3d {
    return Vec3d { x: 0.5 * (b.min_x + b.max_x), y: 0.5 * (b.min_y + b.max_y), z: 0.5 * (b.min_z + b.max_z) };
}

fn box64_half(b: Box64) -> Vec3d {
    return Vec3d { x: 0.5 * (b.max_x - b.min_x), y: 0.5 * (b.max_y - b.min_y), z: 0.5 * (b.max_z - b.min_z) };
}


fn segment_hits_box64(c0: Vec3d, c1: Vec3d, b: Box64) -> bool {
    var t0: f64 = 0.0;
    var t1: f64 = 1.0;
    let dx = c1.x - c0.x;
    if abs(dx) <= 0.0 {
        if c0.x < b.min_x || c0.x > b.max_x { return false; }
    } else {
        var a = (b.min_x - c0.x) / dx;
        var e = (b.max_x - c0.x) / dx;
        if a > e { let tmp = a; a = e; e = tmp; }
        if a > t0 { t0 = a; }
        if e < t1 { t1 = e; }
        if t0 > t1 { return false; }
    }
    let dy = c1.y - c0.y;
    if abs(dy) <= 0.0 {
        if c0.y < b.min_y || c0.y > b.max_y { return false; }
    } else {
        var a = (b.min_y - c0.y) / dy;
        var e = (b.max_y - c0.y) / dy;
        if a > e { let tmp = a; a = e; e = tmp; }
        if a > t0 { t0 = a; }
        if e < t1 { t1 = e; }
        if t0 > t1 { return false; }
    }
    let dz = c1.z - c0.z;
    if abs(dz) <= 0.0 {
        if c0.z < b.min_z || c0.z > b.max_z { return false; }
    } else {
        var a = (b.min_z - c0.z) / dz;
        var e = (b.max_z - c0.z) / dz;
        if a > e { let tmp = a; a = e; e = tmp; }
        if a > t0 { t0 = a; }
        if e < t1 { t1 = e; }
        if t0 > t1 { return false; }
    }
    return t0 <= t1;
}

// Conservative linear-slab broadphase: true if the arc-inflated endpoint AABB interpolation overlaps b64.
fn broadphase_slab_hit(ca0: Box64, ca1: Box64, b64: Box64) -> bool {
    if max(ca0.max_x, ca1.max_x) < b64.min_x || min(ca0.min_x, ca1.min_x) > b64.max_x { return false; }
    if max(ca0.max_y, ca1.max_y) < b64.min_y || min(ca0.min_y, ca1.min_y) > b64.max_y { return false; }
    if max(ca0.max_z, ca1.max_z) < b64.min_z || min(ca0.min_z, ca1.min_z) > b64.max_z { return false; }
    var t0: f64 = 0.0;
    var t1: f64 = 1.0;
    for f in 6 {
        let g0 = face_pen64(ca0, b64, f);
        let g1 = face_pen64(ca1, b64, f);
        if g0 <= 0.0 && g1 <= 0.0 { return false; }
        if g0 <= 0.0 && g1 > 0.0 {
            let tf = -g0 / (g1 - g0);
            if tf > t0 { t0 = tf; }
        } else if g0 > 0.0 && g1 <= 0.0 {
            let tf = g0 / (g0 - g1);
            if tf < t1 { t1 = tf; }
        }
        if t0 > t1 + 1.0e-12 { return false; }
    }
    return true;
}

struct ThroughBox {
    inner_fail: bool,
    outer_fail: bool,
}
struct Through {
    tunnels: i64,
    ambiguous: i64,
    body_through_hits: i64,
    max_d_frozen: f64,
    max_d_box: i64,
    max_d_eps: f64,
    max_d_ub: f64,
    ambig_substeps: i64,
    ambig_witness_bad: i64,
    ambig_witness_dist: f64,
    ambig_witness_eps: f64,
    has_ambig_witness: bool,
    deepest: f32,
    deepest_box: i64,
    step_count: i64,
    has_chassis_aabb: bool,
    chassis_aabb: Box64,
    state: ThroughBox[>..],
}

fn empty_through_box() -> ThroughBox {
    return ThroughBox { inner_fail: false, outer_fail: false };
}

fn new_through(n: i64) -> Through {
    var out = Through {
        tunnels: 0, ambiguous: 0, body_through_hits: 0, max_d_frozen: 0.0, max_d_box: -1, max_d_eps: 0.0, max_d_ub: 0.0,
        ambig_substeps: 0, ambig_witness_bad: 0,
        ambig_witness_dist: 0.0, ambig_witness_eps: 0.0, has_ambig_witness: false,
        deepest: 0.0, deepest_box: -1, step_count: 0,
        has_chassis_aabb: false, chassis_aabb: default<Box64>(), state: [],
    };
    for _ in n { out.state.push(empty_through_box()); }
    return out;
}

// True iff there exists s in [0, 1] where every SAT half-space penetration strictly exceeds thr.
fn substep_exceeds(gp0: const f64[:], gp1: const f64[:], gm0: const f64[:], gm1: const f64[:], thr: f64) -> bool {
    var s_in: f64 = 0.0;
    var s_out: f64 = 1.0;
    for a in gp0.len {
        let vp0 = gp0[a] - thr;
        let vp1 = gp1[a] - thr;
        if vp0 <= 0.0 && vp1 <= 0.0 { return false; }
        if vp0 <= 0.0 && vp1 > 0.0 {
            let tf = -vp0 / (vp1 - vp0);
            if tf > s_in { s_in = tf; }
        } else if vp0 > 0.0 && vp1 <= 0.0 {
            let tf = vp0 / (vp0 - vp1);
            if tf < s_out { s_out = tf; }
        }
        let vm0 = gm0[a] - thr;
        let vm1 = gm1[a] - thr;
        if vm0 <= 0.0 && vm1 <= 0.0 { return false; }
        if vm0 <= 0.0 && vm1 > 0.0 {
            let tf = -vm0 / (vm1 - vm0);
            if tf > s_in { s_in = tf; }
        } else if vm0 > 0.0 && vm1 <= 0.0 {
            let tf = vm0 / (vm0 - vm1);
            if tf < s_out { s_out = tf; }
        }
        if s_in >= s_out { return false; }
    }
    return s_in < s_out;
}

// 40-iteration bisection over [0, 2] m (resolution 2 / 2^40 ~= 1.82e-12 m) for max_{s in [0, 1]} min_a pen_a(s) on a frozen substep.
fn substep_max_d(gp0: const f64[:], gp1: const f64[:], gm0: const f64[:], gm1: const f64[:]) -> f64 {
    if !substep_exceeds(gp0, gp1, gm0, gm1, 0.0) { return 0.0; }
    var lo: f64 = 0.0;
    var hi: f64 = 2.0;
    for _ in 40 {
        let mid = 0.5 * (lo + hi);
        if substep_exceeds(gp0, gp1, gm0, gm1, mid) { lo = mid; } else { hi = mid; }
    }
    return lo;
}

fn through_step(t: Through&, prop: const PropGeo&, c0: Vec3d, q0_in: Quatd, c1: Vec3d, q1_in: Quatd,
                after_pts: const float3[:], boxes: const mass::Box[:], hulls: const physics::Hull[:]) {
    if !t.has_chassis_aabb && boxes.len > 0 {
        var u = box_to_64(boxes[0]);
        for k in 1..boxes.len {
            let b64 = box_to_64(boxes[k]);
            u.min_x = min(u.min_x, b64.min_x); u.min_y = min(u.min_y, b64.min_y); u.min_z = min(u.min_z, b64.min_z);
            u.max_x = max(u.max_x, b64.max_x); u.max_y = max(u.max_y, b64.max_y); u.max_z = max(u.max_z, b64.max_z);
        }
        t.chassis_aabb = u;
        t.has_chassis_aabb = true;
    }

    let q0 = qd_norm(q0_in);
    var q1 = qd_norm(q1_in);
    if qd_dot(q0, q1) < 0.0 { q1 = qd_neg(q1); }
    let same_rot = qd_same(q0, q1);
    let dtheta = if same_rot { 0.0 } else { qd_angle(q0, q1) };
    let a0 = prop_aabb64(prop, c0, q0);
    let a1 = prop_aabb64(prop, c1, q1);
    let arc_pad = 0.125 * prop.radius * dtheta * dtheta + (if !same_rot { P2A_ROT_TOL } else { 0.0 });
    let ca0 = inflate_box64(a0, arc_pad);
    let ca1 = inflate_box64(a1, arc_pad);

    t.step_count++;

    // Conservative whole-chassis prefilter: skip only when the arc+tol-inflated prop slab misses the chassis union AABB.
    if t.has_chassis_aabb && !broadphase_slab_hit(ca0, ca1, t.chassis_aabb) {
        return;
    }

    let id = physics::Transform { p: float3_0, q: physics::quat_identity };
    var cands: i64[>..] = [];
    for b, k in boxes {
        if after_pts.len > 0 && hulls.len > k && physics::overlap(hulls[k], id, after_pts, 0.0) {
            let exit = least_exit(after_pts, b);
            if exit.depth > t.deepest { t.deepest = exit.depth; t.deepest_box = k; }
        }
        let b64 = box_to_64(b);
        if broadphase_slab_hit(ca0, ca1, b64) {
            cands.push(k);
            if segment_hits_box64(c0, c1, b64) {
                t.body_through_hits++;
            }
        }
    }
    if cands.len == 0 {
        return;
    }

    var n_sub: i64 = 1;
    var eps_step: f64 = 0.0;
    if !same_rot && prop.radius > 0.0 {
        let est = (prop.radius * dtheta) / (2.0 * P2A_ROT_TOL);
        n_sub = max(1 as i64, ceil(est) as i64);
        let sub_dtheta = dtheta / (n_sub as f64);
        eps_step = 2.0 * prop.radius * sin(0.25 * sub_dtheta);
    }
    let inv_n = 1.0 / (n_sub as f64);

    for j in n_sub {
        let s0 = (j as f64) * inv_n;
        let s1 = ((j + 1) as f64) * inv_n;
        let sm = ((j as f64) + 0.5) * inv_n;
        let pa = lerp3d(c0, c1, s0);
        let pb = lerp3d(c0, c1, s1);
        let qm = if same_rot { q0 } else { qd_slerp(q0, q1, sm) };

        // Rotate prop vertices and build exhaustive (zero-dedup) SAT axes once per substep.
        var rv: Vec3d[>..] = [];
        for v in prop.rel_verts { rv.push(qd_rot(qm, v)); }

        var axes: Vec3d[>..] = [
            Vec3d { x: 1.0, y: 0.0, z: 0.0 },
            Vec3d { x: 0.0, y: 1.0, z: 0.0 },
            Vec3d { x: 0.0, y: 0.0, z: 1.0 },
        ];
        for ln in prop.norms {
            axes.push(qd_rot(qm, ln));
        }
        for le in prop.edges {
            let re = qd_rot(qm, le);
            let cx = Vec3d { x: 0.0, y: -re.z, z: re.y };
            let lx = len3d(cx);
            if lx > 1.0e-12 { axes.push(scale3d(cx, 1.0 / lx)); }
            let cy = Vec3d { x: re.z, y: 0.0, z: -re.x };
            let ly = len3d(cy);
            if ly > 1.0e-12 { axes.push(scale3d(cy, 1.0 / ly)); }
            let cz = Vec3d { x: -re.y, y: re.x, z: 0.0 };
            let lz = len3d(cz);
            if lz > 1.0e-12 { axes.push(scale3d(cz, 1.0 / lz)); }
        }

        let na = axes.len;
        var p_min: f64[>..] = [];
        var p_max: f64[>..] = [];
        var d0: f64[>..] = [];
        var d1: f64[>..] = [];
        for u in axes {
            var lo: f64 = 1.0e30;
            var hi: f64 = -1.0e30;
            for v in rv {
                let pr = dot3d(v, u);
                if pr < lo { lo = pr; }
                if pr > hi { hi = pr; }
            }
            p_min.push(lo);
            p_max.push(hi);
            d0.push(dot3d(pa, u));
            d1.push(dot3d(pb, u));
        }

        let thr_in = P2A_DEPTH_BOUND + eps_step;
        // Rotating steps widen Outer by P2A_PLANE_EPS (1e-12 m) to guard against rounding at tau - eps_step.
        let thr_out = if !same_rot { P2A_DEPTH_BOUND - eps_step - P2A_PLANE_EPS } else { P2A_DEPTH_BOUND };

        for k in cands {
            let b64 = box_to_64(boxes[k]);
            let cb = box64_center(b64);
            let hb = box64_half(b64);

            var gp0: f64[>..] = [];
            var gp1: f64[>..] = [];
            var gm0: f64[>..] = [];
            var gm1: f64[>..] = [];
            for a in na {
                let u = axes[a];
                let rb = abs(hb.x * u.x) + abs(hb.y * u.y) + abs(hb.z * u.z);
                let bc = dot3d(cb, u);
                let b_min = bc - rb;
                let b_max = bc + rb;
                gp0.push(b_max - (d0[a] + p_min[a]));
                gp1.push(b_max - (d1[a] + p_min[a]));
                gm0.push((d0[a] + p_max[a]) - b_min);
                gm1.push((d1[a] + p_max[a]) - b_min);
            }

            // Independent Inner and Outer band checks (never copy Inner into Outer).
            let step_out = substep_exceeds(gp0, gp1, gm0, gm1, thr_out);
            if step_out {
                t.state[k].outer_fail = true;
                let step_in = if same_rot { true } else { substep_exceeds(gp0, gp1, gm0, gm1, thr_in) };
                if step_in {
                    t.state[k].inner_fail = true;
                } else {
                    // Assert witness inequality on EVERY ambiguous substep independently of final verdict.
                    t.ambig_substeps++;
                    let d_pk = substep_max_d(gp0, gp1, gm0, gm1);
                    let bisect_eps: f64 = 2.0 / 1099511627776.0; // 2 / 2^40 ~= 1.82e-12 m
                    if d_pk < thr_out - bisect_eps || d_pk > thr_in + bisect_eps {
                        t.ambig_witness_bad++;
                    }
                    let dist = abs(d_pk - P2A_DEPTH_BOUND);
                    if !t.has_ambig_witness || dist < t.ambig_witness_dist {
                        t.has_ambig_witness = true;
                        t.ambig_witness_dist = dist;
                        t.ambig_witness_eps = eps_step;
                    }
                }
            }
            // Track global max_d_frozen and valid whole-run upper bound max_i (F_i + eps_i) + delta_bisect
            // over every candidate substep, including substeps with zero frozen depth (F_i = 0).
            let bisect_eps: f64 = 2.0 / 1099511627776.0; // 2 / 2^40 ~= 1.82e-12 m
            let base_ub = eps_step + bisect_eps;
            if base_ub > t.max_d_ub {
                t.max_d_ub = base_ub;
            }
            let need_frozen = substep_exceeds(gp0, gp1, gm0, gm1, t.max_d_frozen);
            let ub_thr = t.max_d_ub - base_ub;
            let need_ub = substep_exceeds(gp0, gp1, gm0, gm1, ub_thr);
            if need_frozen || need_ub {
                let d_pk = substep_max_d(gp0, gp1, gm0, gm1);
                if d_pk > t.max_d_frozen {
                    t.max_d_frozen = d_pk;
                    t.max_d_box = k;
                    t.max_d_eps = eps_step;
                }
                let ub = d_pk + base_ub;
                if ub > t.max_d_ub {
                    t.max_d_ub = ub;
                }
            }
        }
    }
}

fn through_finish(t: Through&, boxes: const mass::Box[:]) {
    t.tunnels = 0;
    t.ambiguous = 0;
    for _, k in boxes {
        if t.state[k].inner_fail {
            t.tunnels++;
        } else if t.state[k].outer_fail {
            t.ambiguous++;
        }
    }
}

// Sampled discrepancy between chassis-frame relative-pose surrogate (lerp+slerp) and Box3D's own
// b3GetSweepTransform (b3Lerp on COM + b3NLerp on orientation, distance.c:1178 / solver.c:558)
// transformed into the moving chassis frame at s = 0.25, 0.50, 0.75.
struct SurrogateErr { center: f64, vertex: f64 }
fn measure_surrogate_err(prop: const PropGeo&, cb0: physics::Transform, pb0: physics::Transform,
                         cb1: physics::Transform, pb1: physics::Transform,
                         com_c: Vec3d, com_p: Vec3d) -> SurrogateErr {
    let rp0 = rel_pose(cb0, pb0, prop.center);
    let rp1 = rel_pose(cb1, pb1, prop.center);
    let qc0 = qd_norm(qd_of(cb0.q));
    let qc1 = qd_norm(qd_of(cb1.q));
    let qp0 = qd_norm(qd_of(pb0.q));
    let qp1 = qd_norm(qd_of(pb1.q));
    let wc_c0 = add3d(v3d(cb0.p), qd_rot(qc0, com_c));
    let wc_c1 = add3d(v3d(cb1.p), qd_rot(qc1, com_c));
    let wc_p0 = add3d(v3d(pb0.p), qd_rot(qp0, com_p));
    let wc_p1 = add3d(v3d(pb1.p), qd_rot(qp1, com_p));
    let fracs = [0.25, 0.50, 0.75];
    var max_c: f64 = 0.0;
    var max_v: f64 = 0.0;
    for s in fracs {
        let cs = lerp3d(rp0.c, rp1.c, s);
        let qs = qd_slerp(rp0.q, rp1.q, s);
        let qc_s = qd_nlerp(qc0, qc1, s);
        let qp_s = qd_nlerp(qp0, qp1, s);
        let pc_s = sub3d(lerp3d(wc_c0, wc_c1, s), qd_rot(qc_s, com_c));
        let pp_s = sub3d(lerp3d(wc_p0, wc_p1, s), qd_rot(qp_s, com_p));
        let qc_inv = qd_conj(qc_s);
        let q_real = qd_norm(qd_mul(qc_inv, qp_s));
        let c_real = add3d(qd_rot(qc_inv, sub3d(pp_s, pc_s)), qd_rot(q_real, prop.center));
        let dc = len3d(sub3d(c_real, cs));
        if dc > max_c { max_c = dc; }
        for rv in prop.rel_verts {
            let vs = add3d(cs, qd_rot(qs, rv));
            let vr = add3d(c_real, qd_rot(q_real, rv));
            let dv = len3d(sub3d(vr, vs));
            if dv > max_v { max_v = dv; }
        }
    }
    return SurrogateErr { center: max_c, vertex: max_v };
}

// A 12-sided tapered cone frustum (0.5 m tall, base radius 0.15 m, top radius 0.03 m) for non-box convex tests.
fn test_cone() -> float3[>..] {
    var out: float3[>..] = [];
    for i in 12 {
        let a = 2.0 * PI * (i as f32) / 12.0;
        let ca = cos(a);
        let sa = sin(a);
        out.push(float3 { 0.15 * ca, -0.25, 0.15 * sa });
        out.push(float3 { 0.03 * ca,  0.25, 0.03 * sa });
    }
    return out;
}

// Exact binary64 SAT depth at a single pose using the identical projection arithmetic as through_step.
fn exact_sat_depth_at(b: mass::Box, prop: const PropGeo&, c: Vec3d, q_in: Quatd) -> f64 {
    let q = qd_norm(q_in);
    var rv: Vec3d[>..] = [];
    for v in prop.rel_verts { rv.push(qd_rot(q, v)); }
    var axes: Vec3d[>..] = [
        Vec3d { x: 1.0, y: 0.0, z: 0.0 },
        Vec3d { x: 0.0, y: 1.0, z: 0.0 },
        Vec3d { x: 0.0, y: 0.0, z: 1.0 },
    ];
    for ln in prop.norms { axes.push(qd_rot(q, ln)); }
    for le in prop.edges {
        let re = qd_rot(q, le);
        let cx = Vec3d { x: 0.0, y: -re.z, z: re.y };
        let lx = len3d(cx);
        if lx > 1.0e-12 { axes.push(scale3d(cx, 1.0 / lx)); }
        let cy = Vec3d { x: re.z, y: 0.0, z: -re.x };
        let ly = len3d(cy);
        if ly > 1.0e-12 { axes.push(scale3d(cy, 1.0 / ly)); }
        let cz = Vec3d { x: -re.y, y: re.x, z: 0.0 };
        let lz = len3d(cz);
        if lz > 1.0e-12 { axes.push(scale3d(cz, 1.0 / lz)); }
    }
    let b64 = box_to_64(b);
    let cb = box64_center(b64);
    let hb = box64_half(b64);
    var min_pen: f64 = 1.0e30;
    for u in axes {
        var lo: f64 = 1.0e30;
        var hi: f64 = -1.0e30;
        for v in rv {
            let pr = dot3d(v, u);
            if pr < lo { lo = pr; }
            if pr > hi { hi = pr; }
        }
        let d = dot3d(c, u);
        let rb = abs(hb.x * u.x) + abs(hb.y * u.y) + abs(hb.z * u.z);
        let bc = dot3d(cb, u);
        let b_min = bc - rb;
        let b_max = bc + rb;
        let gp = b_max - (d + lo);
        let gm = (d + hi) - b_min;
        if gp < min_pen { min_pen = gp; }
        if gm < min_pen { min_pen = gm; }
    }
    return min_pen;
}

// Shipped yard_cone square frustum from content/course/arena.json (base +-0.20 at y=0, top +-0.06 at y=0.70).
fn shipped_yard_cone() -> float3[>..] {
    return [
        float3 { -0.2, 0.0, -0.2 }, float3 { 0.2, 0.0, -0.2 },
        float3 { -0.2, 0.0,  0.2 }, float3 { 0.2, 0.0,  0.2 },
        float3 { -0.06, 0.7, -0.06 }, float3 { 0.06, 0.7, -0.06 },
        float3 { -0.06, 0.7,  0.06 }, float3 { 0.06, 0.7,  0.06 },
    ];
}

// Exact point-in-yard_cone test (in cone's geometric-centre frame, y in [-0.35, +0.35]) for P2b corner check.
fn point_in_yard_cone_centered(p: Vec3d) -> bool {
    let y0 = p.y + 0.35;
    if y0 < 0.0 || y0 > 0.70 { return false; }
    return (5.0 * abs(p.x) + y0 <= 1.0) && (5.0 * abs(p.z) + y0 <= 1.0);
}

// The P2 detector on hand-made geometry: a 4 mm box and a 0.5 m box, at rest in the identity frame.
fn p2_fixture() {
    let thin = mass::Box { min: float3 { -0.5, -0.002, -0.5 }, max: float3 { 0.5, 0.002, 0.5 } };
    let thick = mass::Box { min: float3 { -0.5, -0.25, -0.5 }, max: float3 { 0.5, 0.25, 0.5 } };
    var cube: float3[>..] = [];
    for i in 8 { cube.push(corner_of(mass::Box { min: float3 { -0.1, -0.1, -0.1 }, max: float3 { 0.1, 0.1, 0.1 } }, i)); }
    var bar: float3[>..] = [];
    for i in 8 { bar.push(corner_of(mass::Box { min: float3 { -1.0, -0.01, -0.01 }, max: float3 { 1.0, 0.01, 0.01 } }, i)); }
    let top = 0.1 + 0.002;
    p2_case("cube sweeps through the 4 mm box in one step", thin, cube, [0.3, -0.3], true);
    p2_case("bar crosses the 4 mm box edge on edge, no vertex inside (12 mm <= 100 mm)", thin, bar, [0.05, -0.05], false);
    p2_case("cube settles 1.5 mm into the 4 mm box", thin, cube, [0.2, top - 0.0005, top - 0.0015, top - 0.0015], false);
    p2_case("cube settles 1.9 mm into the 4 mm box", thin, cube, [0.2, top - 0.0005, top - 0.0019], false);
    p2_case("cube pushed 2.1 mm into the 4 mm box, past the box's mid-plane, its centre far above", thin, cube, [0.2, top - 0.0015, top - 0.0021], false);
    p2_case("cube pushed 60 mm into the 0.5 m box", thick, cube, [0.4, 0.35 - 0.01, 0.35 - 0.06], false);
    p2_case("cube lands 0.3 m deep in the 0.5 m box in one step (300 mm > 100 mm)", thick, cube, [0.36, 0.35 - 0.3], true);
    p2_case("cube driven on until its centre is past the 0.5 m box's mid-plane", thick, cube, [0.36, 0.15, 0.05, -0.05], true);
    p2_case("flat 4 mm plate pushed 3 mm into the 4 mm box", thin, flat_plate(), [0.1, 0.004 - 0.0015, 0.004 - 0.003], false);
    p2_case("flat 4 mm plate pushed 4.5 mm into the 4 mm box (4 mm <= 100 mm)", thin, flat_plate(), [0.1, 0.004 - 0.003, 0.004 - 0.0045], false);
    let thin_end = mass::Box { min: float3 { -1.09, -0.002, -0.5 }, max: float3 { -0.09, 0.002, 0.5 } };
    p2_case("cube sweeps through the 4 mm box 10 mm in from its end (10 mm <= 100 mm)", thin_end, cube, [0.3, -0.3], false);
    p2_case("cube slides along the 4 mm box's top, 1 mm in", thin, cube, [0.2, top - 0.001, top - 0.001], false);
    p2_case("flat 4 mm plate two-step crossing (+6, +1, -6 mm; 4 mm <= 100 mm)", thin, flat_plate(), [0.006, 0.001, -0.006], false);
    p2_case("flat 4 mm plate first overlap past mid-plane (+6, -1 mm; 4 mm <= 100 mm)", thin, flat_plate(), [0.006, -0.001], false);
    p2_case_3d("diagonal crossing (-x and +y before, -y after, swept meets box)", thin, cube,
               [float3 { -0.7, 0.3, 0.0 }, float3 { 0.0, -0.3, 0.0 }], true);
    p2_case_3d("diagonal miss past corner (-x and +y before, -y after, swept misses box)", thin, cube,
               [float3 { -0.9, 0.3, 0.0 }, float3 { -0.7, -0.3, 0.0 }], false);
    p2_case_3d("shallow traverse along top (-x|+y entry, +x|+y exit, 1 mm deep)", thin, cube,
               [float3 { -0.610, 0.103, 0.0 }, float3 { -0.590, 0.101, 0.0 }, float3 { 0.0, 0.101, 0.0 },
                float3 { 0.590, 0.101, 0.0 }, float3 { 0.610, 0.103, 0.0 }], false);
    p2_case_3d("shallow traverse reversal along top (+x|+y entry, -x|+y exit, 1 mm deep)", thin, cube,
               [float3 { 0.610, 0.103, 0.0 }, float3 { 0.590, 0.101, 0.0 }, float3 { 0.0, 0.101, 0.0 },
                float3 { -0.590, 0.101, 0.0 }, float3 { -0.610, 0.103, 0.0 }], false);
    p2_case_3d("diagonal corner graze (one-step past left edge, enters -x exits -y)", thin, cube,
               [float3 { -0.610, 0.103, 0.0 }, float3 { -0.599, -0.103, 0.0 }], false);
    p2_case_3d("diagonal corner graze (multi-step, enters +y exits -x)", thin, cube,
               [float3 { -0.610, 0.103, 0.0 }, float3 { -0.595, 0.101, 0.0 }, float3 { -0.605, 0.050, 0.0 }], false);
    p2_case_3d("offset shallow traverse along top (t_x=0.5 > t_y=1/3, 1 mm deep)", thin, cube,
               [float3 { -0.610, 0.1025, 0.0 }, float3 { -0.590, 0.1010, 0.0 }, float3 { 0.0, 0.1010, 0.0 },
                float3 { 0.590, 0.1010, 0.0 }, float3 { 0.610, 0.1025, 0.0 }], false);
    p2_case_3d("offset shallow traverse reversal along top", thin, cube,
               [float3 { 0.610, 0.1025, 0.0 }, float3 { 0.590, 0.1010, 0.0 }, float3 { 0.0, 0.1010, 0.0 },
                float3 { -0.590, 0.1010, 0.0 }, float3 { -0.610, 0.1025, 0.0 }], false);
    p2_case_3d("offset shallow entry then vertical through-crossing", thin, cube,
               [float3 { -0.610, 0.1025, 0.0 }, float3 { -0.590, 0.1010, 0.0 }, float3 { 0.0, 0.1010, 0.0 },
                float3 { 0.0, 0.050, 0.0 }, float3 { 0.0, -0.050, 0.0 }, float3 { 0.0, -0.110, 0.0 }], true);
    p2_case_3d("offset shallow entry then vertical through-crossing reversal", thin, cube,
               [float3 { 0.0, -0.110, 0.0 }, float3 { 0.0, -0.050, 0.0 }, float3 { 0.0, 0.050, 0.0 },
                float3 { 0.0, 0.1010, 0.0 }, float3 { -0.590, 0.1010, 0.0 }, float3 { -0.610, 0.1025, 0.0 }], true);
    // Round 6: thick box vertical through-crossing with orthogonal least-exit at midpoint, reversal, and without midpoint.
    p2_case_3d("thick box vertical crossing at x=0.280 (9 samples, +x least-exit at y=0)", thick, cube,
               [float3 { 0.280, 0.360, 0.0 }, float3 { 0.280, 0.240, 0.0 }, float3 { 0.280, 0.120, 0.0 },
                float3 { 0.280, 0.050, 0.0 }, float3 { 0.280, 0.0, 0.0 }, float3 { 0.280, -0.050, 0.0 },
                float3 { 0.280, -0.120, 0.0 }, float3 { 0.280, -0.240, 0.0 }, float3 { 0.280, -0.360, 0.0 }], true);
    p2_case_3d("thick box vertical crossing at x=0.280 reversal (9 samples)", thick, cube,
               [float3 { 0.280, -0.360, 0.0 }, float3 { 0.280, -0.240, 0.0 }, float3 { 0.280, -0.120, 0.0 },
                float3 { 0.280, -0.050, 0.0 }, float3 { 0.280, 0.0, 0.0 }, float3 { 0.280, 0.050, 0.0 },
                float3 { 0.280, 0.120, 0.0 }, float3 { 0.280, 0.240, 0.0 }, float3 { 0.280, 0.360, 0.0 }], true);
    p2_case_3d("thick box vertical crossing at x=0.280 without midpoint (8 samples)", thick, cube,
               [float3 { 0.280, 0.360, 0.0 }, float3 { 0.280, 0.240, 0.0 }, float3 { 0.280, 0.120, 0.0 },
                float3 { 0.280, 0.050, 0.0 }, float3 { 0.280, -0.050, 0.0 },
                float3 { 0.280, -0.120, 0.0 }, float3 { 0.280, -0.240, 0.0 }, float3 { 0.280, -0.360, 0.0 }], true);
    p2_case_3d("thick box vertical crossing at x=0.280 reversal without midpoint (8 samples)", thick, cube,
               [float3 { 0.280, -0.360, 0.0 }, float3 { 0.280, -0.240, 0.0 }, float3 { 0.280, -0.120, 0.0 },
                float3 { 0.280, -0.050, 0.0 }, float3 { 0.280, 0.050, 0.0 },
                float3 { 0.280, 0.120, 0.0 }, float3 { 0.280, 0.240, 0.0 }, float3 { 0.280, 0.360, 0.0 }], true);
    // Additional adversarial sampling variants: coarse/fine steps, near-edge offsets, diagonal/Z paths, non-tunnels.
    p2_case_3d("thick box coarse 3-sample vertical crossing at x=0.280 (+y never least-exit)", thick, cube,
               [float3 { 0.280, 0.360, 0.0 }, float3 { 0.280, 0.0, 0.0 }, float3 { 0.280, -0.360, 0.0 }], true);
    p2_case_3d("thick box near-edge vertical crossing at x=0.450 (centre inside, +x least-exit 3 steps)", thick, cube,
               [float3 { 0.450, 0.360, 0.0 }, float3 { 0.450, 0.240, 0.0 }, float3 { 0.450, 0.120, 0.0 },
                float3 { 0.450, 0.0, 0.0 }, float3 { 0.450, -0.120, 0.0 }, float3 { 0.450, -0.240, 0.0 },
                float3 { 0.450, -0.360, 0.0 }], true);
    p2_case_3d("thick box coarse near-edge vertical crossing at x=0.450 (+y never least-exit)", thick, cube,
               [float3 { 0.450, 0.360, 0.0 }, float3 { 0.450, 0.150, 0.0 }, float3 { 0.450, -0.150, 0.0 },
                float3 { 0.450, -0.360, 0.0 }], true);
    p2_case_3d("thick box diagonal multi-step crossing with +x least-exit at midpoint", thick, cube,
               [float3 { 0.100, 0.360, 0.0 }, float3 { 0.200, 0.180, 0.0 }, float3 { 0.280, 0.0, 0.0 },
                float3 { 0.360, -0.180, 0.0 }, float3 { 0.440, -0.360, 0.0 }], true);
    p2_case_3d("thick box Z-axis offset crossing near +x and +y (+y least-exit at z=0)", thick, cube,
               [float3 { 0.280, 0.140, 0.650 }, float3 { 0.280, 0.140, 0.450 }, float3 { 0.280, 0.140, 0.0 },
                float3 { 0.280, 0.140, -0.450 }, float3 { 0.280, 0.140, -0.650 }], true);
    p2_case_3d("fine-stepped shallow traverse along top (-x/+x least-exit at ends)", thin, cube,
               [float3 { -0.610, 0.101, 0.0 }, float3 { -0.5995, 0.101, 0.0 }, float3 { 0.0, 0.101, 0.0 },
                float3 { 0.5995, 0.101, 0.0 }, float3 { 0.610, 0.101, 0.0 }], false);
    p2_case_3d("no-midpoint fine-stepped shallow traverse along top", thin, cube,
               [float3 { -0.610, 0.101, 0.0 }, float3 { -0.5995, 0.101, 0.0 },
                float3 { 0.5995, 0.101, 0.0 }, float3 { 0.610, 0.101, 0.0 }], false);
    p2_case_3d("shallow 1 mm vertical graze along +x wall of thick box (fine steps)", thick, cube,
               [float3 { 0.599, 0.360, 0.0 }, float3 { 0.599, 0.3495, 0.0 }, float3 { 0.599, 0.0, 0.0 },
                float3 { 0.599, -0.3495, 0.0 }, float3 { 0.599, -0.360, 0.0 }], false);
    p2_case_3d("deep indent at x=0.280 reaching y=0 then backing out +y (320 mm > 100 mm)", thick, cube,
               [float3 { 0.280, 0.360, 0.0 }, float3 { 0.280, 0.050, 0.0 }, float3 { 0.280, 0.0, 0.0 },
                float3 { 0.280, 0.050, 0.0 }, float3 { 0.280, 0.360, 0.0 }], true);
    p2_case_3d("deep indent at x=0.280 reaching y=0 then exiting orthogonally out +x (320 mm > 100 mm)", thick, cube,
               [float3 { 0.280, 0.360, 0.0 }, float3 { 0.280, 0.0, 0.0 }, float3 { 0.650, 0.0, 0.0 }], true);
    let square = mass::Box { min: float3 { -0.25, -0.25, -0.25 }, max: float3 { 0.25, 0.25, 0.25 } };
    p2_case_3d("deep indent + lateral slide inside box + back out same face (+y; 200 mm > 100 mm)", square, cube,
               [float3 { 0.150, 0.360, 0.0 }, float3 { 0.150, 0.100, 0.0 },
                float3 { -0.150, 0.100, 0.0 }, float3 { -0.150, 0.360, 0.0 }], true);
    let small_box = mass::Box { min: float3 { -0.05, -0.05, -0.05 }, max: float3 { 0.05, 0.05, 0.05 } };
    var big_cube: float3[>..] = [];
    for i in 8 { big_cube.push(corner_of(mass::Box { min: float3 { -0.3, -0.3, -0.3 }, max: float3 { 0.3, 0.3, 0.3 } }, i)); }
    p2_case_3d("large prop (0.6 m) crossing small box (0.1 m) offset by 0.2 m (spans box)", small_box, big_cube,
               [float3 { 0.200, 0.400, 0.0 }, float3 { 0.200, 0.150, 0.0 }, float3 { 0.200, 0.0, 0.0 },
                float3 { 0.200, -0.150, 0.0 }, float3 { 0.200, -0.400, 0.0 }], true);
    p2_case_3d("coarse offset shallow entry directly to opposite side of mid-plane", thin, cube,
               [float3 { -0.610, 0.1025, 0.0 }, float3 { -0.590, 0.1010, 0.0 },
                float3 { 0.0, -0.050, 0.0 }, float3 { 0.0, -0.110, 0.0 }], true);
    p2_case_3d("coarse offset shallow entry directly to opposite side reversal", thin, cube,
               [float3 { 0.0, -0.110, 0.0 }, float3 { 0.0, -0.050, 0.0 },
                float3 { -0.590, 0.1010, 0.0 }, float3 { -0.610, 0.1025, 0.0 }], true);
    // Round 7 (astra): diagonal crossing, deep indent + lateral slide, thin_end with midpoint, 1 mm graze endpoints.
    p2_case_3d("astra diagonal crossing x=0.390+0.5y (7 samples)", thick, cube,
               [float3 { 0.570, 0.360, 0.0 }, float3 { 0.510, 0.240, 0.0 }, float3 { 0.450, 0.120, 0.0 },
                float3 { 0.390, 0.0, 0.0 }, float3 { 0.330, -0.120, 0.0 }, float3 { 0.270, -0.240, 0.0 },
                float3 { 0.210, -0.360, 0.0 }], true);
    p2_case_3d("astra diagonal crossing x=0.390+0.5y reversal (7 samples)", thick, cube,
               [float3 { 0.210, -0.360, 0.0 }, float3 { 0.270, -0.240, 0.0 }, float3 { 0.330, -0.120, 0.0 },
                float3 { 0.390, 0.0, 0.0 }, float3 { 0.450, 0.120, 0.0 }, float3 { 0.510, 0.240, 0.0 },
                float3 { 0.570, 0.360, 0.0 }], true);
    p2_case_3d("astra diagonal crossing x=0.390+0.5y without y=+0.240 (6 samples)", thick, cube,
               [float3 { 0.570, 0.360, 0.0 }, float3 { 0.450, 0.120, 0.0 },
                float3 { 0.390, 0.0, 0.0 }, float3 { 0.330, -0.120, 0.0 }, float3 { 0.270, -0.240, 0.0 },
                float3 { 0.210, -0.360, 0.0 }], true);
    p2_case_3d("astra deep indent + lateral slide + withdraw +y (150 mm > 100 mm)", thick, cube,
               [float3 { 0.570, 0.360, 0.0 }, float3 { 0.510, 0.240, 0.0 }, float3 { 0.450, 0.120, 0.0 },
                float3 { -0.450, 0.120, 0.0 }, float3 { -0.450, 0.360, 0.0 }], true);
    p2_case("astra thin_end with y=0 midpoint inserted (10 mm <= 100 mm)", thin_end, cube, [0.3, 0.0, -0.3], false);
    p2_case_3d("astra 1 mm vertical wall graze endpoints only", thick, cube,
               [float3 { 0.599, 0.360, 0.0 }, float3 { 0.599, -0.360, 0.0 }], false);

    // Round 8 (astra): diagonal thin-panel crossing (+x entry, -y exit), rotating crossing, rotated corner graze, near-tie subdivision.
    p2_case_3d("astra r8 thin diagonal crossing x=0.400+2.2y (3 samples)", thin, cube,
               [float3 { 1.060, 0.300, 0.0 }, float3 { 0.400, 0.0, 0.0 }, float3 { -0.260, -0.300, 0.0 }], true);
    p2_case_3d("astra r8 thin diagonal crossing x=0.400+2.2y reversal (3 samples)", thin, cube,
               [float3 { -0.260, -0.300, 0.0 }, float3 { 0.400, 0.0, 0.0 }, float3 { 1.060, 0.300, 0.0 }], true);
    p2_case_3d("astra r8 thin diagonal crossing x=0.400+2.2y endpoints only", thin, cube,
               [float3 { 1.060, 0.300, 0.0 }, float3 { -0.260, -0.300, 0.0 }], true);
    p2_case_3d("astra r8 thin diagonal crossing x=0.400+2.2y endpoints reversal", thin, cube,
               [float3 { -0.260, -0.300, 0.0 }, float3 { 1.060, 0.300, 0.0 }], true);

    let d2r = (PI as f64) / 180.0;
    let q35 = qd_euler(35.0 * d2r, 0.0, 0.0);
    let q45 = qd_euler(45.0 * d2r, 0.0, 0.0);
    let q55 = qd_euler(55.0 * d2r, 0.0, 0.0);
    p2_case_rot("astra r8 rotating edge crossing yaw 35->55 at x=0.635 (endpoints; 6.4 mm <= 100 mm)", thin, cube,
                [Vec3d { x: 0.635, y: 0.300, z: 0.0 }, Vec3d { x: 0.635, y: -0.300, z: 0.0 }],
                [q35, q55], false);
    p2_case_rot("astra r8 rotating edge crossing yaw 55->35 reversal (endpoints; 6.4 mm <= 100 mm)", thin, cube,
                [Vec3d { x: 0.635, y: -0.300, z: 0.0 }, Vec3d { x: 0.635, y: 0.300, z: 0.0 }],
                [q55, q35], false);
    p2_case_rot("astra r8 rotating edge crossing yaw 35->45->55 (midpoint; 6.4 mm <= 100 mm)", thin, cube,
                [Vec3d { x: 0.635, y: 0.300, z: 0.0 }, Vec3d { x: 0.635, y: 0.0, z: 0.0 }, Vec3d { x: 0.635, y: -0.300, z: 0.0 }],
                [q35, q45, q55], false);
    p2_case_rot("astra r8 rotating edge crossing yaw 55->45->35 reversal (midpoint; 6.4 mm <= 100 mm)", thin, cube,
                [Vec3d { x: 0.635, y: -0.300, z: 0.0 }, Vec3d { x: 0.635, y: 0.0, z: 0.0 }, Vec3d { x: 0.635, y: 0.300, z: 0.0 }],
                [q55, q45, q35], false);

    p2_case_rot("astra r8 rotated corner graze yaw 45 at x=z=0.570 (endpoints)", thin, cube,
                [Vec3d { x: 0.570, y: 0.300, z: 0.570 }, Vec3d { x: 0.570, y: -0.300, z: 0.570 }],
                [q45, q45], false);
    p2_case_rot("astra r8 rotated corner graze yaw 45 at x=z=0.570 reversal (endpoints)", thin, cube,
                [Vec3d { x: 0.570, y: -0.300, z: 0.570 }, Vec3d { x: 0.570, y: 0.300, z: 0.570 }],
                [q45, q45], false);
    p2_case_rot("astra r8 rotated corner graze yaw 45 at x=z=0.570 (midpoint)", thin, cube,
                [Vec3d { x: 0.570, y: 0.300, z: 0.570 }, Vec3d { x: 0.570, y: 0.0, z: 0.570 }, Vec3d { x: 0.570, y: -0.300, z: 0.570 }],
                [q45, q45, q45], false);

    p2_case_3d("astra r8 near-tie AC (thick)", thick, cube,
               [float3 { 0.60250030, 0.3600000, 0.0 }, float3 { 0.24250030, -0.3600000, 0.0 }], true);
    p2_case_3d("astra r8 near-tie ABC (thick)", thick, cube,
               [float3 { 0.60250030, 0.3600000, 0.0 }, float3 { 0.59500015, 0.3449997, 0.0 }, float3 { 0.24250030, -0.3600000, 0.0 }], true);
    p2_case_3d("astra r8 near-tie CA reversal (thick)", thick, cube,
               [float3 { 0.24250030, -0.3600000, 0.0 }, float3 { 0.60250030, 0.3600000, 0.0 }], true);
    p2_case_3d("astra r8 near-tie CBA reversal (thick)", thick, cube,
               [float3 { 0.24250030, -0.3600000, 0.0 }, float3 { 0.59500015, 0.3449997, 0.0 }, float3 { 0.60250030, 0.3600000, 0.0 }], true);

    p2_case_3d("astra r8 near-tie non-tunnel corner dip AC (thick)", thick, cube,
               [float3 { 0.60250030, 0.3600000, 0.0 }, float3 { 0.580, 0.315, 0.0 }, float3 { 0.610, 0.200, 0.0 }], false);
    p2_case_3d("astra r8 near-tie non-tunnel corner dip ABC (thick)", thick, cube,
               [float3 { 0.60250030, 0.3600000, 0.0 }, float3 { 0.59500015, 0.3449997, 0.0 },
                float3 { 0.580, 0.315, 0.0 }, float3 { 0.610, 0.200, 0.0 }], false);
    p2_case_3d("astra r8 near-tie non-tunnel corner dip CA reversal (thick)", thick, cube,
               [float3 { 0.610, 0.200, 0.0 }, float3 { 0.580, 0.315, 0.0 }, float3 { 0.60250030, 0.3600000, 0.0 }], false);
    p2_case_3d("astra r8 near-tie non-tunnel corner dip CBA reversal (thick)", thick, cube,
               [float3 { 0.610, 0.200, 0.0 }, float3 { 0.580, 0.315, 0.0 },
                float3 { 0.59500015, 0.3449997, 0.0 }, float3 { 0.60250030, 0.3600000, 0.0 }], false);

    let cone_pts = test_cone();
    let qp0 = qd_euler(0.0, -25.0 * d2r, 15.0 * d2r);
    let qp1 = qd_euler(30.0 * d2r, 25.0 * d2r, -15.0 * d2r);
    p2_case_rot("rotating cone crossing thin panel (yaw+pitch+roll)", thin, cone_pts,
                [Vec3d { x: 0.0, y: 0.400, z: 0.0 }, Vec3d { x: 0.0, y: -0.400, z: 0.0 }],
                [qp0, qp1], true);
    p2_case_rot("rotating cone crossing thin panel reversal", thin, cone_pts,
                [Vec3d { x: 0.0, y: -0.400, z: 0.0 }, Vec3d { x: 0.0, y: 0.400, z: 0.0 }],
                [qp1, qp0], true);
    p2_case_rot("rotated cone 1 mm graze past thin panel edge", thin, cone_pts,
                [Vec3d { x: 0.649, y: 0.400, z: 0.0 }, Vec3d { x: 0.649, y: -0.400, z: 0.0 }],
                [q45, q45], false);
    p2_case_rot("rotated cone 1 mm graze past thin panel edge reversal", thin, cone_pts,
                [Vec3d { x: 0.649, y: -0.400, z: 0.0 }, Vec3d { x: 0.649, y: 0.400, z: 0.0 }],
                [q45, q45], false);

    // Round 9 (astra): 4 counterexamples (endpoints, midpoint, reversed).
    // #1: diagonal crossing (+x entry, +z exit) through thin panel: x = 0.380 + 2.4y, z = 0.380 - 2.4y.
    p2_case_3d("astra r9 #1 thin diagonal +x->+z crossing (endpoints)", thin, cube,
               [float3 { 1.100, 0.300, -0.340 }, float3 { -0.340, -0.300, 1.100 }], true);
    p2_case_3d("astra r9 #1 thin diagonal +x->+z crossing reversal (endpoints)", thin, cube,
               [float3 { -0.340, -0.300, 1.100 }, float3 { 1.100, 0.300, -0.340 }], true);
    p2_case_3d("astra r9 #1 thin diagonal +x->+z crossing (midpoint)", thin, cube,
               [float3 { 1.100, 0.300, -0.340 }, float3 { 0.380, 0.0, 0.380 }, float3 { -0.340, -0.300, 1.100 }], true);
    p2_case_3d("astra r9 #1 thin diagonal +x->+z crossing reversal (midpoint)", thin, cube,
               [float3 { -0.340, -0.300, 1.100 }, float3 { 0.380, 0.0, 0.380 }, float3 { 1.100, 0.300, -0.340 }], true);

    // #2: rotating cube at (0.490, 0.0995, 0) about z from 0 to -0.0028 rad (tests B_core universal vertex bound).
    let qz0 = qd_id();
    let qzm = qd_axis_angle(Vec3d { x: 0.0, y: 0.0, z: 1.0 }, -0.0014);
    let qz1 = qd_axis_angle(Vec3d { x: 0.0, y: 0.0, z: 1.0 }, -0.0028);
    let c_r9_2 = Vec3d { x: 0.490, y: 0.0995, z: 0.0 };
    p2_case_rot("astra r9 #2 rotating thin bound z 0->-0.0028 (endpoints)", thin, cube, [c_r9_2, c_r9_2], [qz0, qz1], false);
    p2_case_rot("astra r9 #2 rotating thin bound z -0.0028->0 reversal (endpoints)", thin, cube, [c_r9_2, c_r9_2], [qz1, qz0], false);
    p2_case_rot("astra r9 #2 rotating thin bound z 0->-0.0014->-0.0028 (midpoint)", thin, cube, [c_r9_2, c_r9_2, c_r9_2], [qz0, qzm, qz1], false);
    p2_case_rot("astra r9 #2 rotating thin bound z -0.0028->-0.0014->0 reversal (midpoint)", thin, cube, [c_r9_2, c_r9_2, c_r9_2], [qz1, qzm, qz0], false);

    // #3: frozen-orientation transition symmetry under reversal (thick + cube, rotation about x).
    let qx_p3 = qd_axis_angle(Vec3d { x: 1.0, y: 0.0, z: 0.0 }, 0.003);
    let qx_p1 = qd_axis_angle(Vec3d { x: 1.0, y: 0.0, z: 0.0 }, 0.001);
    let qx_m1 = qd_axis_angle(Vec3d { x: 1.0, y: 0.0, z: 0.0 }, -0.001);
    let c3_a = Vec3d { x: -0.10000, y: 0.20000, z: 0.0 };
    let c3_b = Vec3d { x: 0.59495, y: 0.34505, z: 0.0 };
    let c3_c = Vec3d { x: 1.28990, y: 0.49010, z: 0.0 };
    p2_case_rot("astra r9 #3 frozen-orientation transition (endpoints)", thick, cube, [c3_a, c3_c], [qx_p3, qx_m1], true);
    p2_case_rot("astra r9 #3 frozen-orientation transition reversal (endpoints)", thick, cube, [c3_c, c3_a], [qx_m1, qx_p3], true);
    p2_case_rot("astra r9 #3 frozen-orientation transition (midpoint)", thick, cube, [c3_a, c3_b, c3_c], [qx_p3, qx_p1, qx_m1], true);
    p2_case_rot("astra r9 #3 frozen-orientation transition reversal (midpoint)", thick, cube, [c3_c, c3_b, c3_a], [qx_m1, qx_p1, qx_p3], true);

    // #4: surrogate vs real-motion co-rotation check (both bodies rotate 0.05 rad at 2 m separation -> ~0.625 mm).
    var geo_cube_r9 = PropGeo { .. };
    build_prop_geo(cube, geo_cube_r9);
    let qt0 = physics::Transform { p: float3 { 0.0, 0.0, 0.0 }, q: physics::quat_identity };
    let q_005 = physics::Quat { x: 0.0, y: sin(0.025) as f32, z: 0.0, w: cos(0.025) as f32 };
    let qt1 = physics::Transform { p: float3 { 0.0, 0.0, 0.0 }, q: q_005 };
    let pt0 = physics::Transform { p: float3 { 2.0, 0.0, 0.0 }, q: physics::quat_identity };
    let pt1 = physics::Transform { p: float3 { 2.0, 0.0, 0.0 }, q: q_005 };
    let z3 = Vec3d { x: 0.0, y: 0.0, z: 0.0 };
    let serr = measure_surrogate_err(geo_cube_r9, qt0, pt0, qt1, pt1, z3, z3);
    let serr_ok = abs(serr.center * 1000.0 - 0.625) < 0.01;
    print("P2 FIXTURE astra r9 #4 surrogate co-rotation 0.05 rad at 2 m: center err mm ", serr.center * 1000.0,
          " vertex err mm ", serr.vertex * 1000.0, " ", if serr_ok { "ok" } else { "WRONG" });

    // Round 10 (astra): #1 flat_plate through thick (endpoints, midpoint, reversals),
    // #2 bar sliding 1 mm inside thick top (+ reversal), #3 mixed rot+trans (original x=0.5949 + boundary 100.10 mm ambiguity preservation),
    // #4 both-open thick + cube (+ reversal).
    p2_case("astra r10 #1 flat_plate through thick (endpoints; 252 mm > 100 mm)", thick, flat_plate(), [0.300, -0.300], true);
    p2_case("astra r10 #1 flat_plate through thick reversal (endpoints)", thick, flat_plate(), [-0.300, 0.300], true);
    p2_case("astra r10 #1 flat_plate through thick (midpoint)", thick, flat_plate(), [0.300, 0.0, -0.300], true);
    p2_case("astra r10 #1 flat_plate through thick reversal (midpoint)", thick, flat_plate(), [-0.300, 0.0, 0.300], true);

    p2_case_3d("astra r10 #2 bar sliding 1 mm inside thick core top (6 mm <= 100 mm)", thick, bar,
               [float3 { -0.60, 0.254, 0.0 }, float3 { -0.60, 0.270, 0.0 }], false);
    p2_case_3d("astra r10 #2 bar full top slide (-0.60->+0.60 at y=0.254; 6 mm <= 100 mm)", thick, bar,
               [float3 { -0.60, 0.270, 0.0 }, float3 { -0.60, 0.254, 0.0 },
                float3 { 0.60, 0.254, 0.0 }, float3 { 0.60, 0.270, 0.0 }], false);
    p2_case_3d("astra r10 #2 bar full top slide reversal", thick, bar,
               [float3 { 0.60, 0.270, 0.0 }, float3 { 0.60, 0.254, 0.0 },
                float3 { -0.60, 0.254, 0.0 }, float3 { -0.60, 0.270, 0.0 }], false);

    let qx_002 = qd_axis_angle(Vec3d { x: 1.0, y: 0.0, z: 0.0 }, 0.002);
    p2_case_rot("astra r10 #3 mixed rot+trans at x=0.5949 (5.1 mm <= 100 mm)", thin, cube,
                [Vec3d { x: 0.5949, y: 0.200, z: 0.0 }, Vec3d { x: 0.5949, y: -0.101, z: 0.0 }, Vec3d { x: 0.5949, y: -0.150, z: 0.0 }],
                [qx_002, qd_id(), qd_id()], false);
    p2_case_rot("astra r10 #3 mixed rot+trans at x=0.5949 reversal", thin, cube,
                [Vec3d { x: 0.5949, y: -0.150, z: 0.0 }, Vec3d { x: 0.5949, y: -0.101, z: 0.0 }, Vec3d { x: 0.5949, y: 0.200, z: 0.0 }],
                [qd_id(), qd_id(), qx_002], false);

    // Mixed rot+trans directly at the 100 mm boundary (x = 0.4999 -> D = 100.10 mm, eps_step = 0.1732 mm -> Ambiguous)
    // followed by a purely translating step: verifies Outer-band history is preserved in both forward and reversed order.
    var geo_cube_r10 = PropGeo { .. };
    build_prop_geo(cube, geo_cube_r10);
    let r10_mix_fwd = eval_through_path_rot(thin, geo_cube_r10,
        [Vec3d { x: 0.4999, y: 0.200, z: 0.0 }, Vec3d { x: 0.4999, y: -0.101, z: 0.0 }, Vec3d { x: 0.4999, y: -0.150, z: 0.0 }],
        [qx_002, qd_id(), qd_id()]);
    let r10_mix_rev = eval_through_path_rot(thin, geo_cube_r10,
        [Vec3d { x: 0.4999, y: -0.150, z: 0.0 }, Vec3d { x: 0.4999, y: -0.101, z: 0.0 }, Vec3d { x: 0.4999, y: 0.200, z: 0.0 }],
        [qd_id(), qd_id(), qx_002]);
    let r10_mix_ok = (r10_mix_fwd == 2) && (r10_mix_rev == 2);
    print("P2 FIXTURE astra r10 #3 mixed rot+trans 100.10 mm boundary (preserves Ambiguous): fwd ", r10_mix_fwd,
          " rev ", r10_mix_rev, " (expected 2/2) ", if r10_mix_ok { "ok" } else { "WRONG" });

    p2_case("astra r10 #4 both-open thick + cube y=+0.300->-0.050 (350 mm > 100 mm)", thick, cube, [0.300, -0.050], true);
    p2_case("astra r10 #4 both-open thick + cube reversal", thick, cube, [-0.050, 0.300], true);

    // Round 11 fixtures: tiny-angle stability (1e-9 rad) and exact-threshold (D == tau).
    var dyadic_cube: float3[>..] = [];
    for i in 8 { dyadic_cube.push(corner_of(mass::Box { min: float3 { -0.125, -0.125, -0.125 }, max: float3 { 0.125, 0.125, 0.125 } }, i)); }
    var geo_dyadic = PropGeo { .. };
    build_prop_geo(dyadic_cube, geo_dyadic);

    let qx_tiny = qd_axis_angle(Vec3d { x: 1.0, y: 0.0, z: 0.0 }, 1.0e-9);
    let tiny_ang = qd_angle(qd_id(), qx_tiny);
    let tiny_ang_ok = tiny_ang > 0.99e-9 && tiny_ang < 1.01e-9;
    print("P2 FIXTURE r11 tiny-angle qd_angle(id, 1e-9 rad): ", tiny_ang, " ", if tiny_ang_ok { "ok" } else { "WRONG" });

    // Round 12 exact-threshold construction: limiting box face at x = 0.0, cube half-extent 0.125,
    // centre at x_exact = 0.125 - tau so 0.0 - ((0.125 - tau) + (-0.125)) == tau in binary64.
    let exact_box = mass::Box { min: float3 { -1.0, -0.002, -0.5 }, max: float3 { 0.0, 0.002, 0.5 } };
    let x_exact = 0.125 - P2A_DEPTH_BOUND;
    let d_exact = exact_sat_depth_at(exact_box, geo_dyadic, Vec3d { x: x_exact, y: 0.0, z: 0.0 }, qd_id());
    let d_exact_eq = (d_exact == P2A_DEPTH_BOUND);
    print("P2 FIXTURE r12 exact-threshold binary64 equality: d_exact ", d_exact, " tau ", P2A_DEPTH_BOUND,
          " diff ", d_exact - P2A_DEPTH_BOUND, " eq ", d_exact_eq, " ", if d_exact_eq { "ok" } else { "WRONG" });
    assert(d_exact_eq);

    let r11_tiny_fwd = eval_through_path_rot(exact_box, geo_dyadic,
        [Vec3d { x: x_exact, y: 0.25, z: 0.0 }, Vec3d { x: x_exact, y: -0.25, z: 0.0 }],
        [qd_id(), qx_tiny]);
    let r11_tiny_rev = eval_through_path_rot(exact_box, geo_dyadic,
        [Vec3d { x: x_exact, y: -0.25, z: 0.0 }, Vec3d { x: x_exact, y: 0.25, z: 0.0 }],
        [qx_tiny, qd_id()]);
    let r11_tiny_ok = (r11_tiny_fwd == 2) && (r11_tiny_rev == 2);
    print("P2 FIXTURE r11 tiny-angle 1e-9 rad at exact threshold (Ambiguous): fwd ", r11_tiny_fwd,
          " rev ", r11_tiny_rev, " (expected 2/2) ", if r11_tiny_ok { "ok" } else { "WRONG" });

    p2_case_rot("r11 tiny-angle 1e-9 rad clearly failing (tau + 5 mm)", exact_box, dyadic_cube,
        [Vec3d { x: x_exact - 0.005, y: 0.25, z: 0.0 }, Vec3d { x: x_exact - 0.005, y: -0.25, z: 0.0 }],
        [qd_id(), qx_tiny], true);
    p2_case_rot("r11 tiny-angle 1e-9 rad clearly passing (tau - 5 mm)", exact_box, dyadic_cube,
        [Vec3d { x: x_exact + 0.005, y: 0.25, z: 0.0 }, Vec3d { x: x_exact + 0.005, y: -0.25, z: 0.0 }],
        [qd_id(), qx_tiny], false);

    p2_case_rot("r11 exact-threshold translating D == tau (strict > -> Pass)", exact_box, dyadic_cube,
        [Vec3d { x: x_exact, y: 0.25, z: 0.0 }, Vec3d { x: x_exact, y: -0.25, z: 0.0 }],
        [qd_id(), qd_id()], false);
    p2_case_rot("r11 exact-threshold translating D == tau reversal (Pass)", exact_box, dyadic_cube,
        [Vec3d { x: x_exact, y: -0.25, z: 0.0 }, Vec3d { x: x_exact, y: 0.25, z: 0.0 }],
        [qd_id(), qd_id()], false);
    p2_case_rot("r11 exact-threshold translating D == tau + 0.001 mm (Fail)", exact_box, dyadic_cube,
        [Vec3d { x: x_exact - 1.0e-6, y: 0.25, z: 0.0 }, Vec3d { x: x_exact - 1.0e-6, y: -0.25, z: 0.0 }],
        [qd_id(), qd_id()], true);
    p2_case_rot("r11 exact-threshold translating D == tau - 0.001 mm (Pass)", exact_box, dyadic_cube,
        [Vec3d { x: x_exact + 1.0e-6, y: 0.25, z: 0.0 }, Vec3d { x: x_exact + 1.0e-6, y: -0.25, z: 0.0 }],
        [qd_id(), qd_id()], false);

    // Round 12 controlled 30 m/s synthetic centre-entry trajectory (shipped yard_cone over 5 steps at
    // 240 Hz, dz = 0.125 m/step, crossing a 4 mm vertical chassis panel between sampled poses z = +-0.0625 m,
    // with 0 sampled chassis corners inside the cone so P2b does not fire while P2a independently fails it).
    let synth_panel = mass::Box { min: float3 { -0.5, -0.35, -0.002 }, max: float3 { 0.5, 0.35, 0.002 } };
    let synth_cone_pts = shipped_yard_cone();
    var geo_yard_cone = PropGeo { .. };
    build_prop_geo(synth_cone_pts, geo_yard_cone);
    let synth_cs = [
        Vec3d { x: 0.0, y: 0.0, z: -0.3125 },
        Vec3d { x: 0.0, y: 0.0, z: -0.1875 },
        Vec3d { x: 0.0, y: 0.0, z: -0.0625 },
        Vec3d { x: 0.0, y: 0.0, z:  0.0625 },
        Vec3d { x: 0.0, y: 0.0, z:  0.1875 },
        Vec3d { x: 0.0, y: 0.0, z:  0.3125 },
    ];
    let synth_qs = [qd_id(), qd_id(), qd_id(), qd_id(), qd_id(), qd_id()];
    // Verify 0 sampled corner intrusions (P2b silent) across all 6 poses.
    var synth_corners_in: i64 = 0;
    for sc in synth_cs {
        for ci in 8 {
            let co = corner_of(synth_panel, ci);
            let rel = Vec3d { x: (co.x as f64) - sc.x, y: (co.y as f64) - sc.y, z: (co.z as f64) - sc.z };
            if point_in_yard_cone_centered(rel) { synth_corners_in++; }
        }
    }
    let synth_boxes = [synth_panel];
    let empty_pts_s: float3[>..] = [];
    let empty_hulls_s: physics::Hull[>..] = [];
    var synth_fwd = new_through(1);
    for i in (synth_cs.len - 1) {
        through_step(synth_fwd, geo_yard_cone, synth_cs[i], synth_qs[i], synth_cs[i + 1], synth_qs[i + 1], empty_pts_s, synth_boxes, empty_hulls_s);
    }
    through_finish(synth_fwd, synth_boxes);
    var synth_rev = new_through(1);
    for i in (synth_cs.len - 1) {
        let j = synth_cs.len - 1 - i;
        through_step(synth_rev, geo_yard_cone, synth_cs[j], synth_qs[j], synth_cs[j - 1], synth_qs[j - 1], empty_pts_s, synth_boxes, empty_hulls_s);
    }
    through_finish(synth_rev, synth_boxes);
    let synth_ok = (synth_corners_in == 0) && (synth_fwd.body_through_hits == 1) && (synth_rev.body_through_hits == 1)
                   && (synth_fwd.tunnels == 1) && (synth_fwd.ambiguous == 0)
                   && (synth_rev.tunnels == 1) && (synth_rev.ambiguous == 0);
    print("P2 FIXTURE r12 synthetic 30 m/s yard_cone centre-entry (5 steps, 4 mm panel): corners_in ", synth_corners_in,
          " bt fwd/rev ", synth_fwd.body_through_hits, "/", synth_rev.body_through_hits,
          " failed fwd/rev ", synth_fwd.tunnels, "/", synth_rev.tunnels,
          " ambig ", synth_fwd.ambiguous, "/", synth_rev.ambiguous,
          " max_d_mm ", synth_fwd.max_d_frozen * 1000.0, " ub_mm ", synth_fwd.max_d_ub * 1000.0,
          " ", if synth_ok { "ok" } else { "WRONG" });

    // Round 13 regression fixture: zero-frozen-depth rotating substep whose endpoints penetrate.
    // Cube half-extent 125 mm, centre 125.05 mm from a wide box face at x = 0, rotating about Z
    // from -0.001 to +0.001 rad without translation (1 substep, midpoint gap 0.05 mm -> frozen depth 0,
    // endpoint penetration ~0.075 mm, rotational allowance ~0.217 mm).
    let r13_box = mass::Box { min: float3 { -1.0, -1.0, -1.0 }, max: float3 { 0.0, 1.0, 1.0 } };
    let r13_c = Vec3d { x: 0.12505, y: 0.0, z: 0.0 };
    let r13_q0 = qd_axis_angle(Vec3d { x: 0.0, y: 0.0, z: 1.0 }, -0.001);
    let r13_q1 = qd_axis_angle(Vec3d { x: 0.0, y: 0.0, z: 1.0 },  0.001);
    let r13_d_mid = exact_sat_depth_at(r13_box, geo_dyadic, r13_c, qd_id());
    let r13_d_ep0 = exact_sat_depth_at(r13_box, geo_dyadic, r13_c, r13_q0);
    let r13_d_ep1 = exact_sat_depth_at(r13_box, geo_dyadic, r13_c, r13_q1);
    let r13_true_peak = if r13_d_ep0 > r13_d_ep1 { r13_d_ep0 } else { r13_d_ep1 };
    let r13_boxes = [r13_box];
    var r13_fwd = new_through(1);
    through_step(r13_fwd, geo_dyadic, r13_c, r13_q0, r13_c, r13_q1, empty_pts_s, r13_boxes, empty_hulls_s);
    through_finish(r13_fwd, r13_boxes);
    var r13_rev = new_through(1);
    through_step(r13_rev, geo_dyadic, r13_c, r13_q1, r13_c, r13_q0, empty_pts_s, r13_boxes, empty_hulls_s);
    through_finish(r13_rev, r13_boxes);
    let r13_ok = (r13_d_mid < -0.049e-3) && (r13_d_mid > -0.051e-3) && (r13_true_peak > 0.07e-3)
                 && (r13_fwd.max_d_frozen == 0.0) && (r13_rev.max_d_frozen == 0.0)
                 && (r13_fwd.max_d_ub >= r13_true_peak) && (r13_rev.max_d_ub >= r13_true_peak)
                 && (r13_fwd.tunnels == 0) && (r13_fwd.ambiguous == 0)
                 && (r13_rev.tunnels == 0) && (r13_rev.ambiguous == 0);
    print("P2 FIXTURE r13 zero-frozen rotating envelope bound (125 mm cube, 0.05 mm gap, +-0.001 rad Z): d_mid_mm ",
          r13_d_mid * 1000.0, " true_peak_mm ", r13_true_peak * 1000.0,
          " frozen_mm ", r13_fwd.max_d_frozen * 1000.0,
          " ub_fwd_mm ", r13_fwd.max_d_ub * 1000.0, " ub_rev_mm ", r13_rev.max_d_ub * 1000.0,
          " ", if r13_ok { "ok" } else { "WRONG" });

    print("P2 FIXTURE cumulative witness failures (incl. 100.10 mm & tiny-angle): ", g_rot_witness_bad,
          " ", if g_rot_witness_bad == 0 { "ok" } else { "WRONG" });

    p2_property_test();
}

struct PathEval { verdict: i64, witness_ok: bool }

fn eval_through_path_rot_full(b: mass::Box, pgeo: const PropGeo&, cs: const Vec3d[:], qs: const Quatd[:]) -> PathEval {
    let boxes = [b];
    let empty_pts: float3[>..] = [];
    let empty_hulls: physics::Hull[>..] = [];
    var t = new_through(1);
    for k in cs.len - 1 {
        through_step(t, pgeo, cs[k], qs[k], cs[k + 1], qs[k + 1], empty_pts, boxes, empty_hulls);
    }
    through_finish(t, boxes);
    let wok = t.ambig_witness_bad == 0;
    if t.tunnels > 0 { return PathEval { verdict: 1, witness_ok: wok }; }
    if t.ambiguous > 0 { return PathEval { verdict: 2, witness_ok: wok }; }
    return PathEval { verdict: 0, witness_ok: wok };
}

// Returns 0 = Pass, 1 = Fail (definite), 2 = Ambiguous (within +-eps_step rotational band).
var g_rot_witness_bad: i64 = 0;
fn eval_through_path_rot(b: mass::Box, pgeo: const PropGeo&, cs: const Vec3d[:], qs: const Quatd[:]) -> i64 {
    let res = eval_through_path_rot_full(b, pgeo, cs, qs);
    if !res.witness_ok { g_rot_witness_bad++; }
    return res.verdict;
}

fn lcg_next(seed: u64&) -> u64 {
    seed = seed * 6364136223846793005 + 1442695040888963407;
    return seed;
}

fn rand_f64(seed: u64&) -> f64 {
    let v = (lcg_next(seed) >> 11) as f64;
    return v / (9007199254740992.0 as f64);
}

fn p2_property_test() {
    let thin = mass::Box { min: float3 { -0.5, -0.002, -0.5 }, max: float3 { 0.5, 0.002, 0.5 } };
    let thick = mass::Box { min: float3 { -0.5, -0.25, -0.5 }, max: float3 { 0.5, 0.25, 0.5 } };
    let thin_end = mass::Box { min: float3 { -1.09, -0.002, -0.5 }, max: float3 { -0.09, 0.002, 0.5 } };
    let square = mass::Box { min: float3 { -0.25, -0.25, -0.25 }, max: float3 { 0.25, 0.25, 0.25 } };
    let small_box = mass::Box { min: float3 { -0.05, -0.05, -0.05 }, max: float3 { 0.05, 0.05, 0.05 } };
    var cube: float3[>..] = [];
    for i in 8 { cube.push(corner_of(mass::Box { min: float3 { -0.1, -0.1, -0.1 }, max: float3 { 0.1, 0.1, 0.1 } }, i)); }
    var bar: float3[>..] = [];
    for i in 8 { bar.push(corner_of(mass::Box { min: float3 { -1.0, -0.01, -0.01 }, max: float3 { 1.0, 0.01, 0.01 } }, i)); }
    var big_cube: float3[>..] = [];
    for i in 8 { big_cube.push(corner_of(mass::Box { min: float3 { -0.3, -0.3, -0.3 }, max: float3 { 0.3, 0.3, 0.3 } }, i)); }
    let plate = flat_plate();

    var geo_cube = PropGeo { .. }; build_prop_geo(cube, geo_cube);
    var geo_bar = PropGeo { .. }; build_prop_geo(bar, geo_bar);
    var geo_plate = PropGeo { .. }; build_prop_geo(plate, geo_plate);
    var geo_big = PropGeo { .. }; build_prop_geo(big_cube, geo_big);
    let cone_pts = test_cone();
    var geo_cone = PropGeo { .. }; build_prop_geo(cone_pts, geo_cone);

    let box_list = [thick, thin, thin_end, thin, thin, small_box, square];

    // --- Part 1: Straight translating trajectories (Delta theta = 0, exact single-slab N = 1) ---
    var seed: u64 = 0x55C0DE7712345678;
    let n_random = 2000;
    let n_subdivs = 5;
    var total_trajs = 0;
    var total_subdiv_evals = 0;
    var total_reversals = 0;
    var true_trajs = 0;
    var false_trajs = 0;
    var ambig_evals = 0;
    var disagreements = 0;

    let targeted_p0 = [
        float3 { 0.570, 0.360, 0.0 },
        float3 { 0.0, 0.300, 0.0 },
        float3 { 0.599, 0.360, 0.0 },
        float3 { -0.610, 0.101, 0.0 },
        float3 { 0.280, 0.360, 0.0 },
        float3 { 0.0, 0.400, 0.0 },
        float3 { -0.610, 0.103, 0.0 },
        float3 { 1.060, 0.300, 0.0 },
        float3 { 0.60250030, 0.3600000, 0.0 },
        float3 { 1.100, 0.300, -0.340 },
    ];
    let targeted_p1 = [
        float3 { 0.210, -0.360, 0.0 },
        float3 { 0.0, -0.300, 0.0 },
        float3 { 0.599, -0.360, 0.0 },
        float3 { 0.610, 0.101, 0.0 },
        float3 { 0.280, -0.360, 0.0 },
        float3 { 0.700, -0.200, 0.0 },
        float3 { -0.599, -0.103, 0.0 },
        float3 { -0.260, -0.300, 0.0 },
        float3 { 0.24250030, -0.3600000, 0.0 },
        float3 { -0.340, -0.300, 1.100 },
    ];
    let targeted_pair = [0, 2, 0, 1, 0, 0, 1, 1, 0, 1];

    let total_cases = targeted_p0.len + n_random;
    let qid = qd_id();
    for idx in total_cases {
        var pair_id = 0;
        var p0 = Vec3d { x: 0.0, y: 0.0, z: 0.0 };
        var p1 = Vec3d { x: 0.0, y: 0.0, z: 0.0 };
        if idx < targeted_p0.len {
            pair_id = targeted_pair[idx];
            p0 = v3d(targeted_p0[idx]);
            p1 = v3d(targeted_p1[idx]);
        } else {
            pair_id = (idx - targeted_p0.len) % box_list.len;
            let b = box_list[pair_id];
            let bc = float3 { 0.5 * (b.min.x + b.max.x), 0.5 * (b.min.y + b.max.y), 0.5 * (b.min.z + b.max.z) };
            let span = float3 { (b.max.x - b.min.x) + 0.6, (b.max.y - b.min.y) + 0.6, (b.max.z - b.min.z) + 0.6 };
            p0 = Vec3d {
                x: (bc.x as f64) + (rand_f64(seed) - 0.5) * 1.8 * (span.x as f64),
                y: (bc.y as f64) + (rand_f64(seed) - 0.5) * 1.8 * (span.y as f64),
                z: (bc.z as f64) + (rand_f64(seed) - 0.5) * 1.8 * (span.z as f64),
            };
            p1 = Vec3d {
                x: (bc.x as f64) + (rand_f64(seed) - 0.5) * 1.8 * (span.x as f64),
                y: (bc.y as f64) + (rand_f64(seed) - 0.5) * 1.8 * (span.y as f64),
                z: (bc.z as f64) + (rand_f64(seed) - 0.5) * 1.8 * (span.z as f64),
            };
        }
        let b = box_list[pair_id];
        let v_ref = if pair_id == 3 { eval_through_path_rot(b, geo_bar, [p0, p1], [qid, qid]) }
                    else if pair_id == 4 { eval_through_path_rot(b, geo_plate, [p0, p1], [qid, qid]) }
                    else if pair_id == 5 { eval_through_path_rot(b, geo_big, [p0, p1], [qid, qid]) }
                    else { eval_through_path_rot(b, geo_cube, [p0, p1], [qid, qid]) };
        total_trajs++;
        total_subdiv_evals++;
        if v_ref == 1 { true_trajs++; } else if v_ref == 0 { false_trajs++; } else { ambig_evals++; }

        var bad = v_ref == 2;
        let v_rev = if pair_id == 3 { eval_through_path_rot(b, geo_bar, [p1, p0], [qid, qid]) }
                    else if pair_id == 4 { eval_through_path_rot(b, geo_plate, [p1, p0], [qid, qid]) }
                    else if pair_id == 5 { eval_through_path_rot(b, geo_big, [p1, p0], [qid, qid]) }
                    else { eval_through_path_rot(b, geo_cube, [p1, p0], [qid, qid]) };
        total_reversals++;
        if v_rev == 2 { ambig_evals++; }
        if v_rev != v_ref { bad = true; }

        for s in n_subdivs {
            let n_int = 1 + ((lcg_next(seed) % 15) as i64);
            var ts: f64[>..] = [0.0];
            for _ in n_int { ts.push(rand_f64(seed)); }
            ts.push(1.0);
            for i in 1..ts.len {
                let key = ts[i];
                var j = i - 1;
                while j >= 0 && ts[j] > key {
                    ts[j + 1] = ts[j];
                    j--;
                }
                ts[j + 1] = key;
            }
            var fwd_c: Vec3d[>..] = [];
            var fwd_q: Quatd[>..] = [];
            for tv in ts {
                fwd_c.push(lerp3d(p0, p1, tv));
                fwd_q.push(qid);
            }
            let vf = if pair_id == 3 { eval_through_path_rot(b, geo_bar, fwd_c, fwd_q) }
                     else if pair_id == 4 { eval_through_path_rot(b, geo_plate, fwd_c, fwd_q) }
                     else if pair_id == 5 { eval_through_path_rot(b, geo_big, fwd_c, fwd_q) }
                     else if pair_id >= 7 { eval_through_path_rot(b, geo_cone, fwd_c, fwd_q) }
                     else { eval_through_path_rot(b, geo_cube, fwd_c, fwd_q) };
            total_subdiv_evals++;
            if vf == 2 { ambig_evals++; }
            if vf != v_ref { bad = true; }

            var rev_c: Vec3d[>..] = [];
            var rev_q: Quatd[>..] = [];
            for i in fwd_c.len {
                rev_c.push(fwd_c[fwd_c.len - 1 - i]);
                rev_q.push(qid);
            }
            let vr = if pair_id == 3 { eval_through_path_rot(b, geo_bar, rev_c, rev_q) }
                     else if pair_id == 4 { eval_through_path_rot(b, geo_plate, rev_c, rev_q) }
                     else if pair_id == 5 { eval_through_path_rot(b, geo_big, rev_c, rev_q) }
                     else if pair_id >= 7 { eval_through_path_rot(b, geo_cone, rev_c, rev_q) }
                     else { eval_through_path_rot(b, geo_cube, rev_c, rev_q) };
            total_reversals++;
            if vr == 2 { ambig_evals++; }
            if vr != v_ref { bad = true; }
        }
        if bad {
            disagreements++;
            if disagreements <= 10 {
                print("P2 PROP TRANS DISAGREE idx ", idx, " pair ", pair_id, " ref ", v_ref);
            }
        }
    }
    print("P2 PROPERTY TEST (translating): trajectories ", total_trajs, " (true ", true_trajs, ", false ", false_trajs,
          ") | forward evals ", total_subdiv_evals, " | reversals ", total_reversals,
          " | ambiguous evals ", ambig_evals,
          " | disagreements ", disagreements, " ", if disagreements == 0 && ambig_evals == 0 { "ok" } else { "WRONG" });

    // --- Part 2: Rotating trajectories (yaw, pitch and roll during the step) ---
    let d2r = (PI as f64) / 180.0;
    var rseed: u64 = 0x55C0DE889ABCDEF1;
    let n_rot_random = 1000;
    var r_trajs = 0;
    var r_fwd = 0;
    var r_rev = 0;
    var r_true = 0;
    var r_false = 0;
    var r_ambig_trajs = 0;
    var r_ambig_evals = 0;
    var r_sub_disagree = 0;
    var r_rev_disagree = 0;
    // Keep g_rot_witness_bad cumulative (includes 100.10 mm & tiny-angle fixtures).
    var r_witness_bad = 0;

    let rot_box_list = [thick, thin, thin_end, thin, thin, small_box, square, thin, thick];
    let rt_p0 = [
        Vec3d { x: 0.635, y: 0.300, z: 0.0 },
        Vec3d { x: 0.570, y: 0.300, z: 0.570 },
        Vec3d { x: 0.0, y: 0.300, z: 0.0 },
        Vec3d { x: 0.250, y: 0.350, z: 0.0 },
        Vec3d { x: 0.550, y: 0.350, z: 0.550 },
        Vec3d { x: 0.0, y: 0.400, z: 0.0 },
        Vec3d { x: 0.649, y: 0.400, z: 0.0 },
        Vec3d { x: 0.490, y: 0.0995, z: 0.0 },
        Vec3d { x: -0.10000, y: 0.20000, z: 0.0 },
    ];
    let rt_p1 = [
        Vec3d { x: 0.635, y: -0.300, z: 0.0 },
        Vec3d { x: 0.570, y: -0.300, z: 0.570 },
        Vec3d { x: 0.0, y: -0.300, z: 0.0 },
        Vec3d { x: -0.250, y: -0.350, z: 0.0 },
        Vec3d { x: 0.550, y: -0.350, z: 0.550 },
        Vec3d { x: 0.0, y: -0.400, z: 0.0 },
        Vec3d { x: 0.649, y: -0.400, z: 0.0 },
        Vec3d { x: 0.490, y: 0.0995, z: 0.0 },
        Vec3d { x: 1.28990, y: 0.49010, z: 0.0 },
    ];
    let rt_q0 = [
        qd_euler(35.0 * d2r, 0.0, 0.0),
        qd_euler(45.0 * d2r, 0.0, 0.0),
        qd_euler(0.0, -30.0 * d2r, -20.0 * d2r),
        qd_euler(10.0 * d2r, 20.0 * d2r, -15.0 * d2r),
        qd_euler(45.0 * d2r, 15.0 * d2r, -15.0 * d2r),
        qd_euler(0.0, -25.0 * d2r, 15.0 * d2r),
        qd_euler(45.0 * d2r, 0.0, 0.0),
        qd_id(),
        qd_axis_angle(Vec3d { x: 1.0, y: 0.0, z: 0.0 }, 0.003),
    ];
    let rt_q1 = [
        qd_euler(55.0 * d2r, 0.0, 0.0),
        qd_euler(45.0 * d2r, 0.0, 0.0),
        qd_euler(25.0 * d2r, 30.0 * d2r, 20.0 * d2r),
        qd_euler(-30.0 * d2r, -25.0 * d2r, 30.0 * d2r),
        qd_euler(45.0 * d2r, -15.0 * d2r, 15.0 * d2r),
        qd_euler(30.0 * d2r, 25.0 * d2r, -15.0 * d2r),
        qd_euler(45.0 * d2r, 0.0, 0.0),
        qd_axis_angle(Vec3d { x: 0.0, y: 0.0, z: 1.0 }, -0.0028),
        qd_axis_angle(Vec3d { x: 1.0, y: 0.0, z: 0.0 }, -0.001),
    ];
    let rt_pair = [1, 1, 1, 0, 0, 7, 7, 1, 0];

    let total_rot = rt_p0.len + n_rot_random;
    for idx in total_rot {
        var pair_id = 0;
        var p0 = Vec3d { x: 0.0, y: 0.0, z: 0.0 };
        var p1 = Vec3d { x: 0.0, y: 0.0, z: 0.0 };
        var q0 = qd_id();
        var q1 = qd_id();
        if idx < rt_p0.len {
            pair_id = rt_pair[idx];
            p0 = rt_p0[idx];
            p1 = rt_p1[idx];
            q0 = rt_q0[idx];
            q1 = rt_q1[idx];
        } else {
            pair_id = (idx - rt_p0.len) % rot_box_list.len;
            let b = rot_box_list[pair_id];
            let bc = float3 { 0.5 * (b.min.x + b.max.x), 0.5 * (b.min.y + b.max.y), 0.5 * (b.min.z + b.max.z) };
            let span = float3 { (b.max.x - b.min.x) + 0.6, (b.max.y - b.min.y) + 0.6, (b.max.z - b.min.z) + 0.6 };
            p0 = Vec3d {
                x: (bc.x as f64) + (rand_f64(rseed) - 0.5) * 1.8 * (span.x as f64),
                y: (bc.y as f64) + (rand_f64(rseed) - 0.5) * 1.8 * (span.y as f64),
                z: (bc.z as f64) + (rand_f64(rseed) - 0.5) * 1.8 * (span.z as f64),
            };
            p1 = Vec3d {
                x: (bc.x as f64) + (rand_f64(rseed) - 0.5) * 1.8 * (span.x as f64),
                y: (bc.y as f64) + (rand_f64(rseed) - 0.5) * 1.8 * (span.y as f64),
                z: (bc.z as f64) + (rand_f64(rseed) - 0.5) * 1.8 * (span.z as f64),
            };
            let y0 = (rand_f64(rseed) - 0.5) * 2.0 * (PI as f64);
            let pi0 = (rand_f64(rseed) - 0.5) * (PI as f64);
            let ro0 = (rand_f64(rseed) - 0.5) * 2.0 * (PI as f64);
            q0 = qd_euler(y0, pi0, ro0);
            // Random yaw, pitch, and roll delta during the step (up to +-45 deg each).
            let dy = (rand_f64(rseed) - 0.5) * 90.0 * d2r;
            let dp = (rand_f64(rseed) - 0.5) * 90.0 * d2r;
            let dr = (rand_f64(rseed) - 0.5) * 90.0 * d2r;
            q1 = qd_norm(qd_mul(qd_euler(dy, dp, dr), q0));
            if qd_dot(q0, q1) < 0.0 { q1 = qd_neg(q1); }
        }
        let b = rot_box_list[pair_id];
        let v_ref = if pair_id == 3 { eval_through_path_rot(b, geo_bar, [p0, p1], [q0, q1]) }
                    else if pair_id == 4 { eval_through_path_rot(b, geo_plate, [p0, p1], [q0, q1]) }
                    else if pair_id == 5 { eval_through_path_rot(b, geo_big, [p0, p1], [q0, q1]) }
                    else if pair_id >= 7 { eval_through_path_rot(b, geo_cone, [p0, p1], [q0, q1]) }
                    else { eval_through_path_rot(b, geo_cube, [p0, p1], [q0, q1]) };
        r_trajs++;
        r_fwd++;
        var seen_true = v_ref == 1;
        var seen_false = v_ref == 0;
        var seen_ambig = v_ref == 2;
        if v_ref == 1 { r_true++; } else if v_ref == 0 { r_false++; } else { r_ambig_evals++; }

        var rev_bad = false;
        let v_rev0 = if pair_id == 3 { eval_through_path_rot(b, geo_bar, [p1, p0], [q1, q0]) }
                     else if pair_id == 4 { eval_through_path_rot(b, geo_plate, [p1, p0], [q1, q0]) }
                     else if pair_id == 5 { eval_through_path_rot(b, geo_big, [p1, p0], [q1, q0]) }
                     else if pair_id >= 7 { eval_through_path_rot(b, geo_cone, [p1, p0], [q1, q0]) }
                     else { eval_through_path_rot(b, geo_cube, [p1, p0], [q1, q0]) };
        r_rev++;
        if v_rev0 == 2 { r_ambig_evals++; seen_ambig = true; }
        if v_rev0 != v_ref { rev_bad = true; }

        for s in n_subdivs {
            let n_int = 1 + ((lcg_next(rseed) % 15) as i64);
            var ts: f64[>..] = [0.0];
            for _ in n_int { ts.push(rand_f64(rseed)); }
            ts.push(1.0);
            for i in 1..ts.len {
                let key = ts[i];
                var j = i - 1;
                while j >= 0 && ts[j] > key {
                    ts[j + 1] = ts[j];
                    j--;
                }
                ts[j + 1] = key;
            }
            var fwd_c: Vec3d[>..] = [];
            var fwd_q: Quatd[>..] = [];
            for tv in ts {
                fwd_c.push(lerp3d(p0, p1, tv));
                fwd_q.push(qd_slerp(q0, q1, tv));
            }
            let vf = if pair_id == 3 { eval_through_path_rot(b, geo_bar, fwd_c, fwd_q) }
                     else if pair_id == 4 { eval_through_path_rot(b, geo_plate, fwd_c, fwd_q) }
                     else if pair_id == 5 { eval_through_path_rot(b, geo_big, fwd_c, fwd_q) }
                     else if pair_id >= 7 { eval_through_path_rot(b, geo_cone, fwd_c, fwd_q) }
                     else { eval_through_path_rot(b, geo_cube, fwd_c, fwd_q) };
            r_fwd++;
            if vf == 1 { seen_true = true; }
            else if vf == 0 { seen_false = true; }
            else { r_ambig_evals++; seen_ambig = true; }

            var rev_c: Vec3d[>..] = [];
            var rev_q: Quatd[>..] = [];
            for i in fwd_c.len {
                rev_c.push(fwd_c[fwd_c.len - 1 - i]);
                rev_q.push(fwd_q[fwd_q.len - 1 - i]);
            }
            let vr = if pair_id == 3 { eval_through_path_rot(b, geo_bar, rev_c, rev_q) }
                     else if pair_id == 4 { eval_through_path_rot(b, geo_plate, rev_c, rev_q) }
                     else if pair_id == 5 { eval_through_path_rot(b, geo_big, rev_c, rev_q) }
                     else if pair_id >= 7 { eval_through_path_rot(b, geo_cone, rev_c, rev_q) }
                     else { eval_through_path_rot(b, geo_cube, rev_c, rev_q) };
            r_rev++;
            if vr == 1 { seen_true = true; }
            else if vr == 0 { seen_false = true; }
            else { r_ambig_evals++; seen_ambig = true; }
            if vr != vf { rev_bad = true; }
        }
        if seen_ambig { r_ambig_trajs++; }
        if seen_true && seen_false {
            r_sub_disagree++;
            if r_sub_disagree <= 10 {
                print("P2 PROP ROT SUBDIV DISAGREE idx ", idx, " pair ", pair_id, " ref ", v_ref,
                      " dtheta deg ", qd_angle(q0, q1) * 180.0 / (PI as f64));
            }
        }
        if rev_bad {
            r_rev_disagree++;
            if r_rev_disagree <= 10 {
                print("P2 PROP ROT REV DISAGREE idx ", idx, " pair ", pair_id, " ref ", v_ref);
            }
        }
    }
    r_witness_bad = g_rot_witness_bad;
    print("P2 PROPERTY TEST (rotating): trajectories ", r_trajs, " (ref true ", r_true, ", ref false ", r_false,
          ", trajs with any ambiguous ", r_ambig_trajs, ") | forward evals ", r_fwd, " | reversals ", r_rev,
          " | ambiguous evals ", r_ambig_evals,
          " | definite subdiv disagreements ", r_sub_disagree, " | reversal disagreements ", r_rev_disagree, " | witness failures ", r_witness_bad,
          " ", if r_sub_disagree == 0 && r_rev_disagree == 0 && r_witness_bad == 0 { "ok" } else { "WRONG" });

    // --- Part 3: Mixed rotating + translating multi-step trajectories (forward vs reversed + witness check) ---
    var mseed: u64 = 0x55C0DE99FEDCBA01;
    let n_mixed = 500;
    var m_fail = 0;
    var m_pass = 0;
    var m_ambig = 0;
    var m_rev_disagree = 0;
    var m_witness_bad = 0;
    for idx in n_mixed {
        let pair_id = idx % rot_box_list.len;
        let b = rot_box_list[pair_id];
        let bc = float3 { 0.5 * (b.min.x + b.max.x), 0.5 * (b.min.y + b.max.y), 0.5 * (b.min.z + b.max.z) };
        let span = float3 { (b.max.x - b.min.x) + 0.6, (b.max.y - b.min.y) + 0.6, (b.max.z - b.min.z) + 0.6 };
        let n_steps = 2 + ((lcg_next(mseed) % 5) as i64);
        var cs: Vec3d[>..] = [];
        var qs: Quatd[>..] = [];
        let y0 = (rand_f64(mseed) - 0.5) * 2.0 * (PI as f64);
        let pi0 = (rand_f64(mseed) - 0.5) * (PI as f64);
        let ro0 = (rand_f64(mseed) - 0.5) * 2.0 * (PI as f64);
        var qcur = qd_euler(y0, pi0, ro0);
        for st in n_steps + 1 {
            cs.push(Vec3d {
                x: (bc.x as f64) + (rand_f64(mseed) - 0.5) * 1.4 * (span.x as f64),
                y: (bc.y as f64) + (rand_f64(mseed) - 0.5) * 1.4 * (span.y as f64),
                z: (bc.z as f64) + (rand_f64(mseed) - 0.5) * 1.4 * (span.z as f64),
            });
            if st > 0 && (st % 2 == 1) {
                let dy = (rand_f64(mseed) - 0.5) * 60.0 * d2r;
                let dp = (rand_f64(mseed) - 0.5) * 60.0 * d2r;
                let dr = (rand_f64(mseed) - 0.5) * 60.0 * d2r;
                qcur = qd_norm(qd_mul(qd_euler(dy, dp, dr), qcur));
            }
            // Even steps keep qcur unchanged (pure translation) to exercise rotating <-> translating transitions.
            qs.push(qcur);
        }
        var rev_c: Vec3d[>..] = [];
        var rev_q: Quatd[>..] = [];
        for i in cs.len {
            rev_c.push(cs[cs.len - 1 - i]);
            rev_q.push(qs[qs.len - 1 - i]);
        }
        let ef = if pair_id == 3 { eval_through_path_rot_full(b, geo_bar, cs, qs) }
                 else if pair_id == 4 { eval_through_path_rot_full(b, geo_plate, cs, qs) }
                 else if pair_id == 5 { eval_through_path_rot_full(b, geo_big, cs, qs) }
                 else if pair_id >= 7 { eval_through_path_rot_full(b, geo_cone, cs, qs) }
                 else { eval_through_path_rot_full(b, geo_cube, cs, qs) };
        let er = if pair_id == 3 { eval_through_path_rot_full(b, geo_bar, rev_c, rev_q) }
                 else if pair_id == 4 { eval_through_path_rot_full(b, geo_plate, rev_c, rev_q) }
                 else if pair_id == 5 { eval_through_path_rot_full(b, geo_big, rev_c, rev_q) }
                 else if pair_id >= 7 { eval_through_path_rot_full(b, geo_cone, rev_c, rev_q) }
                 else { eval_through_path_rot_full(b, geo_cube, rev_c, rev_q) };
        if ef.verdict == 1 { m_fail++; } else if ef.verdict == 0 { m_pass++; } else { m_ambig++; }
        if !ef.witness_ok || !er.witness_ok { m_witness_bad++; }
        if ef.verdict != er.verdict { m_rev_disagree++; }
    }
    print("P2 PROPERTY TEST (mixed rot+trans): trajectories ", n_mixed, " (fail ", m_fail, ", pass ", m_pass,
          ", ambig ", m_ambig, ") | evals ", n_mixed * 2, " | reversal disagreements ", m_rev_disagree,
          " | witness failures ", m_witness_bad, " ",
          if m_rev_disagree == 0 && m_witness_bad == 0 { "ok" } else { "WRONG" });
}

fn p2_case_rot(name: const u8[:], b: mass::Box, shape: const float3[:], cs: const Vec3d[:], qs: const Quatd[:], expected: bool) {
    let boxes = [b];
    let hulls = shrunk_hulls(boxes, 0.0);
    defer { for h in hulls { physics::destroy(h); } }
    var pgeo = PropGeo { .. };
    build_prop_geo(shape, pgeo);
    var t = new_through(1);
    for k in cs.len - 1 {
        var after: float3[>..] = [];
        for rv in pgeo.rel_verts {
            let p = add3d(cs[k + 1], qd_rot(qs[k + 1], rv));
            after.push(float3 { p.x as f32, p.y as f32, p.z as f32 });
        }
        through_step(t, pgeo, cs[k], qs[k], cs[k + 1], qs[k + 1], after, boxes, hulls);
    }
    through_finish(t, boxes);
    let got = t.tunnels > 0;
    let ok = (got == expected) && (t.ambiguous == 0) && (t.ambig_witness_bad == 0);
    if t.ambig_witness_bad > 0 { g_rot_witness_bad += t.ambig_witness_bad; }
    print("P2 FIXTURE ", name, ": detector ", got, " ambig ", t.ambiguous, " witness_bad ", t.ambig_witness_bad,
          " (expected ", expected, ") ", if ok { "ok" } else { "WRONG" }, " | deepest mm ", t.deepest * 1000.0);
}

fn p2_case_3d(name: const u8[:], b: mass::Box, shape: const float3[:], ps: const float3[:], expected: bool) {
    var cs: Vec3d[>..] = [];
    var qs: Quatd[>..] = [];
    let qid = qd_id();
    for p in ps {
        cs.push(v3d(p));
        qs.push(qid);
    }
    p2_case_rot(name, b, shape, cs, qs, expected);
}

fn lifted(y: f32) -> physics::Transform { return physics::Transform { p: float3 { 0.0, y, 0.0 }, q: physics::quat_identity }; }

// A 4 mm thick plate lying flat, 0.2 m square.
fn flat_plate() -> float3[>..] {
    var out: float3[>..] = [];
    for i in 8 { out.push(corner_of(mass::Box { min: float3 { -0.1, -0.002, -0.1 }, max: float3 { 0.1, 0.002, 0.1 } }, i)); }
    return out;
}

// A sequence of heights, one per step.
fn p2_case(name: const u8[:], b: mass::Box, shape: const float3[:], ys: const f32[:], expected: bool) {
    let boxes = [b];
    let hulls = shrunk_hulls(boxes, 0.0);
    defer { for h in hulls { physics::destroy(h); } }
    var pgeo = PropGeo { .. };
    build_prop_geo(shape, pgeo);
    var t = new_through(1);
    var vertex = false;
    let qid = qd_id();
    for k in ys.len - 1 {
        var before: float3[>..] = [];
        var after: float3[>..] = [];
        for q in shape {
            before.push(physics::transform_point(lifted(ys[k]), q));
            after.push(physics::transform_point(lifted(ys[k + 1]), q));
            if crosses(before[before.len - 1], after[after.len - 1], b.min, b.max, SLOP) { vertex = true; }
        }
        let c0 = Vec3d { x: pgeo.center.x, y: (ys[k] as f64) + pgeo.center.y, z: pgeo.center.z };
        let c1 = Vec3d { x: pgeo.center.x, y: (ys[k + 1] as f64) + pgeo.center.y, z: pgeo.center.z };
        through_step(t, pgeo, c0, qid, c1, qid, after, boxes, hulls);
    }
    through_finish(t, boxes);
    let got = t.tunnels > 0;
    let ok = (got == expected) && (t.ambiguous == 0) && (t.ambig_witness_bad == 0);
    if t.ambig_witness_bad > 0 { g_rot_witness_bad += t.ambig_witness_bad; }
    print("P2 FIXTURE ", name, ": detector ", got, " ambig ", t.ambiguous, " witness_bad ", t.ambig_witness_bad,
          " (expected ", expected, ") ", if ok { "ok" } else { "WRONG" }, " | deepest mm ", t.deepest * 1000.0, " | vertex-segment test ", vertex);
}

fn prop_points(c: const course::Course&, p: course::Prop, at: physics::Transform) -> float3[>..] {
    var out: float3[>..] = [];
    for q in course::points(c, p.shape) { out.push(physics::transform_point(at, q)); }
    return out;
}

struct PropResult { car_dp: float3[>..] }

fn control_run(t: tuning::Tuning, r: rig::Rig, start_at: float3, speed: f32, steps: i64) -> float3[>..] {
    var c = course::Course { .. };
    read_course(c);
    c.props.clear();
    var s = sim::create(t, c, r, fixtures::chassis_boxes(), course::start_named(c, "s5c_yard"));
    defer sim::destroy(s);
    let _ = fit(s.car, t, shipping());
    world_filters(s);
    car::place(s.car, start_at, physics::quat_identity);
    car::set_velocity(s.car, frame::FORWARD * speed);
    var out: float3[>..] = [momentum(s.car)];
    for _ in steps {
        sim::step(s, command::IDLE);
        out.push(momentum(s.car));
    }
    return out;
}

fn prop_run(name: const u8[:], t: tuning::Tuning, r: rig::Rig, index: i64, speed: f32, offset: f32, setup: Setup) {
    var c = course::Course { .. };
    read_course(c);
    let keep = c.props[index];
    c.props.clear();
    c.props.push(keep);
    var s = sim::create(t, c, r, fixtures::chassis_boxes(), course::start_named(c, "s5c_yard"));
    defer sim::destroy(s);
    let _ = fit(s.car, t, setup);
    if setup.world_filters { world_filters(s); }
    let prop = sim::prop_body(s, 0);
    let prop_shape = physics::shapes(prop)[0];
    let m = physics::mass(prop);
    let M = car_mass(s.car);
    let sub = 1.0 / t.step_hz / sim::SUB_STEPS;
    // Let the prop settle where it was authored, the car parked far off.
    car::place(s.car, float3 { -170.0, r.standing_height, -30.0 }, physics::quat_identity);
    for _ in 120 { sim::step(s, command::IDLE); }
    let rest = physics::world_center(prop);
    let start_at = float3 { keep.transform.p.x - offset, r.standing_height, keep.transform.p.z - front_extent() - 0.5 - 2.0 };
    car::place(s.car, start_at, physics::quat_identity);
    car::set_velocity(s.car, frame::FORWARD * speed);
    let steps = 720;
    let control = control_run(t, r, start_at, speed, steps);
    let boxes = fixtures::chassis_boxes();
    let sweeps_5 = shrunk_hulls(boxes, SLOP);
    let sweeps_10 = shrunk_hulls(boxes, 2.0 * SLOP);
    let full_hulls = shrunk_hulls(boxes, 0.0);
    defer { for h in sweeps_5 { physics::destroy(h); } for h in sweeps_10 { physics::destroy(h); } for h in full_hulls { physics::destroy(h); } }
    var through = new_through(boxes.len);
    var max_surr_c_all: f64 = 0.0;
    var max_surr_v_all: f64 = 0.0;
    var max_surr_c_cand: f64 = 0.0;
    var max_surr_v_cand: f64 = 0.0;
    var chassis_reach: f32 = 0.0;
    for bx in boxes {
        for k in 8 { chassis_reach = max(chassis_reach, length(corner_of(bx, k))); }
    }
    var solver_deepest: f32 = 0.0;
    var first_deep: f32 = 0.0;
    let local_pts = course::points(c, keep.shape);
    var pgeo = PropGeo { .. };
    build_prop_geo(local_pts, pgeo);
    var first = -1;
    var finite = true;
    var touch_speed: f32 = 0.0;
    var first_closing: f32 = 0.0;
    var first_normal_speed: f32 = 0.0;
    var e_mix: f32 = 0.0;
    var crossings = 0;
    var crossings_10 = 0;
    var thinnest: f32 = INF;
    var corners_in_prop = 0;
    var mu_active: f32 = 0.0;
    var foreign = 0;
    var tilted = 0;
    var pulse_d: float3[>..] = [];
    var pulse_dt: f32[>..] = [];
    var impulse: f32 = 0.0;
    var peak_speed: f32 = 0.0;
    var rise: f32 = 0.0;
    var e_touch: f32 = 0.0;
    var e_rise: f32 = -INF;
    var pulse_start = -1;
    var p_start: float3 = float3_0;
    var worst_ratio: f32 = 0.0;
    var pulses = 0;
    var first_pulse_end = -1;
    var prop_p_touch: float3 = float3_0;
    var exchange: f32 = -1.0;
    var times: f64[>..] = [];
    for i in steps {
        let chassis_before = physics::transform(s.car.chassis);
        let prop_before = physics::transform(prop);
        var vel: float3[>..] = [physics::linear_velocity(s.car.chassis)];
        var spin: float3[>..] = [physics::angular_velocity(s.car.chassis)];
        for w in s.car.wheels { vel.push(physics::linear_velocity(w.body)); spin.push(physics::angular_velocity(w.body)); }
        let pv = physics::linear_velocity(prop);
        let pw = physics::angular_velocity(prop);
        let p_before = momentum(s.car) + physics::linear_velocity(prop) * m;
        let e_before = energy(s.car, sub) + body_energy(prop);
        let car_speed_before = car::speed(s.car);
        let t0 = clock();
        sim::step(s, command::IDLE);
        times.push((clock() - t0) * 1000.0);
        finite = finite && car_finite(s.car) && body_finite(prop);
        // Car-prop contact. P3 takes one normal, the strongest manifold's, for both the closing speed and the
        // prop's response, and the restitution Box3D mixes for that pair (the larger).
        var touching = false;
        var step_impulse: f32 = 0.0;
        var best_impulse: f32 = -1.0;
        var closing: f32 = 0.0;
        var best_n: float3 = frame::FORWARD;
        var best_e: f32 = 0.0;
        for mf in physics::contacts(prop) {
            let ba = physics::body(mf.shape_a);
            let bb = physics::body(mf.shape_b);
            let prop_is_a = ba.id == prop.id;
            let other = if prop_is_a { bb } else { ba };
            guard owns(s.car, other) else { continue; }
            let k = if other.id == s.car.chassis.id { 0 } else { var j = 0; for w, wi in s.car.wheels { if w.body.id == other.id { j = wi + 1; } } j };
            let n = if prop_is_a { -mf.normal } else { mf.normal }; // car to prop
            var m_impulse: f32 = 0.0;
            var m_closing: f32 = 0.0;
            var m_touch = false;
            for j in mf.point_count {
                let pt = mf.points[j];
                guard pt.total_normal_impulse > 0.0 || pt.separation < 0.0 else { continue; }
                m_touch = true;
                m_impulse += pt.total_normal_impulse;
                let at = physics::world_center(ba) + pt.anchor_a;
                let vc = point_velocity(other, vel[k], spin[k], at);
                let vp = pv + cross(pw, at - physics::transform_point(prop_before, float3_0));
                m_closing = max(m_closing, dot(vc - vp, n));
            }
            guard m_touch else { continue; }
            touching = true;
            step_impulse += m_impulse;
            if m_impulse > best_impulse {
                best_impulse = m_impulse;
                best_n = n;
                closing = m_closing;
                best_e = max(physics::restitution(mf.shape_a), physics::restitution(mf.shape_b));
            }
        }
        impulse += step_impulse;
        if touching && first < 0 {
            first = i;
            touch_speed = car_speed_before;
            first_closing = closing;
            first_normal_speed = dot(physics::linear_velocity(prop) - pv, best_n);
            e_mix = best_e;
            e_touch = e_before;
            prop_p_touch = physics::linear_velocity(prop) * 0.0;
        }
        // P5's fixture: every other contact of the car and the prop is with the flat ground, and its friction
        // comes from the shapes' own materials.
        var bodies: physics::Body[>..] = [prop, s.car.chassis];
        for w in s.car.wheels { bodies.push(w.body); }
        for bo in bodies {
            for mf in physics::contacts(bo) {
                let ba = physics::body(mf.shape_a);
                let bb = physics::body(mf.shape_b);
                let other = if ba.id == bo.id { bb } else { ba };
                guard other.id != prop.id && !owns(s.car, other) else { continue; }
                var live = false;
                for j in mf.point_count { if mf.points[j].total_normal_impulse > 0.0 { live = true; } }
                guard live else { continue; }
                if physics::body_type(other) != 0 { foreign++; }
                if abs(mf.normal.y) < 0.999 { tilted++; }
                mu_active = max(mu_active, physics::friction(mf.shape_a) * physics::friction(mf.shape_b));
            }
        }
        // Pulses of the combined system.
        if touching && pulse_start < 0 { pulse_start = i; p_start = p_before; }
        let p_after = momentum(s.car) + physics::linear_velocity(prop) * m;
        if pulse_start >= 0 && (!touching || i == steps - 1) {
            let dt = (i - pulse_start + (if touching { 1 } else { 0 })) as f32 / t.step_hz;
            let end_p = if touching { p_after } else { p_before };
            pulse_d.push(end_p - p_start);
            pulse_dt.push(dt);
            pulses++;
            if first_pulse_end < 0 {
                first_pulse_end = i;
                let car_dp = flat(momentum(s.car) - control[i + 1]);
                let prop_dp = flat(physics::linear_velocity(prop) * m);
                exchange = length(prop_dp) / max(length(car_dp), 1.0e-6);
            }
            pulse_start = -1;
        }
        if first >= 0 {
            peak_speed = max(peak_speed, length(physics::linear_velocity(prop)));
            rise = max(rise, physics::world_center(prop).y - rest.y);
            e_rise = max(e_rise, energy(s.car, sub) + body_energy(prop) - e_touch);
        }
        // P2, in the chassis frame: per chassis box, the face the prop entered by against the face it would now
        // leave by, and a whole pass inside one step. Deep contact against boxes shrunk by the slop is reported.
        // Then every chassis box corner against the prop, whether or not contact is reported.
        let chassis_after = physics::transform(s.car.chassis);
        let prop_after = physics::transform(prop);
        let rp0 = rel_pose(chassis_before, prop_before, pgeo.center);
        let rp1 = rel_pose(chassis_after, prop_after, pgeo.center);
        let p2b_bound = chassis_reach + (pgeo.radius as f32) + length(pgeo.center.x as f32 * float3 { 1.0, 0.0, 0.0 } + pgeo.center.y as f32 * float3 { 0.0, 1.0, 0.0 } + pgeo.center.z as f32 * float3 { 0.0, 0.0, 1.0 }) + 0.1;
        let near_after = length(prop_after.p - chassis_after.p) <= p2b_bound;
        var after: float3[>..] = [];
        if near_after {
            for q in local_pts {
                after.push(physics::inv_transform_point(chassis_after, physics::transform_point(prop_after, q)));
            }
        }
        // P2a runs on EVERY step with no post-step distance prefilter; its internal whole-chassis
        // arc+tol inflated AABB slab check skips non-candidate steps conservatively.
        through_step(through, pgeo, rp0.c, rp0.q, rp1.c, rp1.q, after, boxes, full_hulls);

        // Measure surrogate vs real world-frame linear+slerp discrepancy in the chassis frame.
        let com_c = v3d(physics::local_center(s.car.chassis));
        let com_p = v3d(physics::local_center(prop));
        let serr = measure_surrogate_err(pgeo, chassis_before, prop_before, chassis_after, prop_after, com_c, com_p);
        if serr.center > max_surr_c_all { max_surr_c_all = serr.center; }
        if serr.vertex > max_surr_v_all { max_surr_v_all = serr.vertex; }
        if near_after {
            if serr.center > max_surr_c_cand { max_surr_c_cand = serr.center; }
            if serr.vertex > max_surr_v_cand { max_surr_v_cand = serr.vertex; }
        }

        if near_after {
            let swept = swept_points(local_pts, prop_before, chassis_before, prop_after, chassis_after);
            let h5 = swept_hits(swept, boxes, sweeps_5, SLOP);
            crossings += h5.hits;
            thinnest = min(thinnest, h5.thinnest);
            crossings_10 += swept_hits(swept, boxes, sweeps_10, 2.0 * SLOP).hits;
            for mf in physics::contacts(prop) {
                guard physics::body(mf.shape_a).id == s.car.chassis.id || physics::body(mf.shape_b).id == s.car.chassis.id else { continue; }
                for j in mf.point_count {
                    solver_deepest = max(solver_deepest, -mf.points[j].separation);
                    if first >= 0 && i - first < 2 { first_deep = max(first_deep, -mf.points[j].separation); }
                }
            }
            let aabb = physics::aabb(prop);
            for bx in boxes {
                for k in 8 {
                    let q = physics::transform_point(chassis_after, corner_of(bx, k));
                    guard q.x >= aabb.lower.x && q.y >= aabb.lower.y && q.z >= aabb.lower.z && q.x <= aabb.upper.x && q.y <= aabb.upper.y && q.z <= aabb.upper.z else { continue; }
                    if length(physics::closest_point(prop_shape, q) - q) == 0.0 { corners_in_prop++; }
                }
            }
        }
    }
    through_finish(through, boxes);
    var mu_bound = mu_active;
    var worst_ratio_active: f32 = 0.0;
    for d, k in pulse_d {
        let bound = mu_bound * ((M + m) * G * pulse_dt[k] + d.y);
        worst_ratio_active = max(worst_ratio_active, length(flat(d)) / max(bound, 1.0e-6));
    }
    worst_ratio = worst_ratio_active;
    let moved = dot(physics::world_center(prop) - rest, frame::FORWARD);
    let tm = timing(times);
    print(name, ": touch ", first >= 0, " impulse N s ", impulse, " moved ahead m ", moved, " finite ", finite,
          " | v at touch ", touch_speed, " closing at point ", first_closing, " prop normal speed after first step ", first_normal_speed,
          " e ", e_mix, " ratio to (1+e)·closing ", first_normal_speed / max((1.0 + e_mix) * first_closing, 1.0e-6),
          " | peak/touch ", peak_speed / max(touch_speed, 1.0e-6), " rise m ", rise,
          " | P2 failed_boxes ", through.tunnels, " ambig ", through.ambiguous, " body_through ", through.body_through_hits, " max_d_mm ", through.max_d_frozen * 1000.0, " ub_mm ", through.max_d_ub * 1000.0, " (box ", through.max_d_box, " eps ", through.max_d_eps * 1000.0, ")",
          " surr_err_mm(cand c/v, all c/v) ", max_surr_c_cand * 1000.0, "/", max_surr_v_cand * 1000.0,
          " ", max_surr_c_all * 1000.0, "/", max_surr_v_all * 1000.0,
          " deepest least-exit mm ", through.deepest * 1000.0, " (box ", through.deepest_box, ")",
          " deepest manifold mm ", solver_deepest * 1000.0, " first two steps mm ", first_deep * 1000.0, " bound mm ", (max(0.0, touch_speed / t.step_hz - 0.020) + SLOP) * 1000.0,
          " | deep contact, swept hits (boxes less 5/10 mm a side) ", crossings, "/", crossings_10, " thinnest box hit m ", thinnest,
          " chassis corners in prop ", corners_in_prop,
          " | fixture: non-static contacts ", foreign, " tilted ground contacts ", tilted, " mu active ", mu_active,
          " | pulses ", pulses, " worst Coulomb ratio ", worst_ratio, " first-pulse exchange |dp_prop|/|dp_car-ctl| ", exchange,
          " | energy rise J ", e_rise,
          " | ms mean ", tm.mean, " p99 ", tm.p99, " max ", tm.max);
}


struct SensOut { max_d_mm: f64, max_d_ub_mm: f64, max_d_eps_mm: f64, max_d_box: i64, solver_mm: f32, corners: i64, failed: i64, ambig: i64, body_through: i64, witness_bad: i64 }

fn prop_sens_run(name: const u8[:], t: tuning::Tuning, r: rig::Rig, index: i64, speed: f32, offset: f32, extra_z: f32, prop_yaw: f32, setup: Setup) -> SensOut {
    var c = course::Course { .. };
    read_course(c);
    var keep = c.props[index];
    if prop_yaw != 0.0 {
        let half = 0.5 * prop_yaw;
        keep.transform.q = physics::Quat { x: 0.0, y: sin(half), z: 0.0, w: cos(half) };
    }
    c.props.clear();
    c.props.push(keep);
    var s = sim::create(t, c, r, fixtures::chassis_boxes(), course::start_named(c, "s5c_yard"));
    defer sim::destroy(s);
    let _ = fit(s.car, t, setup);
    if setup.world_filters { world_filters(s); }
    let prop = sim::prop_body(s, 0);
    let prop_shape = physics::shapes(prop)[0];
    car::place(s.car, float3 { -170.0, r.standing_height, -30.0 }, physics::quat_identity);
    for _ in 120 { sim::step(s, command::IDLE); }
    let start_at = float3 { keep.transform.p.x - offset, r.standing_height, keep.transform.p.z - front_extent() - 0.5 - 2.0 - extra_z };
    car::place(s.car, start_at, physics::quat_identity);
    car::set_velocity(s.car, frame::FORWARD * speed);
    let steps = 240;
    let boxes = fixtures::chassis_boxes();
    let full_hulls = shrunk_hulls(boxes, 0.0);
    defer { for h in full_hulls { physics::destroy(h); } }
    var through = new_through(boxes.len);
    var chassis_reach: f32 = 0.0;
    for bx in boxes { for k in 8 { chassis_reach = max(chassis_reach, length(corner_of(bx, k))); } }
    var solver_deepest: f32 = 0.0;
    let local_pts = course::points(c, keep.shape);
    var pgeo = PropGeo { .. };
    build_prop_geo(local_pts, pgeo);
    var corners_in_prop = 0;
    for _ in steps {
        let chassis_before = physics::transform(s.car.chassis);
        let prop_before = physics::transform(prop);
        sim::step(s, command::IDLE);
        let chassis_after = physics::transform(s.car.chassis);
        let prop_after = physics::transform(prop);
        let rp0 = rel_pose(chassis_before, prop_before, pgeo.center);
        let rp1 = rel_pose(chassis_after, prop_after, pgeo.center);
        let p2b_bound = chassis_reach + (pgeo.radius as f32) + length(float3 { pgeo.center.x as f32, pgeo.center.y as f32, pgeo.center.z as f32 }) + 0.1;
        let near_after = length(prop_after.p - chassis_after.p) <= p2b_bound;
        var after: float3[>..] = [];
        through_step(through, pgeo, rp0.c, rp0.q, rp1.c, rp1.q, after, boxes, full_hulls);
        if near_after {
            for mf in physics::contacts(prop) {
                guard physics::body(mf.shape_a).id == s.car.chassis.id || physics::body(mf.shape_b).id == s.car.chassis.id else { continue; }
                for j in mf.point_count { solver_deepest = max(solver_deepest, -mf.points[j].separation); }
            }
            let aabb = physics::aabb(prop);
            for bx in boxes {
                for k in 8 {
                    let q = physics::transform_point(chassis_after, corner_of(bx, k));
                    guard q.x >= aabb.lower.x && q.y >= aabb.lower.y && q.z >= aabb.lower.z && q.x <= aabb.upper.x && q.y <= aabb.upper.y && q.z <= aabb.upper.z else { continue; }
                    if length(physics::closest_point(prop_shape, q) - q) == 0.0 { corners_in_prop++; }
                }
            }
        }
    }
    through_finish(through, boxes);
    let out = SensOut {
        max_d_mm: through.max_d_frozen * 1000.0,
        max_d_ub_mm: through.max_d_ub * 1000.0,
        max_d_eps_mm: through.max_d_eps * 1000.0,
        max_d_box: through.max_d_box,
        solver_mm: solver_deepest * 1000.0,
        corners: corners_in_prop,
        failed: through.tunnels,
        ambig: through.ambiguous,
        body_through: through.body_through_hits,
        witness_bad: through.ambig_witness_bad,
    };
    print("SENS ", name, ": max_d_mm ", out.max_d_mm, " ub_mm ", out.max_d_ub_mm, " +-eps_mm ", out.max_d_eps_mm, " (box ", out.max_d_box,
          ") solver_mm ", out.solver_mm, " corners ", out.corners, " failed ", out.failed, " ambig ", out.ambig,
          " bt ", out.body_through, " wbad ", out.witness_bad);
    return out;
}

fn run_sensitivity(t: tuning::Tuning, r: rig::Rig, cone: i64, crate: i64, heavy: i64) {
    let half = rig::half_track(r);
    let on = shipping();
    var off = shipping();
    off.bullet = false;

    var worst_legit: f64 = -1.0;
    var worst_legit_eps: f64 = 0.0;
    var worst_legit_name: u8[>..] = "";
    var least_mut_cc: f64 = 1.0e9;
    var least_mut_cc_eps: f64 = 0.0;
    var least_mut_cc_name: u8[>..] = "";
    var least_mut_cw: f64 = 1.0e9;
    var least_mut_cw_eps: f64 = 0.0;
    var least_mut_cw_name: u8[>..] = "";

    let phases = [0.0 as f32, 0.0125, 0.025, 0.0375, 0.050, 0.0625, 0.075, 0.0875, 0.100, 0.1125];
    print("=== SENSITIVITY 1: Phase sweep (10 phases across one 30 m/s step = 125 mm) ===");
    for dz in phases {
        let nm = str("LEGIT phase crate 30 centre dz=", dz * 1000.0, "mm");
        let o = prop_sens_run(nm, t, r, crate, 30.0, 0.0, dz, 0.0, on);
        if o.max_d_mm > worst_legit { worst_legit = o.max_d_mm; worst_legit_eps = o.max_d_eps_mm; worst_legit_name = copy(nm); }
    }
    for dz in phases {
        let nm = str("LEGIT phase cone 30 centre dz=", dz * 1000.0, "mm");
        let o = prop_sens_run(nm, t, r, cone, 30.0, 0.0, dz, 0.0, on);
        if o.max_d_mm > worst_legit { worst_legit = o.max_d_mm; worst_legit_eps = o.max_d_eps_mm; worst_legit_name = copy(nm); }
    }
    for dz in phases {
        let nm = str("LEGIT phase cone 30 wheel dz=", dz * 1000.0, "mm");
        let o = prop_sens_run(nm, t, r, cone, 30.0, half, dz, 0.0, on);
        if o.max_d_mm > worst_legit { worst_legit = o.max_d_mm; worst_legit_eps = o.max_d_eps_mm; worst_legit_name = copy(nm); }
    }
    for dz in [0.0 as f32, 0.03125, 0.0625, 0.09375] {
        let nm1 = str("LEGIT phase crate 30 wheel dz=", dz * 1000.0, "mm");
        let o1 = prop_sens_run(nm1, t, r, crate, 30.0, half, dz, 0.0, on);
        if o1.max_d_mm > worst_legit { worst_legit = o1.max_d_mm; worst_legit_eps = o1.max_d_eps_mm; worst_legit_name = copy(nm1); }
        let nm2 = str("LEGIT phase block 30 centre dz=", dz * 1000.0, "mm");
        let o2 = prop_sens_run(nm2, t, r, heavy, 30.0, 0.0, dz, 0.0, on);
        if o2.max_d_mm > worst_legit { worst_legit = o2.max_d_mm; worst_legit_eps = o2.max_d_eps_mm; worst_legit_name = copy(nm2); }
    }
    for dz in phases {
        let nm = str("MUT(nobullet) phase cone 30 centre dz=", dz * 1000.0, "mm");
        let o = prop_sens_run(nm, t, r, cone, 30.0, 0.0, dz, 0.0, off);
        if o.max_d_mm < least_mut_cc { least_mut_cc = o.max_d_mm; least_mut_cc_eps = o.max_d_eps_mm; least_mut_cc_name = copy(nm); }
    }
    for dz in phases {
        let nm = str("MUT(nobullet) phase cone 30 wheel dz=", dz * 1000.0, "mm");
        let o = prop_sens_run(nm, t, r, cone, 30.0, half, dz, 0.0, off);
        if o.max_d_mm < least_mut_cw { least_mut_cw = o.max_d_mm; least_mut_cw_eps = o.max_d_eps_mm; least_mut_cw_name = copy(nm); }
    }

    print("=== SENSITIVITY 2: Lateral alignment sweep ===");
    for dx in [-0.20 as f32, -0.10, -0.05, 0.05, 0.10, 0.20] {
        let nm = str("LEGIT lat crate 30 dx=", dx, "m");
        let o = prop_sens_run(nm, t, r, crate, 30.0, dx, 0.0, 0.0, on);
        if o.max_d_mm > worst_legit { worst_legit = o.max_d_mm; worst_legit_eps = o.max_d_eps_mm; worst_legit_name = copy(nm); }
    }
    for dx in [-0.10 as f32, -0.05, 0.05, 0.10] {
        let nm1 = str("MUT(nobullet) lat cone 30 centre dx=", dx, "m");
        let o1 = prop_sens_run(nm1, t, r, cone, 30.0, dx, 0.0, 0.0, off);
        if o1.max_d_mm < least_mut_cc { least_mut_cc = o1.max_d_mm; least_mut_cc_eps = o1.max_d_eps_mm; least_mut_cc_name = copy(nm1); }
        let nm2 = str("MUT(nobullet) lat cone 30 wheel dx=", dx, "m");
        let o2 = prop_sens_run(nm2, t, r, cone, 30.0, half + dx, 0.0, 0.0, off);
        if o2.max_d_mm < least_mut_cw { least_mut_cw = o2.max_d_mm; least_mut_cw_eps = o2.max_d_eps_mm; least_mut_cw_name = copy(nm2); }
    }

    print("=== SENSITIVITY 3: Speed sweep (28..34 m/s) ===");
    for v in [28.0 as f32, 29.0, 31.0, 32.0, 34.0] {
        let nm = str("LEGIT speed crate ", v, " centre");
        let o = prop_sens_run(nm, t, r, crate, v, 0.0, 0.0, 0.0, on);
        if o.max_d_mm > worst_legit { worst_legit = o.max_d_mm; worst_legit_eps = o.max_d_eps_mm; worst_legit_name = copy(nm); }
        let nm1 = str("MUT(nobullet) speed cone ", v, " centre");
        let o1 = prop_sens_run(nm1, t, r, cone, v, 0.0, 0.0, 0.0, off);
        if o1.max_d_mm < least_mut_cc { least_mut_cc = o1.max_d_mm; least_mut_cc_eps = o1.max_d_eps_mm; least_mut_cc_name = copy(nm1); }
        let nm2 = str("MUT(nobullet) speed cone ", v, " wheel");
        let o2 = prop_sens_run(nm2, t, r, cone, v, half, 0.0, 0.0, off);
        if o2.max_d_mm < least_mut_cw { least_mut_cw = o2.max_d_mm; least_mut_cw_eps = o2.max_d_eps_mm; least_mut_cw_name = copy(nm2); }
    }

    print("=== SENSITIVITY 4: Tuning (chassis/tyre friction) & prop yaw ===");
    for cf in [0.3 as f32, 0.7] {
        var t2 = t;
        t2.vehicle.chassis_friction = cf;
        let nm = str("LEGIT tuning crate 30 centre chassis_fric=", cf);
        let o = prop_sens_run(nm, t2, r, crate, 30.0, 0.0, 0.0, 0.0, on);
        if o.max_d_mm > worst_legit { worst_legit = o.max_d_mm; worst_legit_eps = o.max_d_eps_mm; worst_legit_name = copy(nm); }
        let nm1 = str("MUT(nobullet) tuning cone 30 centre chassis_fric=", cf);
        let o1 = prop_sens_run(nm1, t2, r, cone, 30.0, 0.0, 0.0, 0.0, off);
        if o1.max_d_mm < least_mut_cc { least_mut_cc = o1.max_d_mm; least_mut_cc_eps = o1.max_d_eps_mm; least_mut_cc_name = copy(nm1); }
        let nm2 = str("MUT(nobullet) tuning cone 30 wheel chassis_fric=", cf);
        let o2 = prop_sens_run(nm2, t2, r, cone, 30.0, half, 0.0, 0.0, off);
        if o2.max_d_mm < least_mut_cw { least_mut_cw = o2.max_d_mm; least_mut_cw_eps = o2.max_d_eps_mm; least_mut_cw_name = copy(nm2); }
    }
    for tf in [0.6 as f32, 0.9] {
        var r2 = r;
        for i in rig::CORNERS { r2.corners[i].tyre.friction = tf; }
        let nm = str("LEGIT tuning crate 30 centre tyre_fric=", tf);
        let o = prop_sens_run(nm, t, r2, crate, 30.0, 0.0, 0.0, 0.0, on);
        if o.max_d_mm > worst_legit { worst_legit = o.max_d_mm; worst_legit_eps = o.max_d_eps_mm; worst_legit_name = copy(nm); }
    }
    let d2r = PI / 180.0;
    for yd in [15.0 as f32, 30.0, 45.0] {
        let nm = str("LEGIT yaw crate 30 centre yaw=", yd, "deg");
        let o = prop_sens_run(nm, t, r, crate, 30.0, 0.0, 0.0, yd * d2r, on);
        if o.max_d_mm > worst_legit { worst_legit = o.max_d_mm; worst_legit_eps = o.max_d_eps_mm; worst_legit_name = copy(nm); }
        let nm1 = str("MUT(nobullet) yaw cone 30 centre yaw=", yd, "deg");
        let o1 = prop_sens_run(nm1, t, r, cone, 30.0, 0.0, 0.0, yd * d2r, off);
        if o1.max_d_mm < least_mut_cc { least_mut_cc = o1.max_d_mm; least_mut_cc_eps = o1.max_d_eps_mm; least_mut_cc_name = copy(nm1); }
        let nm2 = str("MUT(nobullet) yaw cone 30 wheel yaw=", yd, "deg");
        let o2 = prop_sens_run(nm2, t, r, cone, 30.0, half, 0.0, yd * d2r, off);
        if o2.max_d_mm < least_mut_cw { least_mut_cw = o2.max_d_mm; least_mut_cw_eps = o2.max_d_eps_mm; least_mut_cw_name = copy(nm2); }
    }

    print("=== SENSITIVITY 5: High-speed bullet-off body-through check ===");
    for v in [40.0 as f32, 60.0, 80.0, 100.0] {
        let _ = prop_sens_run(str("MUT(nobullet) hi cone ", v, " centre"), t, r, cone, v, 0.0, 0.0, 0.0, off);
        let _ = prop_sens_run(str("MUT(nobullet) hi cone ", v, " wheel"), t, r, cone, v, half, 0.0, 0.0, off);
        let _ = prop_sens_run(str("MUT(nobullet) hi crate ", v, " centre"), t, r, crate, v, 0.0, 0.0, 0.0, off);
    }
    print("=== SENSITIVITY SUMMARY ===");
    print("WORST LEGITIMATE: ", worst_legit, " +- ", worst_legit_eps, " mm (", worst_legit_name, ")");
    print("LEAST MUTATED (cone 30 centre): ", least_mut_cc, " +- ", least_mut_cc_eps, " mm (", least_mut_cc_name, ")");
    print("LEAST MUTATED (cone 30 wheel): ", least_mut_cw, " +- ", least_mut_cw_eps, " mm (", least_mut_cw_name, ")");
}

fn keep_shape(s: sim::Sim&, c: const course::Course&) -> course::Prop {
    return c.props[0];
}

// --- car pairs -------------------------------------------------------------------------------------

struct Inter { touching: bool, impulse: f32, min_sep: f32, hull_world: i64, detail_detail: i64, wheel_hull: i64,
               height_w: f32, normal_y_w: f32, roll_impulse_b: f32, closing: f32, sep_hh: f32, sep_wh: f32, sep_ww: f32,
               envelope: f32, any_manifold: bool, deep_n: float3, spec_closing: f32, spec_envelope: f32 }

// The hull-on-hull overlap along n (a to b), from geometry rather than the manifold: the least translation of
// a's hull against n that the GJK overlap test calls clear, by bisection to 0.1 mm.
fn depth_along(fa: Fit, a: car::Car, fb: Fit, b: car::Car, n: float3) -> f32 {
    let ha = physics::hull(fa.hull);
    let hb = physics::hull(fb.hull);
    let ta = physics::transform(a.chassis);
    let tb = physics::transform(b.chassis);
    var pts: float3[>..] = [];
    for v in physics::vertices(ha) { pts.push(physics::transform_point(ta, v)); }
    let clear = fn_clear(hb, tb, pts, n, 0.0);
    guard !clear else { return 0.0; }
    var lo: f32 = 0.0;
    var hi: f32 = 0.5;
    while hi - lo > 0.0001 {
        let mid = 0.5 * (lo + hi);
        if fn_clear(hb, tb, pts, n, mid) { hi = mid; } else { lo = mid; }
    }
    return hi;
}

fn fn_clear(hb: physics::Hull, tb: physics::Transform, pts: const float3[:], n: float3, d: f32) -> bool {
    var moved: float3[>..] = [];
    for p in pts { moved.push(p - n * d); }
    return !physics::overlap(hb, tb, moved, 0.0);
}

fn hull_reach(f: Fit, b: physics::Body) -> f32 {
    guard f.has_hull else {
        let box = physics::aabb(b);
        return 0.5 * length(box.upper - box.lower) + length(physics::world_center(b) - (box.upper + box.lower) * 0.5);
    }
    let com = physics::local_center(b);
    var r: f32 = 0.0;
    for v in physics::vertices(physics::hull(f.hull)) {
        r = max(r, length(v - com));
    }
    return r;
}

fn reach(b: physics::Body) -> f32 {
    let box = physics::aabb(b);
    return 0.5 * length(box.upper - box.lower) + length(physics::world_center(b) - (box.upper + box.lower) * 0.5);
}

struct Vec3d { x: f64, y: f64, z: f64 }
struct Quatd { x: f64, y: f64, z: f64, w: f64 }

fn v3d(v: float3) -> Vec3d { return Vec3d { x: v.x as f64, y: v.y as f64, z: v.z as f64 }; }
fn add3d(a: Vec3d, b: Vec3d) -> Vec3d { return Vec3d { x: a.x + b.x, y: a.y + b.y, z: a.z + b.z }; }
fn sub3d(a: Vec3d, b: Vec3d) -> Vec3d { return Vec3d { x: a.x - b.x, y: a.y - b.y, z: a.z - b.z }; }
fn scale3d(a: Vec3d, s: f64) -> Vec3d { return Vec3d { x: a.x * s, y: a.y * s, z: a.z * s }; }
fn dot3d(a: Vec3d, b: Vec3d) -> f64 { return a.x * b.x + a.y * b.y + a.z * b.z; }
fn cross3d(a: Vec3d, b: Vec3d) -> Vec3d {
    return Vec3d { x: a.y * b.z - a.z * b.y, y: a.z * b.x - a.x * b.z, z: a.x * b.y - a.y * b.x };
}
fn len3d(a: Vec3d) -> f64 { return sqrt(dot3d(a, a)); }

fn qd_of(q: physics::Quat) -> Quatd {
    let x = q.x as f64; let y = q.y as f64; let z = q.z as f64; let w = q.w as f64;
    let l = sqrt(x * x + y * y + z * z + w * w);
    return Quatd { x: x / l, y: y / l, z: z / l, w: w / l };
}
fn qd_conj(q: Quatd) -> Quatd { return Quatd { x: -q.x, y: -q.y, z: -q.z, w: q.w }; }
fn qd_mul(a: Quatd, b: Quatd) -> Quatd {
    return Quatd {
        x: a.w * b.x + a.x * b.w + a.y * b.z - a.z * b.y,
        y: a.w * b.y - a.x * b.z + a.y * b.w + a.z * b.x,
        z: a.w * b.z + a.x * b.y - a.y * b.x + a.z * b.w,
        w: a.w * b.w - a.x * b.x - a.y * b.y - a.z * b.z,
    };
}
fn qd_rot(q: Quatd, v: Vec3d) -> Vec3d {
    let u = Vec3d { x: q.x, y: q.y, z: q.z };
    let t = scale3d(cross3d(u, v), 2.0);
    return add3d(add3d(v, scale3d(t, q.w)), cross3d(u, t));
}

root struct HullGeo {
    verts: Vec3d[>..],
    lo: Vec3d,
    hi: Vec3d,
    norms: Vec3d[>..],
    edges: Vec3d[>..],
    all_norms: Vec3d[>..],
    all_edges: Vec3d[>..],
}

fn build_hull_geo(h: physics::Hull, out: HullGeo&) {
    let vs = physics::vertices(h);
    let tris = physics::triangles(h);
    out.lo = Vec3d { x: 1.0e30, y: 1.0e30, z: 1.0e30 };
    out.hi = Vec3d { x: -1.0e30, y: -1.0e30, z: -1.0e30 };
    for v in vs {
        let p = v3d(v);
        out.verts.push(p);
        out.lo = Vec3d { x: min(out.lo.x, p.x), y: min(out.lo.y, p.y), z: min(out.lo.z, p.z) };
        out.hi = Vec3d { x: max(out.hi.x, p.x), y: max(out.hi.y, p.y), z: max(out.hi.z, p.z) };
    }
    var seen_a: i64[>..] = [];
    var seen_b: i64[>..] = [];
    for tri in tris {
        let a = out.verts[tri.x];
        let b = out.verts[tri.y];
        let c = out.verts[tri.z];
        let cr = cross3d(sub3d(b, a), sub3d(c, a));
        let l = len3d(cr);
        if l > 1.0e-12 {
            let n = scale3d(cr, 1.0 / l);
            out.all_norms.push(n);
            var dup = false;
            for e in out.norms { if len3d(sub3d(e, n)) < 1.0e-6 { dup = true; break; } }
            if !dup { out.norms.push(n); }
        }
        let idx = [tri.x, tri.y, tri.z];
        for k in 3 {
            let i0 = idx[k];
            let i1 = idx[(k + 1) % 3];
            let p0 = if i0 < i1 { i0 } else { i1 };
            let p1 = if i0 < i1 { i1 } else { i0 };
            var edge_seen = false;
            for j in seen_a.len { if seen_a[j] == p0 && seen_b[j] == p1 { edge_seen = true; break; } }
            if edge_seen { continue; }
            seen_a.push(p0);
            seen_b.push(p1);
            let d = sub3d(out.verts[p1], out.verts[p0]);
            let el = len3d(d);
            if el > 1.0e-12 {
                let u = scale3d(d, 1.0 / el);
                out.all_edges.push(u);
                var dup = false;
                for e in out.edges { if len3d(cross3d(e, u)) < 1.0e-6 { dup = true; break; } }
                if !dup { out.edges.push(u); }
            }
        }
    }
}

struct SatOut { aabb_hit: bool, depth: f64 }

fn sat_mtd_in_a(ga: const HullGeo&, gb: const HullGeo&, ta: physics::Transform, tb: physics::Transform,
                na: const Vec3d[:], ea: const Vec3d[:], nb: const Vec3d[:], eb: const Vec3d[:]) -> SatOut {
    let qa = qd_of(ta.q);
    let qb = qd_of(tb.q);
    let qa_inv = qd_conj(qa);
    let q_ba = qd_mul(qa_inv, qb);
    let p_ba = qd_rot(qa_inv, sub3d(v3d(tb.p), v3d(ta.p)));

    var vb_a: Vec3d[>..] = [];
    var b_lo = Vec3d { x: 1.0e30, y: 1.0e30, z: 1.0e30 };
    var b_hi = Vec3d { x: -1.0e30, y: -1.0e30, z: -1.0e30 };
    for v in gb.verts {
        let p = add3d(p_ba, qd_rot(q_ba, v));
        vb_a.push(p);
        b_lo = Vec3d { x: min(b_lo.x, p.x), y: min(b_lo.y, p.y), z: min(b_lo.z, p.z) };
        b_hi = Vec3d { x: max(b_hi.x, p.x), y: max(b_hi.y, p.y), z: max(b_hi.z, p.z) };
    }
    guard ga.hi.x >= b_lo.x && ga.hi.y >= b_lo.y && ga.hi.z >= b_lo.z &&
          ga.lo.x <= b_hi.x && ga.lo.y <= b_hi.y && ga.lo.z <= b_hi.z else {
        return SatOut { aabb_hit: false, depth: 0.0 };
    }
    var best: f64 = 1.0e30;
    for n in na {
        var max_a: f64 = -1.0e30;
        for p in ga.verts { max_a = max(max_a, dot3d(p, n)); }
        var min_b: f64 = 1.0e30;
        for p in vb_a { min_b = min(min_b, dot3d(p, n)); }
        let pen = max_a - min_b;
        if pen <= 0.0 { return SatOut { aabb_hit: true, depth: 0.0 }; }
        best = min(best, pen);
    }
    for ln in nb {
        let n = qd_rot(q_ba, ln);
        var max_b: f64 = -1.0e30;
        for p in vb_a { max_b = max(max_b, dot3d(p, n)); }
        var min_a: f64 = 1.0e30;
        for p in ga.verts { min_a = min(min_a, dot3d(p, n)); }
        let pen = max_b - min_a;
        if pen <= 0.0 { return SatOut { aabb_hit: true, depth: 0.0 }; }
        best = min(best, pen);
    }
    var eb_a: Vec3d[>..] = [];
    for e in eb { eb_a.push(qd_rot(q_ba, e)); }
    for ua in ea {
        for ub in eb_a {
            let cr = cross3d(ua, ub);
            let l = len3d(cr);
            guard l > 1.0e-12 else { continue; }
            let n = scale3d(cr, 1.0 / l);
            var min_a: f64 = 1.0e30;
            var max_a: f64 = -1.0e30;
            for p in ga.verts { let d = dot3d(p, n); min_a = min(min_a, d); max_a = max(max_a, d); }
            var min_b: f64 = 1.0e30;
            var max_b: f64 = -1.0e30;
            for p in vb_a { let d = dot3d(p, n); min_b = min(min_b, d); max_b = max(max_b, d); }
            let pen1 = max_a - min_b;
            let pen2 = max_b - min_a;
            if pen1 <= 0.0 || pen2 <= 0.0 { return SatOut { aabb_hit: true, depth: 0.0 }; }
            best = min(best, min(pen1, pen2));
        }
    }
    return SatOut { aabb_hit: true, depth: if best < 1.0e29 { best } else { 0.0 } };
}

fn geo_hull_depth(ga: const HullGeo&, ta: physics::Transform, gb: const HullGeo&, tb: physics::Transform) -> SatOut {
    return sat_mtd_in_a(ga, gb, ta, tb, ga.norms, ga.edges, gb.norms, gb.edges);
}

fn geo_hull_depth_exhaustive(ga: const HullGeo&, ta: physics::Transform, gb: const HullGeo&, tb: physics::Transform) -> SatOut {
    return sat_mtd_in_a(ga, gb, ta, tb, ga.all_norms, ga.all_edges, gb.all_norms, gb.all_edges);
}

// Contacts of car a's bodies against car b's, normals turned a to b; the roll impulse is about b's centre
// along b's forward.
fn inter(a: car::Car, b: car::Car, fa: Fit, fb: Fit, va: float3[>..]&, wa: float3[>..]&, vb: float3[>..]&, wb: float3[>..]&) -> Inter {
    var out = Inter { touching: false, impulse: 0.0, min_sep: INF, hull_world: 0, detail_detail: 0, wheel_hull: 0,
                      height_w: 0.0, normal_y_w: 0.0, roll_impulse_b: 0.0, closing: 0.0, sep_hh: INF, sep_wh: INF, sep_ww: INF,
                      envelope: 0.0, any_manifold: false, deep_n: float3_0, spec_closing: 0.0, spec_envelope: 0.0 };
    let b_centre = physics::world_center(b.chassis);
    let b_forward = physics::rotate(physics::transform(b.chassis).q, frame::FORWARD);
    var bodies: physics::Body[>..] = [a.chassis];
    for w in a.wheels { bodies.push(w.body); }
    for bi, k in bodies {
        for mf in physics::contacts(bi) {
            let ba = physics::body(mf.shape_a);
            let bb = physics::body(mf.shape_b);
            let a_is_a = ba.id == bi.id;
            let other = if a_is_a { bb } else { ba };
            let mine = if a_is_a { mf.shape_a } else { mf.shape_b };
            let theirs = if a_is_a { mf.shape_b } else { mf.shape_a };
            if fa.has_hull && mine.id == fa.hull.id && !owns(b, other) {
                out.hull_world++;
            }
            guard owns(b, other) else { continue; }
            let n = if a_is_a { mf.normal } else { -mf.normal };
            let a_hull = fa.has_hull && mine.id == fa.hull.id;
            let b_hull = fb.has_hull && theirs.id == fb.hull.id;
            let kb = if other.id == b.chassis.id { 0 } else { var j = 0; for w, wi in b.wheels { if w.body.id == other.id { j = wi + 1; } } j };
            for j in mf.point_count {
                let pt = mf.points[j];
                out.any_manifold = true;
                let at0 = physics::world_center(ba) + pt.anchor_a;
                out.spec_closing = max(out.spec_closing, dot(point_velocity(bi, va[k], wa[k], at0) - point_velocity(other, vb[kb], wb[kb], at0), n));
                out.spec_envelope = max(out.spec_envelope, abs(dot(va[k] - vb[kb], n)) + length(wa[k]) * reach(bi) + length(wb[kb]) * reach(other));
                guard pt.total_normal_impulse > 0.0 || pt.separation < 0.0 else { continue; }
                out.touching = true;
                if pt.separation < out.min_sep { out.deep_n = n; }
                out.min_sep = min(out.min_sep, pt.separation);
                if !a_hull && !b_hull && bi.id == a.chassis.id && other.id == b.chassis.id { out.detail_detail++; }
                if (a_hull && kb > 0) || (b_hull && k > 0) { out.wheel_hull++; out.sep_wh = min(out.sep_wh, pt.separation); }
                if a_hull && b_hull { out.sep_hh = min(out.sep_hh, pt.separation); }
                if k > 0 && kb > 0 { out.sep_ww = min(out.sep_ww, pt.separation); }
                let at = physics::world_center(ba) + pt.anchor_a;
                out.impulse += pt.total_normal_impulse;
                out.height_w += (at.y - b_centre.y) * pt.total_normal_impulse;
                out.normal_y_w += abs(n.y) * pt.total_normal_impulse;
                out.roll_impulse_b += dot(cross(at - b_centre, n * pt.total_normal_impulse), b_forward);
                let v1 = point_velocity(bi, va[k], wa[k], at);
                let v2 = point_velocity(other, vb[kb], wb[kb], at);
                out.closing = max(out.closing, dot(v1 - v2, n));
                // Upper bound on any feature's approach along n: the centres' relative speed plus each body's spin
                // times its reach.
                out.envelope = max(out.envelope, abs(dot(va[k] - vb[kb], n)) + length(wa[k]) * reach(bi) + length(wb[kb]) * reach(other));
            }
        }
    }
    return out;
}

fn velocities(c: car::Car, v: float3[>..]&, w: float3[>..]&) {
    v.clear();
    w.clear();
    v.push(physics::linear_velocity(c.chassis));
    w.push(physics::angular_velocity(c.chassis));
    for wh in c.wheels { v.push(physics::linear_velocity(wh.body)); w.push(physics::angular_velocity(wh.body)); }
}

// Roll angular momentum of the chassis about its own forward.
fn roll_momentum(c: car::Car) -> f32 {
    let q = physics::transform(c.chassis).q;
    let wl = physics::inv_rotate(q, physics::angular_velocity(c.chassis));
    let i = physics::rotational_inertia(c.chassis);
    let lw = physics::rotate(q, i.cx * wl.x + i.cy * wl.y + i.cz * wl.z);
    return dot(lw, physics::rotate(q, frame::FORWARD));
}

fn pair(name: const u8[:], t: tuning::Tuning, r: rig::Rig, speed_a: f32, b_at: float3, b_yaw: f32, speed_b: f32, setup: Setup, diag: bool) {
    var c = course::Course { .. };
    read_course(c);
    c.props.clear();
    let mu_max = ground_friction(c, "arena") * max(r.corners[0].tyre.friction, t.vehicle.chassis_friction);
    var s = sim::create(t, c, r, fixtures::chassis_boxes(), course::start_named(c, "s5c_arena_a"));
    defer sim::destroy(s);
    let origin = float3 { 160.0, r.standing_height, 140.0 };
    car::place(s.car, origin, physics::quat_identity);
    car::set_velocity(s.car, frame::FORWARD * speed_a);
    let q = physics::quat_axis_angle(frame::UP, b_yaw);
    var b = car::create(s.world, r, fixtures::chassis_boxes(), car::Spawn { position: origin + b_at, rotation: q, hang: 0.0 });
    car::place(b, origin + b_at, q);
    car::set_velocity(b, physics::rotate(q, frame::FORWARD) * speed_b);
    let fa = fit(s.car, t, setup);
    let fb = fit(b, t, setup);
    if setup.world_filters { world_filters(s); }
    let sub = 1.0 / t.step_hz / sim::SUB_STEPS;
    let M = car_mass(s.car) + car_mass(b);
    let roll_inertia = physics::rotational_inertia(b.chassis).cz.z;
    var va: float3[>..] = [];
    var wa: float3[>..] = [];
    var vb: float3[>..] = [];
    var wb: float3[>..] = [];
    var finite = true;
    var first = -1;
    var impulse: f32 = 0.0;
    var closing: f32 = 0.0;
    var initial_sep: f32 = INF;
    var persistent_sep: f32 = INF;
    var p_hh: f32 = INF;
    var p_wh: f32 = INF;
    var p_ww: f32 = INF;
    var roll_contact_at_peak: f32 = 0.0;
    var com_touch: f32 = 0.0;
    var roll_trace: u8[>..] = [];
    var peak_step = -1;
    var pulse_start = -1;
    var pulses = 0;
    var worst_ratio: f32 = 0.0;
    var worst_dp: f32 = 0.0;
    var p_start: float3 = float3_0;
    var e_touch: f32 = 0.0;
    var e_rise: f32 = -INF;
    var hub_peak: f32 = 0.0;
    var hull_world = 0;
    var detail_detail = 0;
    var wheel_hull = 0;
    var va_touch: float3 = float3_0;
    var vb_touch: float3 = float3_0;
    var dva: f32 = 0.0;
    var dvb: f32 = 0.0;
    var times: f64[>..] = [];
    // Rollover diagnostics over the first pulse and the second after it.
    var h_w: f32 = 0.0;
    var ny_w: f32 = 0.0;
    var j_diag: f32 = 0.0;
    var roll_contact: f32 = 0.0;
    var roll_l_peak: f32 = 0.0;
    var roll_rate_peak: f32 = 0.0;
    var left_support: f32 = 0.0;
    var right_support: f32 = 0.0;
    var lateral_ke_b: f32 = 0.0;
    var lean_peak_b: f32 = 0.0;
    let window = 720;
    let settle = 720;
    let recov = 720;
    let total_steps = window + settle + recov;
    let ra = hull_reach(fa, s.car.chassis);
    let rb = hull_reach(fb, b.chassis);
    var ga = HullGeo { verts: [], lo: Vec3d { x: 0.0, y: 0.0, z: 0.0 }, hi: Vec3d { x: 0.0, y: 0.0, z: 0.0 },
                       norms: [], edges: [], all_norms: [], all_edges: [] };
    var gb = HullGeo { verts: [], lo: Vec3d { x: 0.0, y: 0.0, z: 0.0 }, hi: Vec3d { x: 0.0, y: 0.0, z: 0.0 },
                       norms: [], edges: [], all_norms: [], all_edges: [] };
    if fa.has_hull && fb.has_hull {
        build_hull_geo(physics::hull(fa.hull), ga);
        build_hull_geo(physics::hull(fb.hull), gb);
    }
    var pva: float3[>..] = [];
    var pwa: float3[>..] = [];
    var pvb: float3[>..] = [];
    var pwb: float3[>..] = [];
    velocities(s.car, pva, pwa);
    velocities(b, pvb, pwb);
    var touched_steps: bool[>..] = [];
    // C4 manifold pulse (never splits at the settling boundary if touching continues).
    var c4_m_start = -1;
    var c4_m_pulses = 0;
    var c4_m_v_env: f32 = 0.0;
    var c4_m_max: f32 = 0.0;
    var c4_m_max_at = 0;
    var c4_step_fail = 0;
    var c4_step_margin: f32 = INF;
    // C4 geometric MTD pulse (post-step poses, f64).
    var geo_pulse_start = -1;
    var geo_pulses = 0;
    var geo_pulse_v_env: f64 = 0.0;
    var geo_pulse_max: f64 = 0.0;
    var geo_pulse_max_at = 0;
    var c4_geo_fail = 0;
    var c4_geo_margin: f64 = 1.0e30;
    var worst_geo_post: f64 = 0.0;
    // Exhaustive-SAT parallel pulse tracking (f64, zero dedup, every local-AABB candidate).
    var exh_pulse_start = -1;
    var exh_pulses = 0;
    var exh_pulse_v_env: f64 = 0.0;
    var exh_pulse_max: f64 = 0.0;
    var exh_pulse_max_at = 0;
    var c4_exh_fail = 0;
    var c4_exh_margin: f64 = 1.0e30;
    var exh_checked = 0;
    var exh_zero_checked = 0;
    var exh_zero_mismatch = 0;
    var exh_max_diff: f64 = 0.0;
    var sat_dedup_ms: f64 = 0.0;
    var sat_exh_ms: f64 = 0.0;
    // Same-pose diagnostics: pre-step geo MTD vs step i's Box3D manifold (both at T(i)).
    let slop64: f64 = SLOP as f64;
    var geo_pre: f64 = 0.0;
    if fa.has_hull && fb.has_hull {
        geo_pre = geo_hull_depth(ga, physics::transform(s.car.chassis), gb, physics::transform(b.chassis)).depth;
    }
    var worst_sp_geo: f64 = 0.0;
    var worst_sp_touching = false;
    var worst_sp_mf: f64 = 0.0;
    var worst_sp_step = -1;
    var sp_hidden_steps = 0;
    var sp_hidden_consec = 0;
    var sp_hidden_max_consec = 0;
    var sp_missing_steps = 0;
    var sp_missing_consec = 0;
    var sp_missing_max_consec = 0;
    var worst_missing_geo: f64 = 0.0;
    var worst_missing_step = -1;
    var sp_shallow_steps = 0;
    var sp_shallow_consec = 0;
    var sp_shallow_max_consec = 0;
    var worst_shallow_geo: f64 = 0.0;
    var worst_shallow_mf: f64 = 0.0;
    var worst_shallow_step = -1;
    var worst_sp_gap: f64 = 0.0;
    var worst_sp_gap_geo: f64 = 0.0;
    var worst_sp_gap_touching = false;
    var worst_sp_gap_mf: f64 = 0.0;
    var worst_sp_gap_step = -1;
    var arrival_lag_steps = 0;
    var hub_peak_at = -1;
    var hub_peak_kind: u8[>..] = [];
    var settled_hub: f32 = 0.0;
    var lean_a: f32 = 0.0;
    var lean_b: f32 = 0.0;
    for i in total_steps {
        if i > 0 {
            pva = copy(va);
            pwa = copy(wa);
            pvb = copy(vb);
            pwb = copy(wb);
        }
        velocities(s.car, va, wa);
        velocities(b, vb, wb);
        let p_before = momentum(s.car) + momentum(b);
        let e_before = energy(s.car, sub) + energy(b, sub);
        let in_coasting = i < window + settle;
        let cmd_a = if in_coasting { command::IDLE } else { command::Command { throttle: 0.0, brake: 1.0, handbrake: 0.0, steer: 0.0, reset: false } };
        let t0 = clock();
        car::apply(b, car::COASTING);
        sim::step(s, cmd_a);
        times.push((clock() - t0) * 1000.0);
        finite = finite && car_finite(s.car) && car_finite(b);
        let x = inter(s.car, b, fa, fb, va, wa, vb, wb);
        let y = inter(b, s.car, fb, fa, vb, wb, va, wa);
        let env_now = max(length(pva[0] - pvb[0]) + length(pwa[0]) * ra + length(pwb[0]) * rb,
                          length(va[0] - vb[0]) + length(wa[0]) * ra + length(wb[0]) * rb);
        hull_world += x.hull_world + y.hull_world;
        detail_detail += x.detail_detail;
        wheel_hull += x.wheel_hull;
        let touching = x.touching;
        touched_steps.push(touching);
        let p_after = momentum(s.car) + momentum(b);
        let kind = str(if x.sep_hh < INF { "hh" } else { "" }, if x.sep_wh < INF { " wh" } else { "" }, if x.sep_ww < INF { " ww" } else { "" });
        // Same-pose comparison at T(i): geo_pre vs x (Box3D manifold evaluated at T(i)).
        if fa.has_hull && fb.has_hull {
            let mf_val: f64 = if touching { (-x.min_sep) as f64 } else { 0.0 };
            if geo_pre > worst_sp_geo {
                worst_sp_geo = geo_pre;
                worst_sp_touching = touching;
                worst_sp_mf = mf_val;
                worst_sp_step = i;
            }
            let is_missing = geo_pre > slop64 && !touching;
            let is_shallow = geo_pre > slop64 && touching && mf_val < 0.5 * geo_pre;
            if is_missing {
                sp_missing_steps++;
                sp_missing_consec++;
                if sp_missing_consec > sp_missing_max_consec { sp_missing_max_consec = sp_missing_consec; }
                if geo_pre > worst_missing_geo { worst_missing_geo = geo_pre; worst_missing_step = i; }
            } else {
                sp_missing_consec = 0;
            }
            if is_shallow {
                sp_shallow_steps++;
                sp_shallow_consec++;
                if sp_shallow_consec > sp_shallow_max_consec { sp_shallow_max_consec = sp_shallow_consec; }
                if geo_pre > worst_shallow_geo {
                    worst_shallow_geo = geo_pre;
                    worst_shallow_mf = mf_val;
                    worst_shallow_step = i;
                }
            } else {
                sp_shallow_consec = 0;
            }
            if is_missing || is_shallow {
                sp_hidden_steps++;
                sp_hidden_consec++;
                if sp_hidden_consec > sp_hidden_max_consec { sp_hidden_max_consec = sp_hidden_consec; }
                let gap = geo_pre - mf_val;
                if gap > worst_sp_gap {
                    worst_sp_gap = gap;
                    worst_sp_gap_geo = geo_pre;
                    worst_sp_gap_touching = touching;
                    worst_sp_gap_mf = mf_val;
                    worst_sp_gap_step = i;
                }
            } else {
                sp_hidden_consec = 0;
            }
        }
        // Post-step geometric MTD at T(i+1) for the C4 geometric gate (f64, cross-checked on every local-AABB candidate).
        var geo: f64 = 0.0;
        var exh: f64 = 0.0;
        if fa.has_hull && fb.has_hull {
            let ta_post = physics::transform(s.car.chassis);
            let tb_post = physics::transform(b.chassis);
            let ts0 = clock();
            let res = geo_hull_depth(ga, ta_post, gb, tb_post);
            sat_dedup_ms += (clock() - ts0) * 1000.0;
            geo = res.depth;
            if res.aabb_hit {
                let te0 = clock();
                let eres = geo_hull_depth_exhaustive(ga, ta_post, gb, tb_post);
                sat_exh_ms += (clock() - te0) * 1000.0;
                exh = eres.depth;
                exh_checked++;
                if geo == 0.0 { exh_zero_checked++; }
                if (geo > 0.0) != (exh > 0.0) { exh_zero_mismatch++; }
                let diff = abs(geo - exh);
                if diff > exh_max_diff { exh_max_diff = diff; }
            }
            if geo > worst_geo_post { worst_geo_post = geo; }
            // True arrival lag: disjoint at T(i), overlapping > slop at T(i+1), no touching contact yet on step i.
            if geo_pre <= 0.0 && geo > slop64 && !touching { arrival_lag_steps++; }
        }
        geo_pre = geo;
        let env_now64: f64 = env_now as f64;
        if geo > 0.0 {
            if geo_pulse_start < 0 {
                geo_pulse_start = i;
                geo_pulse_v_env = env_now64;
                geo_pulse_max = 0.0;
                geo_pulse_max_at = 0;
            }
            if geo > geo_pulse_max { geo_pulse_max = geo; geo_pulse_max_at = i - geo_pulse_start; }
        }
        if geo_pulse_start >= 0 && (geo <= 0.0 || i == total_steps - 1) {
            let b_geo = geo_pulse_v_env / (t.step_hz as f64) + slop64;
            if geo_pulse_max > b_geo {
                c4_geo_fail++;
                print("   C4GEO FAIL geo-pulse ", geo_pulses, " at step ", geo_pulse_start, ": geo mm ", geo_pulse_max * 1000.0,
                      " at pulse step ", geo_pulse_max_at, " bound mm ", b_geo * 1000.0);
            }
            c4_geo_margin = min(c4_geo_margin, b_geo - geo_pulse_max);
            geo_pulses++;
            geo_pulse_start = -1;
        }
        if exh > 0.0 {
            if exh_pulse_start < 0 {
                exh_pulse_start = i;
                exh_pulse_v_env = env_now64;
                exh_pulse_max = 0.0;
                exh_pulse_max_at = 0;
            }
            if exh > exh_pulse_max { exh_pulse_max = exh; exh_pulse_max_at = i - exh_pulse_start; }
        }
        if exh_pulse_start >= 0 && (exh <= 0.0 || i == total_steps - 1) {
            let b_exh = exh_pulse_v_env / (t.step_hz as f64) + slop64;
            if exh_pulse_max > b_exh {
                c4_exh_fail++;
                print("   C4EXH FAIL exh-pulse ", exh_pulses, " at step ", exh_pulse_start, ": exh mm ", exh_pulse_max * 1000.0,
                      " at pulse step ", exh_pulse_max_at, " bound mm ", b_exh * 1000.0);
            }
            c4_exh_margin = min(c4_exh_margin, b_exh - exh_pulse_max);
            exh_pulses++;
            exh_pulse_start = -1;
        }
        if touching {
            if in_coasting { impulse += x.impulse; }
            if first < 0 {
                first = i;
                closing = x.closing;
                e_touch = e_before;
                va_touch = va[0];
                vb_touch = vb[0];
                com_touch = physics::world_center(b.chassis).y - 0.02;
            }
            if c4_m_start < 0 {
                c4_m_start = i;
                c4_m_v_env = env_now;
                c4_m_max = 0.0;
                c4_m_max_at = 0;
            }
            if -x.min_sep > c4_m_max { c4_m_max = -x.min_sep; c4_m_max_at = i - c4_m_start; }
            if in_coasting {
                if pulse_start < 0 {
                    pulse_start = i;
                    p_start = p_before;
                }
                if i - c4_m_start < 3 { initial_sep = min(initial_sep, x.min_sep); } else if i - c4_m_start >= 12 {
                    persistent_sep = min(persistent_sep, x.min_sep);
                    p_hh = min(p_hh, x.sep_hh);
                    p_wh = min(p_wh, x.sep_wh);
                    p_ww = min(p_ww, x.sep_ww);
                }
            }
        }
        // C2 Coulomb pulse closes at the end of coasting (step 1,439) if still open.
        if pulse_start >= 0 && (!touching || i == window + settle - 1) {
            let dt = (i - pulse_start + (if touching { 1 } else { 0 })) as f32 / t.step_hz;
            let d = (if touching { p_after } else { p_before }) - p_start;
            let bound = mu_max * (M * G * dt + d.y);
            worst_ratio = max(worst_ratio, length(flat(d)) / max(bound, 1.0e-6));
            worst_dp = max(worst_dp, length(flat(d)));
            pulses++;
            pulse_start = -1;
        }
        // C4 manifold pulse retains its opening velocity across the settling boundary if touching continues.
        if c4_m_start >= 0 && (!touching || i == total_steps - 1) {
            let b_step = c4_m_v_env / t.step_hz + SLOP;
            if c4_m_max > b_step {
                c4_step_fail++;
                print("   C4MANIFOLD FAIL pulse ", c4_m_pulses, " at step ", c4_m_start, ": deepest mm ", c4_m_max * 1000.0,
                      " at pulse step ", c4_m_max_at, " bound mm ", b_step * 1000.0);
            }
            c4_step_margin = min(c4_step_margin, b_step - c4_m_max);
            c4_m_pulses++;
            c4_m_start = -1;
        }
        // C5 hub peak runs on ALL 2,160 steps (before and after first contact).
        let hub_now = max(hub_error(s.car, sub), hub_error(b, sub));
        if hub_now > hub_peak { hub_peak = hub_now; hub_peak_at = i; hub_peak_kind = copy(kind); }
        if first >= 0 {
            if in_coasting {
                e_rise = max(e_rise, energy(s.car, sub) + energy(b, sub) - e_touch);
                dva = max(dva, length(physics::linear_velocity(s.car.chassis) - va_touch));
                dvb = max(dvb, length(physics::linear_velocity(b.chassis) - vb_touch));
            }
            if in_coasting && i - first < 240 {
                h_w += x.height_w;
                ny_w += x.normal_y_w;
                j_diag += x.impulse;
                roll_contact += x.roll_impulse_b;
                let l = roll_momentum(b);
                if abs(l) > abs(roll_l_peak) { roll_l_peak = l; roll_contact_at_peak = roll_contact; peak_step = i - first; }
                let fwd = physics::rotate(physics::transform(b.chassis).q, frame::FORWARD);
                roll_rate_peak = max(roll_rate_peak, abs(dot(physics::angular_velocity(b.chassis), fwd)));
                lean_peak_b = max(lean_peak_b, lean(b));
            }
        }
        if i == window + settle - 1 {
            settled_hub = max(hub_error(s.car, sub), hub_error(b, sub));
            lean_a = lean(s.car);
            lean_b = lean(b);
        }
    }
    print(name, ": engaged ", first >= 0, " impulse N s ", impulse, " dv a ", dva, " dv b ", dvb, " finite ", finite,
          " | reach m ", ra,
          " | persistent sep (coasting) mm ", persistent_sep * 1000.0,
          " | C2 pulses ", pulses, " worst Coulomb ratio ", worst_ratio,
          " | energy rise J ", e_rise,
          " | hub peak (all 2160) mm ", hub_peak * 1000.0, " at step ", hub_peak_at, " settled hub mm ", settled_hub * 1000.0,
          " lean a ", lean_a, " b ", lean_b, " peak lean b ", lean_peak_b,
          " | hull-world ", hull_world, " detail-detail ", detail_detail, " wheel-hull ", wheel_hull);
    let sp_mf_str: u8[>..] = if worst_sp_touching { str(worst_sp_mf * 1000.0, " mm") } else { "no touching contact" };
    let sp_gap_mf_str: u8[>..] = if worst_sp_gap_touching { str(worst_sp_gap_mf * 1000.0, " mm") } else { "no touching contact" };
    print("   C4 manifold: pulses ", c4_m_pulses, " fails ", c4_step_fail, " margin mm ", c4_step_margin * 1000.0,
          " | C4 geo: pulses ", geo_pulses, " fails ", c4_geo_fail, " margin mm ", c4_geo_margin * 1000.0,
          " worst post-step geo mm ", worst_geo_post * 1000.0);
    print("   C4 exh-SAT (all local-AABB): pulses ", exh_pulses, " fails ", c4_exh_fail, " margin mm ", c4_exh_margin * 1000.0,
          " | n ", exh_checked, " zeros ", exh_zero_checked, " zero_mismatch ", exh_zero_mismatch,
          " max_diff mm ", exh_max_diff * 1000.0, " | sat_ms dedup ", sat_dedup_ms, " exh ", sat_exh_ms);
    print("   same-pose diag: worst geo mm ", worst_sp_geo * 1000.0, " at step ", worst_sp_step, " (manifold: ", sp_mf_str, ")",
          " | missing: steps ", sp_missing_steps, " max_consec ", sp_missing_max_consec, " worst mm ", worst_missing_geo * 1000.0, " at step ", worst_missing_step,
          " | shallow: steps ", sp_shallow_steps, " max_consec ", sp_shallow_max_consec, " worst mm ", worst_shallow_geo * 1000.0, " (mf ", worst_shallow_mf * 1000.0, ") at step ", worst_shallow_step);
    print("   same-pose union: hidden_steps ", sp_hidden_steps, " max_consec ", sp_hidden_max_consec,
          " | worst gap: geo mm ", worst_sp_gap_geo * 1000.0, " at step ", worst_sp_gap_step, " (manifold: ", sp_gap_mf_str, ")",
          " | arrival_lag_steps ", arrival_lag_steps);
    velocities(s.car, va, wa);
    velocities(b, vb, wb);
    let still = inter(s.car, b, fa, fb, va, wa, vb, wb).touching;
    print("   recovery: touching ", still, " centre distance ", length(physics::world_center(s.car.chassis) - physics::world_center(b.chassis)));
    var contact_ms: f64[>..] = [];
    for x, k in times { if touched_steps[k] { contact_ms.push(x); } }
    print("   cost (rival apply + step): ", cost_line("whole run", times));
    print("   cost: ", cost_line("contact steps only", contact_ms));
}

// --- paved crossing, hull fidelity, rival loop ------------------------------------------------------

fn crossing(name: const u8[:], t: tuning::Tuning, r: rig::Rig, setup: Setup) {
    var c = course::Course { .. };
    read_course(c);
    c.props.clear();
    var s = sim::create(t, c, r, fixtures::chassis_boxes(), course::start_named(c, "s5c_arena_a"));
    defer sim::destroy(s);
    let f = fit(s.car, t, setup);
    if setup.world_filters { world_filters(s); }
    let q = physics::quat_axis_angle(frame::UP, 0.5 * PI);
    car::place(s.car, float3 { 105.0, r.standing_height, 150.0 }, q);
    car::set_velocity(s.car, physics::rotate(q, frame::FORWARD) * 30.0);
    let sub = 1.0 / t.step_hz / sim::SUB_STEPS;
    var times: f64[>..] = [];
    var grounded_sum = 0;
    var y_lo: f32 = INF;
    var y_hi: f32 = -INF;
    var hull_world = 0;
    for _ in 840 {
        let t0 = clock();
        sim::step(s, command::IDLE);
        times.push((clock() - t0) * 1000.0);
        grounded_sum += grounded(s.car, sub);
        let y = physics::position(s.car.chassis).y;
        y_lo = min(y_lo, y);
        y_hi = max(y_hi, y);
        if f.has_hull {
            for mf in physics::contacts(s.car.chassis) {
                if mf.shape_a.id == f.hull.id || mf.shape_b.id == f.hull.id { hull_world++; }
            }
        }
    }
    let tm = timing(times);
    print(name, ": end speed ", car::speed(s.car), " mean grounded ", grounded_sum as f32 / 840.0, " chassis y ", y_lo, "..", y_hi,
          " hull contacts ", hull_world, " finite ", car_finite(s.car), " | ms mean ", tm.mean, " p99 ", tm.p99, " max ", tm.max);
}

fn hull_report(t: tuning::Tuning, r: rig::Rig) {
    var lo = float3 { INF, INF, INF };
    var hi = float3 { -INF, -INF, -INF };
    for b in fixtures::chassis_boxes() {
        lo = float3 { min(lo.x, b.min.x), min(lo.y, b.min.y), min(lo.z, b.min.z) };
        hi = float3 { max(hi.x, b.max.x), max(hi.y, b.max.y), max(hi.z, b.max.z) };
    }
    print("chassis boxes span ", lo, " to ", hi);
    for vertices in [40, 48] {
      for scale in [1.0 as f32, 1.02] {
        var c = course::Course { .. };
        read_course(c);
        var s = sim::create(t, c, r, fixtures::chassis_boxes(), course::start_named(c, "s5c_yard"));
        defer sim::destroy(s);
        var setup = shipping();
        setup.hull_scale = scale;
        setup.hull_vertices = vertices;
        let f = fit(s.car, t, setup);
        print("hull of ", vertices, " vertices scaled ", scale, " about its box centre: corners outside, worst mm ", f.outside * 1000.0, " (closest-point distance of the chassis centre ",
              f.inside_probe, ") mass, centre and inertia unchanged ", f.mass_same, " bullet ", physics::is_bullet(s.car.chassis));
      }
    }
}

struct Seg { frames: i64, cmd: command::Command }

fn frame_of(step: i64, step_hz: i64, frame_hz: i64) -> i64 {
    return ((step + 1) * frame_hz - 1) / step_hz;
}

fn check_frames() {
    for rates in [[240, 100], [240, 60], [240, 144], [240, 50], [240, 240]] {
        var p = stepper::paced(rates[0], rates[1]);
        var step = 0;
        var ok = true;
        for _ in 1000 {
            let f = p.frame;
            for _ in stepper::advance_paced(p) {
                ok = ok && frame_of(step, rates[0], rates[1]) == f;
                step++;
            }
        }
        print("frame_of agrees with stepper::paced at ", rates[0], "/", rates[1], ": ", ok);
    }
}

fn rival_loop(name: const u8[:], t: tuning::Tuning, r: rig::Rig, loops: i64, kick_at_loop: i64) {
    var c = course::Course { .. };
    read_course(c);
    var s = sim::create(t, c, r, fixtures::chassis_boxes(), course::start_named(c, "s5c_yard"));
    defer sim::destroy(s);
    let start = float3 { -190.0, r.standing_height, -20.0 };
    var b = car::create(s.world, r, fixtures::chassis_boxes(), car::Spawn { position: start, rotation: physics::quat_identity, hang: 0.0 });
    var loop_start = planar(b);
    var first_motion = Planar { x: 0.0, z: 0.0, yaw: 0.0 };
    var first_path: Planar[>..] = [];
    var loop1_path: Planar[>..] = [];
    var loop1_motion = Planar { x: 0.0, z: 0.0, yaw: 0.0 };
    var motion_dev = Planar { x: 0.0, z: 0.0, yaw: 0.0 };
    var path_dev: f32 = 0.0;
    var nearest_player: f32 = INF;
    let _ = fit(s.car, t, shipping());
    let _ = fit(b, t, shipping());
    world_filters(s);
    let frame_hz = 60;
    let script = [Seg { frames: 300, cmd: command::Command { throttle: 0.3, brake: 0.0, handbrake: 0.0, steer: 0.7, reset: false } },
                  Seg { frames: 180, cmd: command::Command { throttle: 0.0, brake: 0.0, handbrake: 1.0, steer: 0.7, reset: false } }];
    let length_frames = 480;
    let steps = loops * length_frames * t.step_hz / frame_hz;
    var lo = float3 { INF, 0.0, INF };
    var hi = float3 { -INF, 0.0, -INF };
    var nearest_prop: f32 = INF;
    var finite = true;
    var peak: f32 = 0.0;
    var times: f64[>..] = [];
    var loop_ends: float3[>..] = [];
    var turn_lo: f32 = INF;
    var turn_hi: f32 = -INF;
    var move_lo: f32 = INF;
    var move_hi: f32 = -INF;
    let wall0 = clock();
    for k in steps {
        if kick_at_loop >= 0 && k == kick_at_loop * length_frames * t.step_hz / frame_hz {
            car::set_velocity(b, frame::LEFT * 6.0);
        }
        let f = frame_of(k, t.step_hz, frame_hz) % length_frames;
        let cmd = if f < script[0].frames { script[0].cmd } else { script[1].cmd };
        car::apply(b, sim::controls(cmd, car::speed(b), t.vehicle.reverse_below));
        let t0 = clock();
        sim::step(s, command::IDLE);
        times.push((clock() - t0) * 1000.0);
        let p = physics::position(b.chassis);
        let loop_steps = length_frames * t.step_hz / frame_hz;
        // Every step against loop 1's path at the same point of the loop, each in its own loop-start frame.
        // Loop 1 starts from the spawn pose, not from a loop's rest pose, so loop 2 is the reference.
        let here = relative(loop_start, planar(b));
        let in_loop = k % loop_steps;
        if k < loop_steps { loop1_path.push(here); } else if k < 2 * loop_steps { first_path.push(here); } else {
            let ref = first_path[in_loop];
            path_dev = max(path_dev, length(float3 { here.x - ref.x, 0.0, here.z - ref.z }));
        }
        if (k + 1) % loop_steps == 0 {
            let motion = relative(loop_start, planar(b));
            if k + 1 == loop_steps { loop1_motion = motion; } else if k + 1 == 2 * loop_steps { first_motion = motion; } else {
                motion_dev = Planar { x: max(motion_dev.x, abs(motion.x - first_motion.x)), z: max(motion_dev.z, abs(motion.z - first_motion.z)),
                                      yaw: max(motion_dev.yaw, abs(wrap_deg(motion.yaw - first_motion.yaw))) };
            }
            loop_start = planar(b);
            let fwd = physics::rotate(physics::transform(b.chassis).q, frame::FORWARD);
            let heading = atan2(fwd.x, fwd.z) * 180.0 / PI;
            if loop_ends.len > 0 {
                let prev = loop_ends[loop_ends.len - 1];
                var turn = heading - prev.y;
                if turn < 0.0 { turn += 360.0; }
                let moved = length(float3 { p.x, 0.0, p.z } - float3 { prev.x, 0.0, prev.z });
                turn_lo = min(turn_lo, turn);
                turn_hi = max(turn_hi, turn);
                move_lo = min(move_lo, moved);
                move_hi = max(move_hi, moved);
            }
            loop_ends.push(float3 { p.x, heading, p.z });
        }
        lo = float3 { min(lo.x, p.x), 0.0, min(lo.z, p.z) };
        hi = float3 { max(hi.x, p.x), 0.0, max(hi.z, p.z) };
        peak = max(peak, length(physics::linear_velocity(b.chassis)));
        finite = finite && car_finite(b) && car_finite(s.car);
        for pi in c.props.len { nearest_prop = min(nearest_prop, length(flat(physics::world_center(sim::prop_body(s, pi)) - p))); }
        nearest_player = min(nearest_player, length(flat(physics::world_center(s.car.chassis) - p)));
    }
    let wall = clock() - wall0;
    print(name, ": ", loops, " loops, ", steps, " steps, wall s ", wall, " | chassis x ", lo.x, "..", hi.x, " z ", lo.z, "..", hi.z,
          " (yard x -220..-160 z -40..40) nearest prop m ", nearest_prop, " nearest player m ", nearest_player, " peak speed ", peak,
          " finite every step ", finite);
    print("   per loop: turn deg ", turn_lo, "..", turn_hi, " moved m ", move_lo, "..", move_hi,
          " | orbit radius from loop 1 ", move_lo / (2.0 * sin(0.5 * turn_lo * PI / 180.0)));
    var loop1_dev: f32 = 0.0;
    for p, j in loop1_path { loop1_dev = max(loop1_dev, length(float3 { p.x - first_path[j].x, 0.0, p.z - first_path[j].z })); }
    print("   relative planar motion against loop 2's (", first_motion.x, ", ", first_motion.z, ", ", first_motion.yaw, " deg), loops 3 on: worst |dx| mm ",
          motion_dev.x * 1000.0, " |dz| mm ", motion_dev.z * 1000.0, " |dyaw| deg ", motion_dev.yaw,
          " | every step's path against loop 2's, worst mm ", path_dev * 1000.0,
          " | loop 1 from the spawn: (", loop1_motion.x, ", ", loop1_motion.z, ", ", loop1_motion.yaw, " deg), path off loop 2's by up to mm ", loop1_dev * 1000.0);
    print("   ", cost_line("cost (rival apply + step)", times));
}

// A planar pose: position on the ground plane and heading in degrees.
struct Planar { x: f32, z: f32, yaw: f32 }

fn planar(c: car::Car) -> Planar {
    let p = physics::position(c.chassis);
    let fwd = physics::rotate(physics::transform(c.chassis).q, frame::FORWARD);
    return Planar { x: p.x, z: p.z, yaw: atan2(fwd.x, fwd.z) * 180.0 / PI };
}

fn wrap_deg(a: f32) -> f32 {
    var x = a;
    while x > 180.0 { x -= 360.0; }
    while x < -180.0 { x += 360.0; }
    return x;
}

// Pose b in pose a's frame: a's heading turns the offset back to a's forward.
fn relative(a: Planar, b: Planar) -> Planar {
    let th = -a.yaw * PI / 180.0;
    let dx = b.x - a.x;
    let dz = b.z - a.z;
    return Planar { x: cos(th) * dx + sin(th) * dz, z: -sin(th) * dx + cos(th) * dz, yaw: wrap_deg(b.yaw - a.yaw) };
}

// The pair scenarios, both struck sides for the centred side hits at 8 and 10 m/s.
fn matrix(prefix: const u8[:], t: tuning::Tuning, r: rig::Rig, s: Setup, diag: bool) {
    pair(str(prefix, "head-on 10+10"), t, r, 10.0, float3 { 0.0, 0.0, 14.0 }, PI, 10.0, s, false);
    pair(str(prefix, "head-on 20+20"), t, r, 20.0, float3 { 0.0, 0.0, 14.0 }, PI, 20.0, s, false);
    pair(str(prefix, "rear 15 into 0"), t, r, 15.0, float3 { 0.0, 0.0, 10.0 }, 0.0, 0.0, s, false);
    pair(str(prefix, "rear 30 into 5"), t, r, 30.0, float3 { 0.0, 0.0, 10.0 }, 0.0, 5.0, s, false);
    for v in [5.0 as f32, 7.0, 8.0, 10.0, 15.0] {
        // Yawed a quarter turn left, the struck car faces +x and its left side faces the striker.
        pair(str(prefix, "side ", v, " into 0 centred, struck on its left"), t, r, v, float3 { 0.0, 0.0, 9.0 }, 0.5 * PI, 0.0, s, diag);
    }
    pair(str(prefix, "side 8 into 0 centred, struck on its right"), t, r, 8.0, float3 { 0.0, 0.0, 9.0 }, -0.5 * PI, 0.0, s, diag);
    pair(str(prefix, "side 10 into 0 centred, struck on its right"), t, r, 10.0, float3 { 0.0, 0.0, 9.0 }, -0.5 * PI, 0.0, s, diag);
    pair(str(prefix, "side 10 into 0 at its front axle"), t, r, 10.0, float3 { 1.4, 0.0, 9.0 }, 0.5 * PI, 0.0, s, diag);
    pair(str(prefix, "glancing 15 vs 15 overlap 0.2 m"), t, r, 15.0, float3 { 1.9, 0.0, 14.0 }, PI, 15.0, s, false);
    pair(str(prefix, "glancing 20 into 0 at 15 deg overlap 0.5 m"), t, r, 20.0, float3 { 1.6, 0.0, 10.0 }, 0.26, 0.0, s, false);
    pair(str(prefix, "glancing 20 into 0 at 20 deg offset 1.2"), t, r, 20.0, float3 { 1.2, 0.0, 9.0 }, 0.35, 0.0, s, false);
}

// The gap between each tyre (bounded by a sphere of its radius about the hub) and the nearest chassis box,
// over the suspension's travel along the chassis's up: how far the hub can leave its line before the tyre
// can reach the body.
fn clearance(t: tuning::Tuning, r: rig::Rig) {
    var c = course::Course { .. };
    read_course(c);
    var s = sim::create(t, c, r, fixtures::chassis_boxes(), course::start_named(c, "s5c_yard"));
    defer sim::destroy(s);
    let up = physics::rotate(physics::transform(s.car.chassis).q, frame::UP);
    let boxes = physics::shapes(s.car.chassis);
    var worst: f32 = INF;
    for w, i in s.car.wheels {
        let hub = physics::world_center(w.body);
        let radius = r.corners[i].tyre.radius;
        let lo = -r.corners[i].droop;
        let hi = r.corners[i].bump;
        var gap_rest: f32 = INF;
        var gap_any: f32 = INF;
        var k = 0;
        while k <= 40 {
            let travel = lo + (hi - lo) * k as f32 / 40.0;
            let p = hub + up * travel;
            var d: f32 = INF;
            for sh in boxes { d = min(d, length(physics::closest_point(sh, p) - p)); }
            gap_any = min(gap_any, d - radius);
            k++;
        }
        var d0: f32 = INF;
        for sh in boxes { d0 = min(d0, length(physics::closest_point(sh, hub) - hub)); }
        gap_rest = d0 - radius;
        worst = min(worst, gap_any);
        print("tyre ", i, " radius ", radius, " sides ", r.corners[i].tyre.sides, " droop ", lo, " bump ", hi,
              " gap to chassis at rest mm ", gap_rest * 1000.0, " smallest over travel mm ", gap_any * 1000.0);
    }
    print("tyre-to-chassis gap, smallest over all tyres and travel, mm ", worst * 1000.0);
    // How far each tyre's sphere reaches outside the contact hull at rest: what another car's hull could
    // meet if wheels met only the world.
    let f = fit(s.car, t, shipping());
    let hull_box = physics::aabb(f.hull);
    for w, i in s.car.wheels {
        let hub = physics::world_center(w.body);
        let radius = r.corners[i].tyre.radius;
        var out_most: f32 = 0.0;
        var out_dir = float3_0;
        var outside = 0;
        let n = 24;
        for a in n {
            for e in n + 1 {
                let th = 2.0 * PI * a as f32 / n as f32;
                let ph = PI * e as f32 / n as f32 - 0.5 * PI;
                let d = float3 { cos(ph) * cos(th), sin(ph), cos(ph) * sin(th) };
                let p = hub + d * radius;
                let gap = length(physics::closest_point(f.hull, p) - p);
                if gap > 0.0 { outside++; }
                if gap > out_most { out_most = gap; out_dir = d; }
            }
        }
        print("tyre ", i, " hub ", hub, ": surface samples outside the hull ", outside, " of ", n * (n + 1), ", farthest mm ", out_most * 1000.0,
              " towards ", out_dir);
    }
    print("hull box ", hull_box.lower, " .. ", hull_box.upper, " ground at y 0");
    var lo = float3 { INF, INF, INF };
    var hi = float3 { -INF, -INF, -INF };
    let at = physics::transform(s.car.chassis);
    for v in physics::vertices(physics::hull(f.hull)) {
        let w = physics::transform_point(at, v);
        lo = float3 { min(lo.x, w.x), min(lo.y, w.y), min(lo.z, w.z) };
        hi = float3 { max(hi.x, w.x), max(hi.y, w.y), max(hi.z, w.z) };
    }
    print("the shape's hull vertices, placed by the chassis transform, span ", lo, " .. ", hi, " (must equal the hull box above)");
}

fn main() {
    var c = course::Course { .. };
    read_course(c);
    let _, look_err = look::read("content/look.json");
    guard look_err.len == 0 else { abort(look_err); }
    let t = fixtures::shipped_tuning();
    let r = fixtures::the_4x4();
    var cone = -1;
    var crate = -1;
    var heavy = -1;
    for p, i in c.props {
        if cone < 0 && c.materials[p.material].id == "prop_cone" { cone = i; }
        if crate < 0 && p.mass == 25.0 { crate = i; }
        if heavy < 0 && p.mass == 150.0 { heavy = i; }
    }
    print("props: cone ", cone, " crate ", crate, " block ", heavy, " yard friction ", ground_friction(c, "prop_yard"),
          " arena friction ", ground_friction(c, "arena"), " tyre ", r.corners[0].tyre.friction, " chassis ", t.vehicle.chassis_friction);
    check_frames();
    hull_report(t, r);
    var mode: u8[>..] = [];
    let _ = env("S5C", mode);
    if mode == "clearance" { clearance(t, r); }
    if mode == "fixture" { p2_fixture(); }
    if mode == "cone_diag" {
        let half = rig::half_track(r);
        let setup = shipping();
        prop_run("cone 10.0 wheel", t, r, cone, 10.0, half, setup);
        prop_run("cone 30.0 wheel", t, r, cone, 30.0, half, setup);
    }
    if mode == "sensitivity" {
        run_sensitivity(t, r, cone, crate, heavy);
    }
    if mode == "props" || mode == "props-nobullet" || mode == "" {
        if mode != "props-nobullet" { p2_fixture(); }
        let half = rig::half_track(r);
        var setup = shipping();
        setup.bullet = mode != "props-nobullet";
        for v in [10.0 as f32, 20.0, 30.0] {
            prop_run(str("cone ", v, " centre"), t, r, cone, v, 0.0, setup);
            prop_run(str("cone ", v, " wheel"), t, r, cone, v, half, setup);
            prop_run(str("crate ", v, " centre"), t, r, crate, v, 0.0, setup);
            prop_run(str("crate ", v, " wheel"), t, r, crate, v, half, setup);
            prop_run(str("block ", v, " centre"), t, r, heavy, v, 0.0, setup);
            prop_run(str("block ", v, " wheel"), t, r, heavy, v, 0.8, setup);
        }
        if mode == "props-nobullet" {
            prop_run("MUTATION bullet off body-through: cone 80.0 centre", t, r, cone, 80.0, 0.0, setup);
        }
    }
    if mode == "hullmatrix" {
        for k in [Candidate { vertices: 40, scale: 1.0, margin: 0.0 }, Candidate { vertices: 40, scale: 1.03, margin: 0.0 },
                  Candidate { vertices: 40, scale: 1.04, margin: 0.0 }, Candidate { vertices: 40, scale: 1.0, margin: 0.025 },
                  Candidate { vertices: 40, scale: 1.0, margin: 0.035 }, Candidate { vertices: 32, scale: 1.0, margin: 0.035 }] {
            var c2 = course::Course { .. };
            read_course(c2);
            var s2 = sim::create(t, c2, r, fixtures::chassis_boxes(), course::start_named(c2, "s5c_yard"));
            let f = fit(s2.car, t, candidate(k));
            print("CANDIDATE ", k.vertices, " vertices, scale ", k.scale, ", margin ", k.margin, ": corners outside, worst mm ", f.outside * 1000.0);
            sim::destroy(s2);
            matrix(str("CANDIDATE ", k.vertices, "/", k.scale, "/", k.margin, " "), t, r, candidate(k), false);
        }
    }
    if mode == "pairs" || mode == "" {
        let s = shipping();
        matrix("", t, r, s, true);
        var frictionless = shipping();
        frictionless.hull_friction = 0.0;
        pair("VARIANT hull friction 0: side 10 centred", t, r, 10.0, float3 { 0.0, 0.0, 9.0 }, 0.5 * PI, 0.0, frictionless, true);
        var low_hull = shipping();
        low_hull.hull_top = 1.0;
        pair("VARIANT hull cut at 1.0 m: side 8 centred", t, r, 8.0, float3 { 0.0, 0.0, 9.0 }, 0.5 * PI, 0.0, low_hull, true);
        pair("VARIANT hull cut at 1.0 m: side 10 centred", t, r, 10.0, float3 { 0.0, 0.0, 9.0 }, 0.5 * PI, 0.0, low_hull, true);
        var low_grip = r;
        for i in rig::CORNERS { low_grip.corners[i].tyre.friction = 0.4; }
        pair("VARIANT tyre friction 0.4: side 10 centred", t, low_grip, 10.0, float3 { 0.0, 0.0, 9.0 }, 0.5 * PI, 0.0, s, true);
        pair("MUTATION wheels meet hulls and wheels (round 2): glancing 15 vs 15", t, r, 15.0, float3 { 1.9, 0.0, 14.0 }, PI, 15.0, wheels_meet_cars(), false);
        pair("MUTATION wheels meet hulls and wheels (round 2): side 10 at its front axle", t, r, 10.0, float3 { 1.4, 0.0, 9.0 }, 0.5 * PI, 0.0, wheels_meet_cars(), false);
        var no_hull = shipping();
        no_hull.hull = false;
        pair("MUTATION hull off: head-on 10+10", t, r, 10.0, float3 { 0.0, 0.0, 14.0 }, PI, 10.0, no_hull, false);
        var detail = shipping();
        detail.detail_meets_detail = true;
        pair("MUTATION detail meets detail: rear 30 into 5", t, r, 30.0, float3 { 0.0, 0.0, 10.0 }, 0.0, 5.0, detail, false);
        var mesh_default = shipping();
        mesh_default.world_filters = false;
        pair("MUTATION course shapes keep the default category: side 10 centred", t, r, 10.0, float3 { 0.0, 0.0, 9.0 }, 0.5 * PI, 0.0, mesh_default, false);
        pair("TODAY (no hull, no filters, no bullet): rear 30 into 5", t, r, 30.0, float3 { 0.0, 0.0, 10.0 }, 0.0, 5.0, today(), false);
    }
    if mode == "joint" {
        let glance = float3 { 1.9, 0.0, 14.0 };
        pair("JOINT shipping: glancing 15 vs 15", t, r, 15.0, glance, PI, 15.0, shipping(), false);
        var no_ww = shipping();
        no_ww.wheel_mask = WORLD | HULL;
        pair("JOINT wheels do not meet wheels: glancing 15 vs 15", t, r, 15.0, glance, PI, 15.0, no_ww, false);
        var no_wh = shipping();
        no_wh.wheel_mask = WORLD | WHEEL;
        pair("JOINT wheels do not meet hulls: glancing 15 vs 15", t, r, 15.0, glance, PI, 15.0, no_wh, false);
        var world_only = shipping();
        world_only.wheel_mask = WORLD;
        pair("JOINT wheels meet only the world: glancing 15 vs 15", t, r, 15.0, glance, PI, 15.0, world_only, false);
        pair("JOINT wheels meet only the world: side 10 front axle", t, r, 10.0, float3 { 1.4, 0.0, 9.0 }, 0.5 * PI, 0.0, world_only, false);
        pair("JOINT wheels meet only the world: head-on 20+20", t, r, 20.0, float3 { 0.0, 0.0, 14.0 }, PI, 20.0, world_only, false);
        var slick = shipping();
        slick.hull_friction = 0.0;
        pair("JOINT hull friction 0: glancing 15 vs 15", t, r, 15.0, glance, PI, 15.0, slick, false);
    }
    if mode == "roll" {
        pair("side 6 into 0 centred, struck on its left", t, r, 6.0, float3 { 0.0, 0.0, 9.0 }, 0.5 * PI, 0.0, shipping(), true);
        for v in [5.0 as f32, 6.0, 7.0] {
            pair(str("side ", v, " into 0 centred, struck on its right"), t, r, v, float3 { 0.0, 0.0, 9.0 }, -0.5 * PI, 0.0, shipping(), true);
        }
    }
    if mode == "trace" {
        pair("side 10 into 0 at its front axle", t, r, 10.0, float3 { 1.4, 0.0, 9.0 }, 0.5 * PI, 0.0, shipping(), false);
        pair("side 5.0 into 0 centred, struck on its left", t, r, 5.0, float3 { 0.0, 0.0, 9.0 }, 0.5 * PI, 0.0, shipping(), false);
        pair("side 7.0 into 0 centred, struck on its left", t, r, 7.0, float3 { 0.0, 0.0, 9.0 }, 0.5 * PI, 0.0, shipping(), false);
    }
    if mode == "timing" {
        for k in 3 {
            pair(str("TIMING ", k, ": head-on 20+20"), t, r, 20.0, float3 { 0.0, 0.0, 14.0 }, PI, 20.0, shipping(), false);
            pair(str("TIMING ", k, ": glancing 20 into 0 at 20 deg offset 1.2"), t, r, 20.0, float3 { 1.2, 0.0, 9.0 }, 0.35, 0.0, shipping(), false);
            pair(str("TIMING ", k, ": side 10 into 0 centred"), t, r, 10.0, float3 { 0.0, 0.0, 9.0 }, 0.5 * PI, 0.0, shipping(), false);
        }
    }
    if mode == "hulls" {
        for vertices in [40, 48] {
            for scale in [1.0 as f32, 1.02, 1.03] {
                var h = shipping();
                h.hull_vertices = vertices;
                h.hull_scale = scale;
                for v in [5.0 as f32, 7.0, 10.0] {
                    pair(str("HULL ", vertices, "x", scale, ": side ", v, " centred"), t, r, v, float3 { 0.0, 0.0, 9.0 }, 0.5 * PI, 0.0, h, false);
                }
                pair(str("HULL ", vertices, "x", scale, ": head-on 20+20"), t, r, 20.0, float3 { 0.0, 0.0, 14.0 }, PI, 20.0, h, false);
            }
        }
    }
    if mode == "rest" || mode == "" {
        crossing("paved crossing 30 m/s, shipping setup", t, r, shipping());
        crossing("paved crossing 30 m/s, today", t, r, today());
        var mesh_default = shipping();
        mesh_default.world_filters = false;
        crossing("paved crossing 30 m/s, mesh default category", t, r, mesh_default);
        rival_loop("rival loop, 4 loops", t, r, 4, -1);
        rival_loop("rival loop undisturbed", t, r, 60, -1);
        rival_loop("rival loop kicked sideways 6 m/s at loop 10", t, r, 60, 10);
    }
    print("== done ", mode);
}
