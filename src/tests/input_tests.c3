// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The frame clock's stepper and the device bindings: the two ways into the simulation, and the reason it never has to
// look at either. The keyboard's steering assistance lives on the input side, so each of its behaviours is held here.
module darg::tests::input_tests;

import darg::input::bindings;
import darg::loop::stepper;
import darg::sim::command;
import darg::sim::tuning;
import std::math;

const int STEP_HZ = 60;
// A frame of exactly two and a half steps, so no rounding decides the count.
const double TWO_AND_A_HALF_STEPS = 2.5 / STEP_HZ;
const double THREE_QUARTERS_OF_A_STEP = 0.75 / STEP_HZ;
const float TOLERANCE = 0.0001f;

const tuning::Input INPUT = {
	.stick_deadzone = 0.2f,
	.trigger_deadzone = 0.1f,
	.steer_seconds = 0.5f,
	.centre_seconds = 0.25f,
	.half_lock_speed = 20.0f,
};
const float FRAME = 1.0f / 60.0f;

fn void steps_follow_the_frame_clock() @test
{
	stepper::Stepper stepper = stepper::create(STEP_HZ);
	assert(stepper.advance(TWO_AND_A_HALF_STEPS) == 2, "a frame of two and a half steps runs two");
	assert(math::abs(stepper.alpha() - 0.5f) < TOLERANCE, "the half step is carried as alpha");
	assert(stepper.advance(THREE_QUARTERS_OF_A_STEP) == 1, "the carried half step and three quarters of another make one more");
	assert(stepper.advance(0.0) == 0, "an empty frame runs no steps");
}

// One frame of `readings` from a centred keyboard steer, standing still.
fn command::Command once(bindings::Readings readings)
{
	bindings::KeySteer held = { .value = 0.0f };
	tuning::Input input = INPUT;
	return bindings::to_command(readings, &input, &held, 0.0f, FRAME);
}

// The keyboard's steer after `frames` frames of `readings` at `speed`, from `held`.
fn float steer_after(bindings::Readings readings, bindings::KeySteer* held, float speed, int frames)
{
	tuning::Input input = INPUT;
	float last = 0.0f;
	for (int i = 0; i < frames; i++) last = bindings::to_command(readings, &input, held, speed, FRAME).steer;
	return last;
}

fn void keyboard_and_gamepad_merge_into_one_command() @test
{
	command::Command keys = once({ .forward = true });
	command::Command gamepad = once({ .accelerate = 1.0f, .stick_x = 1.0f });
	assert(keys.throttle == 1.0f && gamepad.throttle == 1.0f, "the forward key and a full trigger are full throttle");
	assert(gamepad.steer == 1.0f, "a full stick steers fully right");

	assert(once({ .stick_x = 0.15f }).steer == 0.0f, "a stick inside the deadzone steers nothing");
	assert(math::abs(once({ .stick_x = 0.6f }).steer - 0.5f) < TOLERANCE, "outside the deadzone the stick rescales from zero");
	assert(once({ .accelerate = 0.08f, .brake = 0.08f }).throttle == 0.0f, "a resting trigger inside its deadzone does nothing");
	assert(math::abs(once({ .brake = 0.55f }).brake - 0.5f) < TOLERANCE, "a trigger past its deadzone rescales from zero");

	command::Command both = once({ .forward = true, .back = true, .accelerate = 1.0f, .brake = 1.0f, .stick_x = -1.0f });
	assert(both.throttle == 1.0f && both.brake == 1.0f && both.steer == -1.0f, "keys and gamepad pushing the same way stay in range");
	assert(once({ .back = true }).throttle == 0.0f, "the brake is its own pedal, not a negative throttle");

	command::Command idle = once({ });
	assert(idle.throttle == command::IDLE.throttle && idle.brake == command::IDLE.brake && idle.steer == command::IDLE.steer, "no input is the idle command");
}

fn void a_held_key_turns_at_the_steering_rate() @test
{
	bindings::Readings right = { .right = true };
	bindings::KeySteer held = { .value = 0.0f };
	assert(math::abs(steer_after(right, &held, 0.0f, 1) - FRAME / INPUT.steer_seconds) < TOLERANCE, "one frame of a steer key turns one frame's share of the lock");
	assert(math::abs(steer_after(right, &held, 0.0f, 14) - 0.5f) < TOLERANCE, "a quarter second of it turns half the lock");
	assert(steer_after(right, &held, 0.0f, 60) == 1.0f, "held long, standing still, it reaches the whole lock");
}

