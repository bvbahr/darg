// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The model matrix places a scaled unit shape at a pose.
module darg::tests::transform_tests;

import darg::sim::frame;
import darg::sim::pose;
import darg::view::transform;
import std::math;
import std::math::quaternion;

const float TOLERANCE = 0.0001f;

fn frame::Vec3 apply(Matrix4f model, frame::Vec3 point)
{
	float[<4>] placed = model * (float[<4>]) { point.x, point.y, point.z, 1.0f };
	return { placed.x, placed.y, placed.z };
}

fn void the_origin_goes_to_the_pose_position() @test
{
	pose::Transform pose = { .position = { 3.0f, 1.0f, -2.0f }, .rotation = pose::IDENTITY.rotation };
	assert((apply(transform::model(pose, { 1.0f, 1.0f, 1.0f }), { 0.0f, 0.0f, 0.0f }) - pose.position).length() < TOLERANCE);
}

fn void a_scale_applies_before_the_pose() @test
{
	pose::Transform pose = { .position = { 3.0f, 1.0f, -2.0f }, .rotation = pose::IDENTITY.rotation };
	frame::Vec3 corner = apply(transform::model(pose, { 8.0f, 0.1f, 4.0f }), { 0.5f, 0.5f, 0.5f });
	assert((corner - (frame::Vec3) { 7.0f, 1.05f, 0.0f }).length() < TOLERANCE);
}

fn void a_rotation_turns_the_shape_about_its_own_origin() @test
{
	// A quarter turn about +y takes +z to +x.
	pose::Transform pose = { .position = { 0.0f, 0.0f, 0.0f }, .rotation = quaternion::from_axis_angle{float}(frame::UP, math::PI / 2.0f) };
	frame::Vec3 turned = apply(transform::model(pose, { 1.0f, 1.0f, 1.0f }), frame::FORWARD);
	assert((turned - (frame::Vec3) { 1.0f, 0.0f, 0.0f }).length() < TOLERANCE, "forward turned to (%g, %g, %g)", turned.x, turned.y, turned.z);
}
