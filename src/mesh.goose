// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The triangles that draw a physics hull or a paved region: the same corners a body collides with,
// flat shaded. Plain data with no GPU behind it, so a test can hold what is drawn against what
// collides; render.goose uploads it.

namespace mesh;

import paving;
import physics;
import vec;

// One corner of one flat-shaded triangle.
struct Vertex { pos: float3, normal: float3 }

// Appends the hull's faces, placed by `pose`, to `out`: three corners a triangle, wound
// counterclockwise seen from outside. A convex hull holds its own centre, so a face whose normal
// points towards the centre is wound the wrong way and is turned round.
fn append_hull(out: Vertex[>..]&, hull: physics::Hull, pose: physics::Transform) {
    let corners = physics::vertices(hull);
    var centre = float3_0;
    for c in corners { centre += c; }
    centre /= corners.len as f32;

    for t in physics::triangles(hull) {
        let a = corners[t.x];
        var b = corners[t.y];
        var c = corners[t.z];
        var normal = normalize(cross(b - a, c - a));
        if dot(normal, a - centre) < 0.0 {
            let swap = b;
            b = c;
            c = swap;
            normal = -normal;
        }
        let n = physics::rotate(pose.q, normal);
        out.append([Vertex { pos: physics::transform_point(pose, a), normal: n },
                    Vertex { pos: physics::transform_point(pose, b), normal: n },
                    Vertex { pos: physics::transform_point(pose, c), normal: n }]);
    }
}

// The triangles of the hull a body's first shape is made of, placed where the body is.
fn append_body(out: Vertex[>..]&, body: physics::Body) {
    let hull = physics::hull(physics::shapes(body)[0]);
    defer physics::destroy(hull);
    append_hull(out, hull, physics::transform(body));
}

// The triangles of every paved region that are of the course material `material`, as their meshes
// hold them: already wound counterclockwise seen from outside, in the world's frame.
fn append_paving(out: Vertex[>..]&, p: const paving::Paving&, material: i64) {
    for r in p.regions {
        let corners = paving::region_vertices(p, r);
        for t in r.first_triangle..r.first_triangle + r.triangle_count {
            guard p.materials[t] == material else { continue; }
            let a = corners[p.triangles[t].x];
            let b = corners[p.triangles[t].y];
            let c = corners[p.triangles[t].z];
            let n = normalize(cross(b - a, c - a));
            out.append([Vertex { pos: a, normal: n }, Vertex { pos: b, normal: n }, Vertex { pos: c, normal: n }]);
        }
    }
}
