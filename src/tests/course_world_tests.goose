// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// A course built into a physics world, held to the rules every course keeps: its bodies are its
// records, it draws what collides, a ray finds one surface at every spot, and a box dropped anywhere
// rests or slides as the slope and the grip say. They run over every element with no per-element code,
// so they run on the shipped course as well as the fixtures: a new element is checked by adding it.
// Grip is measured on the lanes fixture, and seams on it, built to have every kind of seam the course
// has, and on the shipped course's own.

namespace course_world_tests;

import course;
import course_load;
import course_world;
import frame;
import math;
import mesh;
import paving;
import physics;
import sim;
import std;
import tests.fixtures;
import tests.harness;
import tuning;
import vec;

let SHIPPED_PATH = "content/course/course.json";

// The drawing mesh's corners are the hull's own, moved by one transform: only f32 rounding apart.
let SAME_POINT: f32 = 0.0001;
// A drawn triangle is probed by a ray from this far off its face to as far behind it, and the face hit
// must turn within f32 rounding of the drawn one.
let PROBE:       f32 = 0.1;
let SAME_NORMAL: f32 = 0.9999;

// The census casts a ray every metre, off by a fraction no layout is written on, so no ray runs down
// the seam between two slabs.
let CENSUS_STEP:   f32 = 1.0;
let CENSUS_OFFSET: f32 = 0.37;
// Two surfaces closer than this in height, of different materials, leave which one a wheel is on to
// the solver.
let COPLANAR: f32 = 0.001;

// The dropped cube: 0.4 m, light, and as grippy as a tyre.
let CUBE_HALF:     f32 = 0.2;
let CUBE_DENSITY:  f32 = 200.0;
let CUBE_FRICTION: f32 = 1.0;
let DROP_HEIGHT:   f32 = 0.5;
let DROP_SECONDS = 4;
// Cubes this close could meet; a point nearer an earlier cube is skipped.
let CUBE_SPACING: f32 = 1.0;
// An element's top is sampled on a grid this many points across each way, besides its centre.
let SAMPLES_ACROSS = 4;
// The grid's outer samples are an eighth of the face in from its edges, 25 mm on the thinnest element
// (0.2 m); a sample on an edge is not on the face.
let EDGE_CLEARANCE: f32 = 0.01;
// At rest: slower than this, or asleep.
let REST_SPEED: f32 = 0.01;
// Box3D's 5 mm linear slop, with a margin.
let REST_TOLERANCE: f32 = 0.008;
// A corner of the cube's footprint is on the same face as its centre within this.
let FOOTPRINT_TOLERANCE: f32 = 0.002;
let FLAT_DEGREES:        f32 = 1.0;
// Where a cube's static friction gives out is a solver detail; the band between is not asserted.
let HOLDS_SHARE:    f32 = 0.8;
let SLIDES_SHARE:   f32 = 1.25;
let SLIDE_DISTANCE: f32 = 1.0;

// A wheel of the largest vehicle's size at road speed must not jump at a seam.
let WHEEL_RADIUS:   f32 = 0.375;
let WHEEL_SPEED:    f32 = 14.0;
let SEAM_TOLERANCE: f32 = 0.003;
// The wheel settles this far before its height is taken as the one to keep.
let SEAM_SETTLE: f32 = 1.0;
// A tenth of a millimetre: a thirtieth of the bound it serves.
let CLEARANCE_RESOLUTION: f32 = 0.0001;

// The friction check's slide and the share its stopping distance may miss v^2 / (2 mu g) by.
let SLIDE_SPEED: f32 = 8.0;
let STOP_SHARE:  f32 = 0.1;
let STOP_SECONDS = 20;

