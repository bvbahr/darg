// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// A sphere rolled fast across the butt seams and the toes of the course keeps the clearance it settled to. Clearance is
// the distance from the sphere's centre to the nearest element: the radius, bisected to a tenth of a millimetre, of the
// largest ball at that point that overlaps no element, which the world answers for meshes as for hulls. A vertical ray
// would read a slope as a bump (a tangent sphere's height over the surface below exceeds its distance from it), and at a
// toe the nearest surface is not the one below. A ghost contact, an edge a wheel hits at a seam, shows as a change in
// clearance while the sphere is on the ground.
//
// Each seam is a place on the sphere's path that the test takes from the course's own records (the far edge of one slab
// is the near edge of the next, the toe of a profile is its authored lowest point), and a roll holds only if it crossed
// every one: measured samples on both sides of it, and none of the sphere's samples in the measured stretch airborne.
module darg::tests::course_world_seam_tests;

import darg::physics;
import darg::sim::course;
import darg::sim::frame;
import darg::sim::sim;
import darg::sim::solid;
import darg::sim::tuning;
import darg::sim::world;
import darg::tests::fixtures;
import darg::tests::sim_scene;
import std::collections::list;
import std::math;

const float RADIUS = 0.375f;
const float SPEED = 14.0f;
// How far the clearance may stray from the one the sphere settled to.
const float SEAM_TOLERANCE = 0.003f;
// Bisection's resolution.
const float RESOLUTION = 0.0001f;
// The box settles a few millimetres into the surface (Box3D's slop), and no more than a centimetre from its rest.
const float BOX_TOLERANCE = 0.01f;
const float BOX_VERTICAL_SPEED = 0.05f;
// A sphere is on the ground while its centre is within this of one radius from it.
const float TOUCHING = 0.01f;
// The first metre and a half of a roll settles the sphere, and is not measured.
const float SETTLING = 1.5f;
// A seam is crossed when at least MIN_SIDE measured samples lie on each side of it within WINDOW along the path.
const float WINDOW = 0.4f;
const int MIN_SIDE = 5;
const usz MAX_SEAMS = 4;

struct Overlap
{
	bool found;
}

fn bool any_shape(ShapeId shape, void* context)
{
	Overlap* overlap = context;
	overlap.found = true;
	return false;
}

fn bool clear_to(WorldId world, physics::Vec3 centre, float radius)
{
	Overlap overlap;
	physics::Vec3[1] point = { { 0.0f, 0.0f, 0.0f } };
	ShapeProxy proxy = { .points = &point, .count = 1, .radius = radius };
	physics::world_overlap_shape(world, centre, &proxy, solid::seeing(solid::ELEMENT), &any_shape, &overlap);
	return !overlap.found;
}

// The radius of the largest ball at `centre` that overlaps no element, to RESOLUTION, up to twice the sphere's.
fn float clearance(WorldId world, physics::Vec3 centre)
{
	float low = 0.0f;
	float high = 2.0f * RADIUS;
	if (clear_to(world, centre, high)) return high;
	while (high - low > RESOLUTION)
	{
		float middle = 0.5f * (low + high);
		if (clear_to(world, centre, middle))
		{
			low = middle;
		}
		else
		{
			high = middle;
		}
	}
	return low;
}

// A straight path on the ground: from (x, z) along the unit direction (dx, dz) for `length`, with the seams at their
// distances along it.
struct Path
{
	float x;
	float z;
	float dx;
	float dz;
	float length;
	float[MAX_SEAMS] seams;
	usz seam_count;
}

struct Rolled
{
	float settled;
	float worst;
	int samples;
	int airborne;
	int[MAX_SEAMS] before;
	int[MAX_SEAMS] after;
}

