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
