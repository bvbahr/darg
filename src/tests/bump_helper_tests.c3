// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// What W6's tests stand on, tried on their own: the fender probes' document and depth, the ground's slab and ridge, a run that
// starts from the start, and what a sample says of the chassis and the tub (the gates of src/sources_tests/bump_tests.c3 read
// these, so a mistake in one would be a mistake in a gate).
module darg::tests::bump_helper_tests;

import darg::box_car::car;
import darg::box_car::documents;
import darg::box_car::driver;
import darg::box_car::fenders;
import darg::box_car::spec;
import darg::physics;
import darg::scenario::ground;
import darg::scenario::harness;
import darg::scenario::motion;
import darg::scenario::theory;
import darg::sim::command;
import darg::sim::content;
import darg::sim::maths;
import std::collections::list;
import std::math;

const float NEAR = 0.0001f;
const float SEAM_FRICTION = 0.9f;
const float SIDE = 0.7071068f; // sin and cos of 45 degrees, half a quarter turn's half angle

fn bool near(float a, float b, float tolerance = NEAR) => math::abs(a - b) <= tolerance;

fn car::Rig shipped_rig() => { .spec = documents::the_spec(), .tyre_friction = SEAM_FRICTION };

// The probes read again from `text`: the reason it is refused, or an empty string where it is not.
fn String refused_with(String text)
{
	content::Refusal refusal;
	fenders::Fenders probes;
	if (fenders::read(text, &probes, &refusal)) return "";
	return refusal.message().copy(tmem);
}

// `text` with the one place it holds `from` given `to`: a case that changed nothing would prove nothing.
fn String replaced_once(String text, String from, String to)
{
	sz at = text.index_of(from)!!;
	assert(!text[at + from.len..].contains(from), "the anchor %s occurs more than once", from);
	return string::tformat("%s%s%s", text[:at], to, text[at + from.len..]);
}

// ---- the fender probes ----

fn void the_fender_probes_are_read_from_their_document() @test
{
	fenders::Fenders probes = documents::the_fenders();
	assert(near(probes.half.x, 0.12f) && near(probes.half.y, 0.04f) && near(probes.half.z, 0.45f), "the probes are (%g, %g, %g) half", probes.half.x, probes.half.y, probes.half.z);
	assert(near(probes.x, 0.74f) && near(probes.height, 0.84f), "the probes stand %g from the midline, %g up", probes.x, probes.height);
}

fn void a_fender_probes_document_with_a_wrong_figure_is_refused() @test
{
	String text = documents::fender_probes_text();
	assert(refused_with(text) == "", "the shipped probes are refused: %s", refused_with(text));
	String unknown = refused_with(replaced_once(text, "\"x\": 0.74,", "\"x\": 0.74, \"colour\": 1,"));
	assert(unknown.contains("colour"), "an unknown key was not refused as one: %s", unknown);
	String missing = refused_with(replaced_once(text, "\"height\"", "\"hight\""));
	assert(missing != "", "a document with no height was read");
	String negative = refused_with(replaced_once(text, "\"x\": 0.74", "\"x\": -0.74"));
	assert(negative != "", "a negative distance from the midline was read");
	String flat = refused_with(replaced_once(text, "[0.12, 0.04, 0.45]", "[0.12, 0.0, 0.45]"));
	assert(flat != "", "a probe with no thickness was read");
	assert(refused_with("[]") != "", "a document that is not an object was read");
}

fn void a_probe_stands_over_its_wheel_on_its_side() @test
{
	spec::Spec spec = documents::the_spec();
	fenders::Fenders probes = documents::the_fenders();
	foreach (corner, wheel : spec.wheels)
	{
		float[<3>] centre = probes.centre(&spec, corner);
		assert(near(centre.z, wheel.hub.z), "corner %d's probe is at z %g, its hub at %g", (int)corner, centre.z, wheel.hub.z);
		assert((centre.x > 0.0f) == (wheel.hub.x > 0.0f) && near(math::abs(centre.x), probes.x), "corner %d's probe is at x %g", (int)corner, centre.x);
		assert(near(centre.y, probes.height), "corner %d's probe is at %g up", (int)corner, centre.y);
	}
}

fn void a_sphere_is_as_deep_in_a_box_as_its_surface_and_centre_say() @test
{
	float[<3>] half = { 1.0f, 1.0f, 1.0f };
	float[<3>] origin = { 0.0f, 0.0f, 0.0f };
	assert(near(fenders::sphere_depth_in_box(origin, half, origin, 0.5f), 1.5f), "a centred sphere is %g deep", fenders::sphere_depth_in_box(origin, half, origin, 0.5f));
	assert(near(
		fenders::sphere_depth_in_box(origin, half, { 1.5f, 0.0f, 0.0f }, 0.5f),
		0.0f
	), "a sphere touching a face is %g deep", fenders::sphere_depth_in_box(origin, half, { 1.5f, 0.0f, 0.0f }, 0.5f));
	assert(near(
		fenders::sphere_depth_in_box(origin, half, { 3.0f, 0.0f, 0.0f }, 0.5f),
		-1.5f
	), "a sphere clear of the box is %g deep", fenders::sphere_depth_in_box(origin, half, { 3.0f, 0.0f, 0.0f }, 0.5f));
	// Off a corner it is the distance to the corner that counts, not to the faces.
	float corner = fenders::sphere_depth_in_box(origin, half, { 2.0f, 2.0f, 1.0f }, 2.0f);
	assert(near(corner, 2.0f - math::sqrt(2.0f)), "a sphere off an edge is %g deep", corner);
}

