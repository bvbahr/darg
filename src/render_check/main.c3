// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The render check: draws what the render contract and the course's drawing promise, reads each frame back, and says whether
// it holds what is promised: see-through panes blend in linear light, a marker shows over the ground it sits 5 mm above (depth),
// the grid shows no moire far off and matches its lines' share pixel by pixel, and the floor shows two line directions from a
// fixed pose. A window and a GL context are needed, so it is a program of its own and not a test; it runs under Mesa's
// software driver in CI and natively on a GPU, where the owner reads its start line and its result. It publishes no frame
// (D-P4AFTHHRZTOZCRY4): only bytes and a verdict reach the console.
//
// The panes are red over blue over black, each half opaque and in linear light. Blended in linear light and encoded once
// the overlap reads sRGB (188, 0, 137); blended in sRGB it would read (127, 0, 64), encoded twice or not at all it would
// read neither. The panes are listed nearest first, so the draw order has to put them right.
module darg::render_check::main;

import darg::app::files;
import darg::gl::context;
import darg::gl::renderer;
import darg::render_check::depth;
import darg::render_check::grid;
import darg::render_check::overlay;
import darg::render_check::props;
import darg::render_check::readback;
import darg::render_check::shots;
import darg::render_check::upload;
import darg::render_check::world;
import darg::sim::content;
import darg::sim::course;
import darg::sim::frame;
import darg::sim::pose;
import darg::sim::sim;
import darg::sim::tuning;
import darg::view::camera;
import darg::view::look;
import darg::view::mesh;
import darg::view::scene;
import darg::view::transform;
import sdl3;
import std::io;
import std::math;

const int WINDOW_WIDTH = 640;
const int WINDOW_HEIGHT = 360;
// The pictures for a person to look at are drawn larger than the checks' frames.
const int SHOT_WIDTH = 1280;
const int SHOT_HEIGHT = 720;
const String USAGE = "usage: render-check [--content DIR] [--shots DIR]";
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
	String content = "content";
	String shots_directory;
	for (usz i = 1; i < args.len; i++)
	{
		bool more = i + 1 < args.len;
		if (args[i] == "--content" && more)
		{
			content = args[++i];
		}
		else if (args[i] == "--shots" && more)
		{
			shots_directory = args[++i];
		}
		else
		{
			io::eprintfn(USAGE);
			return 2;
		}
	}
	bool taking_shots = shots_directory.len > 0;
	tuning::Tuning tuning;
	look::Look look;
	course::Course proving_ground;
	defer proving_ground.free();
	if (!files::load_content(content, "", &tuning, &look, &proving_ground)) return 1;
	files::Car car;
	content::Refusal refusal;
	if (!files::load_car(content, &tuning, mem, &car, &refusal))
	{
		io::eprintfn("%s", refusal.message());
		return 1;
	}
	defer car.free(mem);
	sim::CarSource source = car.source();

	context::Context context;
	defer context.close();
	if (catch err = context.open("render-check", taking_shots ? SHOT_WIDTH : WINDOW_WIDTH, taking_shots ? SHOT_HEIGHT : WINDOW_HEIGHT, { }))
	{
		io::eprintfn("the window could not start: %s", err);
		return 1;
	}
	renderer::Renderer renderer;
	defer renderer.free();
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

	world::World built;
	if (taking_shots)
	{
		if (!built.open(&renderer, &tuning, &proving_ground, &source)) return 1;
		defer built.close();
		return shots::take(&renderer, &built, &tuning, &look, &proving_ground, shots_directory, width, height) ? 0 : 1;
	}
	bool passed = panes(&renderer, width, height);
	passed &= depth::check(&renderer, &look.free_camera, proving_ground.manifest.camera.position, width, height);
	passed &= grid::check(&renderer, width, height);
	if (!built.open(&renderer, &tuning, &proving_ground, &source)) return 1;
	defer built.close();
	passed &= props::check(&renderer, &built, &tuning, &look, width, height);
	passed &= upload::check(&renderer, &proving_ground, &car, &built.simulation);
	passed &= overlay::check(&renderer, content, &built.simulation, &look, width, height);
	if (!passed) io::eprintfn("render-check: the frame is not what the render contract gives");
	return passed ? 0 : 1;
}

// Two overlapping half-opaque panes and two mirrored and plain triangles, probed at the pixels they should cover.
fn bool panes(renderer::Renderer* renderer, int width, int height)
{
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
		readback::Pixels pixels = readback::read(width, height);
		Matrix4f view_projection = camera.view_projection((float)width / (float)height);
		foreach (probe : PROBES)
		{
			readback::Projected at = readback::project(view_projection, probe.world, width, height);
			int[3] seen = at.on_screen ? pixels.at(at.x, at.y) : (int[3]) { -1, -1, -1 };
			bool matches = at.on_screen;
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
	return passed;
}
