// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// A free camera for looking round the course without a vehicle: it flies, jumps to the course's starts and rides along
// with its targets. It is view state, moved by frame time through its own command (src/input/free_camera_bindings.c3
// makes one from devices); it reads the course and the targets' drawn poses and never the simulation
// (D-7AZD5LKLIELXLCGC). Pure maths, so it is tested without a window.
module darg::view::free_camera;

import darg::sim::course;
import darg::sim::frame;
import darg::sim::pose;
import darg::view::camera;
import darg::view::look;
import std::math;
import std::math::quaternion;

// Riding with no target, and no start jumped to yet.
const sz NONE = -1;

// What the camera is told in one frame. `move` runs -1 to 1 along right, up and forward; `look` is the turn in
// radians, yaw then pitch, already scaled on the device side.
struct Command
{
	frame::Vec3 move;
	float[<2>] look;
	bool fast;
	float speed_steps; // notches: +1 a step faster, -1 a step slower
	bool home; // back to the course's camera pose
	int next_start; // presses of next less presses of previous: that many starts along, wrapping
	int follow; // presses: that many targets along to ride with, after the last none
}

const Command IDLE = { };

struct Camera
{
	look::FreeCameraTuning tuning;
	frame::Vec3 position;
	float yaw; // radians about up, from forward
	float pitch; // radians above level
	float speed; // metres a second, before `fast`
	sz start; // the start last jumped to, NONE before any
	sz following; // the target ridden with, or NONE
	// Riding with a target: the camera's place and yaw in the target's frame.
	frame::Vec3 offset;
	float turn;
}

// A camera at the course's own camera pose.
fn Camera create(look::FreeCameraTuning* tuning, course::Course* course)
{
	Camera camera = { .tuning = *tuning, .speed = tuning.move_speed, .start = NONE, .following = NONE };
	camera.go_home(course);
	return camera;
}

// Moves the camera by one frame of `seconds` under `command`. `targets` are the course's targets' poses as drawn this
// frame, in the course's order.
fn void Camera.advance(&self, Command command, float seconds, course::Course* course, pose::Transform[] targets)
{
	look::FreeCameraTuning* tuning = &self.tuning;
	if (command.home)
	{
		self.go_home(course);
	}
	else if (command.next_start != 0 && course.starts.len() > 0)
	{
		self.go_to_start(course, command.next_start);
	}
	for (int i = 0; i < command.follow; i++) self.ride_next(targets);
	if (self.following != NONE) self.ride(targets[self.following]);

	self.speed = math::clamp(self.speed * math::pow(tuning.speed_step, command.speed_steps), tuning.speed_min, tuning.speed_max);
	float yaw_before = self.yaw;
	float pitch_before = self.pitch;
	self.yaw += command.look.x;
	float limit = math::deg_to_rad(tuning.pitch_limit_degrees);
	self.pitch = math::clamp(self.pitch + command.look.y, -limit, limit);

	// The frame's turn is spread over the frame, so the camera flies along the heading it has halfway through it: a
	// turn held at a steady rate then flies the same course at any frame rate, to the order of the turn per frame
	// squared. Flying the whole frame along the heading before the turn, or after it, would lag or lead by half of it.
	float yaw_flown = (yaw_before + self.yaw) * 0.5f;
	float pitch_flown = (pitch_before + self.pitch) * 0.5f;
	// The right, up and forward directions are not at right angles to each other once the camera pitches, so a
	// diagonal is held to a straight line's speed on the displacement itself, and not on the command's axes.
	frame::Vec3 displacement = right_of(yaw_flown) * command.move.x + frame::UP * command.move.y + forward_of(yaw_flown, pitch_flown) * command.move.z;
	if (displacement.length() > 1.0f) displacement = displacement.normalize();
	float rate = self.speed * (command.fast ? tuning.fast_multiplier : 1.0f);
	self.position += displacement * rate * seconds;

	// Riding keeps its place in the target's frame as it was taken, and each half of it is taken anew only from what
	// changed it: the offset from a translation and the turn from a change of yaw. A look held against the pitch limit
	// changes neither, and a place recomputed from the world every frame would drift by the round trip's rounding.
	if (self.following == NONE) return;
	if (displacement.length() > 0.0f) self.hold_offset(targets[self.following]);
	if (self.yaw != yaw_before) self.hold_turn(targets[self.following]);
}

