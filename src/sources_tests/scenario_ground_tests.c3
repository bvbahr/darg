// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// What the scenarios stand a car on, tried on their own with the 4x4 in the world: a slab's height, a ridge's crest and ends, a
// run that starts from the start, and the friction a driven wheel is pushed with (the gates of the W6 and W7 tests read these, so
// a mistake in one would be a mistake in a gate). They need the pinned 4x4 to stand in the world.
module darg::sources_tests::scenario_ground_tests;

import darg::physics;
import darg::scenario::fixture;
import darg::scenario::ground;
import darg::scenario::harness;
import darg::scenario::obstacle;
import darg::sim::command;
import darg::sources_tests::rig_tests;
import std::collections::list;
import std::math;

const float NEAR = 0.0001f;

fn bool near(float a, float b, float tolerance = NEAR) => math::abs(a - b) <= tolerance;

// The height of the highest thing a ray from 2 m up meets at (`x`, `z`), or -1 where it meets nothing.
fn float top_at(harness::Scenario* scenario, float x, float z)
{
	RayResult hit = physics::world_cast_ray_closest(scenario.world, { x, 2.0f, z }, { 0.0f, -4.0f, 0.0f }, physics::default_query_filter());
	return hit.hit ? hit.point.y : -1.0f;
}

fn void a_slab_stands_its_height_above_the_ground() @test
{
	@pool()
	{
		rig_tests::Pinned pinned;
		pinned.open();
		defer pinned.close();
		fixture::Fixture fixture = pinned.fixture();
		harness::Scenario scenario = harness::create_on(&fixture, harness::defaults());
		defer scenario.destroy();
		float height = 0.08f;
		float sunk = 0.5f * height;
		BodyId body = scenario.add_slab({ 5.0f, sunk - 0.5f, 20.0f }, { 0.3f, sunk + 0.5f, 0.4f }, 0.9f);
		assert(physics::body_get_type(body) == BodyType.STATIC, "the slab is not static");
		assert(near(top_at(&scenario, 5.0f, 20.0f), height, 0.001f), "the slab's top is %g up, not %g", top_at(&scenario, 5.0f, 20.0f), height);
		assert(near(top_at(&scenario, 5.0f, 20.5f), 0.0f, 0.001f), "past the slab's end the ground is %g up", top_at(&scenario, 5.0f, 20.5f));
		assert(near(top_at(&scenario, 5.4f, 20.0f), 0.0f, 0.001f), "past the slab's side the ground is %g up", top_at(&scenario, 5.4f, 20.0f));
	};
}

fn void a_ridge_peaks_at_its_middle_and_runs_off_to_the_ground_at_its_ends() @test
{
	@pool()
	{
		rig_tests::Pinned pinned;
		pinned.open();
		defer pinned.close();
		fixture::Fixture fixture = pinned.fixture();
		harness::Scenario scenario = harness::create_on(&fixture, harness::defaults());
		defer scenario.destroy();
		BodyId body = ground::add_ridge(&scenario, 20.0f, 0.4f, 0.1f, 1.0f);
		assert(physics::body_get_type(body) == BodyType.STATIC, "the ridge is not static");
		assert(near(top_at(&scenario, 0.0f, 20.2f), 0.1f, 0.001f), "the ridge's crest is %g up, not 0.1", top_at(&scenario, 0.0f, 20.2f));
		// A quarter along, halfway up the slope from the sunk base to the crest.
		float halfway = -ground::RIDGE_SUNK + 0.5f * (0.1f + ground::RIDGE_SUNK);
		assert(near(top_at(&scenario, 0.0f, 20.1f), halfway, 0.001f), "the ridge is %g up a quarter along, not %g", top_at(&scenario, 0.0f, 20.1f), halfway);
		assert(near(top_at(&scenario, 0.0f, 20.5f), 0.0f, 0.001f), "past the ridge's end the ground is %g up", top_at(&scenario, 0.0f, 20.5f));
		assert(near(top_at(&scenario, 1.5f, 20.2f), 0.0f, 0.001f), "beside the ridge the ground is %g up", top_at(&scenario, 1.5f, 20.2f));
	};
}

