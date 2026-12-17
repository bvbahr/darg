// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The scenario harness and the wheel seam on the 4x4: the game's rate keeps what the scenarios default, the ground reaches past
// the longest run, a joint holds as the tuning says and a tyre carries the rig's rolling resistance and friction, and the seam's
// three calls (read at rest, apply, read after a run) do what the scenarios rely on. They are tests of the pinned 4x4, since the
// rig is derived from its sources.
module darg::sources_tests::seam_tests;

import darg::physics;
import darg::scenario::fixture;
import darg::scenario::harness;
import darg::scenario::theory;
import darg::sim::rig;
import darg::sim::wheel;
import darg::sources_tests::rig_tests;
import std::collections::list;
import std::math;

const float NEAR = 0.0001f;
// How far off its joint's axis a driven, steered wheel may stand while the joint still holds it: the soft constraint gives a
// millimetre under the drive's reaction.
const float SEPARATION_HELD = 0.005f;
const sz REAR_LEFT = 3; // in the golden's order: the front pair first, the right wheel first

fn bool near(float a, float b, float tolerance = NEAR) => math::abs(a - b) <= tolerance;

// ---- the harness ----

// Goose's game-rate scenario changes the rate and the sub-steps and nothing else: sleep stays off, so a car that has come to
// rest is still read at every step.
fn void the_games_rate_keeps_the_scenario_defaults() @test
{
	@pool()
	{
		rig_tests::Pinned pinned;
		pinned.open();
		defer pinned.close();
		fixture::Fixture fixture = pinned.fixture();
		harness::Config scenarios = harness::defaults();
		harness::Config games = harness::the_games();
		assert(games.world.step_hz == pinned.game.step_hz && games.world.sub_steps == pinned.game.sub_steps, "the game's rate is %d Hz of %d sub-steps", games.world.step_hz, games.world.sub_steps);
		assert(!scenarios.world.enable_sleep && !games.world.enable_sleep, "a scenario's car may sleep");
		assert(games.world.workers == scenarios.world.workers && games.ground_friction == scenarios.ground_friction, "the game's rate changed more than the rate");

		harness::Scenario scenario = harness::create_on(&fixture, games);
		defer scenario.destroy();
		scenario.run(scenario.steps_for(3.0f));
		assert(physics::body_is_awake(scenario.car.chassis), "a car at rest at the game's rate fell asleep");
	};
}

// What a ray down from above `x`, `z` meets first, as its height.
fn float height_at(harness::Scenario* scenario, float x, float z)
{
	RayResult hit = physics::world_cast_ray_closest(scenario.world, { x, 5.0f, z }, { 0.0f, -10.0f, 0.0f }, physics::default_query_filter());
	assert(hit.hit, "nothing is under (%g, %g)", x, z);
	return hit.point.y;
}

// The longest run, W2.1's 9 s at 490 N m a wheel, covers about 116 m: the ground is under the car that far and well past it.
fn void the_ground_reaches_past_the_longest_run() @test
{
	@pool()
	{
		rig_tests::Pinned pinned;
		pinned.open();
		defer pinned.close();
		fixture::Fixture fixture = pinned.fixture();
		harness::Scenario scenario = harness::create_on(&fixture, harness::defaults());
		defer scenario.destroy();
		float[*] ahead = { 116.0f, 500.0f, 1090.0f, -490.0f };
		foreach (z : ahead) assert(near(height_at(&scenario, 0.0f, z), 0.0f), "there is no ground %g m along the car's line", z);
		float[*] across = { -390.0f, 390.0f };
		foreach (x : across) assert(near(height_at(&scenario, x, 0.0f), 0.0f), "there is no ground %g m across", x);
	};
}

// ---- the build ----

fn void a_joint_holds_as_the_tuning_says() @test
{
	@pool()
	{
		rig_tests::Pinned pinned;
		pinned.open();
		defer pinned.close();
		fixture::Fixture fixture = pinned.fixture().with_hold_hertz(30.0f);
		harness::Scenario scenario = harness::create_on(&fixture, harness::defaults());
		defer scenario.destroy();
		foreach (i, &wheel : scenario.car.wheels)
		{
			float hertz;
			float damping_ratio;
			physics::joint_get_constraint_tuning(wheel.joint, &hertz, &damping_ratio);
			float kept = theory::corner_at(&fixture.rig, i).wheel.hold.damping_ratio;
			assert(hertz == 30.0f && damping_ratio == kept, "wheel %d's joint holds at %g Hz, %g, not 30 Hz, %g", i, hertz, damping_ratio, kept);
		}
	};
}

// The tyre is made with the cited rolling resistance, which Box3D leaves at none, and the friction the rig gave it.
fn void a_tyre_has_the_cited_rolling_resistance_and_the_rigs_friction() @test
{
	@pool()
	{
		rig_tests::Pinned pinned;
		pinned.open();
		defer pinned.close();
		fixture::Fixture fixture = pinned.fixture();
		harness::Scenario scenario = harness::create_on(&fixture, harness::defaults());
		defer scenario.destroy();
		assert(pinned.cited.rolling_resistance > 0.0f, "the cited rolling resistance is %g", pinned.cited.rolling_resistance);
		foreach (i, &wheel : scenario.car.wheels)
		{
			SurfaceMaterial surface = physics::shape_get_surface_material(wheel.shape);
			float friction = theory::corner_at(&fixture.rig, i).wheel.tyre.friction;
			assert(surface.rolling_resistance == pinned.cited.rolling_resistance, "wheel %d's tyre rolls against %g, not %g", i, surface.rolling_resistance, pinned.cited.rolling_resistance);
			assert(surface.friction == friction, "wheel %d's tyre grips at %g, not the %g it was given", i, surface.friction, friction);
		}
	};
}