// A sphere set rolling along the path over the course's ground, the clearance it settles to after the first
// SETTLING metres and the worst change from it after, with how often it was off the ground, and how many measured
// samples it had on each side of each seam.
fn Rolled roll(sim::Sim* sim, Path* path)
{
	RayResult ground = physics::world_cast_ray_closest(sim.world, { path.x, course::MAX_EXTENT, path.z }, { 0.0f, -2.0f * course::MAX_EXTENT, 0.0f }, solid::seeing(solid::ELEMENT));
	assert(ground.hit, "no ground at x %g, z %g", path.x, path.z);
	BodyDef body_def = physics::default_body_def();
	body_def.body_type = BodyType.DYNAMIC;
	body_def.position = { path.x, ground.point.y + RADIUS, path.z };
	body_def.linear_velocity = { path.dx * SPEED, 0.0f, path.dz * SPEED };
	// Rolling without slip along the path: the spin is about the horizontal axis across it.
	body_def.angular_velocity = { path.dz * SPEED / RADIUS, 0.0f, -path.dx * SPEED / RADIUS };
	BodyId body = physics::create_body(sim.world, &body_def);
	ShapeDef shape_def = physics::default_shape_def();
	shape_def.density = 1000.0f;
	shape_def.base_material.friction = 1.0f;
	shape_def.filter.category_bits = solid::PROP;
	// The 4x4 stands at the start these rolls begin from, and is no part of what they measure.
	shape_def.filter.mask_bits = solid::ELEMENT | solid::TARGET | solid::PROP;
	Sphere sphere = { .center = { 0.0f, 0.0f, 0.0f }, .radius = RADIUS };
	physics::create_sphere_shape(body, &shape_def, &sphere);

	Rolled rolled;
	bool settled = false;
	for (int i = 0; i < 6 * sim.tuning.step_hz; i++)
	{
		world::step(sim.world, &sim.settings);
		physics::Vec3 at = physics::body_get_position(body);
		float t = (at.x - path.x) * path.dx + (at.z - path.z) * path.dz;
		if (t > path.length) break;
		if (t < SETTLING) continue;
		float c = clearance(sim.world, at);
		if (!settled)
		{
			rolled.settled = c;
			settled = true;
			continue;
		}
		// A sample off the ground is no measurement of a seam, and a roll that has one in its stretch crossed nothing
		// it can speak for: it is counted, and the roll refused, not dropped.
		if (c > RADIUS + TOUCHING)
		{
			rolled.airborne++;
			continue;
		}
		rolled.worst = math::max(rolled.worst, math::abs(c - rolled.settled));
		rolled.samples++;
		for (usz k = 0; k < path.seam_count; k++)
		{
			if (t >= path.seams[k] - WINDOW && t < path.seams[k]) rolled.before[k]++;
			if (t > path.seams[k] && t <= path.seams[k] + WINDOW) rolled.after[k]++;
		}
	}
	physics::destroy_body(body);
	return rolled;
}

fn void rolls_hold_their_clearance(String name, fixtures::CourseTexts texts, String start, Path* path)
{
	course::Course loaded;
	defer loaded.free();
	fixtures::read_course(texts, &loaded);
	tuning::Tuning tuning = sim_scene::game_tuning_at(start);
	sim::Sim sim = sim_scene::make(&tuning, &loaded);
	defer sim.destroy();
	crosses(name, &sim, path);
}

// A sphere rolled along the path crosses each of its seams, clear of the ground, and keeps its clearance.
fn void crosses(String name, sim::Sim* sim, Path* path)
{
	check_seams(name, path);
	Rolled rolled = roll(sim, path);
	assert(rolled.airborne == 0, "%s: the sphere was off the ground for %d samples of its measured stretch", name, rolled.airborne);
	for (usz k = 0; k < path.seam_count; k++)
	{
		assert(rolled.before[k] >= MIN_SIDE
			&& rolled.after[k] >= MIN_SIDE, "%s: the seam at %g m had %d samples before it and %d after: the sphere did not cross it", name, path.seams[k], rolled.before[k], rolled.after[k]);
	}
	assert(rolled.worst < SEAM_TOLERANCE, "%s: the clearance strayed %g from its settled %g", name, rolled.worst, rolled.settled);
}

