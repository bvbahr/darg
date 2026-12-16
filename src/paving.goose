// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The course's paved regions: level boxes whose tops meet edge to edge at one height, each region
// triangulated as one closed mesh whose seams share their vertices. Box3D smooths an edge only
// between triangles of one mesh; where two bodies butt together, a wheel resting a slop deep meets
// the next one's top edge as a step and is thrown up, 8 to 38 cm at road speed. The regions are derived
// from the course as written, so its JSON stays the one source. Plain data with no world behind it:
// course_world.goose builds each region into a body, mesh.goose draws the same triangles.

namespace paving;

import course;
import frame;
import math;
import physics;
import std;
import vec;

// Points closer than this are one point, and tops closer in height are at one height: far above the
// f32 rounding of positions within course::MAX_EXTENT (3e-5 m), far below anything written.
let SAME_POINT: f32 = 0.0001;
// No region: the element is built alone.
let NONE: i64 = -1;
// No vertex made yet.
let NO_VERTEX: i32 = -1;

// One region's slices of the paving's lists.
struct Region {
    first_member:   i64,
    member_count:   i64,
    first_vertex:   i64,
    vertex_count:   i64,
    first_triangle: i64,
    triangle_count: i64,
}

root struct Paving {
    regions: Region[>..] = [],
    // The elements of each region, in the course's order; a region is named by its first.
    members: i64[>..] = [],
    // Each element's region, or NONE.
    region_of: i64[>..]    = [],
    vertices:  float3[>..] = [],
    // Index triples into their region's own vertices, wound counterclockwise seen from outside.
    triangles: int3[>..] = [],
    // Each triangle's material, as an index into the course's materials.
    materials: i64[>..] = [],
}

// A level box: its top's corners in order round it, and the heights of its faces.
struct Slab {
    element:  i64,
    material: i64,
    corners:  float3[4],
    top:      f32,
    bottom:   f32,
}

// Finds the course's paved regions and triangulates them into `p`. The error is empty on success; a
// course is refused where level boxes at one height overlap, or meet edge to edge but differ in
// thickness, as neither can be one closed slab.
fn pave(c: const course::Course&, p: Paving&) -> u8[] {
    p.regions.clear();
    p.members.clear();
    p.region_of.clear();
    p.vertices.clear();
    p.triangles.clear();
    p.materials.clear();
    var slabs: Slab[>..] = [];
    for i in c.elements.len {
        p.region_of.push(NONE);
        let slab, level = slab_of(c, i);
        if level { slabs.push(slab); }
    }
    // Each slab's parent towards its region's first slab.
    var parent: i64[>..] = [];
    for i in slabs.len { parent.push(i); }
    for a in slabs.len {
        for b in a + 1..slabs.len {
            let sa = slabs[a];
            let sb = slabs[b];
            guard abs(sa.top - sb.top) <= SAME_POINT else { continue; }
            guard !overlap(sa, sb) else {
                return str("course: ", course::place(c, c.elements[sa.element].origin), ": overlaps element \"",
                           c.elements[sb.element].id, "\" at the height of its top: level boxes at one height ",
                           "meet edge to edge or not at all");
            }
            guard share_edge(sa, sb) else { continue; }
            guard abs(sa.bottom - sb.bottom) <= SAME_POINT else {
                return str("course: ", course::place(c, c.elements[sa.element].origin), ": meets element \"",
                           c.elements[sb.element].id, "\" edge to edge at its top, but its bottom is at ",
                           sa.bottom, " m and that one's at ", sb.bottom, " m: a paved region is one slab thick");
            }
            let ra = root(parent, a);
            let rb = root(parent, b);
            parent[max(ra, rb)] = min(ra, rb);
        }
    }
    for a in slabs.len {
        guard root(parent, a) == a else { continue; }
        var members: Slab[>..] = [];
        for b in a..slabs.len {
            if root(parent, b) == a { members.push(slabs[b]); }
        }
        guard members.len > 1 else { continue; }
        add_region(p, members);
    }
    return "";
}

