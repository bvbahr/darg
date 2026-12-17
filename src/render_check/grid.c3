// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The grid's render checks: the ground's lines are box-filtered analytically (D-QA3UJYZJ32ROJGN7), so they must show far off as
// their cells' mean and not as moire, match the share of each pixel they cover, pixel by pixel, on the ground, on slopes
// and on a wall lying in a grid plane, and show two distinct line directions on the floor from a fixed pose. The first two are Goose's checks
// (its src/render_check.goose) with Goose's figures; the third is what the smoke test cannot prove, as the demo's bearing
// turns on the wall clock. Each draws gridded black lines over a grey of 0.5, under all-ambient light, so a pixel's linear
// light is the grey times the share the lines leave.
module darg::render_check::grid;

import darg::gl::renderer;
import darg::render_check::readback;
import darg::sim::frame;
import darg::sim::pose;
import darg::view::colour;
import darg::view::course_drawing;
import darg::view::look;
import darg::view::mesh;
import darg::view::scene;
import darg::view::transform;
import std::io;
import std::math;

const float GROUND = 0.5f;
const float SPACING = 1.0f;

// Ground filling the screen, far beyond its top, from high above, whose cells come out between under one and about six pixels
// across from the top of the screen to its bottom: the distances where a grid drawn unfiltered beats into moire. Lines w of a
// cell wide cover 2w - w^2 of it, so the ground's mean is its grey times 1 less that. A square of BEAT_BLOCK pixels spans
// several cells, so a filtered grid gives each square about that mean, and moire shows as squares that stray from it: by over
// a quarter of it with lines sampled a pixel wide, against a fifth of a percent filtered.
const float FAR_LINE_WIDTH = 0.05f;
const float FAR_GROUND_HALF = 2000.0f;
const frame::Vec3 FAR_EYE = { 0.0f, 60.0f, 0.0f };
const frame::Vec3 FAR_AIM = { 40.0f, 0.0f, 104.0f };
const float FAR_FOV = 45.0f;
const float FAR_NEAR = 1.0f;
const float FAR_FAR = 5000.0f;
const int BEAT_BLOCK = 16;
// Of the cells' mean: how far the frame's mean may be from it, and how far the squares' standard deviation.
const double MEAN_TOLERANCE = 0.01;
const double BEAT_TOLERANCE = 0.01;

// The points a pixel's footprint is counted at, and how far, in the full linear range, a pixel may stray from the lines' share
// counted so: an 8-bit sRGB step is about 0.006 at the ground's brightness, so rounding to it is off by half that, and the
// count is off by under 1 / FLAT_SAMPLES.
const int FLAT_SAMPLES = 4096;
const double FLAT_TOLERANCE = 0.006;
// A surface seen square on reaches this far beyond the screen on every side, in screens, and sits at this clip depth.
const float FLAT_REACH = 5.0f;
const float FLAT_FAR = 100.0f;

// The ground seen from above, its top left corner off the lines in both axes; the wall faces -z in a grid plane, z on a whole
// metre.
const frame::Vec3 ABOVE_RIGHT = { 1.0f, 0.0f, 0.0f };
const frame::Vec3 ABOVE_DOWN = { 0.0f, 0.0f, 1.0f };
const frame::Vec3 ABOVE_CORNER = { 0.37f, 0.0f, 0.61f };
const frame::Vec3 WALL_RIGHT = { -1.0f, 0.0f, 0.0f };
const frame::Vec3 WALL_DOWN = { 0.0f, -1.0f, 0.0f };
const frame::Vec3 WALL_CORNER = { 5.29f, 2.0f, 3.0f };

// A surface seen square on: `pixel` metres to a pixel, with lines `width` of a cell wide; `right` and `down` are the world's
// axes along the screen and `corner` the world point at its top left.
struct Flat
{
	String name;
	frame::Vec3 right;
	frame::Vec3 down;
	frame::Vec3 corner;
	float pixel;
	float width;
	// Degrees the surface is turned about `right` from facing the eye, so that its lines come out narrower along the axes
	// it slopes across: by the length of the axis's projection onto the surface.
	float tilt;
}

