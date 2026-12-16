// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The course's paved regions: level boxes whose tops meet edge to edge at one height, each region
// triangulated as one closed mesh whose seams share their vertices. Box3D smooths an edge only
// between triangles of one mesh; where two bodies butt together, a wheel resting a slop deep meets
// the next one's top edge as a step and is thrown up, 8 to 38 cm at road speed. A profile whose toe
// stands flush against a region's edge, as a kicker at a lane's end does, is built into the region's
// mesh too: Box3D rests a wheel on a mesh one slop shallower than on a hull, so a hull's toe at a
// mesh's edge would drop the wheel 5 mm. The regions are derived from the course as written, so its
// JSON stays the one source. Plain data with no world behind it: course_world.goose builds each
// region into a body, mesh.goose draws the same triangles.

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
    // The elements of each region: its slabs in the course's order, then the profiles joined into it;
    // a region is named by its first.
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

// A face of a profile's solid that stands flush against a region's edge: the profile's `face`th side
// face, its upper edge along the top of a slab of the region rooted at slab `root`.
//
// The face's four corners are snapped to where the slabs' own vertices are, exactly: its upper edge's
// ends onto the slabs' top edge (or their corner, when one is as near as the join's tolerance), its
// lower edge's straight below at the slabs' bottom. The join accepts a face within a tolerance in each
// direction, and the mesh welds vertices by distance in all three; snapping makes the seam closed by
// construction.
struct Joint {
    element: i64,
    root:    i64,
    face:    i64,
    top:     float3[2],
    bottom:  f32[2],
}

// The region's own vertices along each joint's toe, in order from one end of the toe to the other: at
// the top, and under each of them at the bottom. Joint `k`'s run is `starts[k]` to `starts[k + 1]` of
// both lists. A toe's neighbouring faces take these as the vertices of the edge they share with it, so
// that no search by distance decides which vertices the seam holds.
root struct Ridges {
    top:    i32[>..] = [],
    bottom: i32[>..] = [],
    starts: i64[>..] = [0],
}

// Finds the course's paved regions and triangulates them into `p`. The error is empty on success; a
// course is refused where level boxes at one height overlap, or meet edge to edge but differ in
// thickness, as neither can be one closed slab, and where a profile's edge meets a region's top
// without standing flush against it, which no closed solid could join.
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
    var joints: Joint[>..] = [];
    for i in c.elements.len {
        guard c.elements[i].shape.kind == course::Kind.Profile else { continue; }
        let err = join(c, slabs, parent, i, joints);
        guard err.len == 0 else { return err; }
    }
    let crowded = apart(c, joints);
    guard crowded.len == 0 else { return crowded; }
    let beside = clear_of_slabs(c, slabs, parent, joints);
    guard beside.len == 0 else { return beside; }
    for a in slabs.len {
        guard root(parent, a) == a else { continue; }
        var members: Slab[>..] = [];
        for b in a..slabs.len {
            if root(parent, b) == a { members.push(slabs[b]); }
        }
        guard members.len > 1 else { continue; }
        var own: Joint[>..] = [];
        for j in joints {
            if j.root == a { own.push(j); }
        }
        let seam = add_region(p, c, members, own);
        guard seam.len == 0 else { return seam; }
        // A last check on whatever was built, for the case nobody has thought of: a mesh that does not
        // close would throw a wheel off its edge.
        guard closed(p, p.regions[p.regions.len - 1]) else {
            return str("course: paved region of \"", c.elements[p.members[p.regions[p.regions.len - 1].first_member]].id,
                       "\" does not close: some edge of its triangles is not shared by exactly two of them");
        }
    }
    return "";
}