// The vertices of region `r`, which its triangles index.
fn region_vertices(p: const Paving&, r: Region) -> const float3[:] {
    return p.vertices[r.first_vertex..r.first_vertex + r.vertex_count];
}

// Element `i` as a level box, if it is one: a box whose upper face has all its corners at the box's
// highest point in the world, whichever local axis that face is across.
fn slab_of(c: const course::Course&, i: i64) -> Slab, bool {
    let e = c.elements[i];
    var slab = Slab { element: i, material: e.material, corners: [float3_0; 4], top: 0.0, bottom: 0.0 };
    guard e.shape.kind == course::Kind.Box else { return slab, false; }
    let points = course::points(c, e.shape);
    var high = physics::transform_point(e.transform, points[0]).y;
    var low = high;
    for q in points {
        let y = physics::transform_point(e.transform, q).y;
        high = max(high, y);
        low = min(low, y);
    }
    let corners = upper_face(e.transform, points);
    for corner in corners {
        guard high - corner.y <= SAME_POINT else { return slab, false; }
    }
    slab.corners = corners;
    slab.top = high;
    slab.bottom = low;
    return slab, true;
}

// The world corners of the face of a box (its corner `points` about `pose`) whose outward normal
// points most nearly up, wound as face_corners winds them.
fn upper_face(pose: physics::Transform, points: const float3[:]) -> float3[4] {
    var best = 0;
    var up: f32 = -2.0;
    for face in 6 {
        let normal = physics::rotate(pose.q, on_face(face, 0.0, 0.0));
        if normal.y > up {
            best = face;
            up = normal.y;
        }
    }
    return face_corners(pose, points, best);
}

// A point of the unit box: on face `face` (across local axis face / 2, on its negative side for an
// even face) at (u, v) along the other two axes in order.
fn on_face(face: i64, u: f32, v: f32) -> float3 {
    let side: f32 = if face % 2 == 0 { -1.0 } else { 1.0 };
    return if face / 2 == 0 { float3 { side, u, v } } else if face / 2 == 1 { float3 { u, side, v } }
           else { float3 { u, v, side } };
}

// The world corners of a box's face `face`. Seen from above they run round the face the one way every
// slab's do, an upright box's top's, so that two slabs cross a seam they share in opposite directions.
fn face_corners(pose: physics::Transform, points: const float3[:], face: i64) -> float3[4] {
    var h = float3_0;
    for q in points { h = float3 { max(h.x, q.x), max(h.y, q.y), max(h.z, q.z) }; }
    let around = [float2 { -1.0, -1.0 }, float2 { -1.0, 1.0 }, float2 { 1.0, 1.0 }, float2 { 1.0, -1.0 }];
    var corners: float3[4] = [float3_0; 4];
    for k in 4 { corners[k] = physics::transform_point(pose, on_face(face, around[k].x, around[k].y) * h); }
    guard cross(corners[1] - corners[0], corners[2] - corners[1]).y < 0.0 else { return corners; }
    return [corners[0], corners[3], corners[2], corners[1]];
}

fn root(parent: const i64[:], i: i64) -> i64 {
    var r = i;
    while parent[r] != r { r = parent[r]; }
    return r;
}

// The tops overlap over more than a seam: no edge of either separates them (seen from above).
fn overlap(a: Slab, b: Slab) -> bool {
    for slab in [a, b] {
        for k in 4 {
            let edge = slab.corners[(k + 1) % 4] - slab.corners[k];
            let axis = float3 { -edge.z, 0.0, edge.x };
            let ra = projected(a, axis);
            let rb = projected(b, axis);
            if min(ra.y, rb.y) - max(ra.x, rb.x) <= SAME_POINT * length(axis) { return false; }
        }
    }
    return true;
}

// The range of the slab's top along `axis`.
fn projected(s: Slab, axis: float3) -> float2 {
    var r = float2 { dot(s.corners[0], axis), dot(s.corners[0], axis) };
    for corner in s.corners { r = float2 { min(r.x, dot(corner, axis)), max(r.y, dot(corner, axis)) }; }
    return r;
}