// Each seam of a path is on it, past the settling, with room for its window before and after.
fn void check_seams(String name, Path* path)
{
	assert(path.seam_count > 0, "%s: no seam", name);
	for (usz k = 0; k < path.seam_count; k++)
	{
		assert(path.seams[k] - WINDOW >= SETTLING && path.seams[k] + WINDOW <= path.length, "%s: the seam at %g m has no room for its samples", name, path.seams[k]);
	}
}

// The edge of the element `id` along axis 0 (x) or 2 (z): its highest or lowest authored point there plus where it
// stands. The elements the seams are read from are not turned.
fn float edge_of(course::Course* course, String id, int axis, bool high)
{
	foreach (&element : course.elements)
	{
		if (element.id.str() != id) continue;
		assert(is_unturned(element), "\"%s\" is turned", id);
		return edge_in(course, element, axis, high);
	}
	unreachable("the course has no element %s", id);
}

fn bool is_unturned(course::Element* element) => math::abs(element.transform.rotation.v[3] - 1.0f) < 0.00001f;

fn float edge_in(course::Course* course, course::Element* element, int axis, bool high)
{
	float found = high ? -math::FLOAT_MAX : math::FLOAT_MAX;
	foreach (p : course.points_of(element.shape))
	{
		float value = axis == 0 ? p.x + element.transform.position.x : p.z + element.transform.position.z;
		found = high ? math::max(found, value) : math::min(found, value);
	}
	return found;
}

fn float top_in(course::Course* course, course::Element* element)
{
	float top = -math::FLOAT_MAX;
	foreach (p : course.points_of(element.shape)) top = math::max(top, p.y + element.transform.position.y);
	return top;
}

// Two slabs butt where the far edge of one along an axis is the near edge of the other, their tops are level, and they
// share a stretch of the seam wide enough for the sphere. `across` is the middle of that stretch.
struct Butt
{
	sz first;
	sz second;
	int axis;
	float seam;
	float across;
}

const float BUTT_TOP_TOLERANCE = 0.001f;
const float BUTT_EDGE_TOLERANCE = 0.0001f;
// A seam's shared stretch is at least this wide: a sphere's diameter, and room beside it.
const float MIN_SHARED = 1.0f;

// Every butt seam the course's records contain, along x and along z, between its unturned box slabs.
fn Butt[] butts_of(course::Course* course)
{
	List{Butt} found;
	found.init(tmem);
	foreach (i, &a : course.elements)
	{
		foreach (j, &b : course.elements)
		{
			if (i == j || a.shape.kind != BOX || b.shape.kind != BOX || !is_unturned(a) || !is_unturned(b)) continue;
			if (math::abs(top_in(course, a) - top_in(course, b)) > BUTT_TOP_TOLERANCE) continue;
			for (int axis = 0; axis < 3; axis += 2)
			{
				float seam = edge_in(course, a, axis, true);
				if (math::abs(seam - edge_in(course, b, axis, false)) > BUTT_EDGE_TOLERANCE) continue;
				int other = 2 - axis;
				float low = math::max(edge_in(course, a, other, false), edge_in(course, b, other, false));
				float high = math::min(edge_in(course, a, other, true), edge_in(course, b, other, true));
				if (high - low < MIN_SHARED) continue;
				found.push({ .first = i, .second = j, .axis = axis, .seam = seam, .across = 0.5f * (low + high) });
			}
		}
	}
	return found.to_array(tmem);
}

// The pairs a course must have among its butts, by the ids of the slabs: the seams its criterion names.
struct Named
{
	String first;
	String second;
}