fn run() {
    let t = fixtures::read_tuning();
    var ground = course::Course { .. };
    harness::check("the fixture course loads", fixtures::read_course(ground).len == 0);
    var lanes = course::Course { .. };
    let lanes_err = fixtures::read_lanes(lanes);
    harness::check(str("the lanes fixture loads ", lanes_err), lanes_err.len == 0);
    var shipped = course::Course { .. };
    harness::check("the shipped course loads", course_load::read(SHIPPED_PATH, shipped).len == 0);

    holds_its_rules("the fixture course", t, ground);
    holds_its_rules("the lanes fixture", t, lanes);
    holds_its_rules("the shipped course", t, shipped);
    var turned = course::Course { .. };
    harness::check("the turned fixture loads", course_load::read(fixtures::TURNED_PATH, turned).len == 0);
    holds_its_rules("the turned fixture", t, turned);
    seams_are_level(t, lanes);
    var ramps = course::Course { .. };
    harness::check("the ramps fixture loads", course_load::read(fixtures::RAMPS_PATH, ramps).len == 0);
    corner_rise_is_level(t, ramps);
    shipped_seams_are_level(t, shipped);
    grip_stops_a_slide(t, lanes);
}

fn holds_its_rules(name: const u8[:], t: tuning::Tuning, c: const course::Course&) {
    let world = physics::create_world(sim::world_def(t));
    defer physics::destroy(world);
    var bodies: physics::Body[>..] = [];
    let err = course_world::build(world, c, bodies);
    harness::check(str(name, " builds ", err), err.len == 0);
    var p = paving::Paving { .. };
    paving::pave(c, p);
    bodies_are_its_records(name, c, p, bodies);
    draws_what_collides(name, world, c, p, bodies);
    one_surface_everywhere(name, world, c, bodies);
    dropped_cubes_obey_slope_and_grip(name, t, world, c, bodies);
}

// One body per element, target and prop, each named by its record's id; a paved region's elements
// share one, named by its first.
fn bodies_are_its_records(name: const u8[:], c: const course::Course&, p: const paving::Paving&,
                          bodies: const physics::Body[:]) {
    harness::check(str(name, " has one body per element, target and prop"),
                   bodies.len == c.elements.len + c.targets.len + c.props.len);
    var named = true;
    for i in c.elements.len {
        var first = i;
        if p.region_of[i] != paving::NONE { first = p.members[p.regions[p.region_of[i]].first_member]; }
        named = named && physics::name(bodies[i]) == c.elements[first].id && bodies[i] == bodies[first];
    }
    for i in c.targets.len { named = named && physics::name(bodies[c.elements.len + i]) == c.targets[i].id; }
    for i in c.props.len {
        named = named && physics::name(bodies[c.elements.len + c.targets.len + i]) == c.props[i].id;
    }
    harness::check(str(name, "'s bodies are named by their records' ids, a paved region's by its first"), named);
}

// Every hull is drawn with its own corners, and every drawn triangle of a paved region is where its
// mesh collides, facing the same way, of the material drawn.
fn draws_what_collides(name: const u8[:], world: physics::World, c: const course::Course&, p: const paving::Paving&,
                       bodies: const physics::Body[:]) {
    var failed: u8[>..] = [];
    for i in bodies.len {
        if i < c.elements.len && p.region_of[i] != paving::NONE { continue; }
        let body = bodies[i];
        var drawn: mesh::Vertex[>..] = [];
        mesh::append_body(drawn, body);
        let hull = physics::hull(physics::shapes(body)[0]);
        defer physics::destroy(hull);
        var corners: float3[>..] = [];
        for corner in physics::vertices(hull) { corners.push(physics::transform_point(physics::transform(body), corner)); }
        var same = true;
        for v in drawn { same = same && nearest(corners, v.pos) <= SAME_POINT; }
        for corner in corners {
            var near = false;
            for v in drawn { near = near || length(v.pos - corner) <= SAME_POINT; }
            same = same && near;
        }
        if !same && failed.len == 0 { failed.append(physics::name(body)); }
    }
    harness::check(str(name, " draws each hull with its corners ", failed), failed.len == 0);

    var triangles = 0;
    var astray: u8[>..] = [];
    for m in c.materials.len {
        var drawn: mesh::Vertex[>..] = [];
        mesh::append_paving(drawn, p, m);
        for k in drawn.len / 3 {
            let corner = drawn[3 * k];
            let centre = (drawn[3 * k].pos + drawn[3 * k + 1].pos + drawn[3 * k + 2].pos) / 3.0;
            var found = false;
            for hit in physics::cast_ray(world, centre + corner.normal * PROBE, corner.normal * (-2.0 * PROBE),
                                         physics::QueryFilter {}) {
                found = found || physics::shape_type(hit.shape) == physics::SHAPE_MESH
                                 && length(hit.point - centre) <= SAME_POINT
                                 && dot(hit.normal, corner.normal) >= SAME_NORMAL && hit.material_id == m as u64;
            }
            if !found && astray.len == 0 {
                astray.append(str(c.materials[m].id, " triangle at (", centre.x, ", ", centre.y, ", ", centre.z, ")"));
            }
            triangles++;
        }
    }
    harness::check(str(name, " draws its ", p.regions.len, " paved regions' ", triangles,
                       " triangles where they collide, of their materials ", astray),
                   astray.len == 0 && triangles == p.triangles.len && (triangles > 0) == (p.regions.len > 0));
}