// Some edge of one top runs along some edge of the other for more than a point.
fn share_edge(a: Slab, b: Slab) -> bool {
    for i in 4 {
        let from = a.corners[i];
        let to = a.corners[(i + 1) % 4];
        let along = length(to - from);
        let direction = (to - from) / along;
        for k in 4 {
            let p = b.corners[k];
            let q = b.corners[(k + 1) % 4];
            guard off_line(from, direction, p) <= SAME_POINT && off_line(from, direction, q) <= SAME_POINT else {
                continue;
            }
            let tp = dot(p - from, direction);
            let tq = dot(q - from, direction);
            if min(along, max(tp, tq)) - max(0.0, min(tp, tq)) > SAME_POINT { return true; }
        }
    }
    return false;
}

// How far `p` is from the line through `from` along the unit `direction`.
fn off_line(from: float3, direction: float3, p: float3) -> f32 {
    let d = p - from;
    return length(d - direction * dot(d, direction));
}

// Triangulates one region: each slab's top as a fan from its centre over its corners and every
// corner of the others that lies on its edges, so a seam's two sides share their vertices; the same
// at its bottom; and walls under the edges no other slab shares. Slabs that only touch at a corner
// keep their own vertices there.
fn add_region(p: Paving&, members: const Slab[:]) {
    var region = Region { first_member: p.members.len, member_count: members.len, first_vertex: p.vertices.len,
                          vertex_count: 0, first_triangle: p.triangles.len, triangle_count: 0 };
    let r = p.regions.len;
    for s in members {
        p.members.push(s.element);
        p.region_of[s.element] = r;
    }
    // Each slab's outline, as its top's vertices in order, and where each slab's starts.
    var outline: i32[>..] = [];
    var starts:  i64[>..] = [];
    for s in members {
        starts.push(outline.len);
        for k in 4 {
            let from = s.corners[k];
            let to = s.corners[(k + 1) % 4];
            outline.push(vertex(p, region, from));
            var t: f32 = 0.0;
            while true {
                let next, found = next_on_edge(members, from, to, t);
                guard found else { break; }
                outline.push(vertex(p, region, next));
                t = dot(next - from, to - from);
            }
        }
    }
    starts.push(outline.len);
    keep_pinches_apart(p, region, outline, starts);
    // Each outline vertex's own vertex at the bottom, made when first needed.
    var below: i32[>..] = [];
    below.resize(region.vertex_count, NO_VERTEX);
    for m in members.len {
        let s = members[m];
        let material = s.material;
        let ring = outline[starts[m]..starts[m + 1]];
        var centre = float3_0;
        for corner in s.corners { centre += corner / 4.0; }
        let top = vertex(p, region, centre);
        let bottom = vertex(p, region, at_height(centre, s.bottom));
        for k in ring.len {
            let a = ring[k];
            let b = ring[(k + 1) % ring.len];
            triangle(p, region, int3 { top, a, b }, frame::UP, material);
            let a_low = under(p, region, below, a, s.bottom);
            let b_low = under(p, region, below, b, s.bottom);
            triangle(p, region, int3 { bottom, a_low, b_low }, -frame::UP, material);
            guard !shared(outline, starts, m, a, b) else { continue; }
            let middle = (region_vertices(p, region)[a] + region_vertices(p, region)[b]) / 2.0;
            let out = normalize(at_height(middle - centre, 0.0));
            triangle(p, region, int3 { a, b, b_low }, out, material);
            triangle(p, region, int3 { a, b_low, a_low }, out, material);
        }
    }
    p.regions.push(region);
}

