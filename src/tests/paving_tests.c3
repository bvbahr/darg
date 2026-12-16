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
import darg::sim::paving_slab;
import darg::tests::fixtures;
import std::math;

// Areas summed over a few hundred f32 triangles of up to 100 m: a millionth of the area.
const float AREA_SHARE = 0.000001f;
// Volumes summed in double from coordinates of f32: ten times that.
const double VOLUME_SHARE = 0.00001;
// A face this close to level is a top or a bottom.
const float LEVEL = 0.9999f;

// The shipped course's regions as its slabs make them (the walls, the run-up with the lanes, the pad, and the roll's three),
// and the elements in them: a change to the course that changes these changes this on purpose.
const sz SHIPPED_REGIONS = 4;
const String SHIPPED_MEMBERS = "wall_south wall_north wall_west wall_east runup lane_dry lane_wet lane_loose lane_ice gravel_trap pad_west pad_wet_stripe pad_middle pad_south pad_ice_patch pad_north pad_east roll_lead_in roll_ice_lane roll_run_out ";

// The file of the ramps fixture's elements.
const String RAMPS_FILE = "ramps_slabs.json";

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

// `texts` read, which must load, and paved into a paving that holds another course's regions, which must be refused as the
// record `id` of the file `file`, for the reason `cause` (as the start of what the message says), and leave the paving
// empty.
fn void refuses(String name, fixtures::CourseTexts texts, String file, String id, String cause)
{
	course::Course earlier;
	defer earlier.free();
	paving::Paving paving;
	defer paving.free();
	paved(fixtures::lanes_course_texts(), &earlier, &paving);
	refuses_into(name, texts, &paving, file, id, cause);
}

// As `refuses`, into `paving`, which holds the regions of another course.
fn void refuses_into(String name, fixtures::CourseTexts texts, paving::Paving* paving, String file, String id, String cause)
{
	course::Course loaded;
	defer loaded.free();
	assert(paving.regions.len() > 0, "%s: the course paved before has no region", name);
	fixtures::read_course(texts, &loaded);
	content::Refusal refusal;
	assert(!paving::pave(&loaded, paving, &refusal), "%s: the course paved", name);
	String message = refusal.message();
	String where = string::tformat("course: %s: ", file);
	String what = string::tformat("\"%s\": %s", id, cause);
	assert(message.starts_with(where) && message.contains(what), "%s: refused with '%s', not as '%s...%s'", name, message, where, what);
	assert(paving.regions.len() == 0 && paving.members.len() == 0 && paving.region_of.len() == 0 && paving.vertices.len() == 0 && paving.triangles.len() == 0
		&& paving.materials.len() == 0, "%s: a refused course leaves a paving behind", name);
}

// `texts` paved, with every region closed and in one piece, and exactly the elements `expected` (each followed by a space)
// in a region.
fn void joins_closed(String name, fixtures::CourseTexts texts, String expected)
{
	course::Course loaded;
	defer loaded.free();
	paving::Paving paving;
	defer paving.free();
	paved(texts, &loaded, &paving);
	String open = open_edge(&loaded, &paving);
	assert(open.len == 0, "%s: the mesh is open at %s", name, open);
	assert(members(&loaded, &paving) == expected, "%s: paved %s, not %s", name, members(&loaded, &paving), expected);
	foreach (region : paving.regions) assert(pieces(&paving, region) == 1, "%s: a region is %d pieces", name, pieces(&paving, region));
}

// How many pieces the region's triangles make, joined where they share a vertex.
fn sz pieces(paving::Paving* paving, paving::Region region)
{
	sz[] group = mem::talloc_array(sz, (sz)region.vertex_count);
	foreach (i, &g : group) *g = (sz)i;
	foreach (t : paving.triangles_of(region))
	{
		for (sz k = 1; k < 3; k++)
		{
			sz a = root_of(group, (sz)paving_mesh::corner(t, 0));
			sz b = root_of(group, (sz)paving_mesh::corner(t, k));
			group[math::max(a, b)] = math::min(a, b);
		}
	}
	sz count = 0;
	foreach (i, g : group)
	{
		if (root_of(group, (sz)i) == (sz)i) count++;
	}
	return count;
}

fn sz root_of(sz[] group, sz i)
{
	sz r = i;
	while (group[r] != r) r = group[r];
	return r;
}