// Rolls a sphere across every butt of the course along the seam's normal, from the middle of its shared stretch, a
// run before it and a run after it as far as the slabs go, and returns how many it crossed. Each roll lists the pair it
// crosses, and the pairs the records name must all be among them.
fn void crosses_every_butt(String name, fixtures::CourseTexts texts, String start, Named[] required, usz expected)
{
	course::Course loaded_course = loaded(texts);
	defer loaded_course.free();
	tuning::Tuning tuning = sim_scene::game_tuning_at(start);
	sim::Sim sim = sim_scene::make(&tuning, &loaded_course);
	defer sim.destroy();
	@pool()
	{
		Butt[] butts = butts_of(&loaded_course);
		assert(butts.len == expected, "%s: the records have %d butt seams, %d are expected", name, butts.len, expected);
		List{String} covered;
		covered.init(tmem);
		foreach (butt : butts)
		{
			course::Element* first = loaded_course.elements.get_ref(butt.first);
			course::Element* second = loaded_course.elements.get_ref(butt.second);
			float before = math::min(20.0f, edge_in(&loaded_course, first, butt.axis, true) - edge_in(&loaded_course, first, butt.axis, false) - 0.1f);
			float after = math::min(10.0f, edge_in(&loaded_course, second, butt.axis, true) - edge_in(&loaded_course, second, butt.axis, false) - 0.1f);
			String label = string::tformat("%s > %s", first.id.str(), second.id.str());
			assert(before >= SETTLING + WINDOW && after >= WINDOW, "%s: %s has no room to roll across (%g before, %g after)", name, label, before, after);
			Path path = { .dx = butt.axis == 0 ? 1.0f : 0.0f, .dz = butt.axis == 2 ? 1.0f : 0.0f, .length = before + after, .seam_count = 1 };
			path.x = butt.axis == 0 ? butt.seam - before : butt.across;
			path.z = butt.axis == 2 ? butt.seam - before : butt.across;
			path.seams[0] = before;
			crosses(label, &sim, &path);
			covered.push(label);
		}
		assert(covered.len() == butts.len, "%s: %d of %d butts were crossed", name, covered.len(), butts.len);
		foreach (pair : required)
		{
			String label = string::tformat("%s > %s", pair.first, pair.second);
			bool found = false;
			foreach (done : covered) found = found || done == label;
			assert(found, "%s: the seam %s is in the criterion, and was not crossed", name, label);
		}
	};
}

// Where two elements meet: the far edge of `first` is the near edge of `second`, which is asserted, and returned.
fn float butt(course::Course* course, String first, String second, int axis)
{
	float far = edge_of(course, first, axis, true);
	float near = edge_of(course, second, axis, false);
	assert(math::abs(far - near) < 0.0001f, "\"%s\" ends at %g and \"%s\" begins at %g", first, far, second, near);
	return far;
}

fn course::Course loaded(fixtures::CourseTexts texts)
{
	course::Course course;
	fixtures::read_course(texts, &course);
	return course;
}

fn void a_sphere_crosses_the_rings_seams() @test
{
	// Three tiles in a column, a seam at z = -1 and one at z = 1.
	course::Course ring = loaded(fixtures::ring_course_texts());
	defer ring.free();
	float start = -2.9f;
	Path path = { .x = 2.0f, .z = start, .dx = 0.0f, .dz = 1.0f, .length = 5.8f, .seam_count = 2 };
	path.seams[0] = butt(&ring, "south_west", "west", 2) - start;
	path.seams[1] = butt(&ring, "west", "north_west", 2) - start;
	rolls_hold_their_clearance("ring", fixtures::ring_course_texts(), "south_west", &path);
}

// The toe of the lanes' kicker, which is joined to the lane's slab: a profile's lowest authored point meets the slab's
// far edge.
fn void a_sphere_crosses_the_lanes_kicker_toe() @test
{
	course::Course lanes = loaded(fixtures::lanes_course_texts());
	defer lanes.free();
	float toe = edge_of(&lanes, "lane_kicker", 2, false);
	assert(math::abs(toe - edge_of(&lanes, "lane_dry", 2, true)) < 0.0001f, "the kicker's toe is not at the lane's end");
	float start = 20.0f;
	Path path = { .x = 8.0f, .z = start, .dx = 0.0f, .dz = 1.0f, .length = toe + 1.0f - start, .seam_count = 1 };
	path.seams[0] = toe - start;
	rolls_hold_their_clearance("lanes", fixtures::lanes_course_texts(), "run_up", &path);
}

