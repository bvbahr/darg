// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The simulation: a stand-in body stepped at a fixed rate by commands alone. It never reads a device, a window or the
// frame clock; time here is a count of steps, so the same commands always produce the same world, on a screen or in a
// test. The body moves by its own integration until the physics world and the vehicle replace it, so its numbers are
// this stand-in's mechanism and not the game's tuning.
module darg::sim::sim;

import darg::sim::command;
import darg::sim::frame;
import darg::sim::pose;
import darg::sim::tuning;
import std::math;

// The stand-in's body: a cube of this half extent that starts this high, resting on the ground plane y = 0.
const float HALF_EXTENT = 0.5f;
const float SPAWN_HEIGHT = 2.0f;
// What the pedals and the steer ask of it, in m/s^2, and how fast it slows with no pedal, in 1/s.
const float PUSH = 12.0f;
const float BRAKE = 20.0f;
const float ROLLING_DRAG = 0.8f;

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
	spawn.position = { 0.0f, SPAWN_HEIGHT, 0.0f };
	return { .tuning = *tuning, .velocity = {}, .body = pose::at_rest(spawn), .tick = 0 };
}

// The length of one fixed step: the rate comes from the tuning and nowhere else.
fn double Sim.step_seconds(&self) => 1.0 / self.tuning.step_hz;

// Advances the world by one fixed step under `command`. A pedal or steer beyond its range is its limit.
fn void Sim.step(&self, command::Command command)
{
	float dt = (float)self.step_seconds();
	float throttle = math::clamp(command.throttle, 0.0f, 1.0f);
	float brake = math::clamp(command.brake, 0.0f, 1.0f);
	float steer = math::clamp(command.steer, -1.0f, 1.0f);

	frame::Vec3 position = self.body.current.position;
	frame::Vec3 push = (frame::FORWARD * throttle + frame::RIGHT * steer) * PUSH;
	self.velocity += (push + self.tuning.gravity) * dt;

	// On the ground the body is held up and loses its sideways speed to the brake and the drag.
	if (position.y <= HALF_EXTENT && self.velocity.y <= 0.0f)
	{
		float slowing = math::min(1.0f, ROLLING_DRAG * dt);
		self.velocity *= { 1.0f - slowing, 1.0f, 1.0f - slowing };
		self.velocity.y = 0.0f;
		float speed = self.speed();
		if (speed > 0.0f)
		{
			float shed = math::min(speed, BRAKE * brake * dt);
			self.velocity -= (frame::Vec3){ self.velocity.x, 0.0f, self.velocity.z } * (shed / speed);
		}
	}
	position += self.velocity * dt;
	if (position.y < HALF_EXTENT) position.y = HALF_EXTENT;

	pose::Transform next = self.body.current;
	next.position = position;
	self.body.advance(next);
	self.tick++;
}

// The ground speed, in m/s: what the input side scales a held key's steering by.
fn float Sim.speed(&self) => math::sqrt(self.velocity.x * self.velocity.x + self.velocity.z * self.velocity.z);

// Simulated seconds so far: whole steps over the rate, so it never drifts.
fn double Sim.elapsed(&self) => (double)self.tick / self.tuning.step_hz;