fn nearest(points: const float3[:], p: float3) -> f32 {
    var best = length(points[0] - p);
    for q in points { best = min(best, length(q - p)); }
    return best;
}

// Over the elements' extent, every ray finds ground, and its top two surfaces are apart in height
// or of one material.
fn one_surface_everywhere(name: const u8[:], world: physics::World, c: const course::Course&,
                          bodies: const physics::Body[:]) {
    var low = physics::aabb(physics::shapes(bodies[0])[0]).lower;
    var high = physics::aabb(physics::shapes(bodies[0])[0]).upper;
    for i in c.elements.len {
        let box = physics::aabb(physics::shapes(bodies[i])[0]);
        low = float3 { min(low.x, box.lower.x), min(low.y, box.lower.y), min(low.z, box.lower.z) };
        high = float3 { max(high.x, box.upper.x), max(high.y, box.upper.y), max(high.z, box.upper.z) };
    }
    var rays = 0;
    var hole:      u8[>..] = [];
    var ambiguous: u8[>..] = [];
    var x = low.x + CENSUS_OFFSET;
    while x < high.x {
        var z = low.z + CENSUS_OFFSET;
        while z < high.z {
            let top, under = top_two(world, x, z);
            if !top.hit && hole.len == 0 { hole.append(str("(", x, ", ", z, ")")); }
            if top.hit && under.hit && top.point.y - under.point.y < COPLANAR
               && top.material_id != under.material_id && ambiguous.len == 0 {
                ambiguous.append(str(physics::name(physics::body(top.shape)), " and ",
                                     physics::name(physics::body(under.shape)), " at (", x, ", ", z, ")"));
            }
            rays++;
            z += CENSUS_STEP;
        }
        x += CENSUS_STEP;
    }
    harness::check(str(name, ": ground under all ", rays, " census points ", hole), hole.len == 0);
    harness::check(str(name, ": no two materials share a height ", ambiguous), ambiguous.len == 0);
}

// The topmost static surface straight down at (x, z), and the one under it; hit false where none.
fn top_two(world: physics::World, x: f32, z: f32) -> physics::RayHit, physics::RayHit {
    var top = default<physics::RayHit>();
    var under = default<physics::RayHit>();
    let origin = float3 { x, course::MAX_EXTENT, z };
    for hit in physics::cast_ray(world, origin, frame::UP * (-2.0 * course::MAX_EXTENT), physics::QueryFilter {}) {
        guard physics::body_type(physics::body(hit.shape)) == physics::STATIC else { continue; }
        if !top.hit || hit.point.y > top.point.y {
            under = top;
            top = hit;
        } else if !under.hit || hit.point.y > under.point.y {
            under = hit;
        }
    }
    return top, under;
}

fn top_at(world: physics::World, p: float3) -> physics::RayHit {
    let top, _ = top_two(world, p.x, p.z);
    return top;
}

// A cube dropped on an element, and what it did.
struct Drop {
    element: i64,
    hit:     physics::RayHit,
    // The whole footprint stands on the face: the cube can rest there. Otherwise only tunnelling is
    // checked, as a cube on a ridge or a kerb's edge may fall either way.
    fits:      bool,
    cube:      physics::Body,
    tunnelled: bool,
}

