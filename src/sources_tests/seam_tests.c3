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
import darg::sim::command;
import darg::sim::controls;
import darg::sim::drivetrain;
import darg::sim::rig;
import darg::sim::wheel;
import darg::sources_tests::rig_tests;
import std::collections::list;
import std::math;

const float NEAR = 0.0001f;
// DESIGN's figures for the golden, which its working rounds to the digits it gives.
const float DESIGN_STANDING_HEIGHT = 0.6478f;
const float DESIGN_CHASSIS_STANDING_HEIGHT = 0.6662f;
const float DESIGN_TOLERANCE = 0.00006f;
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
		fixture::Fixture base = pinned.fixture();
		// The three frequencies W8 holds the joints at, each as asked, with the tuning's damping ratio kept.
		float[3] asked = { 30.0f, 60.0f, 120.0f };
		foreach (want : asked)
		{
			fixture::Fixture fixture = base.with_hold_hertz(want);
			harness::Scenario scenario = harness::create_on(&fixture, harness::defaults());
			defer scenario.destroy();
			foreach (i, &wheel : scenario.car.wheels)
			{
				float hertz;
				float damping_ratio;
				physics::joint_get_constraint_tuning(wheel.joint, &hertz, &damping_ratio);
				float kept = theory::corner_at(&base.rig, i).wheel.hold.damping_ratio;
				assert(hertz == want && damping_ratio == kept, "wheel %d's joint holds at %g Hz, %g, not %g Hz, %g", i, hertz, damping_ratio, want, kept);
			}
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

// The height the car stands at, held to DESIGN's own figures for the golden (0.6478 m the whole car's centre, 0.6662 m the
// chassis's), worked there by hand and not by `theory`, and then to the car the harness builds, whose bodies sit where the whole
// centre is.
fn void the_built_car_stands_at_the_height_design_works_out() @test
{
	@pool()
	{
		rig_tests::Pinned pinned;
		pinned.open();
		defer pinned.close();
		fixture::Fixture fixture = pinned.fixture();
		assert(near(
			theory::standing_height(&fixture.rig),
			DESIGN_STANDING_HEIGHT,
			DESIGN_TOLERANCE
		), "the whole car's centre stands %g m up, not DESIGN's %g", theory::standing_height(&fixture.rig), DESIGN_STANDING_HEIGHT);
		assert(near(
			theory::chassis_standing_height(&fixture.rig),
			DESIGN_CHASSIS_STANDING_HEIGHT,
			DESIGN_TOLERANCE
		), "the chassis's centre stands %g m up, not DESIGN's %g", theory::chassis_standing_height(&fixture.rig), DESIGN_CHASSIS_STANDING_HEIGHT);
		harness::Scenario scenario = harness::create_on(&fixture, harness::defaults());
		defer scenario.destroy();
		float centre = scenario.car.centre().y;
		assert(near(centre, DESIGN_STANDING_HEIGHT, DESIGN_TOLERANCE), "the built car's centre is %g m up, not DESIGN's %g", centre, DESIGN_STANDING_HEIGHT);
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

// W6.3's drive reads where the wheels turn now: wheels set turning at four different speeds give the torque the engine has at
// their mean, which is not the torque it has at rest, and each wheel's command is its own corner's.
fn void a_driven_command_reads_the_wheels_live_spins() @test
{
	@pool()
	{
		rig_tests::Pinned pinned;
		pinned.open();
		defer pinned.close();
		fixture::Fixture fixture = pinned.fixture();
		harness::Scenario scenario = harness::create_on(&fixture, harness::defaults());
		defer scenario.destroy();
		command::Command asked = { .throttle = 0.12f };
		controls::Controls controls = { .throttle = 0.12f };
		wheel::Command[rig::CORNERS] at_rest = scenario.driven(asked);
		// A turn about the body's x reads as a positive spin; the golden's places 0 to 3 are FR, FL, RR, RL.
		float[rig::CORNERS] speeds = { 20.0f, 40.0f, 60.0f, 80.0f };
		foreach (place, speed : speeds) physics::body_set_angular_velocity(scenario.car.wheels[place].body, { speed, 0.0f, 0.0f });
		foreach (place, speed : speeds) assert(near(
			scenario.car.wheels[place].spin(),
			speed,
			0.01f * speed
		), "wheel %d reads %g rad/s, not the %g set", place, scenario.car.wheels[place].spin(), speed);
		float[rig::CORNERS] spins;
		spins[rig::FRONT_RIGHT] = 20.0f;
		spins[rig::FRONT_LEFT] = 40.0f;
		spins[rig::REAR_RIGHT] = 60.0f;
		spins[rig::REAR_LEFT] = 80.0f;
		drivetrain::Answer expected = drivetrain::answer(&fixture.rig, controls, spins);
		drivetrain::Answer stood = drivetrain::answer(&fixture.rig, controls, { });
		wheel::Command[rig::CORNERS] driven = scenario.driven(asked);
		foreach (place, corner : fixture::GOLDEN_ORDER)
		{
			wheel::Command want = expected.commands[corner];
			assert(near(
				driven[place].spin_torque,
				want.spin_torque,
				0.001f * want.spin_torque
			), "wheel %d is given %g N m, the engine's at these spins %g", place, driven[place].spin_torque, want.spin_torque);
			assert(near(driven[place].spin_speed, want.spin_speed, 0.001f * want.spin_speed), "wheel %d is driven to %g rad/s, not %g", place, driven[place].spin_speed, want.spin_speed);
			assert(near(
				at_rest[place].spin_torque,
				stood.commands[corner].spin_torque,
				0.001f * stood.commands[corner].spin_torque
			), "a car at rest is given %g N m, not %g", at_rest[place].spin_torque, stood.commands[corner].spin_torque);
			assert(math::abs(
				driven[place].spin_torque - at_rest[place].spin_torque
			) > 0.05f * at_rest[place].spin_torque, "wheel %d's torque %g is the one at rest, %g", place, driven[place].spin_torque, at_rest[place].spin_torque);
		}
	};
}

// A step hands each place of the golden's order its own command: four commands, each different, reach the four wheels they name.
fn void a_step_gives_each_wheel_its_own_command() @test
{
	@pool()
	{
		rig_tests::Pinned pinned;
		pinned.open();
		defer pinned.close();
		fixture::Fixture fixture = pinned.fixture();
		harness::Scenario scenario = harness::create_on(&fixture, harness::defaults());
		defer scenario.destroy();
		wheel::Command[rig::CORNERS] each;
		foreach (place, &command : each) *command = { .spin_speed = 1.0f + (float)place, .spin_torque = 100.0f * (1.0f + (float)place), .steer_angle = 0.0f };
		scenario.step(each);
		foreach (place, &held : scenario.car.wheels)
		{
			assert(physics::wheel_joint_get_spin_motor_speed(
				held.joint
			) == each[place].spin_speed, "place %d's motor is set to %g rad/s, not its own %g", place, physics::wheel_joint_get_spin_motor_speed(held.joint), each[place].spin_speed);
			assert(physics::wheel_joint_get_max_spin_torque(
				held.joint
			) == each[place].spin_torque, "place %d's motor may use %g N m, not its own %g", place, physics::wheel_joint_get_max_spin_torque(held.joint), each[place].spin_torque);
		}
	};
}
