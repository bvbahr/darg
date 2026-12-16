// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// A course (course.goose) as physics bodies, and the checks only a physics world can make: that each
// hull's points form a solid with every point a corner, and that every start stands on level ground
// with room for a vehicle. The course builds into any world, so its tests need no simulation.

namespace course_world;

import course;
import frame;
import math;
import paving;
import physics;
import std;
import vec;

// Box3D keeps a hull's corners where they were written, so a point farther than this from every
// corner was dropped: inside the hull, or on one of its faces or edges.
let VERTEX_TOLERANCE: f32 = 0.001;
// A start's written height may differ from the ground's by this much: under a millimetre of f32 and
// solver error on either side, with a margin.
let START_GROUND_TOLERANCE: f32 = 0.002;
// The steepest ground a vehicle is placed on and stays put without a brake.
let MAX_START_SLOPE_DEGREES: f32 = 3.0;
// goose_physics takes at most this many materials for a mesh shape (src/physics_shape.c), and a paved
// region's mesh is given all the course's, so its triangles can name any.
let MAX_MESH_MATERIALS = 255;

// A static or kinematic body's shape gives it no mass, so its density is never used.
let UNWEIGHED: f32 = 1.0;

// Builds the course's elements as static bodies, its targets as kinematic bodies at their first
// pose and its props as dynamic bodies at their authored pose onto `bodies`: one per element in order,
// then the targets, then the props. Each paved region (paving.goose) is
// one body, which all its elements share, named by its first; every other body is named by its
// record's id. A surface's `user_material_id` is its material's index in the course, so a hit says
// what it hit. The error is empty on success.
fn build(world: physics::World, c: const course::Course&, bodies: physics::Body[>..]&) -> u8[] {
    var p = paving::Paving { .. };
    let paved = paving::pave(c, p);
    guard paved.len == 0 else { return paved; }
    var regions: physics::Body[>..] = [];
    for r in p.regions {
        let body, err = region_body(world, c, p, r);
        guard err.len == 0 else { return str("course: a paved region failed to build: ", err); }
        regions.push(body);
    }
    for i in c.elements.len {
        let e = c.elements[i];
        guard p.region_of[i] == paving::NONE else {
            bodies.push(regions[p.region_of[i]]);
            continue;
        };
        let body, err = body_of(world, c, e.id, e.shape, e.transform, physics::STATIC, e.material,
                                  UNWEIGHED);
        guard err.len == 0 else { return refusal(c, e.origin, err); }
        bodies.push(body);
    }
    for t in c.targets {
        let body, err = body_of(world, c, t.id, t.shape, course::start_pose(t), physics::KINEMATIC,
                                  t.material, UNWEIGHED);
        guard err.len == 0 else { return refusal(c, t.origin, err); }
        bodies.push(body);
    }
    for p in c.props {
        let density, density_err = prop_density(c, p);
        guard density_err.len == 0 else { return refusal(c, p.origin, density_err); }
        let body, err = body_of(world, c, p.id, p.shape, p.transform, physics::DYNAMIC, p.material, density);
        guard err.len == 0 else { return refusal(c, p.origin, err); }
        bodies.push(body);
    }
    return "";
}

// The density that gives a prop its mass: the one it states, or its mass over the volume of its hull.
fn prop_density(c: const course::Course&, p: course::Prop) -> f32, u8[] {
    guard p.mass > 0.0 else { return p.density, ""; }
    let hull = physics::create_hull(course::points(c, p.shape));
    guard physics::is_valid(hull) else { return 0.0, physics::error(); }
    defer physics::destroy(hull);
    return p.mass / physics::compute_mass(hull, 1.0).mass, "";
}

// Builds the course into a world of its own and checks what only physics can tell. The error is
// empty on success.
fn check(c: const course::Course&) -> u8[] {
    let world = physics::create_world(physics::WorldDef {});
    defer physics::destroy(world);
    var bodies: physics::Body[>..] = [];
    let built = build(world, c, bodies);
    guard built.len == 0 else { return built; }
    for i in c.elements.len {
        let e = c.elements[i];
        let err = check_corners(c, e.shape, bodies[i]);
        guard err.len == 0 else { return str("course: ", course::place(c, e.origin), ".", err); }
    }
    for i in c.targets.len {
        let t = c.targets[i];
        let err = check_corners(c, t.shape, bodies[c.elements.len + i]);
        guard err.len == 0 else { return str("course: ", course::place(c, t.origin), ".", err); }
    }
    for i in c.props.len {
        let p = c.props[i];
        let err = check_corners(c, p.shape, bodies[c.elements.len + c.targets.len + i]);
        guard err.len == 0 else { return str("course: ", course::place(c, p.origin), ".", err); }
    }
    for s in c.starts {
        let err = check_start(world, c, s);
        guard err.len == 0 else { return str("course: ", course::place(c, s.origin), ": ", err); }
    }
    return "";
}

fn refusal(c: const course::Course&, origin: course::Origin, err: const u8[:]) -> u8[] {
    return str("course: ", course::place(c, origin), ".shape points do not form a solid hull: ", err);
}

