// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The sRGB transfer is the exact one, decoded in one place.
module darg::tests::colour_tests;

import darg::sim::frame;
import darg::view::colour;
import std::math;

const float TOLERANCE = 0.0001f;

fn void black_and_white_are_fixed() @test
{
	assert(colour::to_linear(0.0f) == 0.0f);
	assert(math::abs(colour::to_linear(1.0f) - 1.0f) < TOLERANCE);
}

fn void a_midtone_is_darker_in_linear_light() @test
{
	// The standard's value for half on screen.
	assert(math::abs(colour::to_linear(0.5f) - 0.21404f) < TOLERANCE, "half is %g", colour::to_linear(0.5f));
	// And half of linear light is 188 of 255 on screen, which is what a half-opaque pane over black must read.
	assert(math::abs(colour::to_srgb(0.5f) * 255.0f - 187.5f) < 0.1f);
}

fn void the_two_halves_of_the_curve_meet_and_invert_each_other() @test
{
	assert(math::abs(colour::to_linear(colour::SRGB_BREAK - 0.00001f) - colour::to_linear(colour::SRGB_BREAK + 0.00001f)) < TOLERANCE);
	for (int step = 0; step <= 255; step++)
	{
		float screen = (float)step / 255.0f;
		assert(math::abs(colour::to_srgb(colour::to_linear(screen)) - screen) < TOLERANCE, "%d does not come back", step);
	}
}

fn void a_colour_authored_on_screen_is_opaque_linear_light() @test
{
	colour::Colour decoded = colour::from_screen({ 0.5f, 1.0f, 0.0f });
	assert(math::abs(decoded.r - 0.21404f) < TOLERANCE && math::abs(decoded.g - 1.0f) < TOLERANCE && decoded.b == 0.0f && decoded.a == 1.0f);
}