fn void a_run_from_the_start_has_the_start_and_then_each_step() @test
{
	@pool()
	{
		rig_tests::Pinned pinned;
		pinned.open();
		defer pinned.close();
		fixture::Fixture fixture = pinned.fixture();
		harness::Scenario scenario = harness::create_on(&fixture, harness::defaults());
		defer scenario.destroy();
		command::Command idle;
		List{harness::Sample} trace = ground::run_from_start(&scenario, 5, scenario.commands(idle));
		assert(trace.len() == 6, "a run of 5 steps has %d samples", (int)trace.len());
		assert(trace[0].tick == 0 && near(trace[0].time, 0.0f), "the first sample is of tick %d, not the start", trace[0].tick);
		assert(trace[5].tick == 5 && near(trace[5].time, 5.0f / 60.0f), "the last sample is of tick %d", trace[5].tick);
		assert(near(trace[0].chassis.p.y, fixture.standing_height(), 0.001f), "the first sample's chassis is at %g, not where the car was put", trace[0].chassis.p.y);
	};
}

// The friction a driven wheel is pushed with is read from its contact: forward along z, and absent from a car at rest.
fn void a_driven_wheels_friction_force_is_read_from_its_contact() @test
{
	@pool()
	{
		rig_tests::Pinned pinned;
		pinned.open();
		defer pinned.close();
		fixture::Fixture fixture = pinned.fixture();
		harness::Scenario scenario = harness::create_on(&fixture, harness::defaults());
		defer scenario.destroy();
		command::Command idle;
		List{harness::Sample} rest = ground::run_from_start(&scenario, 60, scenario.commands(idle));
		harness::Sample settled = rest[rest.len() - 1];
		command::Command throttle = { .throttle = 0.5f };
		List{harness::Sample} driven = ground::run_from_start(&scenario, 30, scenario.commands(throttle));
		harness::Sample pushed = driven[driven.len() - 1];
		foreach (i, state : pushed.wheels)
		{
			assert(state.friction_force.z > 100.0f, "wheel %d is pushed forward by %g N of friction under throttle", (int)i, state.friction_force.z);
			assert(math::abs(settled.wheels[i].friction_force.z) < 100.0f, "wheel %d at rest is pushed by %g N of friction", (int)i, settled.wheels[i].friction_force.z);
		}
	};
}

// ---- the obstacle in the world ----

fn void an_obstacle_is_pressed_on_by_a_body_that_rests_on_it() @test
{
	@pool()
	{
		rig_tests::Pinned pinned;
		pinned.open();
		defer pinned.close();
		fixture::Fixture fixture = pinned.fixture();
		harness::Scenario scenario = harness::create_on(&fixture, harness::defaults());
		defer scenario.destroy();
		BodyId slab = scenario.add_slab({ 0.0f, 0.5f, 30.0f }, { 1.0f, 0.5f, 1.0f }, 1.0f);
		assert(!obstacle::pressed_on(slab), "a slab nothing touches is pressed on");
		assert(!obstacle::pressed_on(scenario.ground), "a ground nothing but a resting car's wheels touch is pressed on before the first step");
		obstacle::Run run = obstacle::drive(&scenario, scenario.ground, 0.5f);
		assert(run.pressed, "the ground the car stands on is not pressed on over half a second");
		assert(run.trace.len() == 31, "a run of half a second at 60 Hz has %d samples, not 31 (the start and 30 steps)", (int)run.trace.len());
		assert(near(run.trace[0].time, 0.0f) && near(run.trace[30].time, 0.5f), "the run goes from %g to %g s", run.trace[0].time, run.trace[30].time);
		obstacle::Run apart = obstacle::drive(&scenario, slab, 0.2f);
		assert(!apart.pressed, "a slab the car never reaches is pressed on");
	};
}
