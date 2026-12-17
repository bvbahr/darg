// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The input-command boundary: everything a player can ask of the simulation, as plain data. Devices
// become commands on the input side (bindings.goose, devices.goose); the simulation only ever sees
// this, so a server, a replay or a test can drive it with no window.

namespace command;

// The pedals and the handbrake run from 0 to 1 and steer from -1 to 1 towards the vehicle's right, as
// frame.goose defines it. `reset` puts the vehicle back at its start and the props at their authored
// places, all still.
struct Command { throttle: f32, brake: f32, handbrake: f32, steer: f32, reset: bool }

let IDLE = Command { throttle: 0.0, brake: 0.0, handbrake: 0.0, steer: 0.0, reset: false };

// What the simulation tells the input side after each step, the one way back across the boundary: the input side
// reads it to shape the next command and the simulation never reads the input side's own state. `speed` is the
// forward speed in m/s, negative reversing; `ground_course` the angle of the front axle's velocity from the
// chassis's forward in its ground plane, in radians, left positive, as of the last step a front wheel was grounded;
// `ground_seen` whether one has been since the last reset; and `lock` the angle of a wheel on the car's centreline at
// full lock, in radians. The sim holds the course across its steps, so a frame that runs none or several loses
// nothing of it.
struct Feedback { speed: f32, ground_course: f32, ground_seen: bool, lock: f32 }

// What the input side is to take of `f` while a reset it has pressed is yet to be stepped: the ground and the course
// from before the reset are gone.
fn forgotten(f: Feedback) -> Feedback {
    return Feedback { speed: f.speed, ground_course: 0.0, ground_seen: false, lock: f.lock };
}
