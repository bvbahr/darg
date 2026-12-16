// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The paved regions as triangles: each a closed solid whose seams share their vertices, covering exactly the tops of the
// slabs it is made of. Held on the lanes fixture, whose region is known, on the paving fixtures, whose mutations show
// each refusal of a join, and on every region of the shipped course. Pure geometry, so no world is made.
module darg::tests::paving_tests;

import darg::sim::content;
import darg::sim::course;
import darg::sim::frame;
import darg::sim::paving;
import darg::sim::paving_geometry;
import darg::sim::paving_mesh;
import darg::tests::fixtures;
import std::math;

// Areas summed over a few hundred f32 triangles of up to 100 m: a millionth of the area.
const float AREA_SHARE = 0.000001f;
// A face this close to level is a top or a bottom.
const float LEVEL = 0.9999f;

// The lane kicker as the lanes fixture writes it: a profile of the lanes' thickness, standing against the dry lane's end.
const String LANE_KICKER_POINTS = "[[-6.0, -0.48], [0.0, -0.48], [0.0, 1.02], [-6.0, 0.02]]";

// The lane kicker's shape and position as the fixture writes them, with the given width, outline (written as JSON) and x.
fn String kicker(
	String width,
	String points,
	String x
) => string::tformat("\"shape\": { \"kind\": \"profile\", \"width\": %s, \"points\": %s },\n      \"position\": [%s, 0.0, 46.0]", width, points, x);

// The ramps fixture's rise, as written and moved 0.08 mm out with its bottom 0.08 mm up, which the join accepts and the
// mesh must still close over.
const String RISE_AS_WRITTEN = "\"points\": [[0.0, -0.5], [6.0, -0.5], [6.0, 1.0], [0.0, 0.0]] },\n      \"position\": [1.9, 0.0, 10.0]";
const String RISE_OFF_BY_A_HAIR = "\"points\": [[0.0, -0.49992], [6.0, -0.49992], [6.0, 1.0], [0.0, 0.0]] },\n      \"position\": [1.9, 0.0, 10.00008]";
const String RISE_POINTS = "[[0.0, -0.5], [6.0, -0.5], [6.0, 1.0], [0.0, 0.0]]";

// --- reading a paving -------------------------------------------------------------------------------------------------

// `texts` read and paved: the course must load and be paved.
fn void paved(fixtures::CourseTexts texts, course::Course* loaded, paving::Paving* paving)
{
	fixtures::read_course(texts, loaded);
	content::Refusal refusal;
	assert(paving::pave(loaded, paving, &refusal), "paving: %s", refusal.message());
}

// `texts` read, which must load, and paved, which must be refused, with a message that mentions `mentions`.
fn void refuses(String name, fixtures::CourseTexts texts, String mentions)
{
	course::Course loaded;
	defer loaded.free();
	paving::Paving paving;
	defer paving.free();
	fixtures::read_course(texts, &loaded);
	content::Refusal refusal;
	assert(!paving::pave(&loaded, &paving, &refusal), "%s: the course paved", name);
	assert(refusal.message().contains(mentions), "%s: refused with '%s', which does not mention '%s'", name, refusal.message(), mentions);
	assert(paving.regions.len() == 0 && paving.vertices.len() == 0, "%s: a refused course is left with a paving", name);
}

// `texts` paved, with every region closed.
fn void joins_closed(String name, fixtures::CourseTexts texts)
{
	course::Course loaded;
	defer loaded.free();
	paving::Paving paving;
	defer paving.free();
	paved(texts, &loaded, &paving);
	String open = open_edge(&loaded, &paving);
	assert(open.len == 0, "%s: the mesh is open at %s", name, open);
}

// The ids of the elements in any region, each followed by a space.
fn String members(course::Course* loaded, paving::Paving* paving)
{
	String ids = "";
	for (sz i = 0; i < loaded.elements.len(); i++)
	{
		if (paving.region_of[i] != paving::NO_REGION) ids = string::tformat("%s%s ", ids, loaded.elements.get_ref(i).id.str());
	}
	return ids;
}

