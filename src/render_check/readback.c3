// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// What the render checks share: a frame read back as bytes, a world point's pixel in it, and the light a byte stands for.
// The checks print one line each and say whether they passed; none publishes a frame (D-P4AFTHHRZTOZCRY4).
module darg::render_check::readback;

import darg::gl::renderer;
import darg::sim::frame;
import darg::view::camera;
import darg::view::colour;
import darg::view::look;
import std::math;

// The frame read back, in the temporary allocator, so a check reads it inside its `@pool`.
struct Pixels
{
	char[] bytes; // RGBA, the top row first
	int width;
	int height;
}

fn Pixels read(int width, int height) => { .bytes = renderer::read_frame(width, height), .width = width, .height = height };

// The channel `channel` (0 red, 1 green, 2 blue) of the pixel at `x`, `y`, as the frame's 8-bit value.
fn int Pixels.channel(&self, int x, int y, usz channel)
{
	return self.bytes[((usz)y * (usz)self.width + (usz)x) * renderer::BYTES_PER_PIXEL + channel];
}

fn int[3] Pixels.at(&self, int x, int y) => { self.channel(x, y, 0), self.channel(x, y, 1), self.channel(x, y, 2) };

// The linear light the frame holds at `x`, `y` in `channel`: the byte decoded, which the framebuffer's encode made.
fn float Pixels.light(&self, int x, int y, usz channel) => colour::to_linear((float)self.channel(x, y, channel) / 255.0f);

// A pixel of the frame, or none: a point behind the eye or off the frame has `on_screen` false.
struct Projected
{
	int x;
	int y;
	bool on_screen;
}

// World to clip space for the lens `lens` standing at `eye` and looking at `target`, over a frame `width` by `height`.
fn Matrix4f looking(look::FreeCameraTuning* lens, frame::Vec3 eye, frame::Vec3 target, int width, int height)
{
	Matrix4f projection = camera::perspective(math::deg_to_rad(lens.fov_degrees), (float)width / (float)height, lens.near, lens.far);
	return projection * matrix::look_at{float}(eye, target, frame::UP);
}

// Where the world point `world` falls in a frame `width` by `height`, through `view_projection`.
fn Projected project(Matrix4f view_projection, frame::Vec3 world, int width, int height)
{
	float[<4>] clip = view_projection * (float[<4>]) { world.x, world.y, world.z, 1.0f };
	if (clip.w <= 0.0f) return { };
	float ndc_x = clip.x / clip.w;
	float ndc_y = clip.y / clip.w;
	int x = (int)((ndc_x * 0.5f + 0.5f) * (float)width);
	int y = (int)((1.0f - (ndc_y * 0.5f + 0.5f)) * (float)height);
	return { x, y, x >= 0 && x < width && y >= 0 && y < height };
}
