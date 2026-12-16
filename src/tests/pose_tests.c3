// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The pose a frame draws between two fixed steps.
module darg::tests::pose_tests;

import darg::sim::frame;
import darg::sim::pose;
import std::math;
import std::math::quaternion;

const float TOLERANCE = 0.0001f;

// A turn of `angle` about up.
fn Quat turn(float angle) => quaternion::from_axis_angle{float}(frame::UP, angle);

// Two transforms place a body alike: the same position, and the same forward and up.
fn bool same(pose::Transform a, pose::Transform b)
{
	bool same_place = (a.position - b.position).length() < TOLERANCE;
	bool same_forward = (a.rotation.rotate_vec3(frame::FORWARD) - b.rotation.rotate_vec3(frame::FORWARD)).length() < TOLERANCE;
	bool same_up = (a.rotation.rotate_vec3(frame::UP) - b.rotation.rotate_vec3(frame::UP)).length() < TOLERANCE;
	return same_place && same_forward && same_up;
}

// From standing at one metre up to two metres on and a quarter turn left, about +y.
fn pose::Pose quarter_turn_pose()
{
	return {
		.previous = { .position = { 0.0f, 1.0f, 0.0f }, .rotation = pose::IDENTITY.rotation },
		.current = { .position = { 2.0f, 1.0f, 4.0f }, .rotation = turn(math::PI / 2.0f) },
	};
}

fn void alpha_zero_is_the_previous_pose_and_one_the_current() @test
{
	pose::Pose pose = quarter_turn_pose();
	assert(same(pose.between(0.0f), pose.previous));
	assert(same(pose.between(1.0f), pose.current));
}

fn void alpha_half_is_halfway_along_and_half_turned() @test
{
	pose::Pose pose = quarter_turn_pose();
	pose::Transform halfway = { .position = { 1.0f, 1.0f, 2.0f }, .rotation = turn(math::PI / 4.0f) };
	assert(same(pose.between(0.5f), halfway));
}

// -q is the same rotation as q: the pose between still takes the shorter way.
fn void a_negated_rotation_turns_the_shorter_way() @test
{
	pose::Pose pose = quarter_turn_pose();
	pose.current.rotation.v = -pose.current.rotation.v;
	pose::Transform halfway = { .position = { 1.0f, 1.0f, 2.0f }, .rotation = turn(math::PI / 4.0f) };
	assert(same(pose.between(0.5f), halfway));
}

fn void a_step_makes_the_current_pose_the_previous() @test
{
	pose::Pose expected = quarter_turn_pose();
	pose::Pose stepped = pose::at_rest(expected.previous);
	stepped.advance(expected.current);
	assert(same(stepped.previous, expected.previous) && same(stepped.current, expected.current));
}
