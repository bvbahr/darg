// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// How the world is shown (content/look.json): the camera, the light and the colours, read whole by one loader as
// tuning.c3 reads the tuning. None of it reaches the simulation. The free camera's section is typed by shape and range
// although nothing draws with it yet. The document's colours are picked on screen (sRGB) and are decoded to linear light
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

// The ground plane y = 0, a square `size` metres on a side centred on the origin.
struct Ground
{
	frame::Vec3 color;
	float size;
}

// What the stand-in body looks like; its size is the tuning's `stand_in.half_extent`.
struct StandInLook
{
	frame::Vec3 color;
}

struct Look
{
	CameraTuning camera;
	FreeCameraTuning free_camera;
	Light light;
	Grid grid;
	Ground ground;
	StandInLook stand_in;
}

const String DOCUMENT = "look";
const String[] KEYS = { "camera", "free_camera", "light", "grid", "ground", "stand_in" };
const String[] GROUND_KEYS = { "color", "size" };
const String[] STAND_IN_KEYS = { "color" };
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

	content::Node* ground = reader.object(root, "", "ground")!;
	reader.only_keys(ground, "ground.", GROUND_KEYS)!;
	look.ground.color = colour::vec3_to_linear(reader.color(ground, "ground.", "color")!);
	look.ground.size = reader.positive(ground, "ground.", "size")!;

	content::Node* stand_in = reader.object(root, "", "stand_in")!;
	reader.only_keys(stand_in, "stand_in.", STAND_IN_KEYS)!;
	look.stand_in.color = colour::vec3_to_linear(reader.color(stand_in, "stand_in.", "color")!);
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