// c3fmt off
const Flat[*] FLATS = {
	{ "near lines are drawn sharp at their width", ABOVE_RIGHT, ABOVE_DOWN, ABOVE_CORNER, 0.02f, 0.1f, 0.0f },
	{ "lines under a pixel wide are drawn a pixel wide and fainter", ABOVE_RIGHT, ABOVE_DOWN, ABOVE_CORNER, 0.3f, 0.05f, 0.0f },
	{ "lines filling most of a cell take their neighbours' share", ABOVE_RIGHT, ABOVE_DOWN, ABOVE_CORNER, 0.45f, 0.6f, 0.0f },
	{ "lines easing to their mean take their neighbours' share", ABOVE_RIGHT, ABOVE_DOWN, ABOVE_CORNER, 0.7f, 0.05f, 0.0f },
	{ "a wall in a grid plane takes only the lines across it", WALL_RIGHT, WALL_DOWN, WALL_CORNER, 0.02f, 0.1f, 0.0f },
	{ "a slope of 30 degrees narrows the lines across it", ABOVE_RIGHT, ABOVE_DOWN, ABOVE_CORNER, 0.02f, 0.1f, 30.0f },
	{ "a slope of 75 degrees narrows the lines across it", ABOVE_RIGHT, ABOVE_DOWN, ABOVE_CORNER, 0.02f, 0.1f, 75.0f },
};
// c3fmt on

// The two line directions from a fixed pose, looking over the ground at an angle to both axes so that neither family runs
// along the screen's own. The lines are wide enough to measure at that distance. A family shows if the darkest pixel beside
// the lines' places is under FAMILY_DARKER of the same beside the places between them, and the two families' directions at
// the middle of the view are at least FAMILY_APART degrees apart.
const frame::Vec3 FAMILY_EYE = { 0.4f, 4.0f, 0.6f };
const frame::Vec3 FAMILY_AIM = { 3.0f, 0.0f, 9.0f };
const float FAMILY_LINE_WIDTH = 0.1f;
const float FAMILY_FOV = 45.0f;
const float FAMILY_NEAR = 0.1f;
const float FAMILY_FAR = 500.0f;
const float FAMILY_GROUND_HALF = 200.0f;
// The patch of ground the lines are read on, by x then z, at every step along each line that crosses it.
const frame::Vec3[2] AXES = { { 1.0f, 0.0f, 0.0f }, { 0.0f, 0.0f, 1.0f } };
const float[2] PATCH_FROM = { -1.0f, 2.0f };
const float[2] PATCH_TO = { 7.0f, 12.0f };
const float PATCH_STEP = 0.25f;
const double FAMILY_DARKER = 0.5;
const double FAMILY_APART = 30.0;
const int FAMILY_LEAST_SAMPLES = 20;

// Runs every grid check; false if any fails.
fn bool check(renderer::Renderer* renderer, int width, int height)
{
	bool passed = far_grid_shows_its_cells_mean(renderer, width, height);
	foreach (&flat : FLATS) passed &= flat_grid_matches(renderer, flat, width, height);
	passed &= floor_shows_two_line_directions(renderer, width, height);
	return passed;
}

// Unlit, black lines `line_width` of a cell wide: what a pixel shows is the grey times what the lines leave.
fn look::Look black_lines(
	float line_width
) => {
	.light = { .toward = frame::UP, .ambient = 1.0f, .specular_power = 1.0f },
	.grid = { .color = { 0.0f, 0.0f, 0.0f }, .spacing = SPACING, .line_width = line_width },
};

// Uploads the square with corner `origin`, whose sides are `along` and `across`, facing along x across.
fn usz upload_square(renderer::Renderer* renderer, frame::Vec3 origin, frame::Vec3 along, frame::Vec3 across)
{
	course_drawing::Triangles square;
	square.init();
	defer square.free();
	square.add(origin, origin + along, origin + across + along);
	square.add(origin, origin + across + along, origin + across);
	mesh::Mesh uploaded = square.mesh();
	return renderer.upload(&uploaded);
}

fn scene::Draw gridded_grey(
	usz mesh_id
) => {
	.mesh = mesh_id,
	.placement = transform::plain(pose::IDENTITY, { 1.0f, 1.0f, 1.0f }),
	.colour = colour::opaque({ GROUND, GROUND, GROUND }),
	.gridded = true,
};

