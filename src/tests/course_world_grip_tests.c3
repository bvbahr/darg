// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// What the surfaces of the course do to a body on them: a cube holds on a slope where the friction of the surface (the
// product with the cube's 1.0) beats the tangent of the slope by a margin, and slides where it loses by one; a sliding
// cube stops where the shipped surfaces' own frictions put it. Every expectation is computed here from the content
// (the course's records of the materials, the authored points of a ramp, the gravity of the tuning), and the world is
// asked only what the cube did. The 255th material of a course is as much a surface as the first.
module darg::tests::course_world_grip_tests;

import darg::physics;
import darg::sim::course;
import darg::sim::frame;
import darg::sim::sim;
import darg::sim::solid;
import darg::sim::world;
import darg::tests::course_world_tests;
import darg::tests::fixtures;
import darg::tests::sim_scene;
import std::math;

// Holds where tan(slope) is under this share of mu, and slides where it is over this multiple: between them, the solver's
// softness decides and the test does not.
const float HOLDS_BELOW = 0.8f;
const float SLIDES_ABOVE = 1.25f;
const float FLAT_HALF_HEIGHT = 0.04f;

fn sz element_named(course::Course* course, String id)
{
	foreach (i, &element : course.elements)
	{
		if (element.id.str() == id) return i;
	}
	unreachable("the course has no element %s", id);
}

// The friction of the surface of element `id` against the cube's 1.0.
fn float friction_of(course::Course* course, String id) => course.materials[(sz)course.elements[element_named(course, id)].material].friction;

// The slope of a ramp, from the points that were authored: its highest point over its near top corner (the point at the
// ramp's own height 0), the rise over the run measured along the ground between the two on one side of its width.
fn float slope_of(course::Course* course, String id)
{
	frame::Vec3[] points = course.points_of(course.elements[element_named(course, id)].shape);
	float rise = -math::FLOAT_MAX;
	foreach (p : points) rise = math::max(rise, p.y);
	float run = math::FLOAT_MAX;
	foreach (high : points)
	{
		if (high.y < rise - 0.00001f) continue;
		foreach (near : points)
		{
			if (math::abs(near.y) > 0.00001f) continue;
			run = math::min(run, math::sqrt((high.x - near.x) * (high.x - near.x) + (high.z - near.z) * (high.z - near.z)));
		}
	}
	assert(rise > 0.0f && run > 0.0f && run < math::FLOAT_MAX, "ramp \"%s\" has no rise over a near corner at its own height", id);
	return rise / run;
}

// The world's surface of the ramp `id`, found by rays over the slab around it: the centre of the hits at its own slope
// (the two ramps differ in it, and a paved ramp is a body of its region, so no body is named after it).
fn frame::Vec3 middle_of_ramp(course_world_tests::Scene* scene, String id, float slope)
{
	float want = math::cos(math::atan(slope));
	frame::Vec3 sum = { 0.0f, 0.0f, 0.0f };
	int count = 0;
	for (float x = -20.0f; x < 20.0f; x += 0.25f)
	{
		for (float z = -20.0f; z < 20.0f; z += 0.25f)
		{
			RayResult hit = physics::world_cast_ray_closest(scene.sim.world, { x, course::MAX_EXTENT, z }, { 0.0f, -2.0f * course::MAX_EXTENT, 0.0f }, solid::seeing(solid::ELEMENT));
			if (!hit.hit || math::abs(hit.normal.y - want) > 0.001f) continue;
			sum += (frame::Vec3) { hit.point.x, hit.point.y, hit.point.z };
			count++;
		}
	}
	assert(count > 20, "only %d points of ramp \"%s\" lie at its slope", count, id);
	return sum / (float)count;
}

