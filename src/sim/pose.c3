// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// A body's pose across the latest fixed step, and the pose a frame shows between two steps. The simulation records
// poses (sim.c3); only a renderer asks for one in between, with the stepper's alpha (src/loop/stepper.c3), so motion
// is smooth at any frame rate. Pure, so it is tested without a window.
module darg::sim::pose;

import darg::sim::frame;
import std::math::quaternion;

struct Transform
{
	frame::Vec3 position;
	Quat rotation;
}

const Transform IDENTITY = { .position = { 0.0f, 0.0f, 0.0f }, .rotation = { .v = { 0.0f, 0.0f, 0.0f, 1.0f } } };

// A body's pose before and after the latest step.
struct Pose
{
	Transform previous;
	Transform current;
}

// A pose that has not moved yet: no step has run.
fn Pose at_rest(Transform transform) => { .previous = transform, .current = transform };

// Records the pose a step ended at.
fn void Pose.advance(&self, Transform next)
{
	self.previous = self.current;
	self.current = next;
}

// The pose `alpha` of the way from the previous step to the current one: 0 is the previous pose and 1 the current.
// Position is a straight line and rotation the shorter arc at constant angular speed.
fn Transform Pose.between(&self, float alpha)
{
	Quat turned = self.previous.rotation.slerp(self.current.rotation, alpha);
	return {
		.position = self.previous.position + (self.current.position - self.previous.position) * alpha,
		.rotation = alpha == 0.0f ? self.previous.rotation : alpha == 1.0f ? self.current.rotation : turned,
	};
}
