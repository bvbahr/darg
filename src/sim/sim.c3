// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The simulation: a stand-in body stepped at a fixed rate by commands alone. It never reads a device, a window or the
// frame clock; time here is a count of steps, so the same commands always produce the same world, on a screen or in a
// test. The body moves by its own integration until the physics world and the vehicle replace it; its numbers are the
// tuning's `stand_in` section.
module darg::sim::sim;

import darg::sim::command;
import darg::sim::frame;
import darg::sim::pose;
import darg::sim::tuning;
import std::math;

struct Sim
{
	Tuning tuning;
	frame::Vec3 velocity;
	pose::Pose body;
	long tick;
}

fn Sim create(Tuning* tuning)
{
	pose::Transform spawn = pose::IDENTITY;
	spawn.position = { 0.0f, tuning.stand_in.spawn_height, 0.0f };
	return { .tuning = *tuning, .velocity = { }, .body = pose::at_rest(spawn), .tick = 0 };
}

// The length of one fixed step: the rate comes from the tuning and nowhere else.
fn double Sim.step_seconds(&self) => 1.0 / self.tuning.step_hz;

// Advances the world by one fixed step under `command`. A pedal, the lever or the steer beyond its range is its limit.
// The stand-in has no handbrake: the vehicle's is the 4x4's.
fn void Sim.step(&self, command::Command command)
{
	tuning::StandIn* body = &self.tuning.stand_in;
	float dt = (float)self.step_seconds();
	command::Command held = command.clamped();
	float throttle = held.throttle;
	float brake = held.brake;
	float steer = held.steer;

	frame::Vec3 position = self.body.current.position;
	frame::Vec3 push = (frame::FORWARD * throttle + frame::RIGHT * steer) * body.push;
	self.velocity += (push + self.tuning.gravity) * dt;

	// On the ground the body is held up and loses its sideways speed to the brake and the drag.
	if (position.y <= body.half_extent && self.velocity.y <= 0.0f)
	{
		float slowing = math::min(1.0f, body.rolling_drag * dt);
		self.velocity *= { 1.0f - slowing, 1.0f, 1.0f - slowing };
		self.velocity.y = 0.0f;
		float speed = self.speed();
		if (speed > 0.0f)
		{
			float shed = math::min(speed, body.brake * brake * dt);
			self.velocity -= (frame::Vec3) { self.velocity.x, 0.0f, self.velocity.z } * (shed / speed);
		}
	}
	position += self.velocity * dt;
	if (position.y < body.half_extent) position.y = body.half_extent;

	pose::Transform next = self.body.current;
	next.position = position;
	self.body.advance(next);
	self.tick++;
}

// The ground speed, in m/s: what the input side scales a held key's steering by.
fn float Sim.speed(&self) => math::sqrt(self.velocity.x * self.velocity.x + self.velocity.z * self.velocity.z);

// Simulated seconds so far: whole steps over the rate, so it never drifts.
fn double Sim.elapsed(&self) => (double)self.tick / self.tuning.step_hz;
