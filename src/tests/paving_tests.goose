// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The paved regions as triangles: each a closed solid whose seams share their vertices, covering
// exactly the tops of the slabs it is made of. Held on the lanes fixture, whose region is known, and
// on every region of the shipped course.

namespace paving_tests;

import course;
import course_load;
import math;
import paving;
import physics;
import std;
import tests.fixtures;
import tests.harness;
import vec;

let SHIPPED_PATH = "content/course/course.json";
// Areas summed over a few hundred f32 triangles of up to 100 m: a millionth of the area.
let AREA_SHARE: f32 = 0.000001;
// A face this close to level is a top or a bottom.
let LEVEL: f32 = 0.9999;

fn run() {
    var lanes = course::Course { .. };
    harness::check("paving: the lanes fixture loads", fixtures::read_lanes(lanes).len == 0);
    var p = paving::Paving { .. };
    harness::check("paving: the lanes fixture paves", paving::pave(lanes, p).len == 0);
    the_lanes_are_one_region(lanes, p);
    regions_are_closed_slabs("the lanes fixture", lanes, p);
    profiles_are_joined_flush();
    ramps_meet_their_region_only_at_the_toe();
    the_closure_check_finds_a_broken_mesh();

    var turned = course::Course { .. };
    harness::check("paving: the turned fixture loads", course_load::read(fixtures::TURNED_PATH, turned).len == 0);
    harness::check("paving: the turned fixture paves", paving::pave(turned, p).len == 0);
    harness::check(str("paving: slabs upright, rolled over and on their side are one region: ", members(turned, p)),
                   p.regions.len == 1 && members(turned, p) == "upright rolled swapped ");
    regions_are_closed_slabs("the turned fixture", turned, p);

    var spanned = course::Course { .. };
    let spanned_err = course_load::read(fixtures::TURNED_SPANNING_PATH, spanned);
    harness::check(str("paving: the turned fixture with a spanning profile loads ", spanned_err), spanned_err.len == 0);
    harness::check("paving: the turned fixture with a spanning profile paves", paving::pave(spanned, p).len == 0);
    harness::check(str("paving: a profile whose toe spans an upright and a rolled slab is joined: ", members(spanned, p)),
                   p.regions.len == 1 && members(spanned, p) == "upright rolled swapped spanning ");
    regions_are_closed_slabs("the turned fixture with a spanning profile", spanned, p);

    var ramps = course::Course { .. };
    let ramps_err = course_load::read(fixtures::RAMPS_PATH, ramps);
    harness::check(str("paving: the ramps fixture loads ", ramps_err), ramps_err.len == 0);
    harness::check("paving: the ramps fixture paves", paving::pave(ramps, p).len == 0);
    harness::check(str("paving: a rise nearly as wide as its slab, at the region's corner, and a descent narrower than ",
                       "its slab are joined: ", members(ramps, p)),
                   p.regions.len == 1 && members(ramps, p) == "west east corner_rise descent ");
    regions_are_closed_slabs("the ramps fixture", ramps, p);

    var ring = course::Course { .. };
    harness::check("paving: the ring fixture loads", course_load::read(fixtures::RING_PATH, ring).len == 0);
    harness::check("paving: the ring fixture paves", paving::pave(ring, p).len == 0);
    harness::check("paving: the ring's seven tiles are one region", p.regions.len == 1 && p.regions[0].member_count == 7);
    regions_are_closed_slabs("the ring fixture", ring, p);

    var shipped = course::Course { .. };
    harness::check("paving: the shipped course loads", course_load::read(SHIPPED_PATH, shipped).len == 0);
    harness::check("paving: the shipped course paves", paving::pave(shipped, p).len == 0);
    regions_are_closed_slabs("the shipped course", shipped, p);
}

// The run-up and the four lanes meet edge to edge at one height, and the kicker at the end of the dry
// lane is joined into them; the dirt under them, the other kicker's approach, which touches none, and
// that kicker, which meets only that, stay alone.
fn the_lanes_are_one_region(c: const course::Course&, p: const paving::Paving&) {
    harness::check(str("paving: the lanes fixture's one region is its run-up, lanes and lane kicker: ", members(c, p)),
                   p.regions.len == 1 && members(c, p) == "run_up lane_dry lane_wet lane_loose lane_ice lane_kicker ");
}

