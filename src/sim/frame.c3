// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The world's frame, which every body, command and camera shares: glTF's, in metres (D-3AVGS3PLOADD4OHI). It is
// the frame of the vehicles' source files, so they need no axis turn. This is the one place the frame is
// defined; code that needs a direction names it from here.
module darg::sim::frame;

alias Vec3 = float[<3>];

const Vec3 UP = { 0.0f, 1.0f, 0.0f };
const Vec3 FORWARD = { 0.0f, 0.0f, 1.0f };
// Right-handed with +y up and +z forward, so a body's right is -x and its left +x.
const Vec3 RIGHT = { -1.0f, 0.0f, 0.0f };
const Vec3 LEFT = { 1.0f, 0.0f, 0.0f };
