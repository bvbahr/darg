// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// A scripted target's pose as a function of the step count, against poses worked out by hand. The paths are the
// tests' own: an L of two segments run at different speeds, and a square. Times are in steps at STEP_HZ, where a turn of
// pi/8 a step takes 4 steps for a quarter turn and 8 for a half, whatever the rate.
module darg::tests::target_tests;

import darg::sim::frame;
import darg::sim::pose;
import darg::sim::target;
import std::math;
import std::math::quaternion;

const long STEP_HZ = 240;
const float TOLERANCE = 0.0001f;
// A turn's length comes from f32 headings, a ten-millionth of a radian out, a hundred-millionth of a second.
const double PERIOD_TOLERANCE = 1e-6;

// A quarter turn and a half turn, in steps.
const long QUARTER = 4;
const long HALF = 8;

// Heading +x, a quarter turn left of forward.
const frame::Vec3 LEFT = frame::LEFT;

// The steps of `seconds`.
fn long steps(long seconds) => seconds * STEP_HZ;

// 10 m along +z at 2 m/s (5 s), a quarter turn left, then 10 m along +x at 5 m/s (2 s).
fn target::Path l_path(target::Mode mode)
{
	target::Path path = { .mode = mode, .count = 3 };
	path.waypoints[0] = { { 0.0f, 0.0f, 0.0f }, 2.0f };
	path.waypoints[1] = { { 0.0f, 0.0f, 10.0f }, 5.0f };
	path.waypoints[2] = { { 10.0f, 0.0f, 10.0f }, 1.0f };
	return path;
}

// A 10 m square: 5 s, 2 s, 2 s, then 1 s back to the start, with a quarter turn left after each.
fn target::Path square_path()
{
	target::Path path = { .mode = LOOP, .count = 4 };
	path.waypoints[0] = { { 0.0f, 0.0f, 0.0f }, 2.0f };
	path.waypoints[1] = { { 0.0f, 0.0f, 10.0f }, 5.0f };
	path.waypoints[2] = { { 10.0f, 0.0f, 10.0f }, 5.0f };
	path.waypoints[3] = { { 10.0f, 0.0f, 0.0f }, 10.0f };
	return path;
}

fn pose::Transform at(target::Path* path, long tick) => target::pose_at(path, tick, STEP_HZ);

fn bool is(pose::Transform pose, frame::Vec3 position, frame::Vec3 heading)
{
	return (pose.position - position).length() < TOLERANCE && (pose.rotation.rotate_vec3(frame::FORWARD) - heading).length() < TOLERANCE;
}

fn bool period_is(target::Path* path, long step_count) => math::abs(path.period(STEP_HZ) - (double)step_count / (double)STEP_HZ) < PERIOD_TOLERANCE;

// Over `count` steps, the heading never turns more than pi/8, a sixteenth of a turn, from one step to the next.
fn bool turns_at_most_a_sixteenth(target::Path* path, long count)
{
	float most = 0.0f;
	for (long tick = 0; tick < count; tick++)
	{
		frame::Vec3 a = at(path, tick).rotation.rotate_vec3(frame::FORWARD);
		frame::Vec3 b = at(path, tick + 1).rotation.rotate_vec3(frame::FORWARD);
		most = math::max(most, math::acos(math::clamp(a.dot(b), -1.0f, 1.0f)));
	}
	return most <= math::PI / 8.0f + TOLERANCE;
}

fn void a_target_starts_at_its_first_waypoint_heading_along_the_first_segment() @test
{
	target::Path l = l_path(ONCE);
	assert(is(at(&l, 0), { 0.0f, 0.0f, 0.0f }, frame::FORWARD));
	assert(is(at(&l, steps(2) + steps(1) / 2), { 0.0f, 0.0f, 5.0f }, frame::FORWARD), "at 2 m/s it is 5 m along after 2.5 s");
}

