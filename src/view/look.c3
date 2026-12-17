// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// How the world is shown (content/look.json): the camera, the light and the colours, read whole by one loader as
// tuning.c3 reads the tuning. None of it reaches the simulation. The course's own materials colour the ground, so the
// look holds none. The document's colours are picked on screen (sRGB) and are decoded to linear light
// once, here, so everything after the load holds and draws linear values (D-YWWE2DED6BWR7HIY).
module darg::view::look;

import darg::sim::content;
import darg::sim::frame;
import darg::view::colour;

struct CameraTuning
{
	float distance; // metres behind the subject, along the ground
	float min_distance; // metres along the ground the camera keeps from the subject, however it moves
	float max_distance; // metres along the ground it zooms out to
	float height; // metres above the subject, at the resting distance
	float fov_degrees; // vertical field of view
	float smoothing; // seconds for the camera to close most of the way to its place (a time constant)
	float near; // nearest and farthest drawn distances, metres
	float far;
	// How the viewer's devices turn it round the subject and zoom it.
	float degrees_per_pixel;
	float stick_degrees_per_second;
	float zoom_per_step; // the share of its distance one step of the wheel closes
	float stick_steps_per_second;
}

struct FreeCameraTuning
{
	float move_speed;
	float fast_multiplier;
	float speed_step;
	float speed_min;
	float speed_max;
	float look_degrees_per_pixel;
	float stick_look_degrees_per_second;
	float pitch_limit_degrees;
	float fov_degrees;
	float near;
	float far;
	frame::Vec3 start_offset;
}

struct Light
{
	frame::Vec3 toward; // the direction light comes from, at unit length
	float ambient; // the share of a surface's colour seen where no direct light falls
	frame::Vec3 sky;
	float sky_tint; // how far the ambient light leans from white to the sky's colour, 0 to 1
	float specular_power; // the shininess exponent: the larger, the tighter the highlight
	float specular_strength; // the share of the light a highlight adds, 0 to 1
}

// Lines drawn on a surface along the world's x and z axes, `line_width` wide on the surface.
struct Grid
{
	frame::Vec3 color;
	float spacing;
	float line_width;
}

// The overlay's panel, in window pixels (src/ui/panel.c3 draws it, src/view/overlay.c3 words it): the pixel height the font is
// baked at, the height of a row of text, the gap between the panel and the window's top left, the panel's width and how many
// characters of the font a line of the overlay may hold, the longest the overlay's text is wrapped to.
struct Overlay
{
	float font_pixels;
	float row_pixels;
	float margin_pixels;
	float width_pixels;
	int columns;
}

struct Look
{
	CameraTuning camera;
	FreeCameraTuning free_camera;
	Light light;
	Grid grid;
	Overlay overlay;
}

const String DOCUMENT = "look";
const String[] KEYS = { "camera", "free_camera", "light", "grid", "overlay" };
const String[] OVERLAY_KEYS = { "font_pixels", "row_pixels", "margin_pixels", "width_pixels", "columns" };
const String[] CAMERA_KEYS = {
	"distance", "min_distance", "max_distance", "height", "fov_degrees", "smoothing", "near", "far",
	"degrees_per_pixel", "stick_degrees_per_second", "zoom_per_step", "stick_steps_per_second"
};
const String[] FREE_CAMERA_KEYS = {
	"move_speed", "fast_multiplier", "speed_step", "speed_min", "speed_max", "look_degrees_per_pixel",
	"stick_look_degrees_per_second", "pitch_limit_degrees", "fov_degrees", "near", "far", "start_offset"
};
const String[] LIGHT_KEYS = { "toward", "ambient", "sky", "sky_tint", "specular_power", "specular_strength" };
const String[] GRID_KEYS = { "color", "spacing", "line_width" };

// Validates `text` as the look document into `look`. False, with the reason in `refusal`, if any key is unknown,
// missing, given twice or out of range.
fn bool load(String text, Look* look, content::Refusal* refusal)
{
	content::Reader reader = { .document = DOCUMENT, .refusal = refusal };
	refusal.len = 0;
	@pool()
	{
		if (catch parse(&reader, text, look)) return false;
	};
	return true;
}