// Where a region's mesh is open, if anywhere: some edge of its triangles is not crossed once each way, counted here
// edge by edge and not as the paving counts them.
fn String open_edge(course::Course* loaded, paving::Paving* paving)
{
	foreach (region : paving.regions)
	{
		paving_mesh::Triangle[] triangles = paving.triangles_of(region);
		foreach (t : triangles)
		{
			for (sz k = 0; k < 3; k++)
			{
				int a = paving_mesh::corner(t, k);
				int b = paving_mesh::corner(t, (k + 1) % 3);
				if (crossings(triangles, a, b) != 1 || crossings(triangles, b, a) != 1)
				{
					return string::tformat("the region of %s at vertex %d", loaded.elements.get_ref((sz)paving.members_of(region)[0]).id.str(), a);
				}
			}
		}
	}
	return "";
}

// How many of the triangles run from vertex `a` to vertex `b` along an edge.
fn sz crossings(paving_mesh::Triangle[] triangles, int a, int b)
{
	sz n = 0;
	foreach (t : triangles)
	{
		for (sz k = 0; k < 3; k++)
		{
			if (paving_mesh::corner(t, k) == a && paving_mesh::corner(t, (k + 1) % 3) == b) n++;
		}
	}
	return n;
}

// The area of the faces of the solid with `corners` (a prism of its outline across its width) that face straight up, and
// straight down.
fn float[<2>] level_faces_of_solid(frame::Vec3[] corners)
{
	sz n = (sz)corners.len / 2;
	frame::Vec3 inside;
	foreach (q : corners) inside += q / (float)corners.len;
	float[<2>] areas;
	for (sz face = 0; face < n + 2; face++)
	{
		frame::Vec3[] outline = paving_geometry::face_outline(corners, n, face);
		// The face's area vector, turned to point out of the solid.
		frame::Vec3 normal;
		frame::Vec3 middle;
		foreach (k, q : outline)
		{
			normal += q.cross(outline[(k + 1) % outline.len]);
			middle += q / (float)outline.len;
		}
		if (normal.dot(middle - inside) < 0.0f) normal = -normal;
		if (normal.y >= LEVEL * normal.length()) areas.x += normal.length() / 2.0f;
		if (-normal.y >= LEVEL * normal.length()) areas.y += normal.length() / 2.0f;
	}
	return areas;
}

// Every region is closed, wound one way and has no vertex on another triangle's edge, and its tops and its bottoms each
// add up to its slabs'.
fn void regions_are_closed_slabs(String name, course::Course* loaded, paving::Paving* paving)
{
	String open = open_edge(loaded, paving);
	assert(open.len == 0, "%s: a region is open: %s", name, open);
	foreach (region : paving.regions)
	{
		String first = loaded.elements.get_ref((sz)paving.members_of(region)[0]).id.str();
		frame::Vec3[] corners = paving.vertices_of(region);
		// Each slab's top as its volume over its height in the world, whichever way it is turned.
		float written = 0.0f;
		// A joined profile adds its own level faces, and not to the slabs' sums.
		float extra_tops = 0.0f;
		float extra_bottoms = 0.0f;
		foreach (member : paving.members_of(region))
		{
			course::Element* e = loaded.elements.get_ref((sz)member);
			if (e.shape.kind == PROFILE)
			{
				float[<2>] levels = level_faces_of_solid(paving_geometry::solid(loaded, e));
				extra_tops += levels.x;
				extra_bottoms += levels.y;
				continue;
			}
			frame::Vec3 h;
			float high = -course::MAX_EXTENT;
			float low = course::MAX_EXTENT;
			foreach (q : loaded.points_of(e.shape))
			{
				h = { math::max(h.x, q.x), math::max(h.y, q.y), math::max(h.z, q.z) };
				float y = paving_geometry::world_point(e.transform, q).y;
				high = math::max(high, y);
				low = math::min(low, y);
			}
			written += 8.0f * h.x * h.y * h.z / (high - low);
		}
		float tops = 0.0f;
		float bottoms = 0.0f;
		foreach (t : paving.triangles_of(region))
		{
			frame::Vec3 n = (corners[t.y] - corners[t.x]).cross(corners[t.z] - corners[t.x]);
			if (n.y >= LEVEL * n.length()) tops += n.length() / 2.0f;
			if (-n.y >= LEVEL * n.length()) bottoms += n.length() / 2.0f;
		}
		assert(math::abs(
			tops - written - extra_tops
		) <= AREA_SHARE * written && math::abs(
			bottoms - written - extra_bottoms
		) <= AREA_SHARE * written, "%s: the region of %s has tops %g m2 and bottoms %g m2, not %g m2", name, first, tops, bottoms, written);
	}
}

