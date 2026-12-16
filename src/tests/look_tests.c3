// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The look document is refused whole as the tuning is, naming the key; the mutations are made to the tests' own
// fixture, and the shipped look is only checked to load.
module darg::tests::look_tests;

import darg::sim::content;
import darg::tests::fixtures;
import darg::view::colour;
import darg::view::look;
import std::math;

fn void refuses(String name, String from, String to, String mentions)
{
	@pool()
	{
		String text = fixtures::replaced(fixtures::look_text(), from, to);
		look::Look loaded;
		content::Refusal refusal;
		assert(!look::load(text, &loaded, &refusal), "%s: the look loaded", name);
		assert(refusal.message().contains(mentions), "%s: refused with '%s', which does not mention '%s'", name, refusal.message(), mentions);
	};
}

fn void the_shipped_look_loads() @test
{
	look::Look loaded;
	content::Refusal refusal;
	assert(look::load(fixtures::shipped_look_text(), &loaded, &refusal), "%s", refusal.message());
}

fn void the_fixture_is_read() @test
{
	look::Look loaded = fixtures::read_look();
	assert(loaded.camera.distance > loaded.camera.min_distance);
	assert(math::abs(loaded.light.toward.length() - 1.0f) < 0.0001f, "the light's direction is a unit vector");
}

// The look's colours are picked on screen and held as linear light from the load on: the fixture's ground is
// (0.3, 0.5, 0.3) on screen, and half on screen is 0.21404 of linear light.
fn void the_colours_are_decoded_to_linear_light_once_at_load() @test
{
	look::Look loaded = fixtures::read_look();
	assert(math::abs(loaded.ground.color.y - 0.21404f) < 0.0001f, "the ground's green is %g", loaded.ground.color.y);
	assert(math::abs(loaded.ground.color.x - colour::to_linear(0.3f)) < 0.0001f);
	assert(math::abs(loaded.light.sky.z - colour::to_linear(0.82f)) < 0.0001f, "the sky's blue is %g", loaded.light.sky.z);
	assert(math::abs(loaded.grid.color.x - colour::to_linear(0.22f)) < 0.0001f, "the grid's red is %g", loaded.grid.color.x);
	assert(math::abs(loaded.stand_in.color.y - colour::to_linear(0.3f)) < 0.0001f, "the stand-in's green is %g", loaded.stand_in.color.y);
}

// A long direction would overflow its own length to infinity and normalise to zero.
fn void a_long_direction_keeps_its_direction() @test
{
	String text = fixtures::replaced(fixtures::look_text(), "\"toward\": [-0.5, 1.0, -0.8]", "\"toward\": [1e30, 0.0, 0.0]");
	look::Look loaded;
	content::Refusal refusal;
	assert(look::load(text, &loaded, &refusal), "%s", refusal.message());
	assert(loaded.light.toward.x == 1.0f && loaded.light.toward.y == 0.0f && loaded.light.toward.z == 0.0f, "got %g %g %g", loaded.light.toward.x, loaded.light.toward.y, loaded.light.toward.z);
}

fn void a_bad_look_is_refused_naming_the_key() @test
{
	refuses("the camera has no smoothing", "\"smoothing\": 0.25", "\"smoothing\": 0.0", "camera.smoothing");
	refuses("the field of view is flat", "\"fov_degrees\": 60.0", "\"fov_degrees\": 180.0", "camera.fov_degrees");
	refuses("the camera's far is its near", "\"far\": 300.0", "\"far\": 0.1", "camera.far must be beyond camera.near");
	refuses("the camera keeps further than it rests", "\"min_distance\": 2.0", "\"min_distance\": 7.0", "camera.min_distance");
	refuses("the camera key is unknown", "\"smoothing\": 0.25", "\"smoothing\": 0.25, \"damping\": 1.0", "camera.damping is not a known key");
	refuses("a camera key is given twice", "\"smoothing\": 0.25", "\"smoothing\": 0.25, \"smoothing\": 0.5", "camera.smoothing is given 2 times");
	refuses("the highlight has no power", "\"specular_power\": 32.0", "\"specular_power\": 0.0", "light.specular_power");
	refuses("the highlight is stronger than the light", "\"specular_strength\": 0.2", "\"specular_strength\": 1.5", "light.specular_strength");
	refuses("a light key is missing", "    \"specular_power\": 32.0,\n", "", "light.specular_power is missing");
	refuses("the ground has no size", "\"size\": 300.0", "\"size\": 0.0", "ground.size");
	refuses("the ground's colour is beyond 1", "\"color\": [0.3, 0.5, 0.3]", "\"color\": [0.3, 1.5, 0.3]", "ground.color");
	refuses("a ground key is unknown", "\"size\": 300.0", "\"size\": 300.0, \"tiles\": 1", "ground.tiles is not a known key");
	refuses("the stand-in's colour is beyond 1", "\"color\": [0.8, 0.3, 0.2]", "\"color\": [0.8, 3.0, 0.2]", "stand_in.color");
	refuses("the stand-in section is misnamed", "\"stand_in\": {", "\"stand_out\": {", "stand_out is not a known key");
	refuses("a stand-in colour is missing", "    \"color\": [0.8, 0.3, 0.2]\n", "", "stand_in.color is missing");
	refuses("a number is beyond double", "\"ambient\": 0.3", "\"ambient\": 1e1000", "light.ambient is out of range, got 1e1000");
	refuses("the light has no direction", "\"toward\": [-0.5, 1.0, -0.8]", "\"toward\": [0.0, 0.0, 0.0]", "light.toward must not be zero");
	refuses("the sky's colour is beyond 1", "\"sky\": [0.55, 0.68, 0.82]", "\"sky\": [0.55, 1.68, 0.82]", "light.sky");
	refuses("the grid's lines cover its spacing", "\"line_width\": 0.05", "\"line_width\": 1.0", "grid.line_width must be under grid.spacing");
	refuses("the grid key is unknown", "\"spacing\": 1.0", "\"spacing\": 1.0, \"fade\": 1.0", "grid.fade is not a known key");
	refuses("the free camera's far is its near", "\"far\": 1000.0", "\"far\": 0.1", "free_camera.far must be beyond free_camera.near");
	refuses("a top-level key is unknown", "\"light\": {", "\"lamp\": {", "lamp is not a known key");
}