fn void? parse(content::Reader* reader, String text, Look* look)
{
	content::Node* root = reader.parse(text)!;
	reader.require_object(root)!;
	reader.only_keys(root, "", KEYS)!;
	parse_camera(reader, reader.object(root, "", "camera")!, &look.camera)!;
	parse_free_camera(reader, reader.object(root, "", "free_camera")!, &look.free_camera)!;

	content::Node* light = reader.object(root, "", "light")!;
	reader.only_keys(light, "light.", LIGHT_KEYS)!;
	look.light.toward = reader.direction(light, "light.", "toward")!;
	look.light.ambient = reader.fraction(light, "light.", "ambient")!;
	look.light.sky = colour::vec3_to_linear(reader.color(light, "light.", "sky")!);
	look.light.sky_tint = reader.share(light, "light.", "sky_tint")!;
	look.light.specular_power = reader.positive(light, "light.", "specular_power")!;
	look.light.specular_strength = reader.share(light, "light.", "specular_strength")!;

	content::Node* grid = reader.object(root, "", "grid")!;
	reader.only_keys(grid, "grid.", GRID_KEYS)!;
	look.grid.color = colour::vec3_to_linear(reader.color(grid, "grid.", "color")!);
	look.grid.spacing = reader.positive(grid, "grid.", "spacing")!;
	look.grid.line_width = reader.positive(grid, "grid.", "line_width")!;
	// Lines as wide as the spacing would cover every surface whole.
	if (look.grid.line_width >= look.grid.spacing) return reader.refuse("grid.line_width must be under grid.spacing")~;

	parse_overlay(reader, reader.object(root, "", "overlay")!, &look.overlay)!;
}

// The fewest columns a look may give: the longest line of the overlay's own words with the shipped figures and the command at
// its extremes (`src/tests/overlay_tests.c3` holds it). A figure that grows past what is shown, a speed in the thousands or a
// steering torque of many digits, makes its line wrap at its spaces, so that no figure is ever cut.
const int OVERLAY_LEAST_COLUMNS = 45;
// The widest a margin, a width or a row may be, in pixels: wider than any screen, and well inside the 16 bits Nuklear holds a
// window's size in.
const float OVERLAY_MOST_PIXELS = 8192.0f;
const int OVERLAY_MOST_COLUMNS = 120;
// The widest a character of the overlay's font is, as a share of the font's size (Proggy Clean at 13 pixels advances 7, or
// 0.54 of it; `src/tests/panel_tests.c3` holds the font against this), and what a panel takes of its width besides its text:
// two borders of 2 pixels and two paddings of 4. A look whose width cannot hold its columns of that font is refused.
const float OVERLAY_ADVANCE_PER_PIXEL = 0.54f;
const float OVERLAY_CHROME_PIXELS = 12.0f;

fn void? overlay_within_a_screen(content::Reader* reader, String key, float pixels)
{
	if (pixels > OVERLAY_MOST_PIXELS) return reader.refuse("overlay.%s is %g, past the %g pixels a screen is wide", key, pixels, OVERLAY_MOST_PIXELS)~;
}