fn void a_released_key_returns_to_centre_faster() @test
{
	bindings::KeySteer held = { .value = 1.0f };
	assert(math::abs(steer_after({ }, &held, 0.0f, 15)) < TOLERANCE, "let go, it is back at centre in the centring time");
	bindings::KeySteer across = { .value = 1.0f };
	assert(math::abs(steer_after({ .left = true }, &across, 0.0f, 1) - (1.0f - FRAME / INPUT.centre_seconds)) < TOLERANCE, "turning the other way it leaves the lock at the centring rate");
}

// The frame that crosses centre is split there: 0.1 of the lock at the centring rate takes 0.025 s, and the other
// 0.075 s of a 0.1 s frame turn at the steering rate, which is 0.15 of the lock.
fn void a_frame_across_centre_is_split_at_centre() @test
{
	tuning::Input input = INPUT;
	assert(math::abs(bindings::key_steer(0.1f, -1.0f, &input, 0.0f, 0.1f) - -0.15f) < TOLERANCE, "a long frame turned the other way leaves centre at the steering rate for what is left of it");
	assert(math::abs(bindings::key_steer(0.1f, -1.0f, &input, 0.0f, 0.01f) - 0.06f) < TOLERANCE, "a frame too short to reach centre only returns towards it, at the centring rate");
	float whole = bindings::key_steer(0.1f, -1.0f, &input, 0.0f, 0.1f);
	float in_pieces = 0.1f;
	for (int i = 0; i < 100; i++) in_pieces = bindings::key_steer(in_pieces, -1.0f, &input, 0.0f, 0.001f);
	assert(math::abs(whole - in_pieces) < 0.001f, "one long frame and many short ones agree");
}

fn void speed_reduces_the_lock_a_held_key_reaches() @test
{
	bindings::KeySteer held = { .value = 0.0f };
	assert(math::abs(steer_after({ .right = true }, &held, INPUT.half_lock_speed, 120) - 0.5f) < TOLERANCE, "at the half-lock speed a held key reaches half the lock");
	bindings::KeySteer reverse = { .value = 0.0f };
	assert(math::abs(steer_after({ .right = true }, &reverse, -INPUT.half_lock_speed, 120) - 0.5f) < TOLERANCE, "the lock follows the speed, not the direction");
	bindings::KeySteer fast = { .value = 0.0f };
	assert(steer_after({ .right = true }, &fast, 4.0f * INPUT.half_lock_speed, 240) < 0.25f, "far faster, less than a quarter of it");
}

fn void the_handbrake_and_the_reset_reach_the_command() @test
{
	command::Command held = once({ .handbrake = true, .reset = true });
	assert(held.handbrake == 1.0f && held.reset, "a held handbrake is full and a reset press is passed on");
	command::Command none = once({ .forward = true });
	assert(none.handbrake == 0.0f && !none.reset, "neither is made without its reading");
	command::Command only_reset = once({ .reset = true });
	assert(only_reset.reset && only_reset.throttle == 0.0f && only_reset.handbrake == 0.0f, "a reset is no pedal");
}

// A pad pulled out reads as all zeros: the next command holds no pedal, no steer and no handbrake, whatever it held.
fn void a_pad_pulled_leaves_no_pedal_held() @test
{
	command::Command held = once({ .accelerate = 1.0f, .brake = 0.5f, .stick_x = -1.0f });
	// The trigger deadzone is 0.1: half a trigger is (0.5 - 0.1) / 0.9 = 4/9.
	assert(held.throttle == 1.0f && math::abs(held.brake - 4.0f / 9.0f) < TOLERANCE && held.steer == -1.0f, "a pad's pedals and stick are read");
	command::Command pulled = once({ });
	assert(pulled.throttle == 0.0f && pulled.brake == 0.0f && pulled.steer == 0.0f && pulled.handbrake == 0.0f, "a pad pulled holds nothing");
}

fn void a_stick_is_not_helped() @test
{
	bindings::KeySteer held = { .value = 0.0f };
	tuning::Input input = INPUT;
	command::Command command = bindings::to_command({ .stick_x = 1.0f }, &input, &held, 100.0f, FRAME);
	assert(command.steer == 1.0f, "a stick keeps its full lock at any speed");
	assert(held.value == 0.0f, "and leaves the keyboard's steer alone");
}