// Every edge of the region's triangles is crossed once each way, so the mesh is closed, wound one way
// and has no edge of three triangles or more and no triangle with a vertex twice. Counted from each vertex's outgoing edges, one pass.
fn closed(p: const Paving&, region: Region) -> bool {
    let triangles = p.triangles[region.first_triangle..region.first_triangle + region.triangle_count];
    var first: i64[>..] = [];
    first.resize(region.vertex_count + 1, 0);
    for t in triangles {
        for k in 3 { first[corner(t, k) + 1]++; }
    }
    for v in region.vertex_count { first[v + 1] += first[v]; }
    var fill = first.copy();
    var to: i32[>..] = [];
    to.resize(triangles.len * 3, 0);
    for t in triangles {
        for k in 3 {
            let a = corner(t, k);
            to[fill[a]] = corner(t, (k + 1) % 3);
            fill[a]++;
        }
    }
    for t in triangles {
        guard t.x != t.y && t.y != t.z && t.z != t.x else { return false; }
        for k in 3 {
            let a = corner(t, k);
            let b = corner(t, (k + 1) % 3);
            var forward = 0;
            for i in first[a]..first[a + 1] { if to[i] == b { forward++; } }
            var back = 0;
            for i in first[b]..first[b + 1] { if to[i] == a { back++; } }
            guard forward == 1 && back == 1 else { return false; }
        }
    }
    return true;
}

fn corner(t: int3, k: i64) -> i32 {
    return if k == 0 { t.x } else if k == 1 { t.y } else { t.z };
}

// Classifies every contact profile element `i` makes with slab tops and adds the faces that stand
// flush against a region (two slabs or more) to `joints`. A contact is an edge of the profile across
// its width, level at a slab's height and along the slab's top edge with the slab on the other side
// from the profile. Against a region it needs a vertical face of the profile straight down from the
// edge to the region's bottom, covering all of the edge; a profile that meets a region any other
// way, or a region together with a slab of no region, whose mesh it would then step against, is
// refused. A profile that meets only slabs of no region stays a hull against hulls.
fn join(c: const course::Course&, slabs: const Slab[:], parent: const i64[:], i: i64, joints: Joint[>..]&) -> u8[] {
    let e = c.elements[i];
    let corners = solid(c, e);
    let n = corners.len / 2;
    var centre = float3_0;
    for q in corners { centre += q / corners.len as f32; }
    var region = NONE;
    var alone = false;
    let at = str("course: ", course::place(c, e.origin), ": ");
    for v in n {
        let top = [corners[v], corners[n + v]];
        guard abs(top[0].y - top[1].y) <= SAME_POINT else { continue; }
        let side = dot(centre - top[0], across(top[0], top[1]));
        let wall = wall_face(corners, n, v);
        var flush:    f32 = 0.0;
        var stranded: f32 = 0.0;
        var contact = NONE;
        var against: i64[>..] = [];
        for s in slabs.len {
            guard abs(slabs[s].top - top[0].y) <= SAME_POINT else { continue; }
            guard dot(slab_centre(slabs[s]) - top[0], across(top[0], top[1])) * side < 0.0 else { continue; }
            let along = along_edge(slabs[s], top[0], top[1]);
            guard along > SAME_POINT else { continue; }
            guard size_of(parent, root(parent, s)) > 1 else {
                stranded += along;
                continue;
            }
            guard contact == NONE || root(parent, contact) == root(parent, s) else {
                return str(at, "meets two paved regions along one edge");
            }
            contact = s;
            against.push(s);
            flush += along;
            guard wall != NONE else {
                return str(at, "its edge at the top of \"", c.elements[slabs[s].element].id,
                           "\" has no vertical face under it: it cannot stand flush against the slab's end");
            }
            let low = if wall == v { (v + 1) % n } else { wall };
            guard abs(corners[low].y - slabs[s].bottom) <= SAME_POINT && abs(corners[n + low].y - slabs[s].bottom) <= SAME_POINT
                  else {
                return str(at, "its face at the top of \"", c.elements[slabs[s].element].id, "\" reaches ",
                           corners[low].y, " m, but the slab's bottom is at ", slabs[s].bottom,
                           " m: a profile's face against a paved region is as thick as the region");
            }
        }
        guard contact == NONE || stranded <= SAME_POINT else {
            return str(at, "its edge meets a paved region and a slab of none: the mesh would step against the hull");
        }
        guard contact != NONE else {
            alone = alone || stranded > SAME_POINT;
            continue;
        }
        guard abs(flush - length(top[1] - top[0])) <= SAME_POINT else {
            return str(at, "its face at the top of a paved region is ", length(top[1] - top[0]), " m along, but only ",
                       flush, " m of it stands against the region's edge");
        }
        guard region == NONE || region == root(parent, contact) else { return str(at, "meets two paved regions"); }
        region = root(parent, contact);
        let first, first_bottom = snapped(slabs, against, top[0], top[1], top[0]);
        let second, second_bottom = snapped(slabs, against, top[0], top[1], top[1]);
        joints.push(Joint { element: i, root: region, face: wall, top: [first, second],
                            bottom: [first_bottom, second_bottom] });
    }
    guard !(alone && region != NONE) else {
        return str(at, "meets a paved region and a slab of none: the mesh would step against the hull");
    }
    return "";
}