// The volume the region's triangles enclose, positive where they face out, summed in double.
fn double enclosed_volume(paving::Paving* paving, paving::Region region)
{
	frame::Vec3[] corners = paving.vertices_of(region);
	double total = 0.0;
	foreach (t : paving.triangles_of(region))
	{
		double[<3>] a = (double[<3>])corners[t.x];
		double[<3>] b = (double[<3>])corners[t.y];
		double[<3>] c = (double[<3>])corners[t.z];
		total += (a[0] * (b[1] * c[2] - b[2] * c[1]) - a[1] * (b[0] * c[2] - b[2] * c[0]) + a[2] * (b[0] * c[1] - b[1] * c[0])) / 6.0;
	}
	return total;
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

// The volume of the solid with `corners` (a prism of its outline across its width, the outline first), in double.
fn double prism_volume(frame::Vec3[] corners)
{
	sz n = (sz)corners.len / 2;
	double[<3>] area;
	for (sz k = 1; k + 1 < n; k++)
	{
		frame::Vec3 turned = (corners[k] - corners[0]).cross(corners[k + 1] - corners[0]);
		area += (double[<3>])turned / 2.0;
	}
	double width = (double)(corners[n] - corners[0]).length();
	return math::sqrt(area[0] * area[0] + area[1] * area[1] + area[2] * area[2]) * width;
}

// Every region is closed, in one piece and wound to face out, and its tops and its bottoms each add up to its slabs', and
// its volume to its slabs' and its joined profiles'.
fn void regions_are_closed_slabs(String name, course::Course* loaded, paving::Paving* paving)
{
	String open = open_edge(loaded, paving);
	assert(open.len == 0, "%s: a region is open: %s", name, open);
	foreach (region : paving.regions)
	{
		String first = loaded.elements.get_ref((sz)paving.members_of(region)[0]).id.str();
		frame::Vec3[] corners = paving.vertices_of(region);
		assert(pieces(paving, region) == 1, "%s: the region of %s is %d pieces, whose seams share no vertices", name, first, pieces(paving, region));
		double volume = 0.0;
		double profiles = 0.0;
		// Each slab's top as its volume over its height in the world, whichever way it is turned.
		double written = 0.0;
		// A joined profile adds its own level faces, and not to the slabs' sums.
		double extra_tops = 0.0;
		double extra_bottoms = 0.0;
		foreach (member : paving.members_of(region))
		{
			course::Element* e = loaded.elements.get_ref((sz)member);
			if (e.shape.kind == PROFILE)
			{
				frame::Vec3[] solid = paving_geometry::solid(loaded, e);
				float[<2>] levels = level_faces_of_solid(solid);
				extra_tops += (double)levels.x;
				extra_bottoms += (double)levels.y;
				profiles += prism_volume(solid);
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
			written += (double)(8.0f * h.x * h.y * h.z / (high - low));
			volume += 8.0 * (double)h.x * (double)h.y * (double)h.z;
		}
		double tops = 0.0;
		double bottoms = 0.0;
		foreach (t : paving.triangles_of(region))
		{
			frame::Vec3 n = (corners[t.y] - corners[t.x]).cross(corners[t.z] - corners[t.x]);
			if (n.y >= LEVEL * n.length()) tops += (double)(n.length() / 2.0f);
			if (-n.y >= LEVEL * n.length()) bottoms += (double)(n.length() / 2.0f);
		}
		assert(math::abs(
			tops - written - extra_tops
		) <= AREA_SHARE * written && math::abs(
			bottoms - written - extra_bottoms
		) <= AREA_SHARE * written, "%s: the region of %s has tops %g m2 and bottoms %g m2, not %g m2", name, first, tops, bottoms, written);
		// Wound to face out, the triangles enclose the slabs' volume and each joined profile's on top of it (the profiles
		// overlap neither the slabs nor each other).
		double enclosed = enclosed_volume(paving, region);
		assert(math::abs(
			enclosed - volume - profiles
		) <= VOLUME_SHARE
			* (volume
				+ profiles), "%s: the region of %s encloses %g m3 where its slabs and profiles have %g m3 and %g m3: it is wound inside out or open to the outside", name, first, enclosed, volume, profiles);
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
		assert(paving.regions.len() == SHIPPED_REGIONS && members(&loaded, &paving) == SHIPPED_MEMBERS, "the shipped course's regions: %d, of %s", paving.regions.len(), members(&loaded, &paving));
		regions_are_closed_slabs("the shipped course", &loaded, &paving);
	};
}

// --- how a profile is joined or refused -------------------------------------------------------------------------------

// The lanes fixture with the lane kicker's shape and position replaced by `to`, refused as the record `id` for `cause`.
fn void refuses_kicker(String name, String to, String id, String cause)
{
	refuses(name, fixtures::lanes_course_texts().mutated("lanes.json", kicker("2.0", LANE_KICKER_POINTS, "8.0"), to), "lanes.json", id, cause);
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
			"lane_kicker",
			"its face at the top of \"lane_dry\" reaches -0.38 m, but the slab's bottom is at -0.48"
		);
		refuses_kicker(
			"a profile's toe has no vertical face",
			kicker("2.0", "[[-5.5, -0.48], [0.0, -0.48], [0.0, 1.02], [-6.0, 0.02]]", "8.0"),
			"lane_kicker",
			"its edge at the top of \"lane_dry\" has no vertical face under it"
		);
		refuses_kicker(
			"a pointed profile's toe, its lowest vertex, is on the region's edge",
			kicker("2.0", "[[-6.0, 0.02], [0.0, 0.02], [0.0, 1.02]]", "8.0"),
			"lane_kicker",
			"its edge at the top of \"lane_dry\" has no vertical face under it"
		);
		refuses_kicker(
			"a profile's face hangs over the region's edge",
			kicker("2.0", LANE_KICKER_POINTS, "9.5"),
			"lane_kicker",
			"its face at the top of a paved region is 2 m along, but only 1.5 m of it stands against the region's edge"
		);
		// From the lane's end to the approach slab of the other kicker, which is no region's.
		refuses_kicker("a profile's toe spans a region and a slab of none", kicker("7.0", LANE_KICKER_POINTS, "11.5"), "lane_kicker", "its edge meets a paved region and a slab of none");
		String twin = string::tformat("%s },\n    { \"id\": \"twin\", \"material\": \"dry\",\n      %s", kicker("2.0", LANE_KICKER_POINTS, "7.0"), kicker("2.0", LANE_KICKER_POINTS, "9.0"));
		refuses_kicker("two profiles side by side along one lane edge", twin, "twin", "touches profile \"lane_kicker\"");
		// Raised 0.01 m, the kicker's face still touches the lane's end but no vertex of it is at the lane's height: it finds
		// no toe, and is refused for what it touches.
		refuses_kicker(
			"a profile raised off the lane's height, its face against the lane's end",
			string::tformat("\"shape\": { \"kind\": \"profile\", \"width\": 2.0, \"points\": %s },\n      \"position\": [8.0, 0.01, 46.0]", LANE_KICKER_POINTS),
			"lane_kicker",
			"touches slab \"lane_dry\" of a paved region without standing flush against its edge"
		);
	};
}

