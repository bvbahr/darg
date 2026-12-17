// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// What W12's tests stand on, tried on their own: the ground's bank and how it composes with a tilt, the lean from a ground's
// normal, the reading of a run (and what it says of a run that is short or empty), and the tipping angle's theory. The gates of
// src/sources_tests/tilt_tests.c3 read these, so a mistake in one would be a mistake in a gate.
module darg::tests::tilt_helper_tests;

import darg::physics;
import darg::scenario::harness;
import darg::scenario::motion;
import darg::scenario::theory;
import darg::scenario::tilt;
import darg::sim::maths;
import darg::sim::rig;
import darg::tests::scenario_rig;
import std::collections::list;
import std::math;

const float NEAR = 0.0001f;

fn bool near(float a, float b, float tolerance = NEAR) => math::abs(a - b) <= tolerance;

fn bool near_vector(float[<3>] a, float[<3>] b) => near(a.x, b.x) && near(a.y, b.y) && near(a.z, b.z);

// The turn of `radians` about the unit `axis`.
fn physics::Quat turn(float[<3>] axis, float radians) => { maths::plain(axis * math::sin(0.5f * radians)), math::cos(0.5f * radians) };

// ---- the bank ----

fn void a_turn_after_a_turn_is_their_product() @test
{
	physics::Quat first = turn(harness::AHEAD, 0.3f);
	physics::Quat then = turn(harness::LEFT, 0.5f);
	float[<3>] v = { 0.2f, 0.7f, -0.4f };
	float[<3>] both = maths::rotate(maths::compose(then, first), v);
	float[<3>] one_by_one = maths::rotate(then, maths::rotate(first, v));
	assert(near_vector(both, one_by_one), "the product turns (%g, %g, %g), one after the other (%g, %g, %g)", both.x, both.y, both.z, one_by_one.x, one_by_one.y, one_by_one.z);
	float[<3>] other_way = maths::rotate(maths::compose(first, then), v);
	assert(!near_vector(both, other_way), "the product's order made no difference: the turns commute for this test");
}

fn void a_bank_raises_the_left_and_a_tilt_raises_the_front() @test
{
	harness::Config config = harness::defaults();
	config.bank = 0.3f;
	physics::Quat banked = harness::ground_frame(&config);
	float[<3>] left = maths::rotate(banked, harness::LEFT);
	float[<3>] up = maths::rotate(banked, motion::UP);
	assert(near(left.y, math::sin(0.3f)), "a bank of 0.3 raises the left by %g, not sin 0.3", left.y);
	assert(near(up.x, -math::sin(0.3f)) && near(up.y, math::cos(0.3f)) && near(up.z, 0.0f), "the banked ground's normal is (%g, %g, %g)", up.x, up.y, up.z);
	config.bank = 0.0f;
	config.tilt = 0.2f;
	float[<3>] ahead = maths::rotate(harness::ground_frame(&config), harness::AHEAD);
	assert(near(ahead.y, math::sin(0.2f)), "a tilt of 0.2 raises the front by %g, not sin 0.2", ahead.y);
}

fn void a_bank_follows_a_tilt_as_goose_composes_them() @test
{
	harness::Config both = harness::defaults();
	both.tilt = 0.2f;
	both.bank = 0.3f;
	harness::Config tilt_only = harness::defaults();
	tilt_only.tilt = 0.2f;
	harness::Config bank_only = harness::defaults();
	bank_only.bank = 0.3f;
	float[<3>] v = { 0.2f, 0.7f, -0.4f };
	float[<3>] at_once = maths::rotate(harness::ground_frame(&both), v);
	float[<3>] one_by_one = maths::rotate(harness::ground_frame(&bank_only), maths::rotate(harness::ground_frame(&tilt_only), v));
	assert(near_vector(at_once, one_by_one), "the frame turns (%g, %g, %g), the tilt then the bank (%g, %g, %g)", at_once.x, at_once.y, at_once.z, one_by_one.x, one_by_one.y, one_by_one.z);
}

fn void a_level_ground_is_the_worlds_frame_exactly() @test
{
	harness::Config level = harness::defaults();
	physics::Quat frame = harness::ground_frame(&level);
	assert(frame.v.x == 0.0f && frame.v.y == 0.0f && frame.v.z == 0.0f && frame.s == 1.0f, "a level ground is turned: (%g, %g, %g, %g)", frame.v.x, frame.v.y, frame.v.z, frame.s);
}