// The lanes fixture's lane kicker, as written, is joined into the lane's region; written another way
// it is refused, rather than left a hull against the mesh, which a wheel would drop 5 mm onto.
fn profiles_are_joined_flush() {
    refuses_kicker("a profile's face is not as thick as the region",
                   kicker("2.0", "[[-6.0, -0.38], [0.0, -0.38], [0.0, 1.02], [-6.0, 0.02]]", "8.0"),
                   "reaches -0.38 m, but the slab's bottom is at -0.48");
    refuses_kicker("a profile's toe has no vertical face",
                   kicker("2.0", "[[-5.5, -0.48], [0.0, -0.48], [0.0, 1.02], [-6.0, 0.02]]", "8.0"),
                   "has no vertical face under it");
    refuses_kicker("a pointed profile's toe, its lowest vertex, is on the region's edge",
                   kicker("2.0", "[[-6.0, 0.02], [0.0, 0.02], [0.0, 1.02]]", "8.0"),
                   "has no vertical face under it");
    refuses_kicker("a profile's face hangs over the region's edge",
                   kicker("2.0", LANE_KICKER_POINTS, "9.5"), "only 1.5 m of it stands against the region's edge");
    // From the lane's end to the approach slab of the other kicker, which is no region's.
    refuses_kicker("a profile's toe spans a region and a slab of none", kicker("7.0", LANE_KICKER_POINTS, "11.5"),
                   "meets a paved region and a slab of none");
    refuses_kicker("two profiles side by side along one lane edge",
                   str(kicker("2.0", LANE_KICKER_POINTS, "7.0"), " },\n    { \"id\": \"twin\", \"material\": \"dry\",\n      ",
                       kicker("2.0", LANE_KICKER_POINTS, "9.0")),
                   "touches profile \"lane_kicker\"");
}

let LANE_KICKER_POINTS = "[[-6.0, -0.48], [0.0, -0.48], [0.0, 1.02], [-6.0, 0.02]]";

// The lane kicker's shape and position as the fixture writes them, with the given width, outline
// (written as JSON) and x.
fn kicker(width: const u8[:], points: const u8[:], x: const u8[:]) -> u8[] {
    return str("\"shape\": { \"kind\": \"profile\", \"width\": ", width, ", \"points\": ", points,
               " },\n      \"position\": [", x, ", 0.0, 46.0]");
}

// The ramps fixture's rise, as written and moved 0.08 mm out with its bottom 0.08 mm up, which the
// join accepts and the mesh must still close over; and its rise as a bridge to two more slabs, a
// second region, beyond its far end.
let RISE_AS_WRITTEN = "\"points\": [[0.0, -0.5], [6.0, -0.5], [6.0, 1.0], [0.0, 0.0]] },\n      \"position\": [1.9, 0.0, 10.0]";
let RISE_OFF_BY_A_HAIR = "\"points\": [[0.0, -0.49992], [6.0, -0.49992], [6.0, 1.0], [0.0, 0.0]] },\n      \"position\": [1.9, 0.0, 10.00008]";
let RISE_POINTS = "[[0.0, -0.5], [6.0, -0.5], [6.0, 1.0], [0.0, 0.0]]";

// The rise cut down to a plain bar of 3 m, and two slabs after it.
fn bridge_to_a_region() -> u8[] {
    return str("\"points\": [[0.0, -0.5], [3.0, -0.5], [3.0, 0.0], [0.0, 0.0]] },\n      ",
               "\"position\": [1.9, 0.0, 10.0] },\n",
               "    { \"id\": \"far_a\", \"material\": \"dry\",\n",
               "      \"shape\": { \"kind\": \"box\", \"half_extents\": [2.0, 0.25, 2.5] },\n",
               "      \"position\": [2.0, -0.25, 15.5] },\n",
               "    { \"id\": \"far_b\", \"material\": \"dry\",\n",
               "      \"shape\": { \"kind\": \"box\", \"half_extents\": [2.0, 0.25, 2.5] },\n",
               "      \"position\": [6.0, -0.25, 15.5]");
}