// A box of the ramps fixture, written as the fixture writes one.
fn String box_element(
	String id,
	String half,
	String position
) => string::tformat("    { \"id\": \"%s\", \"material\": \"dry\",\n      \"shape\": { \"kind\": \"box\", \"half_extents\": %s },\n      \"position\": %s }", id, half, position);

// A box of the ramps fixture turned by `rotation` (degrees about x, y and z).
fn String turned_box_element(
	String id,
	String half,
	String position,
	String rotation
) => string::tformat(
	"    { \"id\": \"%s\", \"material\": \"dry\",\n      \"shape\": { \"kind\": \"box\", \"half_extents\": %s },\n      \"position\": %s, \"rotation_deg\": %s }",
	id,
	half,
	position,
	rotation
);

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
		refuses("a profile with contacts at both ends in two regions", fixtures::ramps_course_texts()
			.mutated("ramps_slabs.json", RISE_AS_WRITTEN, bridge), "ramps_slabs.json", "corner_rise", "meets two paved regions");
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
			RAMPS_FILE,
			"corner_rise",
			"touches slab \"east\" of its paved region beside its toe"
		);
		refuses(
			"a rise beside a slab that runs along it",
			ramps_with(ramps_scene(west_slab(), box_element("east", "[2.0, 0.25, 8.0]", "[6.0, -0.25, 8.0]"), "", "4.0", RISE_POINTS, "[2.0, 0.0, 10.0]")),
			RAMPS_FILE,
			"corner_rise",
			"touches slab \"east\" of its paved region beside its toe"
		);
		// Slabs after the rise's far end: the one at the end meets the rise along a vertical edge, where a wall of the slab
		// and a face of the rise would share a split edge.
		String strip = box_element("strip", "[1.0, 0.25, 3.0]", "[7.0, -0.25, 13.0]");
		String cap = box_element("cap", "[2.1, 0.25, 2.0]", "[5.9, -0.25, 18.0]");
		refuses(
			"a rise whose far end meets a slab's vertical edge",
			ramps_with(ramps_scene(west_slab(), east_slab(), string::tformat("%s,\n%s,\n", strip, cap), "3.8", RISE_POINTS, "[1.9, 0.0, 10.0]")),
			RAMPS_FILE,
			"corner_rise",
			"touches slab \"cap\" of its paved region beside its toe"
		);
		String beyond = box_element("beyond", "[1.0, 0.25, 1.0]", "[3.0, -0.25, 13.0]");
		String east_long = box_element("east", "[2.0, 0.25, 7.0]", "[6.0, -0.25, 7.0]");
		refuses(
			"a joined profile through a slab of its region it shares no face with",
			ramps_with(ramps_scene(west_slab(), east_long, string::tformat("%s,\n", beyond), "2.0", "[[0.0, -0.5], [6.0, -0.3], [6.0, 1.0], [0.0, 0.0]]", "[2.0, 0.0, 10.0]")),
			RAMPS_FILE,
			"corner_rise",
			"overlaps slab \"beyond\" of its paved region"
		);
		// East 0.08 mm out of the west slab's line, so that their corners at the seam are 0.113 mm apart and do not weld: they
		// would stand as two closed solids side by side, with or without a toe over them.
		String shifted_east = box_element("east", "[2.0, 0.25, 5.00004]", "[6.00008, -0.25, 5.00004]");
		refuses(
			"a toe over two slabs whose corners at it do not weld",
			ramps_with(ramps_scene(west_slab(), shifted_east, "", "8.0", RISE_POINTS, "[4.0, 0.0, 10.0]")),
			RAMPS_FILE,
			"west",
			"meets \"east\" edge to edge, but its corners there are further than"
		);
		refuses(
			"two slabs whose corners at their seam do not weld, with no profile over them",
			ramps_with(ramps_scene(west_slab(), box_element("east", "[2.0, 0.25, 5.0]", "[6.00008, -0.25, 5.00008]"), "", "3.8", RISE_POINTS, "[1.9, 0.0, 10.0]")),
			RAMPS_FILE,
			"west",
			"meets \"east\" edge to edge, but its corners there are further than"
		);
		refuses(
			"two slabs that overlap at the height of their tops",
			ramps_with(ramps_scene(west_slab(), box_element("east", "[2.0, 0.25, 5.0]", "[5.0, -0.25, 5.0]"), "", "3.8", RISE_POINTS, "[1.9, 0.0, 10.0]")),
			RAMPS_FILE,
			"west",
			"overlaps element \"east\" at the height of its top"
		);
		refuses(
			"two slabs that meet edge to edge with unequal bottoms",
			ramps_with(ramps_scene(west_slab(), box_element("east", "[2.0, 0.3, 5.0]", "[6.0, -0.3, 5.0]"), "", "3.8", RISE_POINTS, "[1.9, 0.0, 10.0]")),
			RAMPS_FILE,
			"west",
			"meets element \"east\" edge to edge at its top, but its bottom is at"
		);
		// The rise's far wall at z = 16 stands against two slabs of one region, with no vertex of the rise at their height
		// there: it finds no toe, and is refused for what it touches.
		String far_a = box_element("far_a", "[2.0, 0.25, 2.0]", "[2.0, -0.25, 18.0]");
		String far_b = box_element("far_b", "[2.0, 0.25, 2.0]", "[6.0, -0.25, 18.0]");
		refuses(
			"a joined profile's wall against another region",
			ramps_with(ramps_scene(west_slab(), east_slab(), string::tformat("%s,\n%s,\n", far_a, far_b), "3.8", RISE_POINTS, "[1.9, 0.0, 10.0]")),
			RAMPS_FILE,
			"corner_rise",
			"touches slab \"far_a\" of a paved region without standing flush against its edge"
		);
		// The same against one slab alone, which is no region's: the joined rise would stand against a region and a hull.
		refuses(
			"a joined profile's wall against a slab of none",
			ramps_with(ramps_scene(west_slab(), east_slab(), string::tformat("%s,\n", far_a), "3.8", RISE_POINTS, "[1.9, 0.0, 10.0]")),
			RAMPS_FILE,
			"corner_rise",
			"touches slab \"far_a\", which is no region's, as well as a paved region"
		);
		// The slab turned 0.005 degrees about its centre, at the rise's width: its near wall crosses the rise's far wall by
		// 0.166 mm at one end and stands within the weld across much of it, so the rise is neither clear of it nor buried
		// in it as the dirt under a region is.
		String angled = turned_box_element("far_a", "[2.0, 0.25, 2.0]", "[1.9, -0.25, 18.0]", "[0.0, 0.005, 0.0]");
		refuses(
			"a joined profile's wall crossing a slab of none a hair",
			ramps_with(ramps_scene(west_slab(), east_slab(), string::tformat("%s,\n", angled), "3.8", RISE_POINTS, "[1.9, 0.0, 10.0]")),
			RAMPS_FILE,
			"corner_rise",
			"touches slab \"far_a\", which is no region's, as well as a paved region"
		);
		// A slab over the rise, whose bottom cuts into its top from above and whose top is clear of it, holds nothing up.
		refuses(
			"a joined profile under a slab of none",
			ramps_with(ramps_scene(west_slab(), east_slab(), string::tformat("%s,\n", box_element("roof", "[2.0, 0.25, 3.5]", "[1.9, 1.1, 13.0]")), "3.8", RISE_POINTS, "[1.9, 0.0, 10.0]")),
			RAMPS_FILE,
			"corner_rise",
			"touches slab \"roof\", which is no region's, as well as a paved region"
		);
		// A slab 0.25 m deep turned 0.01 degrees is a slab, and its real bottom edge, not the one a level slab would have
		// under its top, is 0.056 mm from the rise's wall.
		String tipped = turned_box_element("far_a", "[2.0, 0.25, 0.125]", "[1.9, 0.25, 16.12510]", "[0.01, 0.0, 0.0]");
		refuses(
			"a joined profile's wall against the real edge of a slab of none",
			ramps_with(ramps_scene(west_slab(), east_slab(), string::tformat("%s,\n", tipped), "3.8", RISE_POINTS, "[1.9, 0.0, 10.0]")),
			RAMPS_FILE,
			"corner_rise",
			"touches slab \"far_a\", which is no region's, as well as a paved region"
		);
		// A toe that passes the join's tolerance by 0.09 mm and is clear of a slab of none by 0.14 mm as written is snapped
		// to the region's edge, where its lower edge lies on the slab's top and the slab does not hold the rise up.
		String tucked = box_element("tucked", "[1.0, 0.25, 0.5]", "[1.9, -0.75, 9.50003]");
		refuses(
			"a toe snapped onto a slab of none",
			ramps_with(ramps_scene(west_slab(), east_slab(), string::tformat("%s,\n", tucked), "3.8", "[[0.00009, -0.5], [6.0, -0.5], [6.0, 1.0], [0.0, 0.0]]", "[1.9, 0.0, 10.00008]")),
			RAMPS_FILE,
			"corner_rise",
			"touches slab \"tucked\", which is no region's, as well as a paved region"
		);
		// Five slabs whose bottoms differ by a hair put vertices along the toe between its ends, and the bottom face's fan
		// from its hub to the one of them at the far end runs into a slab of none that the toe's four corners clear by 0.12 mm.
		// The second slab of none covers the whole rise and reaches below the toe's corners, but not below the vertex the fan
		// goes to, so what it holds up is judged by the emitted vertices and not by the corners.
		String[2] fans = { box_element("under_the_fan", "[0.3, 0.25, 0.3]", "[6.0, -0.75004, 10.4]"), box_element("under_the_fan", "[5.0, 0.125, 3.0]", "[5.0, -0.37494, 13.0]") };
		foreach (fan : fans)
		{
			String steps = string::tformat(
				"%s,\n%s,\n%s,\n%s,\n",
				box_element("step_3", "[1.0, 0.25, 5.0]", "[3.0, -0.25, 5.0]"),
				box_element("step_5", "[1.0, 0.25004, 5.0]", "[5.0, -0.25004, 5.0]"),
				box_element("step_7", "[1.0, 0.25, 5.0]", "[7.0, -0.25, 5.0]"),
				fan
			);
			refuses(
				"a toe's fan running into a slab of none",
				ramps_with(
					ramps_scene(
						box_element("west", "[1.0, 0.24996, 5.0]", "[1.0, -0.24996, 5.0]"),
						box_element("east", "[1.0, 0.24996, 5.0]", "[9.0, -0.24996, 5.0]"),
						steps,
						"10.0",
						"[[0.0, -0.5], [6.0, -0.49992], [6.0, 1.0], [0.0, 0.0]]",
						"[5.0, 0.0, 10.0]"
					)
				),
				RAMPS_FILE,
				"corner_rise",
				"touches slab \"under_the_fan\", which is no region's, as well as a paved region"
			);
		}
		// A slab of none under the rise that cuts through its ride surface halfway up, and one tilted so that the emitted
		// bottom reaches 0.16 mm below its underside, hold nothing up; a small box inside the rise's own approach, which no
		// emitted triangle touches, is none of the mesh's business.
		String[2] under = {
			box_element("through_rise", "[2.0, 0.625, 3.5]", "[1.9, -0.125, 13.0]"),
			turned_box_element("tilted_support", "[2.0, 0.125, 3.5]", "[1.9, -0.37488, 13.0]", "[0.0, 0.0, 0.0012]"),
		};
		String[2] under_causes = {
			"touches slab \"through_rise\", which is no region's, as well as a paved region",
			"touches slab \"tilted_support\", which is no region's, as well as a paved region"
		};
		foreach (k, slab : under)
		{
			refuses(
				"a slab of none that does not hold the rise up",
				ramps_with(ramps_scene(west_slab(), east_slab(), string::tformat("%s,\n", slab), "3.8", RISE_POINTS, "[1.9, 0.0, 10.0]")),
				RAMPS_FILE,
				"corner_rise",
				under_causes[k]
			);
		}
		// A support whose near-vertical face (normal y 0.0008, under the ride surface's slope) is entered by 0.48 mm, and one
		// whose face is entered by 0.08 mm along its normal though the support stands 40 mm above the toe: the overlap
		// along a normal, within SAT's margin, sees neither, and the plane test on the support's top does.
		String[2] steep_supports = {
			box_element("support", "[2.0, 0.6, 3.5]", "[1.9, 0.0, 13.5]"),
			box_element("support", "[2.0, 0.3, 3.5]", "[1.9, -0.26, 13.5]"),
		};
		String[2] steep_points = {
			"[[0.0, -0.5], [6.0, -0.5], [6.0, 1.0], [0.0008, 1.0], [0.0, 0.0]]",
			"[[0.0, -0.5], [6.0, -0.5], [6.0, 1.0], [0.002, 1.0], [0.0, 0.0]]",
		};
		foreach (k, slab : steep_supports)
		{
			refuses(
				"a slab of none rising above a steep face's toe",
				ramps_with(ramps_scene(west_slab(), east_slab(), string::tformat("%s,\n", slab), "3.8", steep_points[k], "[1.9, 0.0, 10.0]")),
				RAMPS_FILE,
				"corner_rise",
				"touches slab \"support\", which is no region's, as well as a paved region"
			);
		}
		// A slab pitched 0.0043 degrees, level within the weld on top, whose near side retreats going down: seen from above
		// the toe is over its top face, but its bottom edge protrudes 0.128 mm through the side.
		String retreating = turned_box_element("retreating_support", "[2.0, 0.25, 0.6]", "[1.9, -0.26, 10.60011]", "[-0.0043, 0.0, 0.0]");
		refuses(
			"a slab of none whose side retreats under the toe",
			ramps_with(ramps_scene(west_slab(), east_slab(), string::tformat("%s,\n", retreating), "3.8", "[[0.0, -0.5], [1.0, -0.5], [1.0, 0.2], [0.0, 0.0]]", "[1.9, 0.0, 10.0]")),
			RAMPS_FILE,
			"corner_rise",
			"touches slab \"retreating_support\", which is no region's, as well as a paved region"
		);
		course::Course approached;
		defer approached.free();
		paving::Paving approach_paving;
		defer approach_paving.free();
		String approach = string::tformat("%s,\n", box_element("inside_approach", "[0.5, 0.1, 0.1]", "[1.9, -0.25, 9.95]"));
		paved(ramps_with(ramps_scene(west_slab(), east_slab(), approach, "3.8", RISE_POINTS, "[1.9, 0.0, 10.0]")), &approached, &approach_paving);
		assert(approach_paving.regions.len() == 1, "a box the rise's mesh does not touch was refused");
		String west_a_hair_long = box_element("west", "[2.0, 0.249955, 5.000045]", "[2.0, -0.249955, 5.000045]");
		refuses(
			"a toe ending on the corner between two slabs touches the first",
			ramps_with(ramps_scene(west_a_hair_long, east_slab(), "", "4.0", RISE_POINTS, "[6.0, 0.0, 10.0]")),
			RAMPS_FILE,
			"corner_rise",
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
		joins_closed(
			"a toe over a slab that is 0.09 mm off the next one's end and bottom",
			ramps_with(ramps_scene(west_a_hair_long, east_slab(), "", "4.5", wide_rise, "[5.75, 0.0, 10.0]")),
			"west east corner_rise descent "
		);
		// A toe over three slabs, each a hair off its neighbours, and one ending on a slab's corner.
		String third = box_element("far", "[2.0, 0.249975, 5.000025]", "[10.0, -0.249975, 5.000025]");
		joins_closed(
			"a toe over three slabs each a hair off the next",
			ramps_with(ramps_scene(west_a_hair_long, east_slab(), string::tformat("%s,\n", third), "12.0", wide_rise, "[6.0, 0.0, 10.0]")),
			"west east far corner_rise descent "
		);
		// The middle slab of three a hair long and high: its bottom vertex at the toe is 0.127 mm off the straight edge
		// between the toe's ends, which a search by distance would miss.
		String middle = box_element("east", "[2.0, 0.249955, 5.000045]", "[6.0, -0.249955, 5.000045]");
		String far = box_element("far", "[2.0, 0.25, 5.0]", "[10.0, -0.25, 5.0]");
		joins_closed(
			"a toe over three slabs, the middle one a hair long and high",
			ramps_with(ramps_scene(west_slab(), middle, string::tformat("%s,\n", far), "12.0", wide_rise, "[6.0, 0.0, 10.0]")),
			"west east far corner_rise descent "
		);
		// The rise moved 0.08 mm out and its bottom 0.08 mm up still joins, and the mesh still closes over it.
		joins_closed("a rise moved 0.08 mm out and its bottom 0.08 mm up", fixtures::ramps_course_texts()
			.mutated("ramps_slabs.json", RISE_AS_WRITTEN, RISE_OFF_BY_A_HAIR), "west east corner_rise descent ");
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
		// A refused course empties the ring's paving it is paved into.
		refuses_into(
			"a course refused into a paving that holds the ring's",
			ramps_with(ramps_scene(west_slab(), box_element("east", "[2.0, 0.25, 5.0]", "[5.0, -0.25, 5.0]"), "", "3.8", RISE_POINTS, "[1.9, 0.0, 10.0]")),
			&paving,
			RAMPS_FILE,
			"west",
			"overlaps element \"east\""
		);
	};
}

