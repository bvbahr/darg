// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The world constructor and the game's step (src/sim/world.c3): a world keeps the settings it was made by, the worker
// bound the tuning refuses beyond is Box3D's own, and one step is the settings' length.
module darg::tests::world_tests;

import darg::physics;
import darg::sim::tuning;
import darg::sim::world;
import darg::tests::fixtures;
import darg::tests::physics_scene;
import std::math;

fn world::Settings fixture_settings()
{
	tuning::Tuning fixture = fixtures::read_tuning();
	return world::settings(&fixture);
}

fn void settings_are_the_tunings_and_box3ds_defaults_for_the_rest() @test
{
	tuning::Tuning fixture = fixtures::read_tuning();
	world::Settings settings = world::settings(&fixture);
	WorldDef defaults = physics::default_world_def();
	assert(settings.step_hz == fixture.step_hz && settings.sub_steps == fixture.sub_steps && settings.workers == fixture.workers);
	assert(settings.gravity.y == fixture.gravity.y);
	assert(settings.enable_sleep == defaults.enable_sleep && settings.enable_continuous == defaults.enable_continuous, "the settings differ from Box3D's own where the tuning is silent");
}

fn void a_world_keeps_the_settings_it_was_made_by() @test
{
	world::Settings settings = fixture_settings();
	WorldId world = world::create(&settings);
	assert(physics::world_get_gravity(world).y == settings.gravity.y, "the world's gravity is not the settings'");
	assert(physics::world_get_worker_count(world) == (CInt)settings.workers, "the world has %d workers, not the settings' %d", physics::world_get_worker_count(world), settings.workers);
	physics::destroy_world(world);
}

// The tuning refuses beyond tuning::MAX_WORKERS because Box3D would clamp the count without a sign: this shows the
// bound is Box3D's, and so tracks a change of it.
fn void the_worker_bound_the_tuning_refuses_beyond_is_box3ds_own() @test
{
	world::Settings settings = fixture_settings();
	settings.workers = tuning::MAX_WORKERS;
	WorldId most = world::create(&settings);
	assert(physics::world_get_worker_count(most) == tuning::MAX_WORKERS, "Box3D did not keep %d workers", tuning::MAX_WORKERS);
	physics::destroy_world(most);

	settings.workers = tuning::MAX_WORKERS + 1;
	WorldId beyond = world::create(&settings);
	assert(physics::world_get_worker_count(beyond) == tuning::MAX_WORKERS, "Box3D kept %d workers where the bound is %d", physics::world_get_worker_count(beyond), tuning::MAX_WORKERS);
	physics::destroy_world(beyond);
}

fn void a_step_is_the_settings_step() @test
{
	world::Settings settings = fixture_settings();
	settings.workers = 1;
	WorldId world = world::create(&settings);
	physics_scene::Box box = physics_scene::add_box(world, BodyType.DYNAMIC, { 0.0f, 100.0f, 0.0f }, { 0.5f, 0.5f, 0.5f });
	const int STEPS = 10;
	for (int i = 0; i < STEPS; i++) world::step(world, &settings);
	float expected = settings.gravity.y * STEPS / settings.step_hz;
	float fallen = physics::body_get_linear_velocity(box.body).y;
	assert(math::abs(fallen - expected) < 1e-3f, "the body fell at %g after %d steps of 1/%d s, not %g", fallen, STEPS, settings.step_hz, expected);
	physics::destroy_world(world);
}