// Written other ways, the ramps fixture's profiles are refused, or joined with the seam closed.
fn ramps_meet_their_region_only_at_the_toe() {
    refuses_in("a profile with contacts at both ends in two regions", "ramps_slabs.json", RISE_AS_WRITTEN,
               bridge_to_a_region(), "meets two paved regions");

    let west = box_element("west", "[2.0, 0.25, 5.0]", "[2.0, -0.25, 5.0]");
    let east_as_written = box_element("east", "[2.0, 0.25, 5.0]", "[6.0, -0.25, 5.0]");
    // A joined profile touches its region only at its toe, in a face, along a line or at a point.
    refuses_in("a rise as wide as its slab, touching the next slab along a line", "ramps_slabs.json", ramps_as_written(),
               ramps_scene(west, east_as_written, "", "4.0", RISE_POINTS, "[2.0, 0.0, 10.0]"),
               "touches slab \"east\" of its paved region beside its toe");
    refuses_in("a rise beside a slab that runs along it", "ramps_slabs.json", ramps_as_written(),
               ramps_scene(west, box_element("east", "[2.0, 0.25, 8.0]", "[6.0, -0.25, 8.0]"), "", "4.0", RISE_POINTS,
                           "[2.0, 0.0, 10.0]"),
               "touches slab \"east\" of its paved region beside its toe");
    // Slabs after the rise's far end: the one at the end meets the rise along a vertical edge, where a
    // wall of the slab and a face of the rise would share a split edge.
    let strip = box_element("strip", "[1.0, 0.25, 3.0]", "[7.0, -0.25, 13.0]");
    let cap = box_element("cap", "[2.1, 0.25, 2.0]", "[5.9, -0.25, 18.0]");
    refuses_in("a rise whose far end meets a slab's vertical edge", "ramps_slabs.json", ramps_as_written(),
               ramps_scene(west, east_as_written, str(strip, ",\n", cap, ",\n"), "3.8", RISE_POINTS, "[1.9, 0.0, 10.0]"),
               "touches slab \"cap\" of its paved region beside its toe");

    let east = box_element("east", "[2.0, 0.25, 7.0]", "[6.0, -0.25, 7.0]");
    refuses_in("a joined profile through a slab of its region it shares no face with", "ramps_slabs.json",
               ramps_as_written(),
               ramps_scene(west, east, str(box_element("beyond", "[1.0, 0.25, 1.0]", "[3.0, -0.25, 13.0]"), ",\n"),
                           "2.0", "[[0.0, -0.5], [6.0, -0.3], [6.0, 1.0], [0.0, 0.0]]", "[2.0, 0.0, 10.0]"),
               "overlaps slab \"beyond\" of its paved region");
    // Two points of the outline 0.08 mm apart, flanking the tip, would merge in the mesh and fold an edge.
    refuses_in("a profile with two outline points 0.08 mm apart", "ramps_slabs.json", ramps_as_written(),
               ramps_scene(west, east_as_written, "", "3.8",
                           "[[0.0, -0.5], [6.0, -0.25004], [6.0005, -0.25], [6.0, -0.24996], [0.0, 0.0]]",
                           "[1.9, 0.0, 10.0]"),
               "profile points 1 and 2 are closer than");
    // East 0.08 mm out of the west slab's line, so that their corners at the toe are 0.113 mm apart and
    // do not weld: the walls under the toe are two chains, and no face can be closed against them.
    refuses_in("a toe over two slabs whose corners at it do not weld", "ramps_slabs.json", ramps_as_written(),
               ramps_scene(west, box_element("east", "[2.0, 0.25, 5.00004]", "[6.00008, -0.25, 5.00004]"), "", "8.0",
                           RISE_POINTS, "[4.0, 0.0, 10.0]"),
               "its toe's slabs do not meet end to end");

    // The toe's slabs meet it a hair off: west runs 0.09 mm past it, with a bottom 0.09 mm up.
    let west_a_hair_long = box_element("west", "[2.0, 0.249955, 5.000045]", "[2.0, -0.249955, 5.000045]");
    joins_closed("a toe over a slab that is 0.09 mm off the next one's end and bottom",
                 ramps_scene(west_a_hair_long, east_as_written, "", "4.5",
                             "[[0.0, -0.5], [6.0, -0.5], [6.0, 1.0], [0.0, 0.0]]", "[5.75, 0.0, 10.0]"));
    // A toe over three slabs, each a hair off its neighbours, and one ending on a slab's corner.
    let third = box_element("far", "[2.0, 0.249975, 5.000025]", "[10.0, -0.249975, 5.000025]");
    joins_closed("a toe over three slabs each a hair off the next",
                 ramps_scene(west_a_hair_long, east_as_written, str(third, ",\n"), "12.0",
                             "[[0.0, -0.5], [6.0, -0.5], [6.0, 1.0], [0.0, 0.0]]", "[6.0, 0.0, 10.0]"));
    // The middle slab of three a hair long and high: its bottom vertex at the toe is 0.127 mm off the
    // straight edge between the toe's ends, which a search by distance would miss.
    joins_closed("a toe over three slabs, the middle one a hair long and high",
                 ramps_scene(box_element("west", "[2.0, 0.25, 5.0]", "[2.0, -0.25, 5.0]"),
                             box_element("east", "[2.0, 0.249955, 5.000045]", "[6.0, -0.249955, 5.000045]"),
                             str(box_element("far", "[2.0, 0.25, 5.0]", "[10.0, -0.25, 5.0]"), ",\n"), "12.0",
                             "[[0.0, -0.5], [6.0, -0.5], [6.0, 1.0], [0.0, 0.0]]", "[6.0, 0.0, 10.0]"));
    refuses_in("a toe ending on the corner between two slabs touches the first", "ramps_slabs.json", ramps_as_written(),
               ramps_scene(west_a_hair_long, east_as_written, "", "4.0", RISE_POINTS, "[6.0, 0.0, 10.0]"),
               "touches slab \"west\" of its paved region beside its toe");
    var c = course::Course { .. };
    let err = loaded("ramps_slabs.json", RISE_AS_WRITTEN, RISE_OFF_BY_A_HAIR, c);
    harness::check(str("paving: a rise moved 0.08 mm out and its bottom 0.08 mm up still joins ", err), err.len == 0);
    var p = paving::Paving { .. };
    harness::check("paving: the rise moved by a hair paves", paving::pave(c, p).len == 0);
    let open = open_edge(c, p);
    harness::check(str("paving: the rise moved by a hair leaves the mesh closed ", open), open.len == 0);
}