fn bool far_grid_shows_its_cells_mean(renderer::Renderer* renderer, int width, int height)
{
	float h = FAR_GROUND_HALF;
	scene::Draw[1] draws = { gridded_grey(upload_square(renderer, { -h, 0.0f, -h }, { 0.0f, 0.0f, 2.0f * h }, { 2.0f * h, 0.0f, 0.0f })) };
	look::Look look = black_lines(FAR_LINE_WIDTH);
	look::FreeCameraTuning lens = { .fov_degrees = FAR_FOV, .near = FAR_NEAR, .far = FAR_FAR };
	Matrix4f view_projection = readback::looking(&lens, FAR_EYE, FAR_AIM, width, height);
	renderer.draw_from(view_projection, FAR_EYE, FAR_FAR, &look, &draws, width, height);

	double w = FAR_LINE_WIDTH;
	double expected = GROUND * (1.0 - (2.0 * w - w * w));
	double mean, spread;
	@pool()
	{
		readback::Pixels pixels = readback::read(width, height);
		int columns = width / BEAT_BLOCK;
		int rows = height / BEAT_BLOCK;
		double[] means = mem::talloc_array(double, (usz)(columns * rows));
		for (int row = 0; row < rows; row++)
		{
			for (int column = 0; column < columns; column++)
			{
				double sum;
				for (int y = 0; y < BEAT_BLOCK; y++)
				{
					for (int x = 0; x < BEAT_BLOCK; x++) sum += pixels.light(column * BEAT_BLOCK + x, row * BEAT_BLOCK + y, 1);
				}
				means[(usz)(row * columns + column)] = sum / (double)(BEAT_BLOCK * BEAT_BLOCK);
			}
		}
		foreach (m : means) mean += m;
		mean /= (double)means.len;
		foreach (m : means) spread += (m - mean) * (m - mean);
		spread = math::sqrt(spread / (double)means.len);
	};
	double off = math::abs(mean - expected) / expected;
	double beat = spread / expected;
	bool holds = off <= MEAN_TOLERANCE && beat <= BEAT_TOLERANCE;
	io::printfn(
		"grid moire: far gridded ground averages %.4f against its cells' %.4f (off by %.4f), its squares straying by %.4f of it, within %g and %g: %s",
		mean,
		expected,
		off,
		beat,
		MEAN_TOLERANCE,
		BEAT_TOLERANCE,
		holds ? "pass" : "FAIL"
	);
	return holds;
}

// World to clip space for a surface seen square on: `corner` at the screen's top left, `right` and `down` along it at
// `pixel` metres a pixel, and every point at the middle depth.
fn Matrix4f square_on(frame::Vec3 right, frame::Vec3 down, frame::Vec3 corner, float pixel, int width, int height)
{
	float sx = 2.0f / (pixel * (float)width);
	float sy = 2.0f / (pixel * (float)height);
	return {
		.m = {
			[0] = right.x * sx,
			[1] = -down.x * sy,
			[4] = right.y * sx,
			[5] = -down.y * sy,
			[8] = right.z * sx,
			[9] = -down.z * sy,
			[12] = -1.0f - corner.dot(right) * sx,
			[13] = 1.0f + corner.dot(down) * sy,
			[14] = 0.5f,
			[15] = 1.0f,
		}
	};
}