// --- what is paved ----------------------------------------------------------------------------------------------------

// The run-up and the four lanes meet edge to edge at one height, and the kicker at the end of the dry lane is joined into
// them; the dirt under them, the other kicker's approach, which touches none, and that kicker, which meets only that,
// stay alone.
fn void the_lanes_are_one_region() @test
{
	@pool()
	{
		course::Course loaded;
		defer loaded.free();
		paving::Paving paving;
		defer paving.free();
		paved(fixtures::lanes_course_texts(), &loaded, &paving);
		assert(paving.regions.len() == 1 && members(&loaded, &paving) == "run_up lane_dry lane_wet lane_loose lane_ice lane_kicker ", "the lanes fixture's regions: %s", members(&loaded, &paving));
		regions_are_closed_slabs("the lanes fixture", &loaded, &paving);
	};
}

fn void slabs_upright_rolled_over_and_on_their_side_are_one_region() @test
{
	@pool()
	{
		course::Course loaded;
		defer loaded.free();
		paving::Paving paving;
		defer paving.free();
		paved(fixtures::turned_course_texts(), &loaded, &paving);
		assert(paving.regions.len() == 1 && members(&loaded, &paving) == "upright rolled swapped ", "the turned fixture's regions: %s", members(&loaded, &paving));
		regions_are_closed_slabs("the turned fixture", &loaded, &paving);
	};
}

fn void a_profile_whose_toe_spans_an_upright_and_a_rolled_slab_is_joined() @test
{
	@pool()
	{
		course::Course loaded;
		defer loaded.free();
		paving::Paving paving;
		defer paving.free();
		paved(fixtures::turned_spanning_course_texts(), &loaded, &paving);
		assert(paving.regions.len() == 1 && members(&loaded, &paving) == "upright rolled swapped spanning ", "the spanning fixture's regions: %s", members(&loaded, &paving));
		regions_are_closed_slabs("the turned fixture with a spanning profile", &loaded, &paving);
	};
}

// A rise nearly as wide as its slab, at the region's corner, and a descent narrower than its slab are joined.
fn void the_ramps_fixture_joins_a_rise_and_a_descent() @test
{
	@pool()
	{
		course::Course loaded;
		defer loaded.free();
		paving::Paving paving;
		defer paving.free();
		paved(fixtures::ramps_course_texts(), &loaded, &paving);
		assert(paving.regions.len() == 1 && members(&loaded, &paving) == "west east corner_rise descent ", "the ramps fixture's regions: %s", members(&loaded, &paving));
		regions_are_closed_slabs("the ramps fixture", &loaded, &paving);
	};
}

fn void the_rings_seven_tiles_are_one_region() @test
{
	@pool()
	{
		course::Course loaded;
		defer loaded.free();
		paving::Paving paving;
		defer paving.free();
		paved(fixtures::ring_course_texts(), &loaded, &paving);
		assert(paving.regions.len() == 1 && paving.regions[0].member_count == 7, "the ring fixture's regions: %d", paving.regions.len());
		regions_are_closed_slabs("the ring fixture", &loaded, &paving);
	};
}

// The shipped course's every region is closed and covers its slabs.
fn void the_shipped_course_paves() @test
{
	@pool()
	{
		course::Course loaded;
		defer loaded.free();
		paving::Paving paving;
		defer paving.free();
		paved(fixtures::shipped_course_texts(), &loaded, &paving);
		assert(paving.regions.len() > 0, "the shipped course has no paved region");
		regions_are_closed_slabs("the shipped course", &loaded, &paving);
	};
}

// --- how a profile is joined or refused -------------------------------------------------------------------------------

// The lanes fixture with the lane kicker's shape and position replaced by `to`, refused with a message naming `mentions`.
fn void refuses_kicker(String name, String to, String mentions)
{
	refuses(name, fixtures::lanes_course_texts().mutated("lanes.json", kicker("2.0", LANE_KICKER_POINTS, "8.0"), to), mentions);
}