fn dropped_cubes_obey_slope_and_grip(name: const u8[:], t: tuning::Tuning, world: physics::World,
                                     c: const course::Course&, bodies: const physics::Body[:]) {
    var drops:  Drop[>..] = [];
    var failed: u8[>..]   = [];
    for i in c.elements.len {
        guard place_drops(world, c, bodies, i, drops, failed) else {
            failed.append(str("; element \"", c.elements[i].id, "\" is entirely covered"));
            continue;
        };
    }
    for i in drops.len { drops[i].cube = drop_cube(world, drops[i].hit); }

    for _ in DROP_SECONDS * t.step_hz {
        physics::step(world, 1.0 / t.step_hz, sim::SUB_STEPS);
        for i in drops.len {
            let centre = physics::position(drops[i].cube);
            let ground = top_at(world, centre);
            if ground.hit && ground.point.y > centre.y { drops[i].tunnelled = true; }
        }
    }

    var fitted = 0;
    for d in drops {
        let err = judge(c, d);
        if err.len > 0 { failed.append(str("; element \"", c.elements[d.element].id, "\": ", err)); }
        if d.fits { fitted++; }
    }
    harness::check(str(name, ": ", drops.len, " dropped cubes (", fitted, " on faces they fit) rest or slide as slope and grip say ",
                       failed), failed.len == 0);
}

// A drop on every exposed sample of the element's top that keeps clear of the drops before it. The
// samples are the centre of its extent seen from above and a 4 by 4 grid at the eighths, so each
// face of a hill (toe slope, crest, far slope) is sampled off its edges. False when nothing of it is
// exposed. An exposed sample of a box off its upper face is appended to `failed`.
fn place_drops(world: physics::World, c: const course::Course&, bodies: const physics::Body[:], i: i64,
               drops: Drop[>..]&, failed: u8[>..]&) -> bool {
    let e = c.elements[i];
    let points = course::points(c, e.shape);
    var low = points[0];
    var high = points[0];
    for p in points {
        low = float3 { min(low.x, p.x), min(low.y, p.y), min(low.z, p.z) };
        high = float3 { max(high.x, p.x), max(high.y, p.y), max(high.z, p.z) };
    }
    var samples: float2[>..] = [float2 { 0.5, 0.5 }];
    for u in SAMPLES_ACROSS {
        for v in SAMPLES_ACROSS {
            samples.push(float2 { (2 * u + 1) as f32 / (2 * SAMPLES_ACROSS),
                                  (2 * v + 1) as f32 / (2 * SAMPLES_ACROSS) });
        }
    }
    // A box's top is its upper face in the world (paving's rule), however it is turned; a hull's and a
    // profile's are written upright.
    let face = paving::upper_face(e.transform, points);
    var exposed = false;
    for s in samples {
        let box = e.shape.kind == course::Kind.Box;
        let at = if box {
            lerp(lerp(face[0], face[1], s.y), lerp(face[3], face[2], s.y), s.x)
        } else {
            physics::transform_point(e.transform, float3 { lerp(low.x, high.x, s.x), high.y, lerp(low.z, high.z, s.y) })
        };
        let hit = top_at(world, at);
        guard hit.hit && physics::body(hit.shape) == bodies[i] else { continue; }
        exposed = true;
        guard !box || within(face, hit.point) else {
            failed.append(str("; element \"", e.id, "\" is sampled off its upper face at (", hit.point.x, ", ",
                              hit.point.z, ")"));
            continue;
        }
        var clear = true;
        for d in drops { clear = clear && length(d.hit.point - hit.point) >= CUBE_SPACING; }
        guard clear else { continue; }
        drops.push(Drop { element: i, hit: hit, fits: fits(world, bodies[i], hit), cube: physics::Body { 0 },
                          tunnelled: false });
    }
    return exposed;
}

// `p` is inside the face seen from above, clear of its edges.
fn within(face: float3[4], p: float3) -> bool {
    for k in 4 {
        let edge = face[(k + 1) % 4] - face[k];
        let to = p - face[k];
        let inside = (edge.z * to.x - edge.x * to.z) / length(float3 { edge.x, 0.0, edge.z });
        guard inside > EDGE_CLEARANCE else { return false; }
    }
    return true;
}

