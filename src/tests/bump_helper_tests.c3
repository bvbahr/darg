// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// What W6's tests stand on, tried on their own and by hand, with no car: a sphere's depth in a box, what a sample says of the
// chassis and of its boxes (the gates of src/sources_tests/bump_tests.c3 read these, so a mistake in one would be a mistake in
// a gate). The ground's slab and ridge, which need a car to stand in, are tried in src/sources_tests/scenario_ground_tests.c3.
module darg::tests::bump_helper_tests;

import darg::scenario::harness;
import darg::scenario::motion;
import darg::sim::mass;
import darg::physics;
import std::math;

const float NEAR = 0.0001f;
const float SIDE = 0.7071068f; // sin and cos of 45 degrees, half a quarter turn's half angle

fn bool near(float a, float b, float tolerance = NEAR) => math::abs(a - b) <= tolerance;

fn void a_sphere_is_as_deep_in_a_box_as_its_surface_and_centre_say() @test
{
	float[<3>] half = { 1.0f, 1.0f, 1.0f };
	float[<3>] origin = { 0.0f, 0.0f, 0.0f };
	assert(near(motion::sphere_depth_in_box(origin, half, origin, 0.5f), 1.5f), "a centred sphere is %g deep", motion::sphere_depth_in_box(origin, half, origin, 0.5f));
	assert(near(
		motion::sphere_depth_in_box(origin, half, { 1.5f, 0.0f, 0.0f }, 0.5f),
		0.0f
	), "a sphere touching a face is %g deep", motion::sphere_depth_in_box(origin, half, { 1.5f, 0.0f, 0.0f }, 0.5f));
	assert(near(
		motion::sphere_depth_in_box(origin, half, { 3.0f, 0.0f, 0.0f }, 0.5f),
		-1.5f
	), "a sphere clear of the box is %g deep", motion::sphere_depth_in_box(origin, half, { 3.0f, 0.0f, 0.0f }, 0.5f));
	// Off a corner it is the distance to the corner that counts, not to the faces.
	float corner = motion::sphere_depth_in_box(origin, half, { 2.0f, 2.0f, 1.0f }, 2.0f);
	assert(near(corner, 2.0f - math::sqrt(2.0f)), "a sphere off an edge is %g deep", corner);
}

// The chassis's boxes the readings below are tried on: a wide low one and a narrow one standing ahead of it and above.
fn mass::Box[2] chassis_boxes() => { { { -0.3, 0.4, -1.0 }, { 0.7, 0.6, 1.0 } }, { { -0.1, 0.5, 0.8 }, { 0.1, 0.9, 1.6 } } };

fn void a_spheres_depth_is_the_deepest_over_the_chassis_boxes() @test
{
	mass::Box[2] boxes = chassis_boxes();
	Transform level = { .p = { 0.0f, 0.0f, 0.0f }, .q = { { 0.0f, 0.0f, 0.0f }, 1.0f } };
	harness::Sample sample = { .chassis = level };
	// A sphere of 0.2 centred in the second box only is as deep as that box says, and the first adds nothing.
	float second = motion::depth_in_chassis(&boxes, &sample, { 0.0f, 0.7f, 1.2f }, 0.2f);
	assert(near(second, 0.3f), "a sphere in the narrow box is %g deep, not 0.3", second);
	// A sphere in both takes the deeper.
	float both = motion::depth_in_chassis(&boxes, &sample, { 0.0f, 0.5f, 0.9f }, 0.2f);
	assert(near(both, motion::sphere_depth_in_box({ 0.2f, 0.5f, 0.0f }, { 0.5f, 0.1f, 1.0f }, { 0.0f, 0.5f, 0.9f }, 0.2f)), "a sphere in two boxes is %g deep", both);
	// A sphere clear of every box is negative.
	assert(motion::depth_in_chassis(&boxes, &sample, { 0.0f, 3.0f, 0.0f }, 0.2f) < 0.0f, "a sphere far above the chassis is deep");
}

fn void the_chassis_hangs_its_lowest_corner_over_a_level_ground_and_a_tilted_one() @test
{
	mass::Box[2] boxes = chassis_boxes();
	harness::Sample sample;
	sample.chassis = { .p = { 0.0f, 1.0f, 0.0f }, .q = { { 0.0f, 0.0f, 0.0f }, 1.0f } };
	float level = motion::chassis_clearance(&boxes, &sample);
	assert(near(level, 1.4f, 0.0005f), "a level car's lowest box is %g up, not 1.4", level);
	// Rolled a quarter turn about the car's own axis, the lowest corner is the one the widest side reaches, which is not the
	// lowest box's.
	sample.chassis = { .p = { 0.0f, 3.0f, 0.0f }, .q = { { 0.0f, 0.0f, SIDE }, SIDE } };
	float on_its_side = motion::chassis_clearance(&boxes, &sample);
	assert(near(on_its_side, 3.0f - 0.3f, 0.0005f), "a car on its side has its boxes %g up, not 2.7", on_its_side);
}

