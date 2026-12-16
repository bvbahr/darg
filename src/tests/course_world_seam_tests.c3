// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// A sphere rolled fast across the butt seams and the toes of the course keeps the clearance it settled to. Clearance is
// the distance from the sphere's centre to the nearest element: the radius, bisected to a tenth of a millimetre, of the
// largest ball at that point that overlaps no element, which the world answers for meshes as for hulls. A vertical ray
// would read a slope as a bump (a tangent sphere's height over the surface below exceeds its distance from it), and at a
// toe the nearest surface is not the one below. A ghost contact, an edge a wheel hits at a seam, shows as a change in
// clearance while the sphere is on the ground.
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

struct Rolled
{
	float settled;
	float worst;
	int samples;
}

// A sphere set rolling along +z at x from z `from` to `to` over the course's ground, the clearance it settles to after
// the first 1.5 m and the worst change from it after.
fn Rolled roll(sim::Sim* sim, float x, float from, float to)
{
	RayResult ground = physics::world_cast_ray_closest(sim.world, { x, course::MAX_EXTENT, from }, { 0.0f, -2.0f * course::MAX_EXTENT, 0.0f }, solid::seeing(solid::ELEMENT));
	assert(ground.hit, "no ground at x %g, z %g", x, from);
	BodyDef body_def = physics::default_body_def();
	body_def.body_type = BodyType.DYNAMIC;
	body_def.position = { x, ground.point.y + RADIUS, from };
	body_def.linear_velocity = { 0.0f, 0.0f, SPEED };
	body_def.angular_velocity = { SPEED / RADIUS, 0.0f, 0.0f };
	BodyId body = physics::create_body(sim.world, &body_def);
	ShapeDef shape_def = physics::default_shape_def();
	shape_def.density = 1000.0f;
	shape_def.base_material.friction = 1.0f;
	shape_def.filter.category_bits = solid::PROP;
	Sphere sphere = { .center = { 0.0f, 0.0f, 0.0f }, .radius = RADIUS };
	physics::create_sphere_shape(body, &shape_def, &sphere);

	Rolled rolled;
	bool settled = false;
	for (int i = 0; i < 4 * sim.tuning.step_hz; i++)
	{
		world::step(sim.world, &sim.settings);
		physics::Vec3 at = physics::body_get_position(body);
		if (at.z > to) break;
		if (at.z < from + 1.5f) continue;
		float c = clearance(sim.world, at);
		if (!settled)
		{
			rolled.settled = c;
			settled = true;
			continue;
		}
		if (c > RADIUS + TOUCHING) continue;
		rolled.worst = math::max(rolled.worst, math::abs(c - rolled.settled));
		rolled.samples++;
	}
	physics::destroy_body(body);
	return rolled;
}

fn void rolls_hold_their_clearance(String name, fixtures::CourseTexts texts, String start, float x, float from, float to, int at_least)
{
	course::Course loaded;
	defer loaded.free();
	fixtures::read_course(texts, &loaded);
	tuning::Tuning tuning = sim_scene::game_tuning_at(start);
	sim::Sim sim = sim_scene::make(&tuning, &loaded);
	defer sim.destroy();
	Rolled rolled = roll(&sim, x, from, to);
	assert(rolled.samples >= at_least, "%s: the sphere was on the ground for only %d samples", name, rolled.samples);
	assert(rolled.worst < SEAM_TOLERANCE, "%s: the clearance strayed %g from its settled %g", name, rolled.worst, rolled.settled);
}

fn void a_sphere_crosses_the_rings_seams() @test
{
	// Three tiles in a column, a seam at z = -1 and one at z = 1.
	rolls_hold_their_clearance("ring", fixtures::ring_course_texts(), "south_west", 2.0f, -2.9f, 2.9f, 10);
}

fn void a_sphere_crosses_the_lanes_kicker_toe() @test
{
	rolls_hold_their_clearance("lanes", fixtures::lanes_course_texts(), "run_up", 8.0f, 20.0f, 41.0f, 30);
}

fn void a_sphere_crosses_the_shipped_jump_toes() @test
{
	rolls_hold_their_clearance("j1 kicker", fixtures::shipped_course_texts(), "s5a_standing_runup", 40.0f, -30.0f, -0.5f, 30);
	rolls_hold_their_clearance("j2 kicker", fixtures::shipped_course_texts(), "s5a_standing_runup", 64.0f, -30.0f, -0.5f, 30);
}

// A flat box slid across the seams between the lanes' slabs, which a sphere rolled along a lane never meets: a box's edge
// catches an internal edge of the mesh that is not marked, a ghost, and is thrown up by it (a metre, with the marking
// off). With the edges identified the box keeps to the surface within a centimetre and its vertical speed stays small.
fn void a_box_slid_across_the_lane_seams_stays_down() @test
{
	course::Course loaded;
	defer loaded.free();
	fixtures::read_course(fixtures::lanes_course_texts(), &loaded);
	tuning::Tuning tuning = sim_scene::game_tuning_at("run_up");
	sim::Sim sim = sim_scene::make(&tuning, &loaded);
	defer sim.destroy();
	BodyId box = sim_scene::drop_box(sim.world, { 9.5f, 0.02f + 0.04f + 0.0005f, 10.0f }, { -20.0f, 0.0f, 0.0f }, 0.2f, 0.04f, 0.2f);
	float worst = 0.0f;
	float worst_speed = 0.0f;
	for (int i = 0; i < sim.tuning.step_hz / 2; i++)
	{
		world::step(sim.world, &sim.settings);
		physics::Vec3 at = physics::body_get_position(box);
		if (at.x > 6.5f || at.x < -5.0f) continue;
		worst = math::max(worst, math::abs(at.y - 0.06f));
		worst_speed = math::max(worst_speed, math::abs(physics::body_get_linear_velocity(box).y));
	}
	assert(worst < BOX_TOLERANCE, "the box left the surface by %g m", worst);
	assert(worst_speed < BOX_VERTICAL_SPEED, "the box was thrown up at %g m/s", worst_speed);
}
