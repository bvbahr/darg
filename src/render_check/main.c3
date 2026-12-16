// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The render check: draws two overlapping half-opaque panes and two mirrored and plain triangles, reads the frame back, and
// says whether the frame holds what the render contract promises. A window and a GL context are needed, so it is a program
// of its own and not a test; it runs under Mesa's software driver in CI and natively on a GPU, where the owner reads its
// start line and its result. It publishes no frame (D-P4AFTHHRZTOZCRY4): only bytes and a verdict reach the console.
//
// The panes are red over blue over black, each half opaque and in linear light. Blended in linear light and encoded once
// the overlap reads sRGB (188, 0, 137); blended in sRGB it would read (127, 0, 64), encoded twice or not at all it would
// read neither. The panes are listed nearest first, so the draw order has to put them right.
module darg::render_check::main;

import darg::gl::context;
import darg::gl::renderer;
import darg::sim::frame;
import darg::sim::pose;
import darg::view::camera;
import darg::view::colour;
import darg::view::look;
import darg::view::mesh;
import darg::view::scene;
import darg::view::transform;
import sdl3;
import std::io;
import std::math;

const int WINDOW_WIDTH = 640;
const int WINDOW_HEIGHT = 360;
// How far a channel may be from what the contract gives, in 8-bit steps. The driver's transfer function is not exact to
// the step, and the overlap's pixel is stored 8-bit between the two blends: the first pane is encoded, quantised, and
// decoded again before the second blends over it, so that pixel can sit a step further off than a single pane does.
const int TOLERANCE = 2;
const float EYE_DISTANCE = 8.0f;

struct Probe
{
	String name;
	frame::Vec3 world; // where in the scene the pixel is read
	int[3] expected;
}

// The two panes' overlap, each pane alone (one encode of a half), and a pixel inside each triangle.
// c3fmt off
const Probe[*] PROBES = {
	{ "the overlap of the two panes", { 0.0f, 0.0f, 0.0f }, { 188, 0, 137 } },
	{ "the red pane alone", { 1.0f, 0.0f, 0.0f }, { 188, 0, 0 } },
	{ "the blue pane alone", { -1.0f, 0.0f, 0.0f }, { 0, 0, 188 } },
	{ "the opaque linear midtone", { 3.5f, 0.0f, 0.0f }, { 188, 0, 0 } },
	{ "the plain triangle", { -1.2f, -2.2f, 0.0f }, { 0, 255, 0 } },
	{ "the mirrored triangle", { 1.2f, -2.2f, 0.0f }, { 0, 255, 0 } },
};
// c3fmt on

fn int main(String[] args)
{
	if (args.len > 1)
	{
		io::eprintfn("usage: render-check");
		return 2;
	}
	context::Context context;
	defer context.close();
	if (catch err = context.open("render-check", WINDOW_WIDTH, WINDOW_HEIGHT, { }))
	{
		io::eprintfn("the window could not start: %s", err);
		return 1;
	}
	renderer::Renderer renderer;
	if (catch err = renderer.init())
	{
		io::eprintfn("the renderer could not start: %s", err);
		return 1;
	}
	int width, height;
	if (!sdl3::getWindowSizeInPixels(context.window, &width, &height))
	{
		io::eprintfn("SDL_GetWindowSizeInPixels failed: %s", (ZString)sdl3::getError());
		return 1;
	}

	mesh::Mesh quad = mesh::unit_quad();
	mesh::Mesh triangle = mesh::right_triangle();
	usz quad_id = renderer.upload(&quad);
	usz triangle_id = renderer.upload(&triangle);
	pose::Transform none = pose::IDENTITY;
	pose::Transform near = none;
	near.position = { 0.5f, 0.0f, 0.0f };
	pose::Transform far = none;
	far.position = { -0.5f, 0.0f, -1.0f };
	pose::Transform plain_corner = none;
	plain_corner.position = { -1.5f, -2.5f, 0.0f };
	pose::Transform mirrored_corner = none;
	mirrored_corner.position = { 1.5f, -2.5f, 0.0f };
	frame::Vec3 pane = { 2.0f, 2.0f, 1.0f };
	// The near pane is listed first: the order drawn is the renderer's to find.
	pose::Transform midtone_at = none;
	midtone_at.position = { 3.5f, 0.0f, 0.0f };
	scene::Draw[5] draws = { // An opaque linear half: every other colour here is 0 or 1 in each channel, which the sRGB transfer leaves where it
	// is, so only this one shows whether the frame is encoded once, at all, or twice.
		{ .mesh = quad_id, .placement = transform::plain(midtone_at, { 1.5f, 1.5f, 1.0f }), .colour = { 0.5f, 0.0f, 0.0f, 1.0f } },
		{ .mesh = quad_id, .placement = transform::plain(near, pane), .colour = { 1.0f, 0.0f, 0.0f, 0.5f }, .blend = true },
		{ .mesh = quad_id, .placement = transform::plain(far, pane), .colour = { 0.0f, 0.0f, 1.0f, 0.5f }, .blend = true },
		{ .mesh = triangle_id, .placement = transform::plain(plain_corner, { 1.0f, 1.0f, 1.0f }), .colour = { 0.0f, 1.0f, 0.0f, 1.0f } },
		{ .mesh = triangle_id, .placement = { .pose = mirrored_corner, .scale = { 1.0f, 1.0f, 1.0f }, .mirror = true }, .colour = { 0.0f, 1.0f, 0.0f, 1.0f } },
	};

	camera::Camera camera = { .tuning = { .fov_degrees = 45.0f, .near = 0.1f, .far = 100.0f }, .eye = { 0.0f, 0.0f, EYE_DISTANCE } };
	// Unlit: the colours are what the frame must show, so the ambient light is all there is.
	look::Look look = { .light = { .toward = frame::FORWARD, .ambient = 1.0f, .specular_power = 1.0f } };
	renderer.draw(&camera, &look, &draws, width, height);

	bool passed = true;
	@pool()
	{
		char[] pixels = renderer::read_frame(width, height);
		Matrix4f view_projection = camera.view_projection((float)width / (float)height);
		foreach (probe : PROBES)
		{
			int[3] seen = pixel(pixels, width, height, view_projection, probe.world);
			bool matches = true;
			foreach (channel, want : probe.expected) matches &= math::abs(seen[channel] - want) <= TOLERANCE;
			io::printfn(
				"%s: (%d, %d, %d), wanted (%d, %d, %d) within %d: %s",
				probe.name,
				seen[0],
				seen[1],
				seen[2],
				probe.expected[0],
				probe.expected[1],
				probe.expected[2],
				TOLERANCE,
				matches ? "pass" : "FAIL"
			);
			passed &= matches;
		}
	};
	if (!passed) io::eprintfn("render-check: the frame is not what the render contract gives");
	return passed ? 0 : 1;
}

// The RGB of the pixel a world point projects to, from the frame's RGBA bytes (top row first).
fn int[3] pixel(char[] pixels, int width, int height, Matrix4f view_projection, frame::Vec3 world)
{
	float[<4>] clip = view_projection * (float[<4>]) { world.x, world.y, world.z, 1.0f };
	int x = (int)((clip.x / clip.w * 0.5f + 0.5f) * (float)width);
	int y = (int)((1.0f - (clip.y / clip.w * 0.5f + 0.5f)) * (float)height);
	usz at = ((usz)y * (usz)width + (usz)x) * renderer::BYTES_PER_PIXEL;
	return { pixels[at], pixels[at + 1], pixels[at + 2] };
}
