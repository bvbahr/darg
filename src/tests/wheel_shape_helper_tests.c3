// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// What W10's gates read a coast with, tried on traces made by hand (src/sources_tests/wheel_shape_tests.c3 gates on these, so a
// mistake in one would be a mistake in a gate): a reading is of a whole run of the seconds asked (`motion::contiguous`) and of
// no other, so a trace that is empty, short, long, gapped, reordered or has a NaN time reads nothing; the speed lost is over the
// ground and not along the car; the vertical acceleration is Goose's, the mean square over the steps from a time on; the drag is
// over the time the samples span; and a sample is read by its tick.
module darg::tests::wheel_shape_helper_tests;

import darg::scenario::harness;
import darg::scenario::motion;
import std::collections::list;
import std::math;

const int HZ = 60;
const float SPEED = 15.0f;

fn bool near(float a, float b, float tolerance = 0.0001f) => math::abs(a - b) <= tolerance;

// A run of `count` samples a step apart from time 0, whose chassis moves at (x, z) over the ground and whose vertical speed
// is `vy` times the tick.
fn List{harness::Sample} made(int count, float x, float z, float vy)
{
	List{harness::Sample} trace;
	trace.tinit();
	for (int tick = 0; tick < count; tick++)
	{
		harness::Sample sample = { .tick = tick, .time = harness::time_of(tick, HZ) };
		sample.velocity = { x, vy * (float)tick, z };
		trace.push(sample);
	}
	return trace;
}

// A coast of `seconds` at SPEED, whole, whose last sample is at `end` m/s.
fn List{harness::Sample} coasted(float seconds, float end)
{
	List{harness::Sample} trace = made((int)(seconds * (float)HZ) + 1, 0.0f, SPEED, 0.0f);
	trace[trace.len() - 1].velocity.z = end;
	return trace;
}

// Whether every reading of the run refuses `trace` as the run of `seconds`.
fn bool refused(List{harness::Sample}* trace, float seconds)
{
	harness::Sample[] run = trace.array_view();
	float value;
	motion::Roughness ride;
	harness::Sample* sample;
	return !motion::coast_speed_lost(
		run,
		HZ,
		seconds,
		SPEED,
		&value
	) && !motion::coast_drag(run, HZ, seconds, SPEED, &value) && !motion::coast_roughness(run, HZ, seconds, 1.0f, &ride) && !motion::coast_sample_at(run, HZ, seconds, 30, &sample);
}

fn void a_whole_run_is_read_and_none_other() @test
{
	List{harness::Sample} whole = coasted(10.0f, 13.5285f);
	float lost, drag;
	motion::Roughness ride;
	harness::Sample* sample;
	harness::Sample[] run = whole.array_view();
	assert(motion::coast_speed_lost(run, HZ, 10.0f, SPEED, &lost), "a whole run is refused its speed lost");
	assert(motion::coast_drag(run, HZ, 10.0f, SPEED, &drag), "a whole run is refused its drag");
	assert(motion::coast_roughness(run, HZ, 10.0f, 1.0f, &ride), "a whole run is refused its ride");
	assert(motion::coast_sample_at(run, HZ, 10.0f, 30, &sample) && sample.tick == 30, "a whole run is refused its sample at tick 30");
	assert(near(lost, 1.0f - 13.5285f / SPEED) && near(drag, 0.14715f), "a run read as %g lost and %g m/s2", lost, drag);
	assert(ride.steps == 540, "the ride holds %d steps, not the 540 from a second on", ride.steps);
	assert(motion::contiguous(run, HZ, 10.0f), "a whole run is not contiguous");
}

fn void an_empty_or_short_run_is_read_by_nothing() @test
{
	List{harness::Sample} empty;
	empty.tinit();
	assert(refused(&empty, 10.0f), "an empty run was read");
	List{harness::Sample} start = made(1, 0.0f, SPEED, 0.0f);
	assert(refused(&start, 10.0f), "the start alone was read as a run");
	List{harness::Sample} short_run = coasted(5.0f, SPEED);
	assert(refused(&short_run, 10.0f), "half a run was read as a whole one");
	List{harness::Sample} one_short = coasted(10.0f, SPEED);
	one_short.pop()!!;
	assert(refused(&one_short, 10.0f), "a run a step short was read as a whole one");
}

// An 11 s coast ending at the speed a 10 s one would have: its drag over ten seconds would be the predicted one, over eleven it is not.
fn void a_long_run_is_not_read_as_the_run_asked() @test
{
	List{harness::Sample} long_run = coasted(11.0f, 13.5285f);
	assert(refused(&long_run, 10.0f), "an 11 s run was read as a 10 s one");
}

// Times 0, 1 and 10 s at a constant speed: the last time and the speed lost would pass a gate that reads them alone.
fn void a_run_of_its_first_and_last_samples_alone_is_not_one() @test
{
	List{harness::Sample} gapped = coasted(10.0f, 13.5285f);
	List{harness::Sample} three;
	three.tinit();
	three.push(gapped[0]);
	harness::Sample one = gapped[60];
	three.push(one);
	three.push(gapped[gapped.len() - 1]);
	assert(refused(&three, 10.0f), "samples at 0, 1 and 10 s were read as a run");
	List{harness::Sample} ends;
	ends.tinit();
	ends.push(gapped[gapped.len() - 1]);
	assert(refused(&ends, 10.0f), "the 10 s sample alone was read as a run");
}

