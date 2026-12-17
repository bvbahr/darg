// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The game's conversion of a command into the car's controls (D-FPHPJDPBSYO2GXX2): the brake pedal drives backwards below the
// tuning's reverse_below, judged on the car's signed speed, and nowhere else.
module darg::tests::controls_tests;

import darg::sim::command;
import darg::sim::controls;

// The tuning's figure, as content/tuning.json ships it.
const float REVERSE_BELOW = 1.0f;

fn controls::Controls converted(command::Command asked, float speed) => controls::from_command(asked, speed, REVERSE_BELOW);

fn void the_brake_reverses_below_the_speed_with_the_throttle_off() @test
{
	// Both edges: the speed just under the figure reverses, the figure itself and anything above brake.
	controls::Controls under = converted({ .brake = 0.6f }, REVERSE_BELOW - 0.001f);
	assert(under.throttle == -0.6f && under.brake == 0.0f, "just under it the brake gives throttle %g and brake %g", under.throttle, under.brake);
	controls::Controls at = converted({ .brake = 0.6f }, REVERSE_BELOW);
	assert(at.throttle == 0.0f && at.brake == 0.6f, "at it the brake gives throttle %g and brake %g", at.throttle, at.brake);
	controls::Controls over = converted({ .brake = 0.6f }, REVERSE_BELOW + 20.0f);
	assert(over.throttle == 0.0f && over.brake == 0.6f);
	// At a standstill the pedal backs the car.
	controls::Controls still = converted({ .brake = 1.0f }, 0.0f);
	assert(still.throttle == -1.0f && still.brake == 0.0f);
}

fn void a_car_already_reversing_keeps_reversing_under_the_brake() @test
{
	// The speed is signed: a car going backwards is below the figure however fast it goes.
	float[3] speeds = { -0.5f, -3.0f, -40.0f };
	foreach (speed : speeds)
	{
		controls::Controls held = converted({ .brake = 0.8f }, speed);
		assert(held.throttle == -0.8f && held.brake == 0.0f, "at %g m/s the brake gives throttle %g and brake %g", speed, held.throttle, held.brake);
	}
}

fn void the_throttle_on_turns_the_brake_into_a_brake() @test
{
	controls::Controls both = converted({ .throttle = 0.3f, .brake = 0.6f }, 0.0f);
	assert(both.throttle == 0.3f && both.brake == 0.6f, "with the throttle on the car gets %g and %g", both.throttle, both.brake);
	// No brake, no reverse, whatever the speed.
	controls::Controls none = converted({ }, -5.0f);
	assert(none.throttle == 0.0f && none.brake == 0.0f);
}

fn void a_command_is_held_to_its_ranges_and_steers_the_cars_way() @test
{
	controls::Controls wide = converted({ .throttle = 4.0f, .handbrake = 2.0f, .steer = 3.0f }, 10.0f);
	assert(wide.throttle == 1.0f && wide.handbrake == 1.0f, "throttle %g, handbrake %g", wide.throttle, wide.handbrake);
	// A command's steer is towards the right, the car's towards its left.
	assert(wide.steer == -1.0f, "a command's right lock is %g of the car's", wide.steer);
	assert(converted({ .steer = -0.25f }, 0.0f).steer == 0.25f);
	controls::Controls over = converted({ .brake = 5.0f }, 10.0f);
	assert(over.brake == 1.0f);
}
