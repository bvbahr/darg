// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// What W10's gates read a coast with, tried on traces made by hand (src/sources_tests/wheel_shape_tests.c3 gates on these, so a
// mistake in one would be a mistake in a gate): a run that is short of its seconds or empty is not a run, the speed lost is over
// the ground and not along the car, and the vertical acceleration is Goose's, the mean square over the steps from a time on.
module darg::tests::wheel_shape_helper_tests;

import darg::box_car::harness;
import darg::box_car::motion;
import std::collections::list;
import std::math;

const float STEP = 1.0f / 60.0f;

fn bool near(float a, float b, float tolerance = 0.0001f) => math::abs(a - b) <= tolerance;

// A run of `count` samples a step apart from time 0, whose chassis moves at (x, z) over the ground and whose vertical speed
// is `vy` times the tick.
fn List{harness::Sample} made(int count, float x, float z, float vy)
{
	List{harness::Sample} trace;
	trace.tinit();
	for (int tick = 0; tick < count; tick++)
	{
		harness::Sample sample = { .tick = tick, .time = harness::time_of(tick, 60) };
		sample.velocity = { x, vy * (float)tick, z };
		trace.push(sample);
	}
	return trace;
}

fn void a_run_is_not_one_that_is_empty_or_short_of_its_seconds() @test
{
	List{harness::Sample} empty;
	empty.tinit();
	assert(!motion::reaches(&empty, 1.0f, STEP), "an empty run reaches a second");
	List{harness::Sample} short_run = made(30, 0.0f, 15.0f, 0.0f);
	assert(!motion::reaches(&short_run, 1.0f, STEP), "half a second reaches a second");
	List{harness::Sample} whole = made(61, 0.0f, 15.0f, 0.0f);
	assert(motion::reaches(&whole, 1.0f, STEP), "a second of steps, the start included, does not reach a second");
	List{harness::Sample} one_short = made(60, 0.0f, 15.0f, 0.0f);
	assert(!motion::reaches(&one_short, 1.0f, STEP), "a second less a step reaches a second");
}

fn void the_speed_lost_is_over_the_ground_and_a_share_of_the_start() @test
{
	List{harness::Sample} trace = made(2, 9.0f, 12.0f, 0.0f);
	// 15 m/s over the ground by 9 and 12, whichever way the car points.
	assert(near(motion::speed_lost(&trace, 15.0f), 0.0f), "a run at its start speed lost %g", motion::speed_lost(&trace, 15.0f));
	assert(near(motion::speed_lost(&trace, 30.0f), 0.5f), "half the speed read as %g lost", motion::speed_lost(&trace, 30.0f));
	List{harness::Sample} rising = made(2, 9.0f, 12.0f, 3.0f);
	assert(near(motion::speed_lost(&rising, 15.0f), 0.0f), "a vertical speed counted as lost speed: %g", motion::speed_lost(&rising, 15.0f));
}

fn void the_vertical_roughness_is_the_mean_square_from_a_time_on() @test
{
	// The vertical speed grows by 0.6 m/s a step, so by 36 m/s2 at 60 Hz, every step.
	List{harness::Sample} trace = made(121, 0.0f, 15.0f, 0.6f);
	motion::Roughness all = motion::vertical_roughness(&trace, 0.0f, STEP);
	assert(all.steps == 120, "the steps from the start are %d", all.steps);
	assert(near(all.mean_square, 36.0f * 36.0f, 0.5f), "the mean square is %g", all.mean_square);
	motion::Roughness later = motion::vertical_roughness(&trace, 1.0f, STEP);
	assert(later.steps == 60, "the steps from a second on are %d", later.steps);
	motion::Roughness never = motion::vertical_roughness(&trace, 3.0f, STEP);
	assert(never.steps == 0, "a window past the run holds %d steps", never.steps);
	List{harness::Sample} empty;
	empty.tinit();
	assert(motion::vertical_roughness(&empty, 1.0f, STEP).steps == 0, "an empty run holds steps");
}