// The check made on every region built finds a mesh with a triangle missing, and one with a triangle
// twice, which makes three on an edge.
fn the_closure_check_finds_a_broken_mesh() {
    var c = course::Course { .. };
    harness::check("paving: the ramps fixture loads for the closure check", course_load::read(fixtures::RAMPS_PATH, c).len == 0);
    var p = paving::Paving { .. };
    harness::check("paving: the ramps fixture paves for the closure check", paving::pave(c, p).len == 0);
    let region = p.regions[0];
    harness::check("paving: a region as built is closed", paving::closed(p, region));
    let last = p.triangles[region.first_triangle + region.triangle_count - 1];
    p.triangles.push(last);
    p.materials.push(p.materials[p.materials.len - 1]);
    var doubled = region;
    doubled.triangle_count++;
    harness::check("paving: a region with a triangle twice is not closed", !paving::closed(p, doubled));
    var missing = region;
    missing.triangle_count--;
    harness::check("paving: a region with a triangle missing is not closed", !paving::closed(p, missing));
    // A triangle with a vertex twice has its self-edge crossed once each way: only a check of its own
    // finds it.
    var degenerate = paving::Paving { .. };
    degenerate.vertices.push(float3_0);
    degenerate.vertices.push(frame::UP);
    degenerate.triangles.push(int3 { 0, 0, 1 });
    let flat = paving::Region { first_member: 0, member_count: 0, first_vertex: 0, vertex_count: 2,
                                first_triangle: 0, triangle_count: 1 };
    harness::check("paving: a region of one triangle with a vertex twice is not closed",
                   !paving::closed(degenerate, flat));
}

// A box of the ramps fixture, written as the fixture writes one.
fn box_element(id: const u8[:], half: const u8[:], position: const u8[:]) -> u8[] {
    return str("    { \"id\": \"", id, "\", \"material\": \"dry\",\n      \"shape\": { \"kind\": \"box\", \"half_extents\": ",
               half, " },\n      \"position\": ", position, " }");
}