// --- a course of many profiles ----------------------------------------------------------------------------------------

// A strip of `count` tiles, each with a profile standing against its end: every one a joint, and every pair of them
// compared by the checks.
fn String strip_of_tiles(
	String count
) => part_of(
	string::tformat(
		"    { \"id\": \"tile\", \"material\": \"dry\",\n      \"shape\": { \"kind\": \"box\", \"half_extents\": [1.0, 0.25, 1.0] },\n      \"position\": [1.0, -0.25, 1.0], \"repeat\": { \"count\": %s, \"step\": [2.0, 0.0, 0.0] } },\n    { \"id\": \"bump\", \"material\": \"dry\",\n      \"shape\": { \"kind\": \"profile\", \"width\": 1.8, \"points\": [[0.0, -0.5], [3.0, -0.5], [3.0, 0.5], [0.0, 0.0]] },\n      \"position\": [1.0, 0.0, 2.0], \"repeat\": { \"count\": %s, \"step\": [2.0, 0.0, 0.0] } }\n",
		count,
		count
	)
);

// A part file of one dry material and the written `elements`, with a start on the first tile's ground.
fn String part_of(
	String elements
) => string::tformat(
	"{\n  \"materials\": [ { \"id\": \"dry\", \"friction\": 0.9, \"restitution\": 0.0, \"rolling_resistance\": 0.0, \"color\": [0.4, 0.4, 0.4] } ],\n  \"elements\": [\n%s  ],\n  \"markers\": [],\n  \"starts\": [ { \"id\": \"first\", \"note\": \"on the first tile\", \"position\": [1.0, 0.0, 1.0], \"yaw_deg\": 0.0, \"speed\": 0.0 } ],\n  \"targets\": []\n}\n",
	elements
);