// Where the camera looks, at unit length.
fn frame::Vec3 Camera.forward(&self) => forward_of(self.yaw, self.pitch);

// The camera's right, level with the ground.
fn frame::Vec3 Camera.right(&self) => right_of(self.yaw);

fn frame::Vec3 forward_of(float yaw, float pitch) => turned(yaw).rotate_vec3(frame::FORWARD) * math::cos(pitch) + frame::UP * math::sin(pitch);

fn frame::Vec3 right_of(float yaw) => turned(yaw).rotate_vec3(frame::RIGHT);

// World to clip space, as OpenGL has it, for a screen of the given width over height. Column major, so it uploads as
// it is.
fn Matrix4f Camera.view_projection(&self, float aspect)
{
	Matrix4f projection = camera::perspective(math::deg_to_rad(self.tuning.fov_degrees), aspect, self.tuning.near, self.tuning.far);
	return projection * matrix::look_at{float}(self.position, self.position + self.forward(), frame::UP);
}

fn Quat turned(float angle) => quaternion::from_axis_angle{float}(frame::UP, angle);

fn void Camera.go_home(&self, course::Course* course)
{
	course::Viewpoint home = course.manifest.camera;
	self.position = home.position;
	self.yaw = home.yaw;
	float limit = math::deg_to_rad(self.tuning.pitch_limit_degrees);
	self.pitch = math::clamp(home.pitch, -limit, limit);
	self.following = NONE;
}

// To the start `step` places along from the last one, wrapping round; from none, as far along from before the first (or after
// the last): the first for one step forward, the last for one back.
fn void Camera.go_to_start(&self, course::Course* course, int step)
{
	sz count = course.starts.len();
	sz from = self.start != NONE ? self.start : (step > 0 ? -1 : count);
	self.start = ((from + step) % count + count) % count;
	course::Start start = course.starts[self.start];
	self.position = start.position + turned(start.yaw).rotate_vec3(self.tuning.start_offset);
	// Looking along the start's heading, down at where the vehicle stands.
	frame::Vec3 to_start = start.position - self.position;
	frame::Vec3 flat = to_start - frame::UP * to_start.dot(frame::UP);
	self.yaw = start.yaw;
	self.pitch = math::atan2(to_start.dot(frame::UP), flat.length());
	self.following = NONE;
}

// The next target to ride with, and after the last none.
fn void Camera.ride_next(&self, pose::Transform[] targets)
{
	self.following = self.following + 1 < targets.len ? self.following + 1 : NONE;
	if (self.following != NONE) self.hold(targets[self.following]);
}

// Puts the camera at its place in the target's frame.
fn void Camera.ride(&self, pose::Transform target)
{
	self.position = target.position + target.rotation.rotate_vec3(self.offset);
	self.yaw = heading(target) + self.turn;
}

// Takes the camera's place and its turn in the target's frame from where it is and where it looks.
fn void Camera.hold(&self, pose::Transform target)
{
	self.hold_offset(target);
	self.hold_turn(target);
}

fn void Camera.hold_offset(&self, pose::Transform target)
{
	self.offset = target.rotation.conjugate().rotate_vec3(self.position - target.position);
}

fn void Camera.hold_turn(&self, pose::Transform target)
{
	self.turn = self.yaw - heading(target);
}

// A pose's turn about up from forward, in radians.
fn float heading(pose::Transform transform)
{
	frame::Vec3 forward = transform.rotation.rotate_vec3(frame::FORWARD);
	return math::atan2(forward.dot(frame::LEFT), forward.dot(frame::FORWARD));
}
