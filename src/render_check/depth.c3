// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The depth check: a marker whose top sits 5 mm above the ground it marks (the course's own figure, content/course) must show
// over that ground wherever the free camera can see it, from near to the far plane. A 24-bit depth buffer under a perspective
// projection cannot keep the two apart at the course's distances (about 5 cm of depth at the home pose), so they z-fight and
// the ground shows through the marker in patches; the renderer writes a logarithmic depth instead.
module darg::render_check::depth;

import darg::gl::renderer;
import darg::render_check::readback;
import darg::sim::frame;
import darg::sim::pose;
import darg::view::colour;
import darg::view::look;
import darg::view::mesh;
import darg::view::scene;
import darg::view::transform;
import std::io;
import std::math;

// How far above its ground the marker's top is, and the marker's size: wide enough to cover a few pixels from the farthest
// place checked.
const float MARKER_RISE = 0.005f;
const float MARKER_SIZE = 40.0f;
const float GROUND_SIZE = 4000.0f;
const float GROUND_THICKNESS = 1.0f;
// The marker is read at this many points a side, across the middle four fifths of its top.
const int SAMPLES = 9;
const float SAMPLED_SHARE = 0.8f;
// The share of those points that must show the marker; z-fighting shows the ground in about half of them.
const float LEAST_SHOWN = 0.98f;
// Where the camera looks from, as multiples of the home pose's distance from the marker: near, at home, and past it towards the
// far plane, which the shipped look sets beyond the last.
const float[*] DISTANCES = { 0.1f, 1.0f, 2.0f, 2.4f };
const frame::Vec3 GROUND = { 0.5f, 0.5f, 0.5f };
const frame::Vec3 MARKER = { 1.0f, 0.0f, 0.0f };

// Draws the marker over its ground from `home` scaled by each of DISTANCES, as the free camera `lens` sees them, and says
// whether it shows over the ground at each. False if any does not.
fn bool check(renderer::Renderer* renderer, look::FreeCameraTuning* lens, frame::Vec3 home, int width, int height)
{
	mesh::Mesh cube = mesh::unit_cube();
	usz cube_id = renderer.upload(&cube);
	pose::Transform ground_at = pose::IDENTITY;
	ground_at.position = { 0.0f, -GROUND_THICKNESS * 0.5f, 0.0f };
	scene::Draw ground = { .mesh = cube_id, .placement = transform::plain(ground_at, { GROUND_SIZE, GROUND_THICKNESS, GROUND_SIZE }), .colour = colour::opaque(GROUND) };
	// Centred on the ground's top, as thin as twice the rise: its top is the rise above it.
	scene::Draw marker = { .mesh = cube_id, .placement = transform::plain(pose::IDENTITY, { MARKER_SIZE, 2.0f * MARKER_RISE, MARKER_SIZE }), .colour = colour::opaque(MARKER) };
	// The opaque draws go in either order: the marker drawn after its ground would show over it with no depth test at all, so
	// it must also show when drawn first, which only the depth test gives it.
	scene::Draw[2][2] orders = { { ground, marker }, { marker, ground } };
	String[2] order_names = { "after", "before" };
	// Unlit: the colours are what the frame must show.
	look::Look unlit = { .light = { .toward = frame::UP, .ambient = 1.0f, .specular_power = 1.0f } };
	bool passed = true;
	foreach (order, &draws : orders) foreach (distance : DISTANCES)
	{
		frame::Vec3 eye = home * distance;
		Matrix4f view_projection = readback::looking(lens, eye, { 0.0f, 0.0f, 0.0f }, width, height);
		renderer.draw_from(view_projection, eye, lens.far, &unlit, draws, width, height);
		int shown, sampled;
		@pool()
		{
			readback::Pixels pixels = readback::read(width, height);
			for (int i = 0; i < SAMPLES; i++)
			{
				for (int j = 0; j < SAMPLES; j++)
				{
					float across = ((float)i / (float)(SAMPLES - 1) - 0.5f) * SAMPLED_SHARE * MARKER_SIZE;
					float along = ((float)j / (float)(SAMPLES - 1) - 0.5f) * SAMPLED_SHARE * MARKER_SIZE;
					readback::Projected at = readback::project(view_projection, { across, MARKER_RISE, along }, width, height);
					if (!at.on_screen) continue;
					sampled++;
					int[3] seen = pixels.at(at.x, at.y);
					if (seen[0] > 200 && seen[1] < 60 && seen[2] < 60) shown++;
				}
			}
		};
		int wanted = (int)math::ceil(LEAST_SHOWN * (float)(SAMPLES * SAMPLES));
		bool holds = sampled == SAMPLES * SAMPLES && shown >= wanted;
		io::printfn(
			"depth: a marker %g mm above its ground, drawn %s it, seen from %d m, shows over it at %d of %d points, at least %d wanted: %s",
			MARKER_RISE * 1000.0f,
			order_names[order],
			(int)(home.length() * distance),
			shown,
			sampled,
			wanted,
			holds ? "pass" : "FAIL"
		);
		passed &= holds;
	}
	return passed;
}
