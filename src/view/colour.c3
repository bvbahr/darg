// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The render contract's one colour type: linear light, with an alpha. A colour authored on screen (the look's, picked by
// eye) is decoded once, here and at load, so the shaders and the blending never decode and the frame is encoded once, on
// its way to the screen (D-YWWE2DED6BWR7HIY). glTF's base colours are linear already and are used as they are.
module darg::view::colour;

import darg::sim::frame;
import std::math;

struct Colour
{
	float r, g, b, a;
}

// The sRGB transfer function's own break and constants (IEC 61966-2-1), which a decode and an encode share.
const float SRGB_BREAK = 0.04045f;
const float LINEAR_BREAK = 0.0031308f;
const float SRGB_LINEAR_SLOPE = 12.92f;
const float SRGB_OFFSET = 0.055f;
const float SRGB_EXPONENT = 2.4f;

// The linear light of one channel authored on screen, 0 to 1.
fn float to_linear(float channel)
{
	if (channel <= SRGB_BREAK) return channel / SRGB_LINEAR_SLOPE;
	return math::pow((channel + SRGB_OFFSET) / (1.0f + SRGB_OFFSET), SRGB_EXPONENT);
}

// The screen's value of one channel of linear light, 0 to 1: what the framebuffer's encode produces, kept here so a test
// can say what a frame must hold.
fn float to_srgb(float channel)
{
	if (channel <= LINEAR_BREAK) return channel * SRGB_LINEAR_SLOPE;
	return (1.0f + SRGB_OFFSET) * math::pow(channel, 1.0f / SRGB_EXPONENT) - SRGB_OFFSET;
}

// Linear light for a colour authored on screen.
fn frame::Vec3 vec3_to_linear(frame::Vec3 screen) => { to_linear(screen.x), to_linear(screen.y), to_linear(screen.z) };

// A colour authored on screen, opaque, as linear light.
fn Colour from_screen(frame::Vec3 screen)
{
	frame::Vec3 linear = vec3_to_linear(screen);
	return { linear.x, linear.y, linear.z, 1.0f };
}
