// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// W0 through the seam, on the 4x4: what the probe of src/tests/wheel_axis_tests.c3 found of a wheel joint's axes, as the 4x4's own
// wheels carry it. Supplementary checks, not parity gates: Goose's W0 is the probe, and its signs are what these three carry
// through the seam. They assert signs only; every figure beside them is measured and never asserted. The 4x4 is the rig derived
// from the pinned sources, so the steering, the spin and the springs are the ones the game drives.
module darg::sources_tests::axis_tests;

import darg::physics;
import darg::scenario::fixture;
import darg::scenario::harness;
import darg::scenario::theory;
import darg::sim::command;
import darg::sim::maths;
import darg::sim::rig;
import darg::sim::wheel;
import darg::sources_tests::rig_tests;
import std::collections::list;
import std::math;

// Where the wheel rolls, along the world's x, as the steering turned it: the sine of its heading.
fn float rolls_towards_x(wheel::Wheel* wheel)
{
	return maths::rotate(physics::body_get_rotation(wheel.body), { 0.0f, 0.0f, 1.0f }).x;
}

// A steer of the command's, from -1 to 1 towards the vehicle's right, reaches the front wheels as a joint angle that is
// negative: the car's frames turn a positive angle to the left. The inner wheel of the turn takes the larger angle. How closely
// the pair reach the Ackermann geometry (the cotangents' difference is the track over the wheelbase) is W5.1's gate, and is
// measured here.
fn void a_command_to_the_right_turns_the_front_wheels_to_the_right() @test
{
	@pool()
	{
		rig_tests::Pinned pinned;
		pinned.open();
		defer pinned.close();
		fixture::Fixture fixture = pinned.fixture();
		rig::Rig* rg = &fixture.rig;
		harness::Scenario scenario = harness::create_on(&fixture, harness::defaults());
		defer scenario.destroy();
		command::Command right = { .steer = 0.5f };
		List{harness::Sample} samples = scenario.drive(right, scenario.steps_for(1.0f));
		harness::Sample last = samples[samples.len() - 1];
		float right_wheel = last.wheels[0].steering_angle;
		float left_wheel = last.wheels[1].steering_angle;
		harness::measure("W0 right wheel's steering angle", right_wheel);
		harness::measure("W0 left wheel's steering angle", left_wheel);
		harness::check("W0 supplementary: a command to the right gives both front wheels a negative joint angle", right_wheel < 0.0f && left_wheel < 0.0f);
		harness::check("W0 supplementary: the inner wheel of the turn, the right, takes the larger angle", -right_wheel > -left_wheel);
		float track = 2.0f * rg.half_track();
		float cotangents = 1.0f / math::tan(-left_wheel) - 1.0f / math::tan(-right_wheel);
		harness::measure("W0 Ackermann: the outer wheel's cotangent less the inner's", cotangents);
		harness::measure("W0 Ackermann: the track over the wheelbase", track / rg.wheelbase());
		harness::check("W0 supplementary: the front wheels roll towards -x, to the right", rolls_towards_x(&scenario.car.wheels[0]) < 0.0f && rolls_towards_x(&scenario.car.wheels[1]) < 0.0f);
		foreach (i, state : last.wheels)
		{
			if (!theory::corner_at(rg, i).wheel.steered) harness::measure(string::tformat("W0 unsteered wheel %d's steering angle", i), state.steering_angle);
		}
	};
}

// And the other way: a positive joint angle through the seam, as the frames turn it, rolls the front wheels to the left.
fn void a_positive_seam_angle_turns_the_front_wheels_to_the_left() @test
{
	@pool()
	{
		rig_tests::Pinned pinned;
		pinned.open();
		defer pinned.close();
		fixture::Fixture fixture = pinned.fixture();
		harness::Scenario scenario = harness::create_on(&fixture, harness::defaults());
		defer scenario.destroy();
		wheel::Command[rig::CORNERS] asked;
		foreach (&ask : asked) ask.steer_angle = 0.2f;
		scenario.run_held(scenario.steps_for(1.0f), asked);
		foreach (i, &wheel : scenario.car.wheels)
		{
			float rolling = rolls_towards_x(wheel);
			harness::measure(string::tformat("W0 wheel %d's rolling direction x, against sin 0.2 = %g for a steered one", i, math::sin(0.2f)), rolling);
			if (theory::corner_at(&fixture.rig, i).wheel.steered) harness::check(string::tformat("W0 supplementary: steered wheel %d rolls towards +x, to the left", i), rolling > 0.0f);
		}
	};
}

// The seam's spin: a positive motor speed turns the wheel about +x, the left, which is rolling forward on the ground, and the
// slide axis is up: a wheel pressed into the ground by the car's weight stands up its joint, above its free point.
fn void a_positive_spin_rolls_the_car_forward_and_the_springs_stand_up() @test
{
	@pool()
	{
		rig_tests::Pinned pinned;
		pinned.open();
		defer pinned.close();
		fixture::Fixture fixture = pinned.fixture();
		harness::Scenario scenario = harness::create_on(&fixture, harness::defaults());
		defer scenario.destroy();
		command::Command throttle = { .throttle = 1.0f };
		List{harness::Sample} samples = scenario.drive(throttle, scenario.steps_for(1.0f));
		harness::Sample last = samples[samples.len() - 1];
		float[<3>] spin = maths::vector(physics::body_get_angular_velocity(scenario.car.wheels[0].body));
		harness::measure("W0 wheel spin about x", spin.x);
		harness::measure("W0 wheel spin about y", spin.y);
		harness::measure("W0 wheel spin about z", spin.z);
		harness::measure("W0 the car's speed along +z, which the tyre's friction decides (W1.3 gates it on the pinned tyre)", last.velocity.z);
		harness::check("W0 supplementary: a positive spin speed turns the wheel about +x", spin.x > 0.0f);
		foreach (i, state : last.wheels)
		{
			harness::measure(string::tformat("W0 wheel %d's travel up its joint's axis against the sag (W1.1 gates it)", i), state.travel / theory::rest(&fixture.rig));
			harness::check(string::tformat("W0 supplementary: wheel %d stands up its joint's axis, above its free point", i), state.travel > 0.0f);
		}
	};
}