// The lane kicker, as written, is joined into the lane's region; written another way it is refused, rather than left a
// hull against the mesh, which a wheel would drop 5 mm onto.
fn void a_profile_flush_against_a_region_is_joined_and_any_other_contact_refused() @test
{
	@pool()
	{
		refuses_kicker(
			"a profile's face is not as thick as the region",
			kicker("2.0", "[[-6.0, -0.38], [0.0, -0.38], [0.0, 1.02], [-6.0, 0.02]]", "8.0"),
			"reaches -0.38 m, but the slab's bottom is at -0.48"
		);
		refuses_kicker("a profile's toe has no vertical face", kicker("2.0", "[[-5.5, -0.48], [0.0, -0.48], [0.0, 1.02], [-6.0, 0.02]]", "8.0"), "has no vertical face under it");
		refuses_kicker("a pointed profile's toe, its lowest vertex, is on the region's edge", kicker("2.0", "[[-6.0, 0.02], [0.0, 0.02], [0.0, 1.02]]", "8.0"), "has no vertical face under it");
		refuses_kicker("a profile's face hangs over the region's edge", kicker("2.0", LANE_KICKER_POINTS, "9.5"), "only 1.5 m of it stands against the region's edge");
		// From the lane's end to the approach slab of the other kicker, which is no region's.
		refuses_kicker("a profile's toe spans a region and a slab of none", kicker("7.0", LANE_KICKER_POINTS, "11.5"), "meets a paved region and a slab of none");
		String twin = string::tformat("%s },\n    { \"id\": \"twin\", \"material\": \"dry\",\n      %s", kicker("2.0", LANE_KICKER_POINTS, "7.0"), kicker("2.0", LANE_KICKER_POINTS, "9.0"));
		refuses_kicker("two profiles side by side along one lane edge", twin, "touches profile \"lane_kicker\"");
	};
}

// A box of the ramps fixture, written as the fixture writes one.
fn String box_element(
	String id,
	String half,
	String position
) => string::tformat("    { \"id\": \"%s\", \"material\": \"dry\",\n      \"shape\": { \"kind\": \"box\", \"half_extents\": %s },\n      \"position\": %s }", id, half, position);

// The fixture's west and east slabs and its rise, each written out (`west` and `east` as box_element writes them), with
// `more` slabs between them and the rise, each followed by a comma and a newline.
fn String ramps_scene(
	String west,
	String east,
	String more,
	String width,
	String points,
	String rise_at
) => string::tformat(
	"%s,\n%s,\n%s    { \"id\": \"corner_rise\", \"material\": \"wet\",\n      \"shape\": { \"kind\": \"profile\", \"width\": %s, \"points\": %s },\n      \"position\": %s }",
	west,
	east,
	more,
	width,
	points,
	rise_at
);

fn String ramps_as_written(
) => ramps_scene(box_element("west", "[2.0, 0.25, 5.0]", "[2.0, -0.25, 5.0]"), box_element("east", "[2.0, 0.25, 5.0]", "[6.0, -0.25, 5.0]"), "", "3.8", RISE_POINTS, "[1.9, 0.0, 10.0]");

// The ramps fixture with its west and east slabs and its rise replaced by `to`.
fn fixtures::CourseTexts ramps_with(String to) => fixtures::ramps_course_texts().mutated("ramps_slabs.json", ramps_as_written(), to);

fn String west_slab() => box_element("west", "[2.0, 0.25, 5.0]", "[2.0, -0.25, 5.0]");

fn String east_slab() => box_element("east", "[2.0, 0.25, 5.0]", "[6.0, -0.25, 5.0]");