fn void a_cube_holds_where_friction_beats_the_slope_and_slides_where_it_loses() @test
{
	course_world_tests::Scene scene;
	scene.open(fixtures::slide_course_texts(), "start");
	defer scene.close();
	// The shipped dirt factor, not the fixture's old one: the slide is asserted only above 1.25 times it.
	assert(friction_of(&scene.course, "steep") == shipped_friction("dirt"), "the fixture's dirt is not the shipped dirt");
	String[2] ramps = { "steep", "gentle" };
	BodyId[2] cubes;
	frame::Vec3[2] dropped;
	foreach (i, id : ramps)
	{
		float slope = slope_of(&scene.course, id);
		frame::Vec3 at = middle_of_ramp(&scene, id, slope);
		// Resting on the face: a hair above it, along its normal.
		float cosine = math::cos(math::atan(slope));
		dropped[i] = at + (frame::Vec3) { 0.0f, 0.002f, 0.0f } + (frame::Vec3) { 0.0f, 1.0f, 0.0f } * (sim_scene::CUBE_HALF / cosine);
		cubes[i] = sim_scene::drop_cube(scene.sim.world, dropped[i], { 0.0f, 0.0f, 0.0f });
	}
	// Stepped, so that a cube that passes below the surface at any moment is seen: its centre is never under the ground.
	float lowest = math::FLOAT_MAX;
	int steps = (int)(3.0f * scene.tuning.step_hz);
	for (int s = 0; s < steps; s++)
	{
		world::step(scene.sim.world, &scene.sim.settings);
		foreach (cube : cubes)
		{
			physics::Vec3 now = physics::body_get_position(cube);
			RayResult below = course_world_tests::ground_at(scene.sim.world, now.x, now.z);
			if (below.hit) lowest = math::min(lowest, now.y - below.point.y);
		}
	}
	assert(lowest > 0.0f, "a cube's centre was %g under the surface", -lowest);
	int held = 0;
	int slid = 0;
	foreach (i, id : ramps)
	{
		float mu = friction_of(&scene.course, id);
		float slope = slope_of(&scene.course, id);
		physics::Vec3 now = physics::body_get_position(cubes[i]);
		frame::Vec3 moved = (frame::Vec3) { now.x, now.y, now.z } - dropped[i];
		// Both ramps rise along +z or -z, so the slope's direction is the ramp's z: the travel downhill is measured
		// along the surface, the horizontal travel over the cosine, which a cube falling through the ramp does not make.
		float cosine = math::cos(math::atan(slope));
		float downhill = math::abs(moved.z) / cosine;
		float across = math::sqrt(moved.x * moved.x + moved.z * moved.z);
		if (slope < HOLDS_BELOW * mu)
		{
			assert(across < 0.05f, "the cube on \"%s\" (slope %g, mu %g) moved %g m, and should have held", id, slope, mu, across);
			held++;
		}
		else if (slope > SLIDES_ABOVE * mu)
		{
			assert(downhill >= 1.0f, "the cube on \"%s\" (slope %g, mu %g) went only %g m downhill, and should have slid", id, slope, mu, downhill);
			slid++;
		}
	}
	assert(held == 1 && slid == 1, "the fixture gives %d holds and %d slides, one of each is wanted", held, slid);
}

// The material of the shipped course `id`, as shipped.
fn float shipped_friction(String id)
{
	course::Course shipped;
	defer shipped.free();
	sim_scene::load_shipped(&shipped);
	foreach (&material : shipped.materials)
	{
		if (material.id.str() == id) return material.friction;
	}
	unreachable("the shipped course has no material %s", id);
}

// The fixture materials that stand for a shipped one (D-G56RCNKVLOCELJNC).
struct Pair
{
	String fixture;
	String shipped;
}

const Pair[] PAIRS = {
	{ "dirt", "dirt" },
	{ "dry", "asphalt_dry" },
	{ "wet", "asphalt_wet" },
	{ "loose", "loose_gravel" },
	{ "ice", "ice" },
	{ "concrete", "concrete" },
};

// The fixture's texts with the friction of each material of the file `file` replaced by the shipped factor of its pair,
// each replacement shown to have applied; a material with no shipped pair is refused.
fn fixtures::CourseTexts with_shipped_factors(fixtures::CourseTexts texts, String file)
{
	course::Course fixture;
	defer fixture.free();
	fixtures::read_course(texts, &fixture);
	fixtures::CourseTexts replaced = texts;
	foreach (&material : fixture.materials)
	{
		String shipped_id = "";
		foreach (pair : PAIRS)
		{
			if (pair.fixture == material.id.str()) shipped_id = pair.shipped;
		}
		assert(shipped_id.len > 0, "the fixture's material \"%s\" has no shipped pair", material.id.str());
		float factor = shipped_friction(shipped_id);
		replaced = replaced.mutated(
			file,
			string::tformat("\"id\": \"%s\", \"friction\": %g", material.id.str(), material.friction),
			string::tformat("\"id\": \"%s\", \"friction\": %g", material.id.str(), factor)
		);
	}
	course::Course loaded;
	defer loaded.free();
	fixtures::read_course(replaced, &loaded);
	foreach (&material : loaded.materials)
	{
		foreach (pair : PAIRS)
		{
			if (pair.fixture == material.id.str()) assert(material.friction == shipped_friction(pair.shipped), "the factor of \"%s\" was not replaced", material.id.str());
		}
	}
	return replaced;
}

// The speed of the stopping checks, and where a body is let go.
const float SLIDE_SPEED = 8.0f;