// ---- the seam ----

fn void a_fresh_wheel_reads_its_rest() @test
{
	@pool()
	{
		rig_tests::Pinned pinned;
		pinned.open();
		defer pinned.close();
		fixture::Fixture fixture = pinned.fixture();
		harness::Scenario scenario = harness::create_on(&fixture, harness::defaults());
		defer scenario.destroy();
		float rest = theory::rest(&fixture.rig);
		foreach (i, &wheel : scenario.car.wheels)
		{
			wheel::State state = wheel.read(scenario.sub_step());
			assert(near(state.travel, rest), "wheel %d's travel is %g m, the rest sag %g", i, state.travel, rest);
			assert(near(state.separation, 0.0f), "wheel %d is %g m off its joint", i, state.separation);
			assert(state.spin_speed == 0.0f && state.steering_angle == 0.0f && state.load == 0.0f && !state.grounded, "wheel %d is not at rest", i);
		}
	};
}

fn void apply_sets_the_motor_and_the_steering() @test
{
	@pool()
	{
		rig_tests::Pinned pinned;
		pinned.open();
		defer pinned.close();
		fixture::Fixture fixture = pinned.fixture();
		harness::Scenario scenario = harness::create_on(&fixture, harness::defaults());
		defer scenario.destroy();
		wheel::Command command = { .spin_speed = 3.0f, .spin_torque = 700.0f, .steer_angle = 0.2f };
		foreach (&wheel : scenario.car.wheels) wheel.apply(command);
		foreach (i, &wheel : scenario.car.wheels)
		{
			assert(physics::wheel_joint_get_spin_motor_speed(wheel.joint) == 3.0f && physics::wheel_joint_get_max_spin_torque(wheel.joint) == 700.0f, "wheel %d's motor is not as asked", i);
			float target = physics::wheel_joint_get_target_steering_angle(wheel.joint);
			assert(target == (theory::corner_at(&fixture.rig, i).wheel.steered ? 0.2f : 0.0f), "wheel %d's steering target is %g", i, target);
		}
	};
}

fn void apply_wakes_the_chassis_only_when_the_command_changes() @test
{
	@pool()
	{
		rig_tests::Pinned pinned;
		pinned.open();
		defer pinned.close();
		fixture::Fixture fixture = pinned.fixture();
		harness::Config config = harness::defaults();
		config.world.enable_sleep = true;
		harness::Scenario scenario = harness::create_on(&fixture, config);
		defer scenario.destroy();
		scenario.run(scenario.steps_for(3.0f));
		assert(!physics::body_is_awake(scenario.car.chassis), "the settled car is still awake");

		wheel::Command held = { };
		foreach (&wheel : scenario.car.wheels) wheel.apply(held);
		assert(!physics::body_is_awake(scenario.car.chassis), "a command that changed nothing woke the car");
		held.spin_torque = 100.0f;
		scenario.car.wheels[0].apply(held);
		assert(physics::body_is_awake(scenario.car.chassis), "a motor setter left a car asleep that was asked to drive");

		scenario.run(scenario.steps_for(3.0f));
		assert(!physics::body_is_awake(scenario.car.chassis), "the car did not settle again");
		scenario.car.wheels[1].apply({ .steer_angle = 0.1f });
		assert(physics::body_is_awake(scenario.car.chassis), "a steering change left the car asleep");
		scenario.run(scenario.steps_for(3.0f));
		scenario.car.wheels[REAR_LEFT].apply({ .steer_angle = 0.1f });
		assert(!physics::body_is_awake(scenario.car.chassis), "a steering target on an unsteered wheel woke the car");
	};
}

fn void read_gives_what_the_wheel_did() @test
{
	@pool()
	{
		rig_tests::Pinned pinned;
		pinned.open();
		defer pinned.close();
		fixture::Fixture fixture = pinned.fixture();
		harness::Scenario scenario = harness::create_on(&fixture, harness::defaults());
		defer scenario.destroy();
		float spin = 3.0f;
		float steer = 0.2f;
		wheel::Command[rig::CORNERS] commands;
		foreach (&command : commands) *command = { .spin_speed = spin, .spin_torque = 3000.0f, .steer_angle = steer };
		List{harness::Sample} samples = scenario.run_held(scenario.steps_for(1.0f), commands);
		harness::Sample last = samples[samples.len() - 1];
		foreach (i, state : last.wheels)
		{
			assert(near(state.spin_speed, spin, 0.05f * spin), "wheel %d spins at %g rad/s, the motor's %g", i, state.spin_speed, spin);
			float steered = theory::corner_at(&fixture.rig, i).wheel.steered ? steer : 0.0f;
			assert(near(state.steering_angle, steered, 0.01f), "wheel %d steers %g rad, not %g", i, state.steering_angle, steered);
			assert(state.grounded && state.load > 0.0f, "wheel %d does not press the ground", i);
			assert(state.separation < SEPARATION_HELD, "wheel %d is %g m off its joint", i, state.separation);
		}
		assert(last.velocity.z > 0.0f, "the car does not drive forward");
		assert(last.tick == samples.len(), "the sample counts %d steps of %d", last.tick, samples.len());
	};
}