// --- slabs welded across a seam ---------------------------------------------------------------------------------------

// The four boxes of half-extents [2, 0.25, 5] that pull the west and east slabs' seam apart by their welds: each of north
// and south moves one end of the seam outward through a weld, so that both ends of the seam are further than the weld
// from the other slab's, though no midpoint is.
fn String four_boxes(
) => string::tformat(
	"%s,\n%s,\n%s,\n%s\n",
	box_element("north", "[2.0, 0.25, 5.0]", "[1.99992, -0.25, 15.0]"),
	box_element("south", "[2.0, 0.25, 5.0]", "[6.00016, -0.25, -4.99992]"),
	box_element("west", "[2.0, 0.25, 5.0]", "[2.0, -0.25, 5.0]"),
	box_element("east", "[2.0, 0.25, 5.0]", "[6.00008, -0.25, 5.00008]")
);

fn void slabs_welded_apart_across_a_seam_are_refused_and_exact_t_junctions_pass() @test
{
	@pool()
	{
		refuses("four boxes whose welds pull a seam into two chains", fixtures::ramps_course_texts()
			.rewritten(RAMPS_FILE, part_of(four_boxes())), RAMPS_FILE, "west", "meets \"east\" edge to edge, but its corners there are further than");
		// A slab against two that meet along its edge, exactly: its edge is cut where they meet and every cut is shared.
		String tee = string::tformat(
			"%s,\n%s,\n%s\n",
			box_element("long", "[2.0, 0.25, 5.0]", "[2.0, -0.25, 5.0]"),
			box_element("near", "[2.0, 0.25, 2.5]", "[6.0, -0.25, 2.5]"),
			box_element("far", "[2.0, 0.25, 2.5]", "[6.0, -0.25, 7.5]")
		);
		joins_closed("a slab against two that meet along its edge", fixtures::ramps_course_texts().rewritten(RAMPS_FILE, part_of(tee)), "long near far ");
		// Two slabs whose edges overlap by 0.100136 mm, just enough to be neighbours, with corners too far apart to weld:
		// each cuts the other's edge where its corner is, and they are one piece through a seam of that length.
		String barely = string::tformat("%s,\n%s\n", box_element("west", "[2.0, 0.25, 5.0]", "[2.0, -0.25, 5.0]"), box_element("east", "[2.0, 0.25, 5.0]", "[6.0, -0.25, -4.9999]"));
		joins_closed("two slabs that are neighbours by 0.1 mm", fixtures::ramps_course_texts().rewritten(RAMPS_FILE, part_of(barely)), "west east ");
	};
}