// ---- the lean ----

fn void the_lean_is_the_angle_from_the_grounds_normal() @test
{
	physics::Transform upright = { .q = maths::NO_TURN };
	assert(near(motion::lean_degrees(upright), 0.0f), "an upright chassis leans %g degrees", motion::lean_degrees(upright));
	physics::Transform banked = { .q = turn(harness::AHEAD, 0.5f) };
	float[<3>] normal = maths::rotate(banked.q, motion::UP);
	assert(near(motion::lean_degrees(banked), motion::degrees(0.5f), 0.001f), "a chassis banked 0.5 rad leans %g degrees from the world's up", motion::lean_degrees(banked));
	assert(near(motion::lean_from_degrees(banked, normal), 0.0f, 0.001f), "a chassis lying on the ground it is banked to leans %g degrees from it", motion::lean_from_degrees(banked, normal));
	assert(near(
		motion::lean_from_degrees(upright, normal),
		motion::degrees(0.5f),
		0.001f
	), "an upright chassis on ground banked 0.5 rad leans %g degrees from it", motion::lean_from_degrees(upright, normal));
	physics::Transform over = { .q = turn(harness::AHEAD, (float)math::PI) };
	assert(near(motion::lean_degrees(over), 180.0f, 0.01f), "an upside-down chassis leans %g degrees", motion::lean_degrees(over));
}

// ---- the reading of a run ----

const int HZ = 60;

// The state of step `tick` at HZ, the chassis at `x` and turned by `bank` about its forward.
fn harness::Sample sample_at(int tick, float x, float bank)
{
	harness::Sample sample = { .tick = tick, .time = harness::time_of(tick, HZ) };
	sample.chassis.p = { x, 0.0f, 0.0f };
	sample.chassis.q = turn(harness::AHEAD, bank);
	return sample;
}

// A run of every step to `seconds`, the chassis moving along x as `speed` of the time and turned by `bank` at the end.
fn List{harness::Sample} run_of(float seconds, float speed, float bank)
{
	List{harness::Sample} trace;
	trace.tinit();
	int last = (int)(seconds * (float)HZ + 0.5f);
	for (int i = 0; i <= last; i++) trace.push(sample_at(i, speed * harness::time_of(i, HZ), i == last ? bank : 0.0f));
	return trace;
}

// Whether `tilt::read` finds `trace` a whole run of the 3 s, settled at 1 s.
fn tilt::Reading read_of(List{harness::Sample}* trace, float[<3>] normal)
{
	return tilt::read(trace, normal, HZ, 3.0f, 1.0f);
}

const float[<3>] LEVEL = { 0.0f, 1.0f, 0.0f };

fn void a_run_is_read_for_its_lean_and_its_drift_after_the_settle() @test
{
	@pool()
	{
		List{harness::Sample} trace = run_of(3.0f, 2.0f, 0.4f);
		tilt::Reading reading = read_of(&trace, LEVEL);
		assert(reading.complete && reading.finite, "a run to the end of its time is incomplete or not finite");
		assert(near(reading.lean, motion::degrees(0.4f), 0.001f), "the lean is %g degrees, not those of 0.4 rad", reading.lean);
		assert(near(reading.peak, motion::degrees(0.4f), 0.001f), "the largest lean is %g degrees", reading.peak);
		assert(near(reading.drift, 4.0f), "the drift from 1 s to 3 s at 2 m/s is %g m, not 4", reading.drift);
		// The lean is from the normal it is given: a chassis banked to the ground it stands on leans nothing from it.
		float[<3>] banked = maths::rotate(turn(harness::AHEAD, 0.4f), LEVEL);
		tilt::Reading on_it = read_of(&trace, banked);
		assert(near(on_it.lean, 0.0f, 0.001f), "a chassis on the ground it is banked to leans %g degrees from it", on_it.lean);
		assert(on_it.peak > 0.0f, "the largest lean ignores the start's, where the chassis is level to the world");
	};
}

