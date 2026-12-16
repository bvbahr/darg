// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The world's frame, which every body, command and camera shares: glTF's, in metres. It is the frame
// of the vehicles' source files, so they need no axis turn (D-QK4BZOW25UVCVYZ7). This is the one
// place the frame is defined; code that needs a direction names it from here.

namespace frame;

let UP = float3 { 0.0, 1.0, 0.0 };
let FORWARD = float3 { 0.0, 0.0, 1.0 };
// Right-handed with +y up and +z forward, so a body's right is -x and its left +x.
let RIGHT = float3 { -1.0, 0.0, 0.0 };
let LEFT = float3 { 1.0, 0.0, 0.0 };