// How far slab `s`'s top edges run along the segment `from` to `to`.
fn along_edge(s: Slab, from: float3, to: float3) -> f32 {
    var along: f32 = 0.0;
    for m in 4 { along += run_along(from, to, s.corners[m], s.corners[(m + 1) % 4]); }
    return along;
}

// The point of the top edges of the slabs `against` (indices into `slabs`) that run along the segment
// `from` to `to`, nearest to `p`, and that slab's bottom: a slab's corner where `p` is past the edge's
// end, so that a corner is never missed by a hair.
fn snapped(slabs: const Slab[:], against: const i64[:], from: float3, to: float3, p: float3) -> float3, f32 {
    var best = p;
    var bottom: f32 = 0.0;
    var nearest = course::MAX_EXTENT;
    for s in against {
        for m in 4 {
            let q = slabs[s].corners[m];
            let r = slabs[s].corners[(m + 1) % 4];
            guard run_along(from, to, q, r) > SAME_POINT else { continue; }
            let t = clamp(dot(p - q, r - q) / dot(r - q, r - q), 0.0, 1.0);
            let at = if t <= 0.0 { q } else if t >= 1.0 { r } else { q + (r - q) * t };
            guard length(at - p) < nearest else { continue; }
            best = at;
            bottom = slabs[s].bottom;
            nearest = length(at - p);
        }
    }
    return best, bottom;
}

// The segment of the outline next to point `v` that is a vertical face under it, or NONE: one whose
// other end is straight below `v` at both sides of the width.
fn wall_face(corners: const float3[:], n: i64, v: i64) -> i64 {
    for w in [(v + 1) % n, (v + n - 1) % n] {
        if corners[w].y < corners[v].y - SAME_POINT && level_below(corners[v], corners[w])
           && level_below(corners[n + v], corners[n + w]) {
            return if w == (v + 1) % n { v } else { w };
        }
    }
    return NONE;
}

// Two joined profiles must stand apart: where their solids touch, their side faces coincide and share
// vertices in a mesh that would carry four triangles on an edge. Written as one wider profile they are
// one solid.
fn apart(c: const course::Course&, joints: const Joint[:]) -> u8[] {
    for a in joints.len {
        for b in a + 1..joints.len {
            guard joints[a].root == joints[b].root && joints[a].element != joints[b].element else { continue; }
            guard !separated(solid(c, c.elements[joints[a].element]), solid(c, c.elements[joints[b].element]), SAME_POINT)
                  else { continue; }
            return str("course: ", course::place(c, c.elements[joints[b].element].origin), ": touches profile \"",
                       c.elements[joints[a].element].id, "\", which is joined to the same paved region: write one profile");
        }
    }
    return "";
}

// A joined profile meets its region's slabs only at its toe: it overlaps no slab's volume, and it keeps
// clear of every slab it does not stand against. Touching one along a face, a line or at a point would
// put the profile's own edge on the slab's, where the mesh carries the profile's faces and the slab's
// walls on one edge: four triangles.
fn clear_of_slabs(c: const course::Course&, slabs: const Slab[:], parent: const i64[:], joints: const Joint[:]) -> u8[] {
    for j in joints {
        let profile = solid(c, c.elements[j.element]);
        for s in slabs.len {
            guard root(parent, s) == j.root else { continue; }
            guard separated(profile, slab_solid(slabs[s]), -SAME_POINT) else {
                return str("course: ", course::place(c, c.elements[j.element].origin), ": overlaps slab \"",
                           c.elements[slabs[s].element].id, "\" of its paved region");
            }
            var toe = false;
            for k in joints {
                toe = toe || k.element == j.element && abs(slabs[s].top - k.top[0].y) <= SAME_POINT
                             && along_edge(slabs[s], k.top[0], k.top[1]) > SAME_POINT;
            }
            guard toe || separated(profile, slab_solid(slabs[s]), SAME_POINT) else {
                return str("course: ", course::place(c, c.elements[j.element].origin), ": touches slab \"",
                           c.elements[slabs[s].element].id, "\" of its paved region beside its toe");
            }
        }
    }
    return "";
}