fn void a_sphere_crosses_the_shipped_jump_toes() @test
{
	course::Course shipped = loaded(fixtures::shipped_course_texts());
	defer shipped.free();
	String[2] approaches = { "j1_approach", "j2_approach" };
	String[2] kickers = { "j1_kicker", "j2_kicker" };
	float[2] xs = { 40.0f, 64.0f };
	foreach (i, kicker : kickers)
	{
		float toe = butt(&shipped, approaches[i], kicker, 2);
		float start = toe - 25.0f;
		Path path = { .x = xs[i], .z = start, .dx = 0.0f, .dz = 1.0f, .length = 25.0f + 1.0f, .seam_count = 1 };
		path.seams[0] = toe - start;
		rolls_hold_their_clearance(kickers[i], fixtures::shipped_course_texts(), "s5a_standing_runup", &path);
	}
}

// The shipped grip lanes: the run-up's butt against the head of each lane, and the loose lane's against the gravel trap.
fn void a_sphere_crosses_the_shipped_lane_ends() @test
{
	course::Course shipped = loaded(fixtures::shipped_course_texts());
	defer shipped.free();
	String[4] lanes = { "lane_dry", "lane_wet", "lane_loose", "lane_ice" };
	float[4] xs = { -9.0f, -3.0f, 3.0f, 9.0f };
	foreach (i, lane : lanes)
	{
		float head = butt(&shipped, "runup", lane, 2);
		float start = head - 20.0f;
		Path path = { .x = xs[i], .z = start, .dx = 0.0f, .dz = 1.0f, .length = 40.0f, .seam_count = 1 };
		path.seams[0] = head - start;
		rolls_hold_their_clearance(lane, fixtures::shipped_course_texts(), "s5a_standing_runup", &path);
	}
	float tail = butt(&shipped, "lane_loose", "gravel_trap", 2);
	float start = tail - 20.0f;
	Path path = { .x = 3.0f, .z = start, .dx = 0.0f, .dz = 1.0f, .length = 40.0f, .seam_count = 1 };
	path.seams[0] = tail - start;
	rolls_hold_their_clearance("loose lane to gravel trap", fixtures::shipped_course_texts(), "s5a_standing_runup", &path);
}

// Across the lanes, over their three side seams, at 14 m/s along +x.
fn void a_sphere_crosses_the_shipped_lanes_side_seams() @test
{
	course::Course shipped = loaded(fixtures::shipped_course_texts());
	defer shipped.free();
	float start = -11.5f;
	Path path = { .x = start, .z = 100.0f, .dx = 1.0f, .dz = 0.0f, .length = 22.0f, .seam_count = 3 };
	path.seams[0] = butt(&shipped, "lane_dry", "lane_wet", 0) - start;
	path.seams[1] = butt(&shipped, "lane_wet", "lane_loose", 0) - start;
	path.seams[2] = butt(&shipped, "lane_loose", "lane_ice", 0) - start;
	rolls_hold_their_clearance("lane side seams", fixtures::shipped_course_texts(), "s5a_standing_runup", &path);
}

