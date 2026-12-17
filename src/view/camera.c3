// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// A follow camera: it sits behind a subject and above it, along the subject's heading, and eases towards that place
// over time. The viewer turns it round the subject and zooms it by view commands, and it keeps that turn and zoom as
// the subject turns. It is render-side state, moved by frame time; nothing in it reaches the simulation. Pure maths, so
// it is tested without a window.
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
	float turn; // radians the viewer has turned it round from behind, towards the subject's right
	float zoom; // its distance and height as a share of the tuning's
}

// What the viewer asks of the camera in a frame: to turn round the subject by `turn_degrees`, towards its right side
// where positive, to zoom in by `zoom_steps` (out where negative), or to go back behind the subject at its resting
// distance. View-side only: it is not a `command::Command`, and none of it reaches the simulation.
struct Command
{
	float turn_degrees;
	float zoom_steps;
	bool recentre;
}

const Command IDLE = { };

// A forward that lies within this of vertical, flattened, is too short to steer by, so the camera keeps the heading
// it had.
const float MIN_FLAT_FORWARD = 0.1f;

// A camera already at its place behind `subject`.
fn Camera create(look::CameraTuning* tuning, pose::Transform subject)
{
	Camera camera = { .tuning = *tuning, .heading = frame::FORWARD, .bearing = -frame::FORWARD, .eye = subject.position, .target = subject.position, .zoom = 1.0f };
	camera.aim(subject);
	camera.bearing = camera.resting_bearing();
	camera.eye = camera.place();
	return camera;
}

// Turns and zooms the camera as `command` asks, the zoom held between the tuning's nearest and farthest distances; it
// eases to its new place as it follows. Recentring comes first, so a turn in the same frame is from behind.
fn void Camera.steer(&self, Command command)
{
	look::CameraTuning* tuning = &self.tuning;
	if (command.recentre)
	{
		self.turn = 0.0f;
		self.zoom = 1.0f;
	}
	float turned = self.turn + math::deg_to_rad(command.turn_degrees);
	self.turn = math::atan2(math::sin(turned), math::cos(turned));
	float zoomed = tuning.distance * self.zoom * math::pow(1.0f - tuning.zoom_per_step, command.zoom_steps);
	self.zoom = math::clamp(zoomed, tuning.min_distance, tuning.max_distance) / tuning.distance;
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
	float eased_reach = math::max(lerp(reach, tuning.distance * self.zoom, share), tuning.min_distance);
	self.eye = self.target + self.bearing * eased_reach + frame::UP * lerp(rise, tuning.height * self.zoom, share);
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

// Where the camera rests: behind the target along its heading, turned round it and zoomed as the viewer asked, and above
// it.
fn frame::Vec3 Camera.place(&self) => self.target + self.resting_bearing() * self.tuning.distance * self.zoom + frame::UP * self.tuning.height * self.zoom;

// From the target towards where the camera rests, along the ground: behind the heading, turned. A turn about up takes
// behind (-forward) towards the subject's right (frame.c3).
fn frame::Vec3 Camera.resting_bearing(&self) => turned_by(-self.heading, self.turn);

// `from` turned about up by `share` of its angle to `to`, both on the ground at unit length. Facing exactly away, it
// turns one way consistently rather than through the middle.
fn frame::Vec3 turned_towards(frame::Vec3 from, frame::Vec3 to, float share)
{
	float angle = math::atan2(from.cross(to).dot(frame::UP), from.dot(to));
	return turned_by(from, angle * share);
}

// `from` turned about up by `angle` radians.
fn frame::Vec3 turned_by(frame::Vec3 from, float angle)
{
	float cos = math::cos(angle);
	float sin = math::sin(angle);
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