// Slab `s` as a prism like a profile's: its top's corners, then the same below.
fn slab_solid(s: Slab) -> float3[>..] {
    var corners: float3[>..] = [];
    corners.append(s.corners);
    for corner in s.corners { corners.push(at_height(corner, s.bottom)); }
    return corners;
}

// The two solids, each a prism of its outline across its width, are apart by more than `margin`
// (a negative margin lets them overlap by that much): some face normal or pair of edge directions
// separates them.
fn separated(a: const float3[:], b: const float3[:], margin: f32) -> bool {
    let na = a.len / 2;
    let nb = b.len / 2;
    var directions_a: float3[>..] = [a[na] - a[0]];
    var directions_b: float3[>..] = [b[nb] - b[0]];
    var axes:         float3[>..] = [];
    for k in na { directions_a.push(a[(k + 1) % na] - a[k]); }
    for k in nb { directions_b.push(b[(k + 1) % nb] - b[k]); }
    for d in directions_a {
        for f in directions_b { axes.push(cross(d, f)); }
    }
    for d in directions_a {
        for f in directions_a { axes.push(cross(d, f)); }
    }
    for d in directions_b {
        for f in directions_b { axes.push(cross(d, f)); }
    }
    for axis in axes {
        guard length(axis) > SAME_POINT * SAME_POINT else { continue; }
        let unit = normalize(axis);
        let ra = extent(a, unit);
        let rb = extent(b, unit);
        if ra.x > rb.y + margin || rb.x > ra.y + margin { return true; }
    }
    return false;
}

// The range of `points` along `axis`.
fn extent(points: const float3[:], axis: float3) -> float2 {
    var r = float2 { dot(points[0], axis), dot(points[0], axis) };
    for q in points { r = float2 { min(r.x, dot(q, axis)), max(r.y, dot(q, axis)) }; }
    return r;
}

// How many slabs are rooted at `r` in the union-find `parent`.
fn size_of(parent: const i64[:], r: i64) -> i64 {
    var size = 0;
    for i in parent.len {
        if root(parent, i) == r { size++; }
    }
    return size;
}

// The world corners of profile `e`'s solid: its outline's points at one side of its width, then the
// same points at the other.
fn solid(c: const course::Course&, e: course::Element) -> float3[>..] {
    var corners: float3[>..] = [];
    for q in course::points(c, e.shape) { corners.push(physics::transform_point(e.transform, q)); }
    return corners;
}

// The end of the outline's `k`th segment that is higher in the world, as an index of the first side's
// points.
fn upper_end(corners: const float3[:], n: i64, k: i64) -> i64 {
    return if corners[(k + 1) % n].y > corners[k].y { (k + 1) % n } else { k };
}

// `low` is straight below `high`.
fn level_below(high: float3, low: float3) -> bool {
    return length(float3 { high.x - low.x, 0.0, high.z - low.z }) <= SAME_POINT;
}

// A horizontal direction across the line from `a` to `b`.
fn across(a: float3, b: float3) -> float3 {
    return cross(b - a, frame::UP);
}

fn slab_centre(s: Slab) -> float3 {
    var centre = float3_0;
    for corner in s.corners { centre += corner / 4.0; }
    return centre;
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
        for k in 4 {
            if run_along(a.corners[i], a.corners[(i + 1) % 4], b.corners[k], b.corners[(k + 1) % 4]) > SAME_POINT {
                return true;
            }
        }
    }
    return false;
}