// The cube's footprint, laid on the face at `hit`, stands on that face at every corner.
fn fits(world: physics::World, body: physics::Body, hit: physics::RayHit) -> bool {
    let q = tilt(hit.normal);
    for corner in 4 {
        let offset = float3 { if corner & 1 != 0 { CUBE_HALF } else { -CUBE_HALF }, 0.0,
                              if corner & 2 != 0 { CUBE_HALF } else { -CUBE_HALF } };
        let under = top_at(world, hit.point + physics::rotate(q, offset));
        guard under.hit && physics::body(under.shape) == body
              && abs(dot(under.point - hit.point, hit.normal)) <= FOOTPRINT_TOLERANCE else { return false; }
    }
    return true;
}

// The least turn that takes up to `normal`.
fn tilt(normal: float3) -> physics::Quat {
    let axis = cross(frame::UP, normal);
    guard length(axis) > 0.000001 else { return physics::quat_identity; }
    return physics::quat_axis_angle(normalize(axis), acos(clamp(dot(frame::UP, normal), -1.0, 1.0)));
}

// A cube laid parallel to the face, its base DROP_HEIGHT above it.
fn drop_cube(world: physics::World, hit: physics::RayHit) -> physics::Body {
    let q = tilt(hit.normal);
    let cube = physics::create_body(world, physics::BodyDef {
        body_type: physics::DYNAMIC,
        position:  hit.point + hit.normal * CUBE_HALF + frame::UP * DROP_HEIGHT,
        rotation:  q,
        ..
    });
    physics::create_box_shape(cube, physics::ShapeDef {
        density:  CUBE_DENSITY,
        material: physics::SurfaceMaterial { friction: CUBE_FRICTION, .. },
        ..
    }, float3 { CUBE_HALF, CUBE_HALF, CUBE_HALF });
    return cube;
}

// The grip between the cube and a surface under the world's mixing rule, MIX_MULTIPLY (sim::world_def):
// the one expression to change if the rule does.
fn grip(surface: f32) -> f32 {
    return surface * CUBE_FRICTION;
}

// Empty if the cube did as its face says.
fn judge(c: const course::Course&, d: Drop) -> u8[] {
    let centre = physics::position(d.cube);
    guard !d.tunnelled else { return "the cube passed below the surface"; }
    guard d.fits else { return ""; }
    let slope = acos(clamp(d.hit.normal.y, -1.0, 1.0));
    let mu = grip(c.materials[c.elements[d.element].material].friction);
    let at_rest = !physics::is_awake(d.cube) || length(physics::linear_velocity(d.cube)) < REST_SPEED;
    let height = dot(centre - d.hit.point, d.hit.normal);
    let resting = at_rest && abs(height - CUBE_HALF) <= REST_TOLERANCE;
    if degrees(slope) < FLAT_DEGREES || tan(slope) < HOLDS_SHARE * mu {
        guard resting else {
            return str("the cube did not come to rest on it: ", height, " m above the face at ",
                       length(physics::linear_velocity(d.cube)), " m/s");
        }
    } else if tan(slope) > SLIDES_SHARE * mu {
        let start = d.hit.point + d.hit.normal * CUBE_HALF;
        guard length(centre - start) >= SLIDE_DISTANCE else {
            return str("the cube held on a slope of ", degrees(slope), " degrees with grip ", mu);
        }
    }
    return "";
}