fn void a_run_with_a_bad_time_or_an_order_broken_is_not_one() @test
{
	List{harness::Sample} nan = coasted(10.0f, 13.5285f);
	float zero;
	nan[200].time = zero / zero;
	assert(refused(&nan, 10.0f), "a NaN time in the middle was read past");
	List{harness::Sample} swapped = coasted(10.0f, 13.5285f);
	harness::Sample held = swapped[100];
	swapped[100] = swapped[101];
	swapped[101] = held;
	assert(refused(&swapped, 10.0f), "two samples out of order were read as a run");
	List{harness::Sample} repeated = coasted(10.0f, 13.5285f);
	repeated[300] = repeated[299];
	assert(refused(&repeated, 10.0f), "a repeated sample was read as a run");
	List{harness::Sample} other_rate = coasted(10.0f, 13.5285f);
	foreach (&sample : other_rate) sample.time = harness::time_of(sample.tick, 2 * HZ);
	assert(refused(&other_rate, 10.0f), "a run at another rate was read at this one");
}

fn void the_speed_lost_is_over_the_ground_and_a_share_of_the_start() @test
{
	// 15 m/s over the ground by 9 and 12, whichever way the car points.
	List{harness::Sample} trace = made(61, 9.0f, 12.0f, 0.0f);
	float lost;
	assert(motion::coast_speed_lost(trace.array_view(), HZ, 1.0f, 15.0f, &lost) && near(lost, 0.0f), "a run at its start speed lost %g", lost);
	assert(motion::coast_speed_lost(trace.array_view(), HZ, 1.0f, 30.0f, &lost) && near(lost, 0.5f), "half the speed read as %g lost", lost);
	List{harness::Sample} rising = made(61, 9.0f, 12.0f, 3.0f);
	assert(motion::coast_speed_lost(rising.array_view(), HZ, 1.0f, 15.0f, &lost) && near(lost, 0.0f), "a vertical speed counted as lost speed: %g", lost);
}

fn void the_drag_is_over_the_time_the_samples_span() @test
{
	// 1.5 m/s off in 10 s is 0.15 m/s2; the same figure over a run counted as 5 s would be 0.3.
	List{harness::Sample} trace = coasted(10.0f, 13.5f);
	float drag;
	assert(motion::coast_drag(trace.array_view(), HZ, 10.0f, 15.0f, &drag) && near(drag, 0.15f), "the drag read as %g m/s2", drag);
	// A whole 5 s coast over the same loss reads 0.30: the denominator is the span, not a fixed 10 s.
	List{harness::Sample} shorter = coasted(5.0f, 13.5f);
	assert(motion::coast_drag(shorter.array_view(), HZ, 5.0f, 15.0f, &drag) && near(drag, 0.30f), "a 5 s coast read a drag of %g m/s2, not 0.30", drag);
}

fn void the_vertical_roughness_is_the_mean_square_from_a_time_on() @test
{
	// The vertical speed grows by 0.6 m/s a step, so by 36 m/s2 at 60 Hz, every step.
	List{harness::Sample} trace = made(121, 0.0f, 15.0f, 0.6f);
	motion::Roughness all;
	assert(motion::coast_roughness(trace.array_view(), HZ, 2.0f, 0.0f, &all), "a whole run was refused");
	assert(all.steps == 120, "the steps from the start are %d", all.steps);
	assert(near(all.mean_square, 36.0f * 36.0f, 0.5f), "the mean square is %g", all.mean_square);
	motion::Roughness later;
	assert(motion::coast_roughness(trace.array_view(), HZ, 2.0f, 1.0f, &later), "a whole run was refused");
	assert(later.steps == 60, "the steps from a second on are %d", later.steps);
	motion::Roughness never;
	assert(motion::coast_roughness(trace.array_view(), HZ, 2.0f, 3.0f, &never) && never.steps == 0, "a window past the run holds %d steps", never.steps);
}

fn void a_sample_is_read_by_its_tick_and_not_by_its_time() @test
{
	// Samples of a run of [0, 1] s with the steering right only at the end.
	List{harness::Sample} trace = made(61, 0.0f, 0.0f, 0.0f);
	trace[60].wheels[1].steering_angle = 0.5f;
	harness::Sample* at;
	assert(motion::coast_sample_at(trace.array_view(), HZ, 1.0f, 30, &at), "tick 30 of a whole run was refused");
	assert(at.tick == 30 && at.wheels[1].steering_angle == 0.0f, "the sample at tick 30 is tick %d", at.tick);
	assert(!motion::coast_sample_at(trace.array_view(), HZ, 1.0f, 61, &at), "a tick past the run was read");
	assert(!motion::coast_sample_at(trace.array_view(), HZ, 1.0f, -1, &at), "a negative tick was read");
	List{harness::Sample} two;
	two.tinit();
	two.push(trace[0]);
	two.push(trace[60]);
	assert(!motion::coast_sample_at(two.array_view(), HZ, 1.0f, 30, &at), "the first and last samples alone were read as a run");
}