// How far the segment `p` to `q` runs along the segment `from` to `to`: zero unless it lies on its line.
fn run_along(from: float3, to: float3, p: float3, q: float3) -> f32 {
    let along = length(to - from);
    let direction = (to - from) / along;
    guard off_line(from, direction, p) <= SAME_POINT && off_line(from, direction, q) <= SAME_POINT else { return 0.0; }
    let tp = dot(p - from, direction);
    let tq = dot(q - from, direction);
    return max(0.0, min(along, max(tp, tq)) - max(0.0, min(tp, tq)));
}

// How far `p` is from the line through `from` along the unit `direction`.
fn off_line(from: float3, direction: float3, p: float3) -> f32 {
    let d = p - from;
    return length(d - direction * dot(d, direction));
}

// Triangulates one region: each slab's top as a fan from its centre over its corners and every
// corner of the others that lies on its edges, so a seam's two sides share their vertices; the same
// at its bottom; and walls under the edges no other slab shares. Slabs that only touch at a corner
// keep their own vertices there. The profiles joined to the region (`joints`) follow the slabs, each
// face of theirs but the joined ones made from vertices on the same seams, with the slabs' walls left
// out where a joined face stands against them.
fn add_region(p: Paving&, c: const course::Course&, members: const Slab[:], joints: const Joint[:]) -> u8[] {
    var region = Region { first_member: p.members.len, member_count: members.len, first_vertex: p.vertices.len,
                          vertex_count: 0, first_triangle: p.triangles.len, triangle_count: 0 };
    let r = p.regions.len;
    for s in members {
        p.members.push(s.element);
        p.region_of[s.element] = r;
    }
    var profiles: i64[>..] = [];
    // The corners each slab's edges are cut at: every slab's, and the ends of each joined face's top
    // edge, with the edge itself.
    var corners: float3[>..] = [];
    var seams:   float3[>..] = [];
    for s in members { corners.append(s.corners); }
    for j in joints {
        var known = false;
        for e in profiles { known = known || e == j.element; }
        if !known {
            profiles.push(j.element);
            p.members.push(j.element);
            p.region_of[j.element] = r;
        }
        let top = j.top;
        corners.append(top);
        seams.push(top[0]);
        seams.push(top[1]);
    }
    region.member_count += profiles.len;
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
                let next, found = next_on_edge(corners, from, to, t);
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
    var walls = Walls { .. };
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
            let toe = toe_of(seams, middle);
            guard toe == NONE else {
                walls.joint.push(toe);
                walls.from.push(a);
                walls.to.push(b);
                continue;
            }
            let out = normalize(at_height(middle - centre, 0.0));
            triangle(p, region, int3 { a, b, b_low }, out, material);
            triangle(p, region, int3 { a, b_low, a_low }, out, material);
        }
    }
    var seated: Joint[>..] = [];
    var ridges = Ridges { .. };
    for k in joints.len {
        seated.push(seat(p, region, below, joints[k]));
        let top, joined = ridge(p, region, below, walls, k, seated[k]);
        guard joined else {
            return str("course: ", course::place(c, c.elements[joints[k].element].origin),
                       ": its toe's slabs do not meet end to end along it: the walls its face replaces are not one ",
                       "chain of the region's edges from one end of the toe to the other");
        }
        ridges.top.append(top);
        for v in top { ridges.bottom.push(below[v]); }
        ridges.starts.push(ridges.top.len);
    }
    for e in profiles { add_profile(p, c, region, e, seated, ridges); }
    p.regions.push(region);
    return "";
}

// The slab walls under the toes of the joined faces, each the edge `from` to `to` of a slab's outline
// under the toe `joint` (an index into the joints).
root struct Walls {
    joint: i64[>..] = [],
    from:  i32[>..] = [],
    to:    i32[>..] = [],
}