fn void a_short_or_empty_run_has_no_reading() @test
{
	@pool()
	{
		List{harness::Sample} empty;
		empty.tinit();
		assert(!read_of(&empty, LEVEL).complete, "an empty run reads as complete");
		List{harness::Sample} start_only;
		start_only.tinit();
		start_only.push(sample_at(0, 0.0f, 0.0f));
		assert(!read_of(&start_only, LEVEL).complete, "a run of its starting state alone reads as complete");
		List{harness::Sample} short_run = run_of(2.0f, 2.0f, 0.4f);
		assert(!read_of(&short_run, LEVEL).complete, "a run of 2 s of the 3 s reads as complete");
		List{harness::Sample} whole = run_of(3.0f, 2.0f, 0.4f);
		assert(read_of(&whole, LEVEL).complete, "a run of the 3 s reads as short");
		assert(!tilt::read(&whole, LEVEL, HZ, 3.0f, 4.0f).complete, "a settle after the run's end reads as complete");
		assert(!tilt::read(&whole, LEVEL, HZ, 3.0f, -1.0f).complete, "a settle before the run's start reads as complete");
	};
}

fn void a_run_with_a_number_that_is_not_finite_is_not_finite() @test
{
	@pool()
	{
		List{harness::Sample} trace = run_of(3.0f, 2.0f, 0.4f);
		float zero = 0.0f;
		trace[2].wheels[1].friction_force.y = zero / zero;
		assert(!read_of(&trace, LEVEL).finite, "a run with a friction force that is not a number reads as finite");
		List{harness::Sample} velocity = run_of(3.0f, 2.0f, 0.4f);
		velocity[1].angular_velocity.x = 1.0f / zero;
		assert(!read_of(&velocity, LEVEL).finite, "a run with an infinite spin reads as finite");
	};
}

fn void a_trace_that_lacks_what_the_reading_needs_is_incomplete() @test
{
	@pool()
	{
		// The last sample alone, upright and at the run's end: its drift would be read from itself.
		List{harness::Sample} last_only;
		last_only.tinit();
		last_only.push(sample_at(180, 0.0f, 0.0f));
		assert(!read_of(&last_only, LEVEL).complete, "a trace of one sample at 3 s reads as complete");
		float zero = 0.0f;
		List{harness::Sample} not_a_time = run_of(3.0f, 2.0f, 0.4f);
		not_a_time[not_a_time.len() - 1].time = zero / zero;
		assert(!read_of(&not_a_time, LEVEL).complete, "a trace whose last time is not a number reads as complete");
		List{harness::Sample} middle = run_of(3.0f, 2.0f, 0.4f);
		middle[3].time = zero / zero;
		assert(!read_of(&middle, LEVEL).complete, "a trace with a time in it that is not a number reads as complete");
		List{harness::Sample} no_start;
		no_start.tinit();
		foreach (&sample : run_of(3.0f, 2.0f, 0.4f))
		{
			if (sample.tick > 0) no_start.push(*sample);
		}
		assert(!read_of(&no_start, LEVEL).complete, "a trace with no starting state reads as complete");
	};
}

// A run of the 3 s without the sample of the step `tick`.
fn List{harness::Sample} run_without(int tick)
{
	List{harness::Sample} trace;
	trace.tinit();
	foreach (&sample : run_of(3.0f, 2.0f, 0.4f))
	{
		if (sample.tick != tick) trace.push(*sample);
	}
	return trace;
}

fn void a_trace_with_a_gap_or_out_of_order_is_incomplete() @test
{
	@pool()
	{
		// The settle's own sample missing, and an intermediate one: the run's ends and its length alone would pass.
		List{harness::Sample} no_settle = run_without(60);
		assert(no_settle.len() > 2, "the trace without its sample at 1 s is nearly empty");
		assert(!read_of(&no_settle, LEVEL).complete, "a trace with no sample at 1 s reads as complete");
		List{harness::Sample} gap = run_without(100);
		assert(!read_of(&gap, LEVEL).complete, "a trace with a step missing reads as complete");
		// Two samples in the other order, the times still every step's own: the drift's settle would be the later one's.
		List{harness::Sample} unordered = run_of(3.0f, 2.0f, 0.4f);
		harness::Sample earlier = unordered[59];
		unordered[59] = unordered[60];
		unordered[60] = earlier;
		assert(!read_of(&unordered, LEVEL).complete, "a trace with two samples out of order reads as complete");
		// A step repeated and another missing: as many samples as the run's, and the ends and the settle where they belong.
		List{harness::Sample} repeated = run_of(3.0f, 2.0f, 0.4f);
		repeated[100] = repeated[99];
		assert(!read_of(&repeated, LEVEL).complete, "a trace with a step repeated and one missing reads as complete");
	};
}