// The fixture's west and east slabs and its rise, each written out (`west` and `east` as box_element
// writes them), with `more` slabs between them and the rise, each followed by a comma and a newline.
fn ramps_scene(west: const u8[:], east: const u8[:], more: const u8[:], width: const u8[:], points: const u8[:],
               rise_at: const u8[:]) -> u8[] {
    return str(west, ",\n", east, ",\n", more,
               "    { \"id\": \"corner_rise\", \"material\": \"wet\",\n      \"shape\": { \"kind\": \"profile\", \"width\": ", width,
               ", \"points\": ", points, " },\n      \"position\": ", rise_at, " }");
}

fn ramps_as_written() -> u8[] {
    return ramps_scene(box_element("west", "[2.0, 0.25, 5.0]", "[2.0, -0.25, 5.0]"),
                       box_element("east", "[2.0, 0.25, 5.0]", "[6.0, -0.25, 5.0]"), "",
                       "3.8", RISE_POINTS, "[1.9, 0.0, 10.0]");
}

// Loads the ramps fixture with its west and east slabs and its rise replaced by `to`, and expects the
// course to pave with each region closed. Its areas are not summed: slabs a hair apart weld at a seam,
// which moves a slab's corner by up to a weld distance and its area by more than the sums allow.
fn joins_closed(name: const u8[:], to: const u8[:]) {
    var c = course::Course { .. };
    let err = loaded("ramps_slabs.json", ramps_as_written(), to, c);
    harness::check(str("paving: ", name, ": loads ", err), err.len == 0);
    var p = paving::Paving { .. };
    let paved = paving::pave(c, p);
    harness::check(str("paving: ", name, ": paves ", paved), paved.len == 0);
    let open = open_edge(c, p);
    harness::check(str("paving: ", name, ": the mesh is closed ", open), open.len == 0);
}

// Loads the lanes fixture with the lane kicker's shape and position replaced by `to`, and expects it
// refused with an error naming `mentions`.
fn refuses_kicker(name: const u8[:], to: const u8[:], mentions: const u8[:]) {
    refuses_in(name, "lanes.json", kicker("2.0", LANE_KICKER_POINTS, "8.0"), to, mentions);
}

// Loads the lanes fixture, or the ramps fixture if `file` is its part, with `from` replaced by `to`
// in that part, and expects it refused with an error naming `mentions`.
fn refuses_in(name: const u8[:], file: const u8[:], from: const u8[:], to: const u8[:], mentions: const u8[:]) {
    var c = course::Course { .. };
    let err = loaded(file, from, to, c);
    harness::check(str("paving: ", name, ": the mutation applies"), err != NOT_APPLIED);
    harness::check(str("paving: ", name, ": refused naming ", mentions), find(err, mentions) >= 0);
    if find(err, mentions) < 0 { print("     got: ", err); } }

let NOT_APPLIED = "the mutation does not apply";

// Loads the course whose part is `file`, with `from` replaced by `to` in that part: the lanes fixture
// for lanes.json, the ramps fixture for ramps_slabs.json. The error is NOT_APPLIED where `from` is
// not in it.
fn loaded(file: const u8[:], from: const u8[:], to: const u8[:], c: course::Course&) -> u8[] {
    var applied = true;
    let directory = if file == "lanes.json" { "src/tests/fixtures/lanes/" } else { "src/tests/fixtures/paving/" };
    let root = if file == "lanes.json" { "course.json" } else { "ramps.json" };
    fn mutated(path: const u8[:], text: u8[>..]&) -> bool {
        guard read_file(path, text) else { return false; }
        guard path == str(directory, file) else { return true; }
        var once: u8[>..] = [];
        applied = applied && find(text, from) >= 0;
        format_replaced(once, text, from, to);
        text.clear();
        text.append(once);
        return true;
    }
    let err = course_load::load(directory, root, c, mutated);
    return if applied { err } else { NOT_APPLIED };
}

// The ids of the elements in any region, each followed by a space.
fn members(c: const course::Course&, p: const paving::Paving&) -> u8[] {
    var ids: u8[>..] = [];
    for i in c.elements.len {
        if p.region_of[i] != paving::NONE { ids.append(str(c.elements[i].id, " ")); }
    }
    return ids;
}