// Whatever shape keeps two neighbours' outlines from sharing a vertex, the region is refused for it: here outlines made
// apart for the slabs of the barely-neighbours course, then one vertex shared.
fn void a_region_of_neighbours_with_no_shared_vertex_is_refused() @test
{
	@pool()
	{
		String barely = string::tformat("%s,\n%s\n", box_element("west", "[2.0, 0.25, 5.0]", "[2.0, -0.25, 5.0]"), box_element("east", "[2.0, 0.25, 5.0]", "[6.0, -0.25, -4.9999]"));
		course::Course loaded;
		defer loaded.free();
		fixtures::read_course(fixtures::ramps_course_texts().rewritten(RAMPS_FILE, part_of(barely)), &loaded);
		content::Refusal refusal;
		paving_slab::Slabs slabs = paving_slab::find_slabs(&loaded, &refusal);
		slabs.merge_regions()!!;
		paving_mesh::Mesh mesh;
		mesh.init();
		paving_mesh::Outlines outlines;
		outlines.vertices.tinit();
		outlines.starts.tinit();
		foreach (&slab : slabs.slabs)
		{
			outlines.starts.push(outlines.vertices.len());
			foreach (corner : slab.corners) outlines.vertices.push(mesh.fresh(corner));
		}
		outlines.starts.push(outlines.vertices.len());
		bool refused = false;
		if (catch paving_mesh::keep_in_one_piece(&slabs, slabs.slabs, &outlines, &mesh)) refused = true;
		assert(refused, "outlines with no vertex in common were accepted as one region");
		assert(refusal.message().contains("\"west\": meets \"east\" edge to edge"), "refused as '%s'", refusal.message());
		outlines.vertices[4] = outlines.vertices[0];
		if (catch paving_mesh::keep_in_one_piece(&slabs, slabs.slabs, &outlines, &mesh)) refused = false;
		assert(refused, "outlines with a vertex in common were refused");
	};
}