fn void the_settle_is_the_step_nearest_its_time_and_no_other() @test
{
	@pool()
	{
		// x holds 0 before the settle, 1 at it, 2 after it and 4 at the end: the drift is 3 m from the settle's step alone.
		List{harness::Sample} trace = run_of(3.0f, 0.0f, 0.0f);
		foreach (i, &sample : trace)
		{
			sample.chassis.p.x = i < 60 ? 0.0f : (i == 60 ? 1.0f : (i < 180 ? 2.0f : 4.0f));
		}
		tilt::Reading reading = read_of(&trace, LEVEL);
		assert(reading.complete, "a whole run reads as incomplete");
		assert(near(reading.drift, 3.0f), "the drift is %g m, not 3 m from the step at 1 s", reading.drift);
	};
}

// ---- the first angle over ----

fn void the_first_angle_over_is_the_first_and_none_is_none() @test
{
	// A car over on level ground, stable through 40 degrees, over again at 45: the first is the level ground's.
	float[10] over_at_the_start = { 90.0f, 0.4f, 0.8f, 1.3f, 1.6f, 2.0f, 2.4f, 2.7f, 2.9f, 97.3f };
	assert(tilt::first_over(&over_at_the_start, 60.0f) == 0, "a car over at the first step reads as step %d", tilt::first_over(&over_at_the_start, 60.0f));
	float[10] over_at_the_end = { 0.0f, 0.4f, 0.8f, 1.3f, 1.6f, 2.0f, 2.4f, 2.7f, 2.9f, 97.3f };
	assert(tilt::first_over(&over_at_the_end, 60.0f) == 9, "a car over at the last step reads as step %d", tilt::first_over(&over_at_the_end, 60.0f));
	float[3] none = { 0.0f, 3.0f, 60.0f };
	assert(tilt::first_over(&none, 60.0f) == tilt::NONE, "a lean of exactly the limit reads as over");
	assert(tilt::NONE != 0, "none is a step");
	float[3] twice = { 0.0f, 70.0f, 80.0f };
	assert(tilt::first_over(&twice, 60.0f) == 1, "the second over read as the first");
}

// ---- the tipping angle's theory ----

fn void a_centred_car_tips_where_half_its_track_over_its_height_says() @test
{
	// Worked by hand from the synthetic rig's own figures: the chassis (1500 kg) centres 0.3 m up and four wheels (25 kg each) have
	// their hubs 0.1 m below the frame's origin, so the whole centre is (1500 * 0.3 - 100 * 0.1) / 1600 = 0.275 m up in the frame
	// and 0.275 + 0.5 = 0.775 m up on level ground; the right wheels stand 0.8 m from the midline: atan(0.8 / 0.775).
	rig::Rig centred = scenario_rig::the_rig();
	assert(near(theory::standing_height(&centred), 0.775f), "the whole centre stands %g m up, not 0.775", theory::standing_height(&centred));
	float tipping = theory::tipping_bank(&centred);
	assert(near(tipping, 0.80127f, 0.0001f), "a centred car tips at %g rad, not atan(0.8 / 0.775) = 0.80127", tipping);
}

fn void a_centre_further_from_the_tipping_wheels_tips_the_car_later() @test
{
	// The chassis's centre moved 0.1 m moves the whole centre by 1500 * 0.1 / 1600 = 0.09375 m: the tipping wheels are then
	// 0.89375 m (left) or 0.70625 m (right) from it, at the same 0.775 m up.
	rig::Rig toward_the_left = scenario_rig::the_rig();
	toward_the_left.chassis.centre.x += 0.1f;
	rig::Rig toward_the_right = scenario_rig::the_rig();
	toward_the_right.chassis.centre.x -= 0.1f;
	float left = theory::tipping_bank(&toward_the_left);
	float right = theory::tipping_bank(&toward_the_right);
	assert(near(left, 0.85644f, 0.0001f), "a centre moved left tips at %g rad, not atan(0.89375 / 0.775) = 0.85644", left);
	assert(near(right, 0.73902f, 0.0001f), "a centre moved right tips at %g rad, not atan(0.70625 / 0.775) = 0.73902", right);
}