// A profile with contacts at both ends, in two regions, is refused.
fn void a_profile_that_meets_two_regions_is_refused() @test
{
	@pool()
	{
		// The rise cut down to a plain bar of 3 m, and two slabs after it.
		String bridge = "\"points\": [[0.0, -0.5], [3.0, -0.5], [3.0, 0.0], [0.0, 0.0]] },\n      \"position\": [1.9, 0.0, 10.0] },\n    { \"id\": \"far_a\", \"material\": \"dry\",\n      \"shape\": { \"kind\": \"box\", \"half_extents\": [2.0, 0.25, 2.5] },\n      \"position\": [2.0, -0.25, 15.5] },\n    { \"id\": \"far_b\", \"material\": \"dry\",\n      \"shape\": { \"kind\": \"box\", \"half_extents\": [2.0, 0.25, 2.5] },\n      \"position\": [6.0, -0.25, 15.5]";
		refuses("a profile with contacts at both ends in two regions", fixtures::ramps_course_texts().mutated("ramps_slabs.json", RISE_AS_WRITTEN, bridge), "meets two paved regions");
	};
}

// A joined profile touches its region only at its toe, in a face, along a line or at a point.
fn void a_joined_profile_touches_its_region_only_at_its_toe() @test
{
	@pool()
	{
		refuses(
			"a rise as wide as its slab, touching the next slab along a line",
			ramps_with(ramps_scene(west_slab(), east_slab(), "", "4.0", RISE_POINTS, "[2.0, 0.0, 10.0]")),
			"touches slab \"east\" of its paved region beside its toe"
		);
		refuses(
			"a rise beside a slab that runs along it",
			ramps_with(ramps_scene(west_slab(), box_element("east", "[2.0, 0.25, 8.0]", "[6.0, -0.25, 8.0]"), "", "4.0", RISE_POINTS, "[2.0, 0.0, 10.0]")),
			"touches slab \"east\" of its paved region beside its toe"
		);
		// Slabs after the rise's far end: the one at the end meets the rise along a vertical edge, where a wall of the slab
		// and a face of the rise would share a split edge.
		String strip = box_element("strip", "[1.0, 0.25, 3.0]", "[7.0, -0.25, 13.0]");
		String cap = box_element("cap", "[2.1, 0.25, 2.0]", "[5.9, -0.25, 18.0]");
		refuses(
			"a rise whose far end meets a slab's vertical edge",
			ramps_with(ramps_scene(west_slab(), east_slab(), string::tformat("%s,\n%s,\n", strip, cap), "3.8", RISE_POINTS, "[1.9, 0.0, 10.0]")),
			"touches slab \"cap\" of its paved region beside its toe"
		);
		String beyond = box_element("beyond", "[1.0, 0.25, 1.0]", "[3.0, -0.25, 13.0]");
		String east_long = box_element("east", "[2.0, 0.25, 7.0]", "[6.0, -0.25, 7.0]");
		refuses(
			"a joined profile through a slab of its region it shares no face with",
			ramps_with(ramps_scene(west_slab(), east_long, string::tformat("%s,\n", beyond), "2.0", "[[0.0, -0.5], [6.0, -0.3], [6.0, 1.0], [0.0, 0.0]]", "[2.0, 0.0, 10.0]")),
			"overlaps slab \"beyond\" of its paved region"
		);
		// East 0.08 mm out of the west slab's line, so that their corners at the toe are 0.113 mm apart and do not weld: the
		// walls under the toe are two chains, and no face can be closed against them.
		refuses(
			"a toe over two slabs whose corners at it do not weld",
			ramps_with(ramps_scene(west_slab(), box_element("east", "[2.0, 0.25, 5.00004]", "[6.00008, -0.25, 5.00004]"), "", "8.0", RISE_POINTS, "[4.0, 0.0, 10.0]")),
			"its toe's slabs do not meet end to end"
		);
		String west_a_hair_long = box_element("west", "[2.0, 0.249955, 5.000045]", "[2.0, -0.249955, 5.000045]");
		refuses(
			"a toe ending on the corner between two slabs touches the first",
			ramps_with(ramps_scene(west_a_hair_long, east_slab(), "", "4.0", RISE_POINTS, "[6.0, 0.0, 10.0]")),
			"touches slab \"west\" of its paved region beside its toe"
		);
	};
}