// ---- what a sample says ----

fn void the_lean_is_the_angle_between_the_chassis_up_and_the_worlds() @test
{
	Transform level = { .q = { { 0.0f, 0.0f, 0.0f }, 1.0f } };
	Transform quarter = { .q = { { SIDE, 0.0f, 0.0f }, SIDE } }; // a quarter turn about x
	Transform over = { .q = { { 1.0f, 0.0f, 0.0f }, 0.0f } }; // a half turn about x
	assert(near(motion::lean_degrees(level), 0.0f, 0.01f), "a level chassis leans %g degrees", motion::lean_degrees(level));
	assert(near(motion::lean_degrees(quarter), 90.0f, 0.01f), "a chassis on its side leans %g degrees", motion::lean_degrees(quarter));
	assert(near(motion::lean_degrees(over), 180.0f, 0.01f), "a chassis upside down leans %g degrees", motion::lean_degrees(over));
	Transform yawed = { .q = { { 0.0f, SIDE, 0.0f }, SIDE } };
	assert(near(motion::lean_degrees(yawed), 0.0f, 0.01f), "a chassis turned about up leans %g degrees", motion::lean_degrees(yawed));
}

fn void a_point_of_the_world_is_read_in_the_chassis_frame() @test
{
	Transform chassis = { .p = { 1.0f, 2.0f, 3.0f }, .q = { { 0.0f, SIDE, 0.0f }, SIDE } }; // turned a quarter about up, so its z is the world's x
	float[<3>] local = motion::to_chassis(chassis, { 2.0f, 2.0f, 3.0f });
	assert(near(local.x, 0.0f) && near(local.y, 0.0f) && near(local.z, 1.0f), "the point is at (%g, %g, %g) in the chassis's frame", local.x, local.y, local.z);
	Transform level = { .p = { 1.0f, 2.0f, 3.0f }, .q = { { 0.0f, 0.0f, 0.0f }, 1.0f } };
	float[<3>] shifted = motion::to_chassis(level, { 1.5f, 2.5f, 3.5f });
	assert(near(shifted.x, 0.5f) && near(shifted.y, 0.5f) && near(shifted.z, 0.5f), "the point is at (%g, %g, %g) with the chassis level", shifted.x, shifted.y, shifted.z);
}

fn void a_sample_is_finite_until_a_figure_of_it_is_not() @test
{
	harness::Sample sample;
	assert(motion::finite(&sample), "a sample at rest is not finite");
	float zero = 0.0f;
	float nan = zero / zero;
	harness::Sample hub = sample;
	hub.bodies[2].p.z = nan;
	assert(!motion::finite(&hub), "a hub at NaN passed");
	harness::Sample load = sample;
	load.wheels[3].load = nan;
	assert(!motion::finite(&load), "a load at NaN passed");
	harness::Sample spin = sample;
	spin.wheels[0].spin_speed = 1.0f / zero;
	assert(!motion::finite(&spin), "a spin at infinity passed");
	harness::Sample velocity = sample;
	velocity.velocity.y = nan;
	assert(!motion::finite(&velocity), "a chassis velocity at NaN passed");
	// A wheel's spin about its transverse axes is read apart from its spin speed, which is the joint's.
	harness::Sample transverse = sample;
	transverse.body_angular_velocities[1].x = nan;
	assert(motion::finite(&sample) && !motion::finite(&transverse), "a wheel's transverse spin at NaN passed beside a finite spin speed %g", transverse.wheels[1].spin_speed);
	// Its friction force is read apart from its load: a finite normal impulse leaves a NaN friction impulse seen.
	harness::Sample friction = sample;
	friction.wheels[2].load = 1000.0f;
	friction.wheels[2].friction_force.z = nan;
	assert(!motion::finite(&friction), "a friction force at NaN passed beside a finite load of %g", friction.wheels[2].load);
	friction.wheels[2].friction_force = { 1.0f, 2.0f, 3.0f };
	assert(motion::finite(&friction), "a finite friction force failed");
}
