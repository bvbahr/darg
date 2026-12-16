// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// A follow camera: it sits behind a subject and above it, along the subject's heading, and eases towards that place
// over time. It is render-side state, moved by frame time; nothing in it reaches the simulation. Pure maths, so it is
// tested without a window.
//
// It eases around the subject, not in a straight line: its bearing turns, and its distance along the ground and its
// height close, each on their own. A straight line from behind to in front of a subject that turned round passes over
// it, where the view looks straight down along up and has no sideways direction to be built from.
module darg::view::camera;

import darg::sim::frame;
import darg::sim::pose;
import darg::view::look;
import std::math;

struct Camera
{
	look::CameraTuning tuning;
	frame::Vec3 heading; // the subject's forward flattened onto the ground, at unit length
	frame::Vec3 bearing; // from the target towards the eye along the ground, at unit length
	frame::Vec3 eye;
	frame::Vec3 target;
}

// A forward that lies within this of vertical, flattened, is too short to steer by, so the camera keeps the heading
// it had.
const float MIN_FLAT_FORWARD = 0.1f;

// A camera already at its place behind `subject`.
fn Camera create(look::CameraTuning* tuning, pose::Transform subject)
{
	Camera camera = { .tuning = *tuning, .heading = frame::FORWARD, .bearing = -frame::FORWARD, .eye = subject.position, .target = subject.position };
	camera.aim(subject);
	camera.bearing = camera.resting_bearing();
	camera.eye = camera.place();
	return camera;
}

// Eases the camera towards its place behind `subject` over a frame of `seconds`, by the same share for the same time at
// any frame rate. The eye stays where it was while the subject moves, so the camera trails a moving subject.
fn void Camera.follow(&self, pose::Transform subject, float seconds)
{
	self.aim(subject);
	look::CameraTuning* tuning = &self.tuning;
	float share = 1.0f - math::exp(-seconds / tuning.smoothing);

	frame::Vec3 offset = self.eye - self.target;
	float rise = offset.dot(frame::UP);
	frame::Vec3 flat = offset - frame::UP * rise;
	float reach = flat.length();
	// Straight over the target the eye has no bearing of its own, so it keeps the one it had.
	if (reach > 0.0f) self.bearing = flat / reach;

	self.bearing = turned_towards(self.bearing, self.resting_bearing(), share);
	float eased_reach = math::max(lerp(reach, tuning.distance, share), tuning.min_distance);
	self.eye = self.target + self.bearing * eased_reach + frame::UP * lerp(rise, tuning.height, share);
}

// World to clip space, as OpenGL has it (depth from -1 to 1), for a screen of the given width over height. Column
// major, so it uploads as it is.
fn Matrix4f Camera.view_projection(&self, float aspect)
{
	Matrix4f projection = perspective(math::deg_to_rad(self.tuning.fov_degrees), aspect, self.tuning.near, self.tuning.far);
	return projection * matrix::look_at{float}(self.eye, self.target, frame::UP);
}

fn void Camera.aim(&self, pose::Transform subject)
{
	self.target = subject.position;
	frame::Vec3 forward = subject.rotation.rotate_vec3(frame::FORWARD);
	frame::Vec3 flat = forward - frame::UP * forward.dot(frame::UP);
	if (flat.length() >= MIN_FLAT_FORWARD) self.heading = flat.normalize();
}

// Where the camera rests: behind the target along its heading, and above it.
fn frame::Vec3 Camera.place(&self) => self.target + self.resting_bearing() * self.tuning.distance + frame::UP * self.tuning.height;

// From the target towards where the camera rests, along the ground: behind the heading.
fn frame::Vec3 Camera.resting_bearing(&self) => -self.heading;

// `from` turned about up by `share` of its angle to `to`, both on the ground at unit length. Facing exactly away, it
// turns one way consistently rather than through the middle.
fn frame::Vec3 turned_towards(frame::Vec3 from, frame::Vec3 to, float share)
{
	float angle = math::atan2(from.cross(to).dot(frame::UP), from.dot(to));
	float turn = angle * share;
	float cos = math::cos(turn);
	float sin = math::sin(turn);
	// A turn about +y takes +z towards +x in this right-handed frame.
	return { from.x * cos + from.z * sin, from.y, -from.x * sin + from.z * cos };
}

fn float lerp(float a, float b, float t) => a + (b - a) * t;

// OpenGL's perspective: depth from -1 at the near plane to 1 at the far one, as GL's default clip volume has it.
fn Matrix4f perspective(float fovy, float aspect, float near, float far)
{
	float f = 1.0f / math::tan(fovy * 0.5f);
	return {
		.m = {
			[0] = f / aspect,
			[5] = f,
			[10] = (far + near) / (near - far),
			[11] = -1.0f,
			[14] = 2.0f * far * near / (near - far),
		}
	};
}