// A gridded surface seen square on, without perspective, `flat.pixel` metres a pixel, so each pixel's footprint is known and
// the shader's filtered grid can be held pixel by pixel against the share of the pixel the lines cover, counted at
// FLAT_SAMPLES points across it. The surface faces the eye and lies in a plane of the axis neither runs along, if it is a
// grid axis: that axis's lines then cross no part of it.
fn bool flat_grid_matches(renderer::Renderer* renderer, Flat* flat, int width, int height)
{
	// Beyond the screen's edges on every side, so the surface covers it whole.
	frame::Vec3 toward_eye = flat.down.cross(flat.right);
	// Down the screen the surface also moves toward the eye, so it is turned about `right` by `flat.tilt`.
	frame::Vec3 down = flat.down + toward_eye * math::tan(math::deg_to_rad(flat.tilt));
	frame::Vec3 across = flat.right * (flat.pixel * (float)width * FLAT_REACH);
	frame::Vec3 along = down * (flat.pixel * (float)height * FLAT_REACH);
	frame::Vec3 origin = flat.corner - (across + along) * (1.0f / FLAT_REACH);
	// What the shader reads a line's width through: the length of each axis's projection onto the surface, which is the
	// length of the other two components of the unit normal.
	frame::Vec3 turned = flat.right.cross(down);
	frame::Vec3 normal = turned / turned.length();
	double slope_x = math::hypot((double)normal.y, (double)normal.z);
	double slope_z = math::hypot((double)normal.x, (double)normal.y);
	scene::Draw[1] draws = { gridded_grey(upload_square(renderer, origin, along, across)) };
	look::Look look = black_lines(flat.width);
	renderer.draw_from(square_on(flat.right, flat.down, flat.corner, flat.pixel, width, height), flat.corner + toward_eye, FLAT_FAR, &look, &draws, width, height);

	double worst, lightest;
	double darkest = 1.0;
	@pool()
	{
		readback::Pixels pixels = readback::read(width, height);
		double[] x_columns = axis_covers(flat.corner.x, flat.right.x * flat.pixel, width, flat.width * slope_x);
		double[] x_rows = axis_covers(flat.corner.x, down.x * flat.pixel, height, flat.width * slope_x);
		double[] z_columns = axis_covers(flat.corner.z, flat.right.z * flat.pixel, width, flat.width * slope_z);
		double[] z_rows = axis_covers(flat.corner.z, down.z * flat.pixel, height, flat.width * slope_z);
		for (int y = 0; y < height; y++)
		{
			for (int x = 0; x < width; x++)
			{
				double cx = x_columns[x] + x_rows[y];
				double cz = z_columns[x] + z_rows[y];
				double expected = GROUND * (1.0 - (cx + cz - cx * cz));
				double seen = pixels.light(x, y, 1);
				worst = math::max(worst, math::abs(seen - expected));
				darkest = math::min(darkest, seen);
				lightest = math::max(lightest, seen);
			}
		}
	};
	bool holds = worst <= FLAT_TOLERANCE;
	io::printfn("grid share: %s: within %.4f of the lines' share of each pixel, from %.3f to %.3f, at most %g: %s", flat.name, worst, darkest, lightest, FLAT_TOLERANCE, holds ? "pass" : "FAIL");
	return holds;
}

// The lines' share of each of `count` pixels along a screen edge, whose centres lie at `start` plus `step` times the pixel's
// index and a half along one grid axis, in cells of a metre. A `step` of 0 means the axis does not change along that edge,
// and its share is left to the other edge's. In the temporary allocator.
fn double[] axis_covers(float start, float step, int count, double width)
{
	double[] covers = mem::talloc_array(double, (usz)count);
	for (int i = 0; i < count; i++)
	{
		covers[i] = step == 0.0f ? 0.0 : counted_cover((double)start + (double)step * ((double)i + 0.5), math::abs((double)step), width);
	}
	return covers;
}

// The share of a footprint `footprint` cells wide around `u` that the lines cover, by counting points, as the shader means
// it: lines under a footprint wide drawn a footprint wide and as much fainter, and the share easing to the lines' own as the
// footprint grows from half a cell to a whole.
fn double counted_cover(double u, double footprint, double width)
{
	double drawn = math::min(math::max(width, footprint), 1.0);
	int inside;
	for (int k = 0; k < FLAT_SAMPLES; k++)
	{
		double t = u + footprint * (((double)k + 0.5) / (double)FLAT_SAMPLES - 0.5);
		if (math::abs(t - math::floor(t + 0.5)) < drawn * 0.5) inside++;
	}
	double sampled = (double)inside / (double)FLAT_SAMPLES * width / drawn;
	double fade = math::clamp(2.0 * footprint - 1.0, 0.0, 1.0);
	return sampled + (width - sampled) * fade;
}

