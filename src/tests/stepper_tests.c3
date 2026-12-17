// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// How much of a long frame the stepper catches up, and how a press survives a frame with no step. A frame's duration is
// worked in steps from the rate, and every expected count is worked by hand.
module darg::tests::stepper_tests;

import darg::loop::carry;
import darg::loop::stepper;
import darg::sim::command;
import std::math;

const int GAME_HZ = 240;
const float TOLERANCE = 0.0001f;

// A frame of `steps` steps' time at `hz`, which may be fractional.
fn double of_steps(double steps, int hz) => steps / hz;

fn void the_budget_is_the_whole_steps_of_eight_sixtieths_of_a_second_and_never_under_one() @test
{
	// 8/60 s: 32 steps at 240 Hz, 8 at 60 Hz, 4 at 30 Hz; below 7.5 Hz it holds none, so it is one.
	assert(stepper::max_steps(240) == 32, "240 Hz gives %d steps", stepper::max_steps(240));
	assert(stepper::max_steps(60) == 8, "60 Hz gives %d steps", stepper::max_steps(60));
	assert(stepper::max_steps(30) == 4, "30 Hz gives %d steps", stepper::max_steps(30));
	assert(stepper::max_steps(7) == 1, "7 Hz gives %d steps", stepper::max_steps(7));
	assert(stepper::max_steps(1) == 1, "1 Hz gives %d steps", stepper::max_steps(1));
}

// 240 Hz steps under 144 Hz frames: each frame is 5/3 of a step, so after n frames floor(5 n / 3) steps have run and the
// third of a step each leaves is carried to the next.
fn void a_remainder_is_carried_from_frame_to_frame() @test
{
	int[] counts = { 1, 2, 4, 7, 1000 };
	int[] expected = { 1, 3, 6, 11, 1666 };
	foreach (i, n : counts)
	{
		stepper::Stepper stepper = stepper::create(GAME_HZ);
		int total;
		for (int frame = 0; frame < n; frame++) total += stepper.advance(1.0 / 144.0);
		assert(total == expected[i], "after %d frames of 144 Hz, %d steps ran, not %d", n, total, expected[i]);
	}
}

fn void a_frame_within_the_budget_runs_all_its_steps() @test
{
	stepper::Stepper stepper = stepper::create(GAME_HZ);
	// A tenth of a second is 24 steps at 240 Hz, a count a rounding could decide either way; half a step more cannot.
	assert(stepper.advance(of_steps(24.5, GAME_HZ)) == 24, "a frame of 24.5 steps runs 24");
	assert(math::abs(stepper.alpha() - 0.5f) < TOLERANCE, "the half step is carried");
}

// A stall of 36.5 steps' time runs the budget's 32 and drops the 4 whole steps beyond it, keeping the half: the following
// frame of 0.6 of a step then has 1.1 steps and runs one, which a stepper that drops all it cannot run (and so has 0.6)
// does not.
fn void a_stall_runs_the_budget_and_keeps_the_part_of_a_step() @test
{
	stepper::Stepper stepper = stepper::create(GAME_HZ);
	assert(stepper.advance(of_steps(36.5, GAME_HZ)) == 32, "a stall runs the budget of 32 steps");
	assert(math::abs(stepper.alpha() - 0.5f) < TOLERANCE, "the stall leaves an alpha of 0.5, not %g", stepper.alpha());
	assert(stepper.advance(of_steps(0.6, GAME_HZ)) == 1, "the next frame, 0.6 of a step, runs one");
}

// A stall of exactly 60 steps' time (250 ms at 240 Hz) runs the budget's 32 and drops the 28 beyond it, whole, so nothing is
// left and a following frame of a millisecond (0.24 of a step) runs none. Taking a step off 60 times in floating point left
// nearly a whole step of rounding behind, which the millisecond frame then ran.
fn void a_stall_of_whole_steps_leaves_no_step_behind() @test
{
	stepper::Stepper stepper = stepper::create(GAME_HZ);
	assert(stepper.advance(0.25) == 32, "a stall of 60 steps runs the budget of 32");
	assert(stepper.alpha() < 0.0001f, "the stall leaves an alpha of %g, not none", stepper.alpha());
	assert(stepper.advance(0.001) == 0, "the next 1 ms frame, 0.24 of a step, runs none");
	assert(math::abs(stepper.alpha() - 0.24f) < TOLERANCE, "and leaves 0.24 of a step, not %g", stepper.alpha());
}

// A frame of exactly the design's tenth of a second runs its 24 steps and leaves none; half a step more leaves the half.
fn void a_frame_of_exactly_24_steps_runs_24_and_one_of_24_and_a_half_leaves_the_half() @test
{
	stepper::Stepper exact = stepper::create(GAME_HZ);
	assert(exact.advance(0.1) == 24, "a tenth of a second at 240 Hz runs 24 steps");
	assert(exact.alpha() < 0.0001f, "and leaves no part of a step, not %g", exact.alpha());
	stepper::Stepper half = stepper::create(GAME_HZ);
	assert(half.advance(0.1 + 0.5 / GAME_HZ) == 24, "24 and a half steps' time runs 24");
	assert(math::abs(half.alpha() - 0.5f) < TOLERANCE, "and leaves the half, not %g", half.alpha());
}