// Where a region's mesh is open, if anywhere: some edge of its triangles is not crossed once each way.
fn open_edge(c: const course::Course&, p: const paving::Paving&) -> u8[] {
    for r in p.regions {
        let triangles = p.triangles[r.first_triangle..r.first_triangle + r.triangle_count];
        for t in triangles {
            for k in 3 {
                let a = corner(t, k);
                let b = corner(t, (k + 1) % 3);
                if crossings(triangles, a, b) != 1 || crossings(triangles, b, a) != 1 {
                    return str("the region of ", c.elements[p.members[r.first_member]].id, " at vertex ", a);
                }
            }
        }
    }
    return "";
}

// Every edge of a region's triangles is crossed once each way, so the mesh is closed, wound one way
// and has no vertex on another triangle's edge; its tops and its bottoms each add up to its slabs'.
fn regions_are_closed_slabs(name: const u8[:], c: const course::Course&, p: const paving::Paving&) {
    let open = open_edge(c, p);
    var misplaced: u8[>..] = [];
    for r in p.regions {
        let first = c.elements[p.members[r.first_member]].id;
        let corners = paving::region_vertices(p, r);
        let triangles = p.triangles[r.first_triangle..r.first_triangle + r.triangle_count];
        // Each slab's top as its volume over its height in the world, whichever way it is turned.
        var written: f32 = 0.0;
        // A joined profile adds its own level faces, and not to the slabs' sums.
        var extra_tops:    f32 = 0.0;
        var extra_bottoms: f32 = 0.0;
        for m in r.member_count {
            let e = c.elements[p.members[r.first_member + m]];
            if e.shape.kind == course::Kind.Profile {
                let corners = paving::solid(c, e);
                var inside = float3_0;
                for q in corners { inside += q / corners.len as f32; }
                for face in corners.len / 2 + 2 {
                    let outline = paving::face_outline(corners, corners.len / 2, face);
                    // The face's area vector, turned to point out of the solid.
                    var n = float3_0;
                    var middle = float3_0;
                    for k in outline.len {
                        n += cross(outline[k], outline[(k + 1) % outline.len]);
                        middle += outline[k] / outline.len as f32;
                    }
                    if dot(n, middle - inside) < 0.0 { n = -n; }
                    if n.y >= LEVEL * length(n) { extra_tops += length(n) / 2.0; }
                    if -n.y >= LEVEL * length(n) { extra_bottoms += length(n) / 2.0; }
                }
                continue;
            }
            var h = float3_0;
            var high: f32 = -course::MAX_EXTENT;
            var low:  f32 = course::MAX_EXTENT;
            for q in course::points(c, e.shape) {
                h = float3 { max(h.x, q.x), max(h.y, q.y), max(h.z, q.z) };
                let y = physics::transform_point(e.transform, q).y;
                high = max(high, y);
                low = min(low, y);
            }
            written += 8.0 * h.x * h.y * h.z / (high - low);
        }
        var tops:    f32 = 0.0;
        var bottoms: f32 = 0.0;
        for t in triangles {
            let n = cross(corners[t.y] - corners[t.x], corners[t.z] - corners[t.x]);
            if n.y >= LEVEL * length(n) { tops += length(n) / 2.0; }
            if -n.y >= LEVEL * length(n) { bottoms += length(n) / 2.0; }
        }
        if (abs(tops - written - extra_tops) > AREA_SHARE * written
            || abs(bottoms - written - extra_bottoms) > AREA_SHARE * written)
           && misplaced.len == 0 {
            misplaced.append(str("the region of ", first, ": tops ", tops, " m2 and bottoms ", bottoms, " m2, not ",
                                 written, " m2"));
        }
    }
    harness::check(str("paving: ", name, "'s ", p.regions.len, " regions are closed ", open), open.len == 0);
    harness::check(str("paving: ", name, "'s regions cover their slabs' tops and bottoms ", misplaced),
                   misplaced.len == 0);
}

// How many of the triangles run from vertex `a` to vertex `b` along an edge.
fn crossings(triangles: const int3[:], a: i32, b: i32) -> i64 {
    var n = 0;
    for t in triangles {
        for k in 3 {
            if corner(t, k) == a && corner(t, (k + 1) % 3) == b { n++; }
        }
    }
    return n;
}

fn corner(t: int3, k: i64) -> i32 {
    return if k == 0 { t.x } else if k == 1 { t.y } else { t.z };
}