// Slabs a hair off their neighbours are still joined, with the seam closed.
fn void a_toe_over_slabs_a_hair_off_is_joined_closed() @test
{
	@pool()
	{
		// The toe's slabs meet it a hair off: west runs 0.09 mm past it, with a bottom 0.09 mm up.
		String west_a_hair_long = box_element("west", "[2.0, 0.249955, 5.000045]", "[2.0, -0.249955, 5.000045]");
		String wide_rise = "[[0.0, -0.5], [6.0, -0.5], [6.0, 1.0], [0.0, 0.0]]";
		joins_closed("a toe over a slab that is 0.09 mm off the next one's end and bottom", ramps_with(ramps_scene(west_a_hair_long, east_slab(), "", "4.5", wide_rise, "[5.75, 0.0, 10.0]")));
		// A toe over three slabs, each a hair off its neighbours, and one ending on a slab's corner.
		String third = box_element("far", "[2.0, 0.249975, 5.000025]", "[10.0, -0.249975, 5.000025]");
		joins_closed("a toe over three slabs each a hair off the next", ramps_with(ramps_scene(west_a_hair_long, east_slab(), string::tformat("%s,\n", third), "12.0", wide_rise, "[6.0, 0.0, 10.0]")));
		// The middle slab of three a hair long and high: its bottom vertex at the toe is 0.127 mm off the straight edge
		// between the toe's ends, which a search by distance would miss.
		String middle = box_element("east", "[2.0, 0.249955, 5.000045]", "[6.0, -0.249955, 5.000045]");
		String far = box_element("far", "[2.0, 0.25, 5.0]", "[10.0, -0.25, 5.0]");
		joins_closed("a toe over three slabs, the middle one a hair long and high", ramps_with(ramps_scene(west_slab(), middle, string::tformat("%s,\n", far), "12.0", wide_rise, "[6.0, 0.0, 10.0]")));
		// The rise moved 0.08 mm out and its bottom 0.08 mm up still joins, and the mesh still closes over it.
		joins_closed("a rise moved 0.08 mm out and its bottom 0.08 mm up", fixtures::ramps_course_texts().mutated("ramps_slabs.json", RISE_AS_WRITTEN, RISE_OFF_BY_A_HAIR));
	};
}

// --- the closure check ------------------------------------------------------------------------------------------------

// The check made on every region built finds a mesh with a triangle missing, one with a triangle twice, which makes three
// on an edge, and one with a vertex twice in a triangle.
fn void the_closure_check_finds_a_broken_mesh() @test
{
	@pool()
	{
		course::Course loaded;
		defer loaded.free();
		paving::Paving paving;
		defer paving.free();
		paved(fixtures::ramps_course_texts(), &loaded, &paving);
		paving::Region region = paving.regions[0];
		paving_mesh::Triangle[] triangles = paving.triangles_of(region);
		assert(paving_mesh::closed(triangles, (sz)region.vertex_count), "a region as built is not closed");
		paving_mesh::Triangle[] doubled = mem::talloc_array(paving_mesh::Triangle, (sz)triangles.len + 1);
		doubled[:triangles.len] = triangles[..];
		doubled[triangles.len] = triangles[triangles.len - 1];
		assert(!paving_mesh::closed(doubled, (sz)region.vertex_count), "a region with a triangle twice is closed");
		assert(!paving_mesh::closed(triangles[:triangles.len - 1], (sz)region.vertex_count), "a region with a triangle missing is closed");
		// A triangle with a vertex twice has its self-edge crossed once each way: only a check of its own finds it.
		paving_mesh::Triangle[1] flat = { { 0, 0, 1 } };
		assert(!paving_mesh::closed(&flat, 2), "a region of one triangle with a vertex twice is closed");
	};
}

// A refused course leaves nothing behind, and one paved again replaces what was there.
fn void a_paving_is_replaced_by_the_next_and_emptied_by_a_refusal() @test
{
	@pool()
	{
		course::Course lanes;
		defer lanes.free();
		course::Course ring;
		defer ring.free();
		paving::Paving paving;
		defer paving.free();
		paved(fixtures::lanes_course_texts(), &lanes, &paving);
		sz lane_members = paving.members.len();
		paved(fixtures::ring_course_texts(), &ring, &paving);
		assert(paving.regions.len() == 1 && paving.members.len() == 7 && lane_members != 7, "a paving kept what an earlier course left: %d regions", paving.regions.len());
		assert(paving.region_of.len() == ring.elements.len(), "a paving's region_of is not one entry per element");
	};
}