fn void every_rate_advances_under_a_stall() @test
{
	// At 1 Hz the budget holds no whole step, and a stall runs one; a half second frame runs none, and the next one.
	stepper::Stepper slow = stepper::create(1);
	assert(slow.advance(0.5) == 0, "half a step runs none");
	assert(slow.advance(0.5) == 1, "the other half runs one");
	stepper::Stepper stalled = stepper::create(1);
	assert(stalled.advance(10.0) == 1, "a ten second stall at 1 Hz runs one step");
	assert(stalled.alpha() == 0.0f, "and leaves no whole step to carry");
}

fn command::Command pressing_reset(float throttle) => { .throttle = throttle, .reset = true };

fn void a_reset_press_reaches_the_first_step_of_its_frame_only() @test
{
	carry::Carry carry;
	command::Command frame = pressing_reset(0.5f);
	carry.note(frame);
	command::Command first = carry.for_step(frame, 0);
	command::Command second = carry.for_step(frame, 1);
	command::Command third = carry.for_step(frame, 2);
	assert(first.reset && !second.reset && !third.reset, "only the frame's first step takes the reset");
	assert(first.throttle == 0.5f && second.throttle == 0.5f && third.throttle == 0.5f, "every step holds the frame's pedals");
	carry.note({ .throttle = 0.5f });
	assert(!carry.for_step({ .throttle = 0.5f }, 0).reset, "the press is taken once");
}

fn void a_reset_press_in_a_frame_with_no_step_waits_for_the_next_step() @test
{
	carry::Carry carry;
	carry.note(pressing_reset(1.0f));
	// The stepper ran no step for that frame, so nothing asked for one.
	carry.note({ .throttle = 1.0f });
	command::Command next = carry.for_step({ .throttle = 1.0f }, 0);
	assert(next.reset, "the next frame's first step takes the press the frame before could not");
	assert(!carry.for_step({ .throttle = 1.0f }, 0).reset, "and it is not asked again");
}

fn void presses_before_a_step_are_one() @test
{
	carry::Carry carry;
	carry.note(pressing_reset(0.0f));
	carry.note(pressing_reset(0.0f));
	assert(carry.for_step({ }, 0).reset, "the press reaches the step");
	assert(!carry.for_step({ }, 0).reset, "once");
}

fn void a_frame_without_a_press_asks_for_no_reset() @test
{
	carry::Carry carry;
	carry.note({ .throttle = 1.0f });
	assert(!carry.for_step({ .throttle = 1.0f }, 0).reset, "no press, no reset");
}

// A scripted run's frames step their whole time, however few frames a second they are, and over a second run exactly a
// second's steps (ported from Goose's input_tests, with the stall cap's 32 for the budget).
fn void a_paced_frame_runs_all_its_steps_past_the_stall_cap() @test
{
	stepper::Paced slow = stepper::paced(GAME_HZ, 10);
	int steps = slow.advance();
	assert(steps == 24, "a 10 Hz frame at 240 Hz runs 24 steps, not %d", steps);
	assert(slow.alpha() == 0.0f, "and leaves nothing over, not %g", slow.alpha());
	// A frame of 6 Hz is 40 steps at 240 Hz: past the budget of 32, of which the stepper of the clock would drop eight.
	stepper::Paced slower = stepper::paced(GAME_HZ, 6);
	steps = slower.advance();
	assert(steps > stepper::max_steps(GAME_HZ), "the frame is longer than the budget's %d steps", stepper::max_steps(GAME_HZ));
	assert(steps == 40, "a 6 Hz frame at 240 Hz runs 40 steps, past the budget of 32, not %d", steps);
}

fn void paced_frames_over_a_second_run_a_seconds_steps() @test
{
	stepper::Paced uneven = stepper::paced(GAME_HZ, 50);
	int total;
	for (int frame = 0; frame < 50; frame++) total += uneven.advance();
	assert(total == 240, "fifty 50 Hz frames at 240 Hz run 240 steps, not %d", total);
	// 60 Hz frames at 144 Hz steps (2.4 each): the counts are the floor of the running total, and the sum never drifts.
	stepper::Paced fractional = stepper::paced(144, 60);
	total = 0;
	for (int frame = 0; frame < 6000; frame++) total += fractional.advance();
	assert(total == 14400, "6000 60 Hz frames at 144 Hz run 14400 steps, not %d", total);
}

fn void a_paced_frame_carries_its_fraction_of_a_step_as_alpha() @test
{
	stepper::Paced first = stepper::paced(GAME_HZ, 50);
	assert(first.advance() == 4, "the first 50 Hz frame at 240 Hz runs 4 steps");
	assert(math::abs(first.alpha() - 0.8f) < TOLERANCE, "and carries four fifths of a step as alpha, not %g", first.alpha());
	assert(first.advance() == 5, "the second runs 5: 9.6 steps are due by its end");
	assert(math::abs(first.alpha() - 0.6f) < TOLERANCE, "and carries three fifths, not %g", first.alpha());
}