// A body of one hull shape. Only a dynamic body weighs anything, by `density`.
fn body_of(world: physics::World, c: const course::Course&, id: const u8[:], shape: course::Shape,
           pose: physics::Transform, body_type: i32, material: i64, density: f32) -> physics::Body, u8[] {
    let hull = physics::create_hull(course::points(c, shape));
    guard physics::is_valid(hull) else { return physics::Body { 0 }, physics::error(); }
    defer physics::destroy(hull);
    let body = physics::create_body(world, physics::BodyDef { body_type: body_type, position: pose.p,
                                                              rotation: pose.q, .. });
    physics::set_name(body, id);
    physics::create_hull_shape(body, physics::ShapeDef { material: surface(c, material), density: density, .. },
                             hull);
    return body, "";
}

// Region `r` as one static mesh in the world's frame, each triangle of its own material.
fn region_body(world: physics::World, c: const course::Course&, p: const paving::Paving&,
               r: paving::Region) -> physics::Body, u8[] {
    var indices:   i32[>..] = [];
    var materials: u8[>..]  = [];
    for t in r.first_triangle..r.first_triangle + r.triangle_count {
        let triangle = p.triangles[t];
        indices.append([triangle.x, triangle.y, triangle.z]);
        materials.push(p.materials[t] as u8);
    }
    let mesh = physics::create_mesh(paving::region_vertices(p, r), indices, materials,
                                    physics::MeshDef { identify_edges: true, .. });
    guard physics::is_valid(mesh) else { return physics::Body { 0 }, physics::error(); }
    // The shape keeps the mesh's data until it is destroyed; the handle is not needed after.
    defer physics::destroy(mesh);
    var surfaces: physics::SurfaceMaterial[>..] = [];
    for m in c.materials.len { surfaces.push(surface(c, m)); }
    let body = physics::create_body(world, physics::BodyDef { body_type: physics::STATIC, .. });
    physics::set_name(body, c.elements[p.members[r.first_member]].id);
    let shape = physics::create_mesh_shape(body, physics::ShapeDef {}, mesh, float3_1, surfaces);
    guard physics::is_valid(shape) else { return body, physics::error(); }
    return body, "";
}

// The course's material `material` as Box3D's, its `user_material_id` the index.
fn surface(c: const course::Course&, material: i64) -> physics::SurfaceMaterial {
    let m = c.materials[material];
    return physics::SurfaceMaterial { friction: m.friction, restitution: m.restitution,
                                      rolling_resistance: m.rolling_resistance, user_material_id: material as u64, .. };
}

// Every point written for a hull is one of the corners Box3D kept. Boxes and profiles are corners by
// construction.
fn check_corners(c: const course::Course&, shape: course::Shape, body: physics::Body) -> u8[] {
    guard shape.kind == course::Kind.Hull else { return ""; }
    let hull = physics::hull(physics::shapes(body)[0]);
    defer physics::destroy(hull);
    let corners = physics::vertices(hull);
    let points = course::points(c, shape);
    for i in points.len {
        var nearest = length(corners[0] - points[i]);
        for corner in corners { nearest = min(nearest, length(corner - points[i])); }
        guard nearest <= VERTEX_TOLERANCE else {
            return str("shape.points[", i, "] is not a vertex of the hull (interior or coplanar)");
        }
    }
    return "";
}

// A start stands on the topmost static surface under it, at its written height, on ground near
// level, with the vehicle envelope clear of every element.
fn check_start(world: physics::World, c: const course::Course&, s: course::Start) -> u8[] {
    let p = s.position;
    let ground = surface_below(world, p);
    guard ground.hit else { return str("start \"", s.id, "\": no ground below (", p.x, ", ", p.z, ")"); }
    guard abs(ground.point.y - p.y) <= START_GROUND_TOLERANCE else {
        return str("start \"", s.id, "\": ground at (", p.x, ", ", p.z, ") is ", ground.point.y, " m, not y ", p.y);
    }
    let slope = degrees(acos(clamp(dot(ground.normal, frame::UP), -1.0, 1.0)));
    guard slope <= MAX_START_SLOPE_DEGREES else {
        return str("start \"", s.id, "\": the ground there slopes ", slope, " degrees");
    }
    let q = course::rotation(s);
    let low = c.envelope.min;
    let high = c.envelope.max;
    var corners: float3[8] = [float3_0; 8];
    for i in 8 {
        corners[i] = physics::rotate(q, float3 { if i & 1 != 0 { high.x } else { low.x },
                                                 if i & 2 != 0 { high.y } else { low.y },
                                                 if i & 4 != 0 { high.z } else { low.z } });
    }
    for shape in physics::overlap_shape(world, p, corners, 0.0, physics::QueryFilter {}) {
        let body = physics::body(shape);
        if physics::body_type(body) == physics::STATIC {
            return str("start \"", s.id, "\": the vehicle envelope overlaps element \"", physics::name(body), "\"");
        }
    }
    return "";
}

// The topmost static surface straight below or above `p`: hit false where there is none.
fn surface_below(world: physics::World, p: float3) -> physics::RayHit {
    let top = float3 { p.x, course::MAX_EXTENT, p.z };
    for hit in physics::cast_ray(world, top, frame::UP * (-2.0 * course::MAX_EXTENT), physics::QueryFilter {}) {
        if physics::body_type(physics::body(hit.shape)) == physics::STATIC { return hit; }
    }
    return default<physics::RayHit>();
}