// The lane kicker is buried in the lanes' base, a slab of none that holds it up: it covers the kicker's footprint, its
// floor is below the kicker's, and its top, at 0, is under the kicker's ride surface, which runs from 0.02. Each
// condition broken alone, by a base that is shorter, shallower or higher, leaves the kicker refused.
fn void a_buried_profile_is_held_up_by_a_slab_of_none_under_three_conditions() @test
{
	@pool()
	{
		String base = "\"half_extents\": [20.0, 0.5, 40.0] },\n      \"position\": [0.0, -0.5, 20.0]";
		String[3] bases = {
			"\"half_extents\": [20.0, 0.5, 25.5] },\n      \"position\": [0.0, -0.5, 20.0]", // not under all of its footprint
			"\"half_extents\": [20.0, 0.2, 40.0] },\n      \"position\": [0.0, -0.2, 20.0]", // a floor above the kicker's lowest point
			"\"half_extents\": [20.0, 0.515, 40.0] },\n      \"position\": [0.0, -0.485, 20.0]", // a top above the ride surface's start
		};
		String[3] names = { "a base that stops short of the kicker's footprint", "a base whose floor is above the kicker's", "a base whose top is above the ride surface" };
		foreach (k, mutated : bases)
		{
			refuses(names[k], fixtures::lanes_course_texts()
				.mutated("lanes.json", base, mutated), "lanes.json", "lane_kicker", "touches slab \"base\", which is no region's, as well as a paved region");
		}
	};
}