fn void a_probe_is_deep_where_a_tyre_reaches_it() @test
{
	spec::Spec spec = documents::the_spec();
	fenders::Fenders probes = documents::the_fenders();
	float[<3>] at = probes.centre(&spec, 1);
	assert(near(probes.depth(&spec, 1, at), spec.tyre_radius + probes.half.y), "a tyre centred in its probe is %g deep", probes.depth(&spec, 1, at));
	float[<3>] below = { 0.0f, probes.half.y + spec.tyre_radius + 0.1f, 0.0f };
	float[<3>] clear = at - below;
	assert(near(probes.depth(&spec, 1, clear), -0.1f), "a tyre 0.1 m below its probe is %g deep", probes.depth(&spec, 1, clear));
}

fn void probes_on_the_chassis_leave_its_mass_alone() @test
{
	car::Rig rig = shipped_rig();
	fenders::Fenders probes = documents::the_fenders();
	harness::Scenario bare = harness::create(&rig, harness::defaults());
	defer bare.destroy();
	harness::Scenario fendered = harness::create(&rig, harness::defaults());
	defer fendered.destroy();
	probes.attach(fendered.car.chassis, &fendered.rig.spec);
	int added = physics::body_get_shape_count(fendered.car.chassis) - physics::body_get_shape_count(bare.car.chassis);
	assert(added == (int)spec::WHEELS, "%d shapes came with the probes, not one a wheel", added);
	float mass = physics::body_get_mass(fendered.car.chassis);
	assert(near(mass, physics::body_get_mass(bare.car.chassis), 0.001f), "the probes changed the chassis's mass from %g to %g", physics::body_get_mass(bare.car.chassis), mass);
}

// ---- the reference drive ----

// Goose's 0.12 on the 4x4 pulling away: 280 N m at idle through 2.9 and 3.5 over four wheels, which the box car's constant drive
// of 490 N m a wheel matches at a throttle of 0.174.
fn void the_reference_torque_is_the_engines_through_its_gears_over_the_wheels() @test
{
	float torque = theory::reference_wheel_torque(0.12f, 280.0f, 2.9f, 3.5f, 4);
	assert(near(torque, 85.26f, 0.001f), "the reference torque is %g N m a wheel, not 85.26", torque);
	assert(near(theory::matching_throttle(torque, 490.0f), 0.174f, 0.0001f), "the matching throttle is %g, not 0.174", theory::matching_throttle(torque, 490.0f));
	assert(near(theory::reference_wheel_torque(0.24f, 280.0f, 2.9f, 3.5f, 4), 2.0f * torque, 0.001f), "twice the throttle does not give twice the torque");
	assert(near(theory::reference_wheel_torque(0.12f, 280.0f, 2.9f, 3.5f, 2), 2.0f * torque, 0.001f), "half the wheels does not give twice the torque each");
}

// ---- the ground ----

// The height of the highest thing a ray from 2 m up meets at (`x`, `z`), or -1 where it meets nothing.
fn float top_at(harness::Scenario* scenario, float x, float z)
{
	RayResult hit = physics::world_cast_ray_closest(scenario.world, { x, 2.0f, z }, { 0.0f, -4.0f, 0.0f }, physics::default_query_filter());
	return hit.hit ? hit.point.y : -1.0f;
}

fn void a_slab_stands_its_height_above_the_ground() @test
{
	car::Rig rig = shipped_rig();
	harness::Scenario scenario = harness::create(&rig, harness::defaults());
	defer scenario.destroy();
	float height = 0.08f;
	float sunk = 0.5f * height;
	BodyId body = scenario.add_slab({ 5.0f, sunk - 0.5f, 20.0f }, { 0.3f, sunk + 0.5f, 0.4f }, 0.9f);
	assert(physics::body_get_type(body) == BodyType.STATIC, "the slab is not static");
	assert(near(top_at(&scenario, 5.0f, 20.0f), height, 0.001f), "the slab's top is %g up, not %g", top_at(&scenario, 5.0f, 20.0f), height);
	assert(near(top_at(&scenario, 5.0f, 20.5f), 0.0f, 0.001f), "past the slab's end the ground is %g up", top_at(&scenario, 5.0f, 20.5f));
	assert(near(top_at(&scenario, 5.4f, 20.0f), 0.0f, 0.001f), "past the slab's side the ground is %g up", top_at(&scenario, 5.4f, 20.0f));
}