// A wheel rolled across each kind of seam the lanes fixture has keeps its height over the surface.
fn seams_are_level(t: tuning::Tuning, c: const course::Course&) {
    let world = physics::create_world(sim::world_def(t));
    defer physics::destroy(world);
    var bodies: physics::Body[>..] = [];
    course_world::build(world, c, bodies);
    roll(t, world, "from the run-up onto a lane of its own material", float3 { 8.0, 0.0, -4.0 }, frame::FORWARD, 6.0);
    roll(t, world, "from the run-up onto the ice lane", float3 { -4.0, 0.0, -4.0 }, frame::FORWARD, 6.0);
    roll(t, world, "across the four lanes", float3 { 9.5, 0.0, 20.0 }, frame::RIGHT, 13.0);
    // The kicker has an approach slab of its own, as the course's jumps do: Box3D rests a wheel on a
    // mesh one slop higher than on a hull, so a paved region's edge dropped onto a hull's toe by 5 mm.
    roll(t, world, "from the kicker's approach onto its toe", float3 { 15.0, 0.0, 36.0 }, frame::FORWARD, 6.0);
    // The other kicker's toe is at the end of a lane, which paving joins into the lane's mesh.
    roll(t, world, "from a lane's end onto a kicker's toe", float3 { 8.0, 0.0, 36.0 }, frame::FORWARD, 6.0);
}

// A rise nearly as wide as its slab, at the region's corner, is as level a seam as a narrower one.
fn corner_rise_is_level(t: tuning::Tuning, c: const course::Course&) {
    let world = physics::create_world(sim::world_def(t));
    defer physics::destroy(world);
    var bodies: physics::Body[>..] = [];
    course_world::build(world, c, bodies);
    roll(t, world, "from a slab onto a rise nearly as wide as it", float3 { 2.0, 0.0, 6.0 }, frame::FORWARD, 6.0);
}

// The same over the shipped course's own seams: the straight, the skid pad's tiles, the rollover
// lane's ice and the jumps' toes.
fn shipped_seams_are_level(t: tuning::Tuning, c: const course::Course&) {
    let world = physics::create_world(sim::world_def(t));
    defer physics::destroy(world);
    var bodies: physics::Body[>..] = [];
    course_world::build(world, c, bodies);
    roll(t, world, "the course from the run-up onto the dry lane", float3 { -9.0, 0.0, -3.0 }, frame::FORWARD, 6.0);
    roll(t, world, "the course from the run-up onto the ice lane", float3 { 9.0, 0.0, -3.0 }, frame::FORWARD, 6.0);
    roll(t, world, "the course across its four lanes", float3 { 10.5, 0.0, 100.0 }, frame::RIGHT, 19.0);
    roll(t, world, "the course from the lanes into the gravel trap", float3 { -3.0, 0.0, 197.0 }, frame::FORWARD, 6.0);
    roll(t, world, "the skid pad from its east strip over the ice patch, the middle and the wet stripe",
         float3 { 218.0, 0.0, 0.0 }, frame::RIGHT, 52.0);
    roll(t, world, "the skid pad from its wet stripe onto its west tile", float3 { 153.0, 0.0, 0.0 }, frame::RIGHT, 6.0);
    roll(t, world, "the skid pad over its south tile, the ice patch and its north tile", float3 { 202.0, 0.0, -15.0 },
         frame::FORWARD, 30.0);
    roll(t, world, "the rollover lane over its ice into its run-out", float3 { -60.0, 0.0, 157.0 }, frame::FORWARD, 66.0);
    roll(t, world, "the course onto J1's kicker", float3 { 40.0, 0.0, -8.5 }, frame::FORWARD, 6.0);
    roll(t, world, "the course onto J2's kicker", float3 { 64.0, 0.0, -8.5 }, frame::FORWARD, 6.0);
}

// Rolls a wheel `distance` metres from `from` along `direction`, and holds its clearance over the
// nearest surface to the clearance it settled to.
fn roll(t: tuning::Tuning, world: physics::World, name: const u8[:], from: float3, direction: float3, distance: f32) {
    let ground = top_at(world, from);
    let start = float3 { from.x, ground.point.y + WHEEL_RADIUS, from.z };
    let wheel = physics::create_body(world, physics::BodyDef {
        body_type:        physics::DYNAMIC,
        position:         start,
        linear_velocity:  direction * WHEEL_SPEED,
        angular_velocity: cross(frame::UP, direction) * (WHEEL_SPEED / WHEEL_RADIUS),
        ..
    });
    physics::create_sphere_shape(wheel, physics::ShapeDef { material: physics::SurfaceMaterial { friction: CUBE_FRICTION, .. }, .. },
                                 physics::Sphere { center: float3_0, radius: WHEEL_RADIUS });
    defer physics::destroy(wheel);
    var settled = false;
    var kept:      f32 = 0.0;
    var worst:     f32 = 0.0;
    var travelled: f32 = 0.0;
    var steps = 0;
    let most = (2.0 * distance / WHEEL_SPEED * t.step_hz) as i64;
    while travelled < distance && steps < most {
        physics::step(world, 1.0 / t.step_hz, sim::SUB_STEPS);
        let centre = physics::position(wheel);
        travelled = dot(centre - start, direction);
        let gap = clearance(world, centre);
        if !settled && travelled >= SEAM_SETTLE {
            settled = true;
            kept = gap;
        }
        if settled { worst = max(worst, abs(gap - kept)); }
        steps++;
    }
    harness::check(str("a wheel at road speed rolls ", name, " within ", worst, " m of its height"),
                   travelled >= distance && worst <= SEAM_TOLERANCE);
}