// The region's top vertices along joint `k`'s toe, from its first seated end to its second, and
// whether they are one chain: the very walls its face replaces, laid end to end by vertex identity.
// Anything that leaves a wall unused, or does not run from one end to the other, is no seam the face
// can be closed against.
fn ridge(p: const Paving&, region: const Region&, below: const i32[:], walls: const Walls&, k: i64, j: Joint)
         -> i32[>..], bool {
    let vertices = region_vertices(p, region);
    var first = NONE;
    var last = NONE;
    for v in below.len {
        guard below[v] != NO_VERTEX else { continue; }
        if same_point(vertices[v], j.top[0]) { first = v; }
        if same_point(vertices[v], j.top[1]) { last = v; }
    }
    var chain: i32[>..] = [];
    guard first != NONE && last != NONE else { return chain, false; }
    var taken: bool[>..] = [];
    taken.resize(walls.joint.len, false);
    var here = first as i32;
    chain.push(here);
    var moved = true;
    while moved {
        moved = false;
        for w in walls.joint.len {
            guard walls.joint[w] == k && !taken[w] && (walls.from[w] == here || walls.to[w] == here) else { continue; }
            taken[w] = true;
            here = if walls.from[w] == here { walls.to[w] } else { walls.from[w] };
            chain.push(here);
            moved = true;
            break;
        }
    }
    var all = here == last as i32;
    for w in walls.joint.len { all = all && (walls.joint[w] != k || taken[w]); }
    return chain, all;
}

// Joint `j` with its toe's corners where the region's vertices are: slabs a hair apart share one
// vertex at a seam (the weld distance), and the top's and the bottom's under it, which the first
// slab to need them placed, are the slabs'. The toe's edges are then the region's own, whichever slab
// the toe's own corners were snapped to.
fn seat(p: Paving&, region: Region&, below: i32[>..]&, j: Joint) -> Joint {
    var seated = j;
    for side in 2 {
        let v = vertex(p, region, j.top[side]);
        seated.top[side] = region_vertices(p, region)[v];
        seated.bottom[side] = region_vertices(p, region)[under(p, region, below, v, j.bottom[side])].y;
    }
    return seated;
}

// The corners of profile `e`'s solid with each joined face's four snapped to the slabs' vertices.
fn snapped_solid(c: const course::Course&, e: i64, joints: const Joint[:]) -> float3[>..] {
    var corners = solid(c, c.elements[e]);
    let n = corners.len / 2;
    for j in joints {
        guard j.element == e else { continue; }
        let up = upper_end(corners, n, j.face);
        let down = if up == j.face { (j.face + 1) % n } else { j.face };
        for side in 2 {
            corners[side * n + up] = j.top[side];
            corners[side * n + down] = at_height(j.top[side], j.bottom[side]);
        }
    }
    return corners;
}

// The joint whose face stands against the wall under the slab edge whose middle is `middle`, or NONE:
// `seams` holds the ends of the joints' upper edges, two to a joint.
fn toe_of(seams: const float3[:], middle: float3) -> i64 {
    for i in seams.len / 2 {
        let from = seams[2 * i];
        let to = seams[2 * i + 1];
        let along = dot(middle - from, normalize(to - from));
        if off_line(from, normalize(to - from), middle) <= SAME_POINT && along > 0.0 && along < length(to - from) {
            return i;
        }
    }
    return NONE;
}

// Triangulates the faces of profile `e`'s solid other than those joined into the region: each as a
// fan from its centre over its corners and every vertex of the region that lies on its edges, so that
// it shares its seams with the slabs' as they do with each other.
//
// An edge a face shares with a joined face is the toe's: it takes the region's vertices along the toe
// (`ridges`), and no search decides which.
fn add_profile(p: Paving&, c: const course::Course&, region: Region&, e: i64, joints: const Joint[:], ridges: const Ridges&) {
    let corners = snapped_solid(c, e, joints);
    let n = corners.len / 2;
    var inside = float3_0;
    for q in corners { inside += q / corners.len as f32; }
    for face in n + 2 {
        var joined = false;
        for j in joints { joined = joined || j.element == e && j.face == face; }
        guard !joined else { continue; }
        var ring: i32[>..] = [];
        let outline = face_outline(corners, n, face);
        for k in outline.len {
            let from = outline[k];
            let to = outline[(k + 1) % outline.len];
            let along_toe = toe_run(joints, ridges, e, from, to);
            guard along_toe.len == 0 else {
                ring.append(along_toe);
                continue;
            }
            let seated = toe_corner(joints, ridges, e, from);
            ring.push(if seated != NO_VERTEX { seated } else { vertex(p, region, from) });
            var t: f32 = 0.0;
            while true {
                let next, found = next_on_edge(region_vertices(p, region), from, to, t);
                guard found else { break; }
                ring.push(vertex(p, region, next));
                t = dot(next - from, to - from);
            }
        }
        var centre = float3_0;
        for q in outline { centre += q / outline.len as f32; }
        let hub = vertex(p, region, centre);
        for k in ring.len {
            let a = ring[k];
            let b = ring[(k + 1) % ring.len];
            triangle(p, region, int3 { hub, a, b }, centre - inside, c.elements[e].material);
        }
    }
}