fn void a_ridge_peaks_at_its_middle_and_runs_off_to_the_ground_at_its_ends() @test
{
	car::Rig rig = shipped_rig();
	harness::Scenario scenario = harness::create(&rig, harness::defaults());
	defer scenario.destroy();
	BodyId body = ground::add_ridge(&scenario, 20.0f, 0.4f, 0.1f, 1.0f);
	assert(physics::body_get_type(body) == BodyType.STATIC, "the ridge is not static");
	assert(near(top_at(&scenario, 0.0f, 20.2f), 0.1f, 0.001f), "the ridge's crest is %g up, not 0.1", top_at(&scenario, 0.0f, 20.2f));
	// A quarter along, halfway up the slope from the sunk base to the crest.
	float halfway = -ground::RIDGE_SUNK + 0.5f * (0.1f + ground::RIDGE_SUNK);
	assert(near(top_at(&scenario, 0.0f, 20.1f), halfway, 0.001f), "the ridge is %g up a quarter along, not %g", top_at(&scenario, 0.0f, 20.1f), halfway);
	assert(near(top_at(&scenario, 0.0f, 20.5f), 0.0f, 0.001f), "past the ridge's end the ground is %g up", top_at(&scenario, 0.0f, 20.5f));
	assert(near(top_at(&scenario, 1.5f, 20.2f), 0.0f, 0.001f), "beside the ridge the ground is %g up", top_at(&scenario, 1.5f, 20.2f));
}

fn void a_run_from_the_start_has_the_start_and_then_each_step() @test
{
	car::Rig rig = shipped_rig();
	harness::Scenario scenario = harness::create(&rig, harness::defaults());
	defer scenario.destroy();
	command::Command idle;
	List{harness::Sample} trace = ground::run_from_start(&scenario, 5, driver::commands(&rig.spec, idle));
	assert(trace.len() == 6, "a run of 5 steps has %d samples", (int)trace.len());
	assert(trace[0].tick == 0 && near(trace[0].time, 0.0f), "the first sample is of tick %d, not the start", trace[0].tick);
	assert(trace[5].tick == 5 && near(trace[5].time, 5.0f / 60.0f), "the last sample is of tick %d", trace[5].tick);
	assert(near(trace[0].chassis.p.y, rig.spec.lift() + 0.0f, 0.001f), "the first sample's chassis is at %g, not where the car was put", trace[0].chassis.p.y);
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
	car::Rig rig = shipped_rig();
	harness::Scenario scenario = harness::create(&rig, harness::defaults());
	defer scenario.destroy();
	harness::Sample sample = scenario.sample();
	assert(motion::finite(&sample), "a car at rest is not finite");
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

// The friction a driven wheel is pushed with is read from its contact: forward along z, and absent from a car at rest.
fn void a_driven_wheels_friction_force_is_read_from_its_contact() @test
{
	car::Rig rig = shipped_rig();
	harness::Scenario scenario = harness::create(&rig, harness::defaults());
	defer scenario.destroy();
	command::Command idle;
	List{harness::Sample} rest = ground::run_from_start(&scenario, 60, driver::commands(&rig.spec, idle));
	harness::Sample settled = rest[rest.len() - 1];
	command::Command throttle = { .throttle = 0.5f };
	List{harness::Sample} driven = ground::run_from_start(&scenario, 30, driver::commands(&rig.spec, throttle));
	harness::Sample pushed = driven[driven.len() - 1];
	foreach (i, state : pushed.wheels)
	{
		assert(state.friction_force.z > 100.0f, "wheel %d is pushed forward by %g N of friction under throttle", (int)i, state.friction_force.z);
		assert(math::abs(settled.wheels[i].friction_force.z) < 100.0f, "wheel %d at rest is pushed by %g N of friction", (int)i, settled.wheels[i].friction_force.z);
	}
}

fn void the_tub_hangs_its_height_over_a_level_ground_and_its_corner_over_a_tilted_one() @test
{
	car::Rig rig = shipped_rig();
	harness::Scenario scenario = harness::create(&rig, harness::defaults());
	defer scenario.destroy();
	harness::Sample sample = scenario.sample();
	spec::Spec* spec = &rig.spec;
	float level = motion::tub_clearance(spec, &sample);
	assert(near(level, sample.chassis.p.y + spec.tub_position.y - spec.tub_half.y, 0.0005f), "a level car's tub is %g up", level);
	// Rolled a quarter turn about the car's own axis, the tub's lowest corner is the one its width reaches.
	sample.chassis = { .p = { 0.0f, 3.0f, 0.0f }, .q = { { 0.0f, 0.0f, SIDE }, SIDE } };
	float on_its_side = motion::tub_clearance(spec, &sample);
	assert(near(on_its_side, 3.0f + spec.tub_position.x - spec.tub_half.x, 0.0005f), "a car on its side has its tub %g up", on_its_side);
}