fn void? parse_overlay(content::Reader* reader, content::Node* node, Overlay* overlay)
{
	String scope = "overlay.";
	reader.only_keys(node, scope, OVERLAY_KEYS)!;
	overlay.font_pixels = reader.between(node, scope, "font_pixels", 6.0, 64.0)!;
	overlay.row_pixels = reader.positive(node, scope, "row_pixels")!;
	overlay.margin_pixels = reader.non_negative(node, scope, "margin_pixels")!;
	overlay.width_pixels = reader.positive(node, scope, "width_pixels")!;
	// Nuklear holds a window's size in 16 bits, and no screen is wider than this: past it the panel is not one that could be seen.
	overlay_within_a_screen(reader, "row_pixels", overlay.row_pixels)!;
	overlay_within_a_screen(reader, "margin_pixels", overlay.margin_pixels)!;
	overlay_within_a_screen(reader, "width_pixels", overlay.width_pixels)!;
	overlay.columns = (int)reader.whole(node, scope, "columns", OVERLAY_LEAST_COLUMNS, OVERLAY_MOST_COLUMNS)!;
	float needed = (float)overlay.columns * overlay.font_pixels * OVERLAY_ADVANCE_PER_PIXEL + OVERLAY_CHROME_PIXELS;
	if (overlay.width_pixels < needed) return reader.refuse(
		"overlay.width_pixels is %g, short of the %g that overlay.columns %d of a %g pixel font take",
		overlay.width_pixels,
		needed,
		overlay.columns,
		overlay.font_pixels
	)~;
	// A row shorter than its text would draw the text over the row above.
	if (overlay.row_pixels < overlay.font_pixels) return reader.refuse("overlay.row_pixels must not be short of overlay.font_pixels")~;
}

fn void? parse_camera(content::Reader* reader, content::Node* node, CameraTuning* camera)
{
	String scope = "camera.";
	reader.only_keys(node, scope, CAMERA_KEYS)!;
	camera.distance = reader.positive(node, scope, "distance")!;
	camera.min_distance = reader.positive(node, scope, "min_distance")!;
	camera.max_distance = reader.positive(node, scope, "max_distance")!;
	camera.height = reader.number(node, scope, "height")!;
	camera.fov_degrees = reader.between(node, scope, "fov_degrees", 0.0f, 180.0f)!;
	camera.smoothing = reader.positive(node, scope, "smoothing")!;
	camera.near = reader.positive(node, scope, "near")!;
	camera.far = reader.positive(node, scope, "far")!;
	camera.degrees_per_pixel = reader.positive(node, scope, "degrees_per_pixel")!;
	camera.stick_degrees_per_second = reader.positive(node, scope, "stick_degrees_per_second")!;
	camera.zoom_per_step = reader.between(node, scope, "zoom_per_step", 0.0f, 1.0f)!;
	camera.stick_steps_per_second = reader.positive(node, scope, "stick_steps_per_second")!;
	if (camera.min_distance > camera.distance) return reader.refuse("camera.min_distance must not be beyond camera.distance")~;
	if (camera.distance > camera.max_distance) return reader.refuse("camera.max_distance must not be short of camera.distance")~;
	if (camera.far <= camera.near) return reader.refuse("camera.far must be beyond camera.near")~;
}

fn void? parse_free_camera(content::Reader* reader, content::Node* node, FreeCameraTuning* free)
{
	String scope = "free_camera.";
	reader.only_keys(node, scope, FREE_CAMERA_KEYS)!;
	free.move_speed = reader.positive(node, scope, "move_speed")!;
	free.fast_multiplier = reader.positive(node, scope, "fast_multiplier")!;
	free.speed_step = reader.positive(node, scope, "speed_step")!;
	free.speed_min = reader.positive(node, scope, "speed_min")!;
	free.speed_max = reader.positive(node, scope, "speed_max")!;
	free.look_degrees_per_pixel = reader.positive(node, scope, "look_degrees_per_pixel")!;
	free.stick_look_degrees_per_second = reader.positive(node, scope, "stick_look_degrees_per_second")!;
	free.pitch_limit_degrees = reader.between(node, scope, "pitch_limit_degrees", 0.0f, 90.0f)!;
	free.fov_degrees = reader.between(node, scope, "fov_degrees", 0.0f, 180.0f)!;
	free.near = reader.positive(node, scope, "near")!;
	free.far = reader.positive(node, scope, "far")!;
	free.start_offset = reader.vector(node, scope, "start_offset")!;
	if (free.speed_max < free.speed_min) return reader.refuse("free_camera.speed_max must not be short of free_camera.speed_min")~;
	if (free.far <= free.near) return reader.refuse("free_camera.far must be beyond free_camera.near")~;
}