// The vertices along the edge `from` to `to` if it is the top or the bottom of a toe of profile `e`,
// either way round, from `from` up to but not `to`; none otherwise.
fn toe_run(joints: const Joint[:], ridges: const Ridges&, e: i64, from: float3, to: float3) -> i32[>..] {
    var run: i32[>..] = [];
    for k in joints.len {
        guard joints[k].element == e else { continue; }
        let j = joints[k];
        let lower = [at_height(j.top[0], j.bottom[0]), at_height(j.top[1], j.bottom[1])];
        let first = ridges.starts[k];
        let last = ridges.starts[k + 1] - 1;
        for edge in 0..4 {
            let line = if edge < 2 { j.top } else { lower };
            let forward = edge % 2 == 0;
            guard same_point(from, if forward { line[0] } else { line[1] })
                  && same_point(to, if forward { line[1] } else { line[0] }) else { continue; }
            if forward {
                for i in first..last { run.push(if edge < 2 { ridges.top[i] } else { ridges.bottom[i] }); }
            } else {
                for i in 0..last - first {
                    run.push(if edge < 2 { ridges.top[last - i] } else { ridges.bottom[last - i] });
                }
            }
        }
    }
    return run;
}

// The vertex at corner `q` of a toe of profile `e`, or NO_VERTEX if `q` is none of a toe's four.
fn toe_corner(joints: const Joint[:], ridges: const Ridges&, e: i64, q: float3) -> i32 {
    for k in joints.len {
        guard joints[k].element == e else { continue; }
        let j = joints[k];
        let last = ridges.starts[k + 1] - 1;
        if same_point(q, j.top[0]) { return ridges.top[ridges.starts[k]]; }
        if same_point(q, j.top[1]) { return ridges.top[last]; }
        if same_point(q, at_height(j.top[0], j.bottom[0])) { return ridges.bottom[ridges.starts[k]]; }
        if same_point(q, at_height(j.top[1], j.bottom[1])) { return ridges.bottom[last]; }
    }
    return NO_VERTEX;
}

// `a` and `b` are the very same point, as one is copied from the other.
fn same_point(a: float3, b: float3) -> bool {
    return length(a - b) <= 0.0;
}

// The corners of face `face` of a solid whose first `n` corners are its outline at one side: side
// `face` is the quadrilateral over the outline's segment `face`, and `n` and `n + 1` are the outline
// itself at either side.
fn face_outline(corners: const float3[:], n: i64, face: i64) -> float3[>..] {
    var outline: float3[>..] = [];
    if face < n {
        let next = (face + 1) % n;
        outline.append([corners[face], corners[next], corners[n + next], corners[n + face]]);
    } else {
        for k in n { outline.push(corners[(face - n) * n + k]); }
    }
    return outline;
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

// The nearest of `points` on the edge `from` to `to` past `t` (in units of the edge's squared
// length), short of `to`.
fn next_on_edge(points: const float3[:], from: float3, to: float3, t: f32) -> float3, bool {
    let edge = to - from;
    let along = length(edge);
    var best = float3_0;
    var best_t = dot(edge, edge);
    var found = false;
    for corner in points {
        guard off_line(from, edge / along, corner) <= SAME_POINT else { continue; }
        let u = dot(corner - from, edge);
        guard u > t + SAME_POINT * along && u < best_t - SAME_POINT * along else { continue; }
        best = corner;
        best_t = u;
        found = true;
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