// A flat box let go at 8 m/s along +z on the surface of each of `ids` at `xs`, from `from`, stops after v^2 / (2 mu g)
// within 10 %, mu the friction the course records for the element (a cube tips over where the friction nears 1, and what
// is measured is the slide).
fn void stopping_distances_hold(course_world_tests::Scene* scene, String[] ids, float[] xs, float from)
{
	float gravity = -scene.tuning.gravity.y;
	BodyId[8] boxes;
	foreach (i, id : ids)
	{
		RayResult ground = course_world_tests::ground_at(scene.sim.world, xs[i], from);
		assert(ground.hit);
		assert(scene.sim.course.elements[element_named(&scene.course, id)].shape.index1 == ground.shape_id.index1, "the ground at x %g is not the top of \"%s\"", xs[i], id);
		boxes[i] = sim_scene::drop_box(scene.sim.world, { xs[i], ground.point.y + FLAT_HALF_HEIGHT + 0.001f, from }, { 0.0f, 0.0f, SLIDE_SPEED }, 0.2f, FLAT_HALF_HEIGHT, 0.2f, solid::ELEMENT);
	}
	scene.run(12.0f);
	foreach (i, id : ids)
	{
		float expected = SLIDE_SPEED * SLIDE_SPEED / (2.0f * friction_of(&scene.course, id) * gravity);
		float travelled = physics::body_get_position(boxes[i]).z - from;
		assert(math::abs(travelled - expected) < 0.1f * expected, "the body on \"%s\" stopped after %g m, not %g", id, travelled, expected);
	}
}

// The lanes fixture under the shipped factors: dry, wet, loose, ice and, on its base, dirt.
fn void a_body_stops_on_each_slab_of_the_lanes_by_the_shipped_factor() @test
{
	course_world_tests::Scene scene;
	scene.open(with_shipped_factors(fixtures::lanes_course_texts(), "lanes.json"), "run_up");
	defer scene.close();
	String[5] ids = { "lane_dry", "lane_wet", "lane_loose", "lane_ice", "base" };
	// The base is bare at x = -14, clear of every lane.
	float[5] xs = { 8.0f, 4.0f, 0.0f, -4.0f, -14.0f };
	assert(friction_of(&scene.course, "base") == shipped_friction("dirt"));
	stopping_distances_hold(&scene, ids[..], xs[..], 2.0f);
}

// The shipped course's grip slabs and its bare base, with the shipped factors as shipped.
fn void a_body_stops_on_each_shipped_slab_by_its_factor() @test
{
	course_world_tests::Scene scene;
	scene.open(fixtures::shipped_course_texts(), "s5a_standing_runup");
	defer scene.close();
	String[5] ids = { "lane_dry", "lane_wet", "lane_loose", "lane_ice", "base" };
	float[5] xs = { -9.0f, -3.0f, 3.0f, 9.0f, -150.0f };
	foreach (i, id : ids)
	{
		float x = scene.course.elements[element_named(&scene.course, id)].transform.position.x;
		if (id != "base") assert(x == xs[i], "\"%s\" is at x %g, not %g", id, x, xs[i]);
	}
	stopping_distances_hold(&scene, ids[..], xs[..], 20.0f);
}

fn String many_materials(int count)
{
	String text = "";
	for (int i = 0; i < count; i++)
	{
		text = string::tformat("%s,\n    { \"id\": \"m%d\", \"friction\": 0.5, \"restitution\": 0.0, \"rolling_resistance\": 0.0, \"color\": [0.5, 0.5, 0.5] }", text, i);
	}
	return text;
}

// A course of 255 materials with a lane of a paved region on the last: a ray at it meets a triangle of material 254, whose
// friction is that material's.
fn void the_255th_material_is_a_surface_of_the_world() @test
{
	@pool()
	{
		String ice = "\"id\": \"ice\", \"friction\": 0.12, \"restitution\": 0.0, \"rolling_resistance\": 0.0, \"color\": [0.72, 0.9, 0.95] }";
		fixtures::CourseTexts texts = fixtures::lanes_course_texts().mutated("lanes.json", ice, string::tformat("%s%s", ice, many_materials(250)))
			.mutated("lanes.json", "\"id\": \"lane_ice\", \"material\": \"ice\"", "\"id\": \"lane_ice\", \"material\": \"m249\"");
		course_world_tests::Scene scene;
		scene.open(texts, "run_up");
		defer scene.close();
		assert(scene.course.materials.len() == 255, "the course has %d materials", scene.course.materials.len());
		RayResult hit = physics::world_cast_ray_closest(scene.sim.world, { -4.0f, course::MAX_EXTENT, 20.0f }, { 0.0f, -2.0f * course::MAX_EXTENT, 0.0f }, solid::seeing(solid::ELEMENT));
		assert(hit.hit);
		assert(hit.user_material_id == 254, "the ray met material %d, not the 255th", hit.user_material_id);
		SurfaceMaterial surface = physics::shape_get_mesh_surface_material(hit.shape_id, (CInt)hit.user_material_id);
		assert(surface.friction == 0.5f, "the 255th material's friction is %g", surface.friction);
	};
}