// The ground from a fixed pose: the lines of constant x and the lines of constant z must each be darker in the frame than the
// places between them, and run in directions on screen at least FAMILY_APART apart. A floor of rays from one point, or of
// parallel stripes, has one family only.
fn bool floor_shows_two_line_directions(renderer::Renderer* renderer, int width, int height)
{
	float h = FAMILY_GROUND_HALF;
	scene::Draw[1] draws = { gridded_grey(upload_square(renderer, { -h, 0.0f, -h }, { 0.0f, 0.0f, 2.0f * h }, { 2.0f * h, 0.0f, 0.0f })) };
	look::Look look = black_lines(FAMILY_LINE_WIDTH);
	look::FreeCameraTuning lens = { .fov_degrees = FAMILY_FOV, .near = FAMILY_NEAR, .far = FAMILY_FAR };
	Matrix4f view_projection = readback::looking(&lens, FAMILY_EYE, FAMILY_AIM, width, height);
	renderer.draw_from(view_projection, FAMILY_EYE, FAMILY_FAR, &look, &draws, width, height);

	// A family is named for the axis its lines are constant in: the lines of constant x run along z, those of constant z along x.
	double[2] ratios;
	double[2] samples;
	@pool()
	{
		readback::Pixels pixels = readback::read(width, height);
		for (usz family = 0; family < 2; family++)
		{
			frame::Vec3 across = AXES[family];
			frame::Vec3 along = AXES[1 - family];
			double on, off;
			int counted;
			for (int line = (int)math::ceil(PATCH_FROM[family]); line <= (int)math::floor(PATCH_TO[family]); line++)
			{
				for (float at = PATCH_FROM[1 - family]; at <= PATCH_TO[1 - family]; at += PATCH_STEP)
				{
					readback::Projected on_line = readback::project(view_projection, across * (float)line + along * at, width, height);
					readback::Projected between = readback::project(view_projection, across * ((float)line + 0.5f * SPACING) + along * at, width, height);
					if (!on_line.on_screen || !between.on_screen) continue;
					on += darkest_near(&pixels, on_line);
					off += darkest_near(&pixels, between);
					counted++;
				}
			}
			samples[family] = (double)counted;
			ratios[family] = counted > 0 ? on / off : 1.0;
		}
	};
	// Where the lines run on screen at the middle of the view: from the aim, a metre along each family.
	double[2] angles;
	readback::Projected centre = readback::project(view_projection, FAMILY_AIM, width, height);
	for (usz family = 0; family < 2; family++)
	{
		readback::Projected ahead = readback::project(view_projection, FAMILY_AIM + AXES[1 - family], width, height);
		angles[family] = math::atan2((double)(ahead.y - centre.y), (double)(ahead.x - centre.x));
	}
	// A line has no heading: two directions are as far apart as the smaller of their angle and its supplement.
	double apart = math::abs(angles[0] - angles[1]) * 180.0 / math::PI;
	if (apart > 180.0) apart = 360.0 - apart;
	if (apart > 90.0) apart = 180.0 - apart;
	bool holds = apart >= FAMILY_APART;
	String[2] names = { "x", "z" };
	for (usz family = 0; family < 2; family++)
	{
		bool shows = samples[family] >= (double)FAMILY_LEAST_SAMPLES && ratios[family] <= FAMILY_DARKER;
		io::printfn(
			"grid families: the lines of constant %s: %g places read, darkest beside them %.3f of that between them, at most %g: %s",
			names[family],
			samples[family],
			ratios[family],
			FAMILY_DARKER,
			shows ? "pass" : "FAIL"
		);
		holds &= shows;
	}
	io::printfn("grid families: the two directions run %.1f degrees apart on screen at the aim, at least %g: %s", apart, FAMILY_APART, apart >= FAMILY_APART ? "pass" : "FAIL");
	return holds;
}

// The darkest linear light in the pixel at `at` and the eight around it, so that a line a pixel or two wide is found though its
// place rounds to a neighbour.
fn double darkest_near(readback::Pixels* pixels, readback::Projected at)
{
	double darkest = 1.0;
	for (int y = math::max(at.y - 1, 0); y <= math::min(at.y + 1, pixels.height - 1); y++)
	{
		for (int x = math::max(at.x - 1, 0); x <= math::min(at.x + 1, pixels.width - 1); x++) darkest = math::min(darkest, (double)pixels.light(x, y, 1));
	}
	return darkest;
}