// A flat box slid across the seams between the lanes' slabs, which a sphere rolled along a lane never meets: a box's edge
// catches an internal edge of the mesh that is not marked, a ghost, and is thrown up by it (a metre, with the marking
// off). With the edges identified the box keeps to the surface within a centimetre and its vertical speed stays small.
// The seams are the lanes' side edges, from the course's records; the box crosses each with samples on both sides.
fn void a_box_slid_across_the_lane_seams_stays_down() @test
{
	course::Course loaded_lanes = loaded(fixtures::lanes_course_texts());
	defer loaded_lanes.free();
	float[3] seams;
	String[4] lanes = { "lane_ice", "lane_loose", "lane_wet", "lane_dry" };
	// The lanes' slabs run from the ice lane (lowest x) to the dry one: the seam between each pair is the far edge of the
	// lower and the near edge of the higher.
	for (usz k = 0; k < 3; k++) seams[k] = butt(&loaded_lanes, lanes[k], lanes[k + 1], 0);
	tuning::Tuning tuning = sim_scene::game_tuning_at("run_up");
	sim::Sim sim = sim_scene::make(&tuning, &loaded_lanes);
	defer sim.destroy();
	float top = edge_of_top(&loaded_lanes, "lane_dry");
	float half_height = 0.04f;
	BodyId box = sim_scene::drop_box(sim.world, { 9.5f, top + half_height + 0.0005f, 10.0f }, { -20.0f, 0.0f, 0.0f }, 0.2f, half_height, 0.2f);
	assert(physics::body_get_linear_velocity(box).x < -1.0f, "the box does not start moving");
	float worst = 0.0f;
	float worst_speed = 0.0f;
	int[3] before;
	int[3] after;
	int measured = 0;
	float lowest = seams[0] - 0.5f;
	float highest = seams[2] + 0.5f;
	for (int i = 0; i < 2 * sim.tuning.step_hz; i++)
	{
		world::step(sim.world, &sim.settings);
		physics::Vec3 at = physics::body_get_position(box);
		if (at.x > highest || at.x < lowest) continue;
		float vertical = physics::body_get_linear_velocity(box).y;
		worst = math::max(worst, math::abs(at.y - (top + half_height)));
		worst_speed = math::max(worst_speed, math::abs(vertical));
		measured++;
		for (usz k = 0; k < 3; k++)
		{
			if (at.x > seams[k] && at.x <= seams[k] + 0.5f) before[k]++;
			if (at.x < seams[k] && at.x >= seams[k] - 0.5f) after[k]++;
		}
	}
	// The box moves toward lower x: it is "before" a seam above it and "after" it below.
	for (usz k = 0; k < 3; k++)
	{
		assert(before[k] >= MIN_SIDE && after[k] >= MIN_SIDE, "the seam at x %g had %d samples before it and %d after: the box did not cross it", seams[k], before[k], after[k]);
	}
	assert(measured >= 3 * MIN_SIDE, "only %d samples were measured", measured);
	assert(worst < BOX_TOLERANCE, "the box left the surface by %g m", worst);
	assert(worst_speed < BOX_VERTICAL_SPEED, "the box was thrown up at %g m/s", worst_speed);
}

// The top of the element `id`: its highest authored point plus where it stands.
fn float edge_of_top(course::Course* course, String id)
{
	foreach (&element : course.elements)
	{
		if (element.id.str() == id) return top_in(course, element);
	}
	unreachable("the course has no element %s", id);
}

// The lanes fixture: the run-up's butt against each of the four lanes, and the three side seams between the lanes.
fn void a_sphere_crosses_every_butt_of_the_lanes() @test
{
	Named[7] required = {
		{ "run_up", "lane_dry" },
		{ "run_up", "lane_wet" },
		{ "run_up", "lane_loose" },
		{ "run_up", "lane_ice" },
		{ "lane_ice", "lane_loose" },
		{ "lane_loose", "lane_wet" },
		{ "lane_wet", "lane_dry" },
	};
	crosses_every_butt("lanes", fixtures::lanes_course_texts(), "run_up", &required, 7);
}

// The shipped course: the run-up's butt against the lanes, the lanes' side seams and the gravel trap across all four of
// them, and the roll's three regions, and the rest its records hold.
fn void a_sphere_crosses_every_butt_of_the_shipped_course() @test
{
	Named[] required = {
		{ "runup", "lane_dry" },
		{ "runup", "lane_wet" },
		{ "runup", "lane_loose" },
		{ "runup", "lane_ice" },
		{ "lane_dry", "lane_wet" },
		{ "lane_wet", "lane_loose" },
		{ "lane_loose", "lane_ice" },
		{ "lane_dry", "gravel_trap" },
		{ "lane_wet", "gravel_trap" },
		{ "lane_loose", "gravel_trap" },
		{ "lane_ice", "gravel_trap" },
		{ "roll_lead_in", "roll_ice_lane" },
		{ "roll_ice_lane", "roll_run_out" },
	};
	crosses_every_butt("shipped", fixtures::shipped_course_texts(), "s5a_standing_runup", required, 27);
}