// Two slabs that touch only at a corner on the region's edge, as two tiles do diagonally beside a
// gap, would carry both their walls down that corner: an edge of four triangles, which is no closed
// solid. Round each outline vertex, the slabs joined by seams through it share it, and every other
// such group gets a copy of its own at the same point.
fn keep_pinches_apart(p: Paving&, region: Region&, outline: i32[>..]&, starts: const i64[:]) {
    for v in region.vertex_count as i32 {
        var around: i64[>..] = [];
        for m in starts.len - 1 {
            var passes = false;
            for k in starts[m]..starts[m + 1] { passes = passes || outline[k] == v; }
            if passes { around.push(m); }
        }
        var parent: i64[>..] = [];
        for i in around.len { parent.push(i); }
        for i in around.len {
            for j in i + 1..around.len {
                guard seam_through(outline, starts, around[i], around[j], v) else { continue; }
                let ri = root(parent, i);
                let rj = root(parent, j);
                parent[max(ri, rj)] = min(ri, rj);
            }
        }
        for i in around.len {
            guard root(parent, i) == i && i > 0 else { continue; }
            let copy = fresh(p, region, region_vertices(p, region)[v]);
            for j in around.len {
                guard root(parent, j) == i else { continue; }
                for k in starts[around[j]]..starts[around[j] + 1] {
                    if outline[k] == v { outline[k] = copy; }
                }
            }
        }
    }
}

// Slabs `m` and `n` share a seam that ends at vertex `v`.
fn seam_through(outline: const i32[:], starts: const i64[:], m: i64, n: i64, v: i32) -> bool {
    let ring = outline[starts[m]..starts[m + 1]];
    let other = outline[starts[n]..starts[n + 1]];
    for k in ring.len {
        let a = ring[k];
        let b = ring[(k + 1) % ring.len];
        guard a == v || b == v else { continue; }
        for l in other.len {
            if other[l] == b && other[(l + 1) % other.len] == a { return true; }
        }
    }
    return false;
}

// Outline vertex `v`'s vertex at height `y`, below it, the same for every slab that shares `v`.
fn under(p: Paving&, region: Region&, below: i32[>..]&, v: i32, y: f32) -> i32 {
    if below[v] == NO_VERTEX { below[v] = fresh(p, region, at_height(region_vertices(p, region)[v], y)); }
    return below[v];
}

// The nearest corner of the region's slabs on the edge `from` to `to` past `t` (in units of the
// edge's squared length), short of `to`.
fn next_on_edge(members: const Slab[:], from: float3, to: float3, t: f32) -> float3, bool {
    let edge = to - from;
    let along = length(edge);
    var best = float3_0;
    var best_t = dot(edge, edge);
    var found = false;
    for s in members {
        for corner in s.corners {
            guard off_line(from, edge / along, corner) <= SAME_POINT else { continue; }
            let u = dot(corner - from, edge);
            guard u > t + SAME_POINT * along && u < best_t - SAME_POINT * along else { continue; }
            best = corner;
            best_t = u;
            found = true;
        }
    }
    return best, found;
}

// Another slab's outline runs from `b` to `a`: the edge is a seam inside the region.
fn shared(outline: const i32[:], starts: const i64[:], m: i64, a: i32, b: i32) -> bool {
    for other in starts.len - 1 {
        guard other != m else { continue; }
        let ring = outline[starts[other]..starts[other + 1]];
        for k in ring.len {
            if ring[k] == b && ring[(k + 1) % ring.len] == a { return true; }
        }
    }
    return false;
}

fn at_height(p: float3, y: f32) -> float3 {
    return float3 { p.x, y, p.z };
}

// The region's vertex at `q`, added if it has none there.
fn vertex(p: Paving&, region: Region&, q: float3) -> i32 {
    for i in region.vertex_count {
        if length(p.vertices[region.first_vertex + i] - q) <= SAME_POINT { return i as i32; }
    }
    return fresh(p, region, q);
}

// A new vertex of the region at `q`, apart from any already there.
fn fresh(p: Paving&, region: Region&, q: float3) -> i32 {
    p.vertices.push(q);
    region.vertex_count++;
    return (region.vertex_count - 1) as i32;
}

// Adds the triangle, turned to face `out`, of the course material `material`.
fn triangle(p: Paving&, region: Region&, t: int3, out: float3, material: i64) {
    let corners = region_vertices(p, region);
    let normal = cross(corners[t.y] - corners[t.x], corners[t.z] - corners[t.x]);
    p.triangles.push(if dot(normal, out) >= 0.0 { t } else { int3 { t.x, t.z, t.y } });
    p.materials.push(material);
    region.triangle_count++;
}
