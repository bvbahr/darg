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
	scene.run(3.0f);
	int held = 0;
	int slid = 0;
	foreach (i, id : ramps)
	{
		float mu = friction_of(&scene.course, id);
		float slope = slope_of(&scene.course, id);
		physics::Vec3 now = physics::body_get_position(cubes[i]);
		frame::Vec3 where = { now.x, now.y, now.z };
		float moved = (where - dropped[i]).length();
		if (slope < HOLDS_BELOW * mu)
		{
			assert(moved < 0.05f, "the cube on \"%s\" (slope %g, mu %g) moved %g m, and should have held", id, slope, mu, moved);
			held++;
		}
		else if (slope > SLIDES_ABOVE * mu)
		{
			assert(moved > 1.0f, "the cube on \"%s\" (slope %g, mu %g) moved only %g m, and should have slid", id, slope, mu, moved);
			slid++;
		}
	}
	assert(held == 1 && slid == 1, "the fixture gives %d holds and %d slides, one of each is wanted", held, slid);
}

// The shipped grip lanes: a cube let go at 10 m/s on each stops after v^2 / (2 mu g) with the lane's own friction.
fn void a_cube_stops_on_each_shipped_lane_by_its_friction() @test
{
	course_world_tests::Scene scene;
	scene.open(fixtures::shipped_course_texts(), "s5a_standing_runup");
	defer scene.close();
	String[4] lanes = { "lane_dry", "lane_wet", "lane_loose", "lane_ice" };
	float speed = 10.0f;
	float from = 20.0f;
	float gravity = -scene.tuning.gravity.y;
	BodyId[4] cubes;
	foreach (i, id : lanes)
	{
		float x = scene.course.elements[element_named(&scene.course, id)].transform.position.x;
		RayResult ground = physics::world_cast_ray_closest(scene.sim.world, { x, course::MAX_EXTENT, from }, { 0.0f, -2.0f * course::MAX_EXTENT, 0.0f }, solid::seeing(solid::ELEMENT));
		assert(ground.hit);
		// A flat box: a cube tips over where the friction nears 1, and what is measured is the slide.
		cubes[i] = sim_scene::drop_box(scene.sim.world, { x, ground.point.y + FLAT_HALF_HEIGHT + 0.001f, from }, { 0.0f, 0.0f, speed }, 0.2f, FLAT_HALF_HEIGHT, 0.2f);
	}
	scene.run(10.0f);
	foreach (i, id : lanes)
	{
		float expected = speed * speed / (2.0f * friction_of(&scene.course, id) * gravity);
		float travelled = physics::body_get_position(cubes[i]).z - from;
		assert(math::abs(travelled - expected) < 0.1f * expected, "the cube on \"%s\" stopped after %g m, not %g", id, travelled, expected);
	}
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
