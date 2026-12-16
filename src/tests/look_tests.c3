// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The look document is refused whole as the tuning is, naming the key; the mutations are made to the tests' own
// fixture, and the shipped look is only checked to load.
module darg::tests::look_tests;

import darg::sim::content;
import darg::tests::fixtures;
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

fn void a_bad_look_is_refused_naming_the_key() @test
{
	refuses("the camera has no smoothing", "\"smoothing\": 0.25", "\"smoothing\": 0.0", "camera.smoothing");
	refuses("the field of view is flat", "\"fov_degrees\": 60.0", "\"fov_degrees\": 180.0", "camera.fov_degrees");
	refuses("the camera's far is its near", "\"far\": 300.0", "\"far\": 0.1", "camera.far must be beyond camera.near");
	refuses("the camera keeps further than it rests", "\"min_distance\": 2.0", "\"min_distance\": 7.0", "camera.min_distance");
	refuses("the camera key is unknown", "\"smoothing\": 0.25", "\"smoothing\": 0.25, \"damping\": 1.0", "camera.damping is not a known key");
	refuses("a camera key is given twice", "\"smoothing\": 0.25", "\"smoothing\": 0.25, \"smoothing\": 0.5", "camera.smoothing is given 2 times");
	refuses("the light has no direction", "\"toward\": [-0.5, 1.0, -0.8]", "\"toward\": [0.0, 0.0, 0.0]", "light.toward must not be zero");
	refuses("the sky's colour is beyond 1", "\"sky\": [0.55, 0.68, 0.82]", "\"sky\": [0.55, 1.68, 0.82]", "light.sky");
	refuses("the grid's lines cover its spacing", "\"line_width\": 0.05", "\"line_width\": 1.0", "grid.line_width must be under grid.spacing");
	refuses("the grid key is unknown", "\"spacing\": 1.0", "\"spacing\": 1.0, \"fade\": 1.0", "grid.fade is not a known key");
	refuses("the free camera's far is its near", "\"far\": 1000.0", "\"far\": 0.1", "free_camera.far must be beyond free_camera.near");
	refuses("a top-level key is unknown", "\"light\": {", "\"lamp\": {", "lamp is not a known key");
}