fn void a_target_stands_at_a_waypoint_to_turn_and_turns_at_most_a_sixteenth_a_step() @test
{
	target::Path l = l_path(ONCE);
	long first_move = steps(5);
	assert(is(at(&l, first_move + 2), { 0.0f, 0.0f, 10.0f }, (frame::FORWARD + LEFT).normalize()), "half way round 2 of its 4 steps in");
	assert(turns_at_most_a_sixteenth(&l, first_move + QUARTER + steps(2)));
	assert(is(at(&l, first_move + QUARTER + steps(1)), { 5.0f, 0.0f, 10.0f }, LEFT), "the second segment, at its own 5 m/s, is half run 1 s into it");
}

fn void once_has_the_segments_and_the_turn_between_for_its_period_and_holds_at_the_end() @test
{
	target::Path l = l_path(ONCE);
	long period = steps(5) + QUARTER + steps(2);
	assert(period_is(&l, period), "the segments' lengths over their speeds and the turn between them");
	assert(is(at(&l, period), { 10.0f, 0.0f, 10.0f }, LEFT), "once stops at the last waypoint");
	assert(is(at(&l, steps(100)), { 10.0f, 0.0f, 10.0f }, LEFT), "and stays there");
}

fn void pingpong_returns_along_its_segments_at_each_segments_own_speed() @test
{
	target::Path l = l_path(PINGPONG);
	long out = steps(5) + QUARTER + steps(2);
	assert(is(at(&l, steps(5) + QUARTER + steps(1)), { 5.0f, 0.0f, 10.0f }, LEFT), "pingpong runs out as once does");
	assert(is(at(&l, out + HALF / 2), { 10.0f, 0.0f, 10.0f }, -frame::FORWARD), "and turns round at the last waypoint, half way after 4 of its 8 steps");
	assert(is(at(&l, out + HALF + steps(1)), { 5.0f, 0.0f, 10.0f }, -LEFT), "and comes back along the same segment at the same speed, turned round");
	long back_first = out + HALF + steps(2) + QUARTER;
	assert(is(at(&l, back_first + steps(2) + steps(1) / 2), { 0.0f, 0.0f, 5.0f }, -frame::FORWARD), "the first segment back is run at its own speed");
	long period = back_first + steps(5) + HALF;
	assert(period == steps(14) + 2 * HALF + 2 * QUARTER);
	assert(turns_at_most_a_sixteenth(&l, period));
	assert(period_is(&l, period), "out and back with a turn at each waypoint");
	assert(at(&l, period).position.length() < TOLERANCE, "at its period it is back at the start");
	assert(is(at(&l, period + steps(2) + steps(1) / 2), { 0.0f, 0.0f, 5.0f }, frame::FORWARD), "and sets out again");
}

fn void a_loop_closes_on_its_first_waypoint_and_repeats_with_its_period() @test
{
	target::Path square = square_path();
	long period = steps(10) + 4 * QUARTER;
	assert(period_is(&square, period), "a loop's period includes the way back to its first waypoint and the turn there");
	long closing = steps(5) + steps(2) + steps(2) + 3 * QUARTER;
	assert(is(at(&square, closing + steps(1) / 2), { 5.0f, 0.0f, 0.0f }, -LEFT), "a loop closes from its last waypoint to its first at the last one's speed");
	assert(is(at(&square, period - QUARTER / 2), { 0.0f, 0.0f, 0.0f }, (frame::FORWARD - LEFT).normalize()), "a loop turns back onto its first segment");
	assert(is(at(&square, period + steps(2) + steps(1) / 2), { 0.0f, 0.0f, 5.0f }, frame::FORWARD), "a loop repeats with its period");
	bool same = true;
	for (long tick = 0; tick < period; tick++)
	{
		pose::Transform a = at(&square, tick);
		pose::Transform b = at(&square, tick + period);
		same = same && is(b, a.position, a.rotation.rotate_vec3(frame::FORWARD));
	}
	assert(same, "every step of a lap is where and how the same step of the next lap is");
}

fn void a_pose_is_the_same_whenever_it_is_asked_for() @test
{
	target::Path l = l_path(PINGPONG);
	long tick = steps(7) + 3;
	pose::Transform first = at(&l, tick);
	for (long other = 0; other < tick; other += 97) at(&l, other);
	pose::Transform again = at(&l, tick);
	assert(first.position == again.position && first.rotation.rotate_vec3(frame::FORWARD) == again.rotation.rotate_vec3(frame::FORWARD), "a pose is a closed form of the step count");
}
