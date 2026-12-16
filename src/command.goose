// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The input-command boundary: everything a player can ask of the simulation, as plain data. Devices
// become commands on the input side (bindings.goose, devices.goose); the simulation only ever sees
// this, so a server, a replay or a test can drive it with no window.

namespace command;

// Each axis runs from -1 to 1. Forward is -z and right is +x, as the simulation's world has them.
struct Command { throttle: f32, steer: f32 }

let IDLE = Command { throttle: 0.0, steer: 0.0 };