// How far `p` is from the nearest static surface: the radius, to CLEARANCE_RESOLUTION, of the largest
// ball there that overlaps none. Box3D's closest point serves convex shapes only, and a paved region
// is a mesh.
fn clearance(world: physics::World, p: float3) -> f32 {
    var clear:   f32 = 0.0;
    var touches: f32 = 2.0 * WHEEL_RADIUS;
    while touches - clear > CLEARANCE_RESOLUTION {
        let radius = (clear + touches) / 2.0;
        var hit = false;
        for shape in physics::overlap_shape(world, p, [float3_0], radius, physics::QueryFilter {}) {
            hit = hit || physics::body_type(physics::body(shape)) == physics::STATIC;
        }
        if hit { touches = radius; } else { clear = radius; }
    }
    return clear;
}

// A cube slid along each grip lane and the dirt stops in v^2 / (2 mu g).
fn grip_stops_a_slide(t: tuning::Tuning, c: const course::Course&) {
    let world = physics::create_world(sim::world_def(t));
    defer physics::destroy(world);
    var bodies: physics::Body[>..] = [];
    course_world::build(world, c, bodies);
    let spots = [float3 { 8.0, 0.0, 2.0 }, float3 { 4.0, 0.0, 2.0 }, float3 { 0.0, 0.0, 2.0 },
                 float3 { -4.0, 0.0, 2.0 }, float3 { -15.0, 0.0, 2.0 }];
    var cubes:    physics::Body[>..]   = [];
    var surfaces: physics::RayHit[>..] = [];
    for spot in spots {
        let ground = top_at(world, spot);
        let cube = physics::create_body(world, physics::BodyDef {
            body_type:       physics::DYNAMIC,
            position:        ground.point + frame::UP * CUBE_HALF,
            linear_velocity: frame::FORWARD * SLIDE_SPEED,
            // Sliding, not tumbling: the grip is what is measured.
            motion_locks: physics::MotionLocks { angular_x: true, angular_y: true, angular_z: true, .. },
            ..
        });
        physics::create_box_shape(cube, physics::ShapeDef {
            density:  CUBE_DENSITY,
            material: physics::SurfaceMaterial { friction: CUBE_FRICTION, .. },
            ..
        }, float3 { CUBE_HALF, CUBE_HALF, CUBE_HALF });
        cubes.push(cube);
        surfaces.push(ground);
    }
    for _ in STOP_SECONDS * t.step_hz { physics::step(world, 1.0 / t.step_hz, sim::SUB_STEPS); }
    let g = length(t.gravity);
    for i in cubes.len {
        let material = c.materials[surfaces[i].material_id as i64];
        let mu = grip(material.friction);
        let expected = SLIDE_SPEED * SLIDE_SPEED / (2.0 * mu * g);
        let stopped = length(physics::linear_velocity(cubes[i])) < REST_SPEED;
        let d = physics::position(cubes[i]).z - spots[i].z;
        harness::check(str("a cube slid at ", SLIDE_SPEED, " m/s on ", material.id, " (grip ", mu, ") stops in ", d,
                           " m, against ", expected, " m"),
                       stopped && abs(d - expected) <= STOP_SHARE * expected);
    }
}
