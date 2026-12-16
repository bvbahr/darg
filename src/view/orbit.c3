// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// An orbit camera: it looks at a still point from a bearing, an elevation and a distance that the viewer turns and zooms,
// to look a thing over from every side, underneath included. It is render-side and pure maths, so it is tested without a
// window, and it hands the renderer the `camera::Camera` the renderer draws through.
//
// The bearing is a turn about up from in front of the subject, along frame::FORWARD, counterclockwise seen from above;
// the elevation is above the ground's plane, and below it under zero. Its limits stop short of straight up and down,
// where the view would have no sideways direction to be built from.
module darg::view::orbit;

import darg::sim::content;
import darg::sim::frame;
import darg::view::camera;
import darg::view::look;
import std::math;

struct Tuning
{
	float distance; // metres from the target it starts at
	float min_distance; // and the nearest and farthest it zooms to
	float max_distance;
	float yaw_degrees; // the bearing it starts at
	float pitch_degrees; // the elevation it starts at
	float min_pitch_degrees; // and the lowest and highest it turns to
	float max_pitch_degrees;
	float degrees_per_pixel; // how far a drag across the screen turns it
	float zoom_per_step; // the share of its distance one step of the wheel closes
	float fov_degrees; // vertical field of view
	float near; // nearest and farthest drawn distances, metres
	float far;
}

struct Orbit
{
	Tuning tuning;
	frame::Vec3 target;
	float yaw; // radians
	float pitch; // radians
	float distance;
}

// Straight up or down, which the elevation's limits must stay within.
const float STRAIGHT_DEGREES = 90.0f;
const float HALF_TURN_DEGREES = 180.0f;

const String[] KEYS = {
	"distance", "min_distance", "max_distance", "yaw_degrees", "pitch_degrees", "min_pitch_degrees", "max_pitch_degrees",
	"degrees_per_pixel", "zoom_per_step", "fov_degrees", "near", "far"
};

// Reads the orbit's tuning from `node`, whose keys are named in `scope`. Refuses, naming the key, any that is unknown,
// missing, given twice or out of range, and a start outside the limits it sets.
fn void? parse(content::Reader* reader, content::Node* node, String scope, Tuning* tuning)
{
	reader.only_keys(node, scope, KEYS)!;
	tuning.distance = reader.positive(node, scope, "distance")!;
	tuning.min_distance = reader.positive(node, scope, "min_distance")!;
	tuning.max_distance = reader.positive(node, scope, "max_distance")!;
	tuning.yaw_degrees = reader.number(node, scope, "yaw_degrees")!;
	tuning.pitch_degrees = reader.number(node, scope, "pitch_degrees")!;
	tuning.min_pitch_degrees = reader.between(node, scope, "min_pitch_degrees", -STRAIGHT_DEGREES, STRAIGHT_DEGREES)!;
	tuning.max_pitch_degrees = reader.between(node, scope, "max_pitch_degrees", -STRAIGHT_DEGREES, STRAIGHT_DEGREES)!;
	tuning.degrees_per_pixel = reader.positive(node, scope, "degrees_per_pixel")!;
	tuning.zoom_per_step = reader.between(node, scope, "zoom_per_step", 0.0f, 1.0f)!;
	tuning.fov_degrees = reader.between(node, scope, "fov_degrees", 0.0f, HALF_TURN_DEGREES)!;
	tuning.near = reader.positive(node, scope, "near")!;
	tuning.far = reader.positive(node, scope, "far")!;
	if (!(tuning.min_distance <= tuning.distance && tuning.distance <= tuning.max_distance))
	{
		return reader.refuse("%sdistance must be from %smin_distance to %smax_distance", scope, scope, scope)~;
	}
	if (!(tuning.min_pitch_degrees <= tuning.pitch_degrees && tuning.pitch_degrees <= tuning.max_pitch_degrees))
	{
		return reader.refuse("%spitch_degrees must be from %smin_pitch_degrees to %smax_pitch_degrees", scope, scope, scope)~;
	}
	if (!(tuning.far > tuning.near)) return reader.refuse("%sfar must be beyond %snear", scope, scope)~;
}

// An orbit about `target` where the tuning starts it.
fn Orbit create(Tuning* tuning, frame::Vec3 target)
{
	Orbit orbit = { .tuning = *tuning, .target = target, .distance = tuning.distance };
	orbit.aim(tuning.yaw_degrees, tuning.pitch_degrees);
	return orbit;
}

// Turns the orbit to a bearing and an elevation, the elevation held within its limits.
fn void Orbit.aim(&self, float yaw_degrees, float pitch_degrees)
{
	Tuning* tuning = &self.tuning;
	self.yaw = math::deg_to_rad(yaw_degrees);
	self.pitch = math::deg_to_rad(math::clamp(pitch_degrees, tuning.min_pitch_degrees, tuning.max_pitch_degrees));
}

// Turns the orbit to a bearing alone, keeping its elevation.
fn void Orbit.aim_yaw(&self, float yaw_degrees)
{
	self.aim(yaw_degrees, math::rad_to_deg(self.pitch));
}

// Turns the orbit to an elevation alone, keeping its bearing.
fn void Orbit.aim_pitch(&self, float pitch_degrees)
{
	self.aim(math::rad_to_deg(self.yaw), pitch_degrees);
}

// Turns the orbit by a drag of `across` and `down` pixels: a drag to the right turns the subject to the right, and a drag
// down lifts the eye over it.
fn void Orbit.drag(&self, float across, float down)
{
	float step = self.tuning.degrees_per_pixel;
	self.aim(math::rad_to_deg(self.yaw) - across * step, math::rad_to_deg(self.pitch) + down * step);
}

// Zooms by `steps` of the wheel, in towards the target for a positive step, within the distance's limits.
fn void Orbit.zoom(&self, float steps)
{
	Tuning* tuning = &self.tuning;
	self.distance = math::clamp(self.distance * math::pow(1.0f - tuning.zoom_per_step, steps), tuning.min_distance, tuning.max_distance);
}

fn frame::Vec3 Orbit.eye(&self)
{
	frame::Vec3 side = frame::UP.cross(frame::FORWARD);
	frame::Vec3 level = frame::FORWARD * math::cos(self.yaw) + side * math::sin(self.yaw);
	return self.target + (level * math::cos(self.pitch) + frame::UP * math::sin(self.pitch)) * self.distance;
}

// The camera the renderer draws through: at the orbit's eye, looking at its target.
fn camera::Camera Orbit.camera(&self)
{
	look::CameraTuning lens = { .fov_degrees = self.tuning.fov_degrees, .near = self.tuning.near, .far = self.tuning.far };
	return { .tuning = lens, .eye = self.eye(), .target = self.target };
}