// A slab of none that holds the rise up may still not rise through a neighbouring slab's top: it is tilted so that where
// it passes beyond the east slab its top is 0.132 mm above, more than the weld, and no slab of the region has been merged
// with it. The ride surface of every region is held clear of every slab of none, whether it supports anything or not.
fn void a_slab_of_none_that_holds_a_profile_up_may_not_rise_through_a_neighbour() @test
{
	@pool()
	{
		String support = turned_box_element("support", "[4.0, 0.3, 4.0]", "[3.0, -0.29989, 13.0]", "[-0.00063, 0.0, 0.0]");
		refuses(
			"a slab of none that holds the rise up and rises through the next slab's top",
			ramps_with(
				ramps_scene(
					west_slab(),
					box_element("east", "[2.0, 0.25, 8.0]", "[6.0, -0.25, 8.0]"),
					string::tformat("%s,\n", support),
					"3.0",
					"[[0.0, -0.5], [1.0, -0.5], [1.0, 0.2], [0.0, 0.0]]",
					"[1.5, 0.0, 10.0]"
				)
			),
			RAMPS_FILE,
			"support",
			"rises through the ride surface of the paved region of"
		);
	};
}

// A box turned 0.02 degrees about x, 1 m tall and 0.2 m deep, has its top level within 0.1 mm but its bottom 0.35 mm
// off from under its top: it is no slab, so it is not made one of a region of unequal thickness.
fn void a_box_off_level_by_a_hair_below_its_top_is_no_slab() @test
{
	@pool()
	{
		String tilted = turned_box_element("tilted", "[2.0, 0.5, 0.1]", "[6.0, -0.5, 5.0]", "[0.02, 0.0, 0.0]");
		String texts = part_of(string::tformat("%s,\n%s\n", box_element("west", "[2.0, 0.25, 5.0]", "[2.0, -0.25, 5.0]"), tilted));
		course::Course loaded;
		defer loaded.free();
		paving::Paving paving;
		defer paving.free();
		paved(fixtures::ramps_course_texts().rewritten(RAMPS_FILE, texts), &loaded, &paving);
		assert(paving.regions.len() == 0, "a tilted box was paved with a slab: %s", members(&loaded, &paving));
	};
}

// The most a course may repeat a record, with a profile on each: the checks compare them pair by pair in scratch of one
// comparison's size, whatever their number.
fn void a_course_of_many_profiles_is_paved() @test
{
	@pool()
	{
		course::Course loaded;
		defer loaded.free();
		paving::Paving paving;
		defer paving.free();
		paved(fixtures::ramps_course_texts().rewritten(RAMPS_FILE, strip_of_tiles("150")), &loaded, &paving);
		assert(paving.regions.len() == 1 && paving.regions[0].member_count == 300, "the strip's regions: %d", paving.regions.len());
		// Not the areas, which f32 positions out to 300 m do not give to a millionth.
		assert(open_edge(&loaded, &paving).len == 0, "the strip of tiles is open");
		assert(pieces(&paving, paving.regions[0]) == 1 && enclosed_volume(&paving, paving.regions[0]) > 0.0, "the strip of tiles is in pieces or wound inside out");
	};
}
