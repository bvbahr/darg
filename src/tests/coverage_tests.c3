// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The check of what a frame shows of its subject: the share a subject changes, counted from two frames, and the share its
// bounds could, projected through the camera.
module darg::tests::coverage_tests;

import darg::sim::frame;
import darg::view::camera;
import darg::view::coverage;
import darg::view::look;
import std::math;

const int WIDTH = 8;
const int HEIGHT = 4;
const float TOLERANCE = 0.0001f;
// A corner's rounding can move the rectangle's margin by one more pixel on each side.
const float MARGIN_TOLERANCE = 0.003f;

// A frame of `WIDTH` by `HEIGHT` pixels, every one of them `grey`.
fn char[] frame_of(char grey)
{
	char[] pixels = mem::talloc_array(char, (usz)(WIDTH * HEIGHT) * coverage::BYTES_PER_PIXEL);
	pixels[..] = grey;
	return pixels;
}

fn void a_pixel_counts_when_a_channel_differs_by_more_than_the_tolerance() @test
{
	@pool()
	{
		char[] background = frame_of(100);
		char[] drawn = frame_of(100);
		// Four of the 32 pixels: one by exactly the tolerance (not counted), one by one more, one in the last channel, and one
		// whose alpha alone differs (not counted).
		drawn[0 * 4] = (char)(100 + coverage::CHANNEL_TOLERANCE);
		drawn[1 * 4 + 1] = (char)(100 + coverage::CHANNEL_TOLERANCE + 1);
		drawn[2 * 4 + 2] = (char)(100 - coverage::CHANNEL_TOLERANCE - 1);
		drawn[3 * 4 + 3] = 255;
		assert(math::abs(coverage::changed_share(drawn, background) - 2.0f / 32.0f) < TOLERANCE, "the share is %g", coverage::changed_share(drawn, background));
		assert(coverage::changed_share(background, background) == 0.0f);
	};
}

// A camera 10 m in front of the origin looking back at it, with a 90 degree field of view: at the origin's distance a
// half-height of 10 m fills the frame's height, and a half-width of 10 m times the aspect fills its width.
fn Matrix4f view_projection()
{
	camera::Camera camera = { .tuning = { .fov_degrees = 90.0f, .near = 0.1f, .far = 100.0f }, .eye = { 0.0f, 0.0f, 10.0f } };
	return camera.view_projection((float)WIDTH / (float)HEIGHT);
}

fn void a_box_projects_to_the_share_of_the_frame_it_lies_within() @test
{
	// A box 10 m wide and 10 m high about the origin: half the frame's height and, at 2:1, a quarter of its width.
	frame::Vec3[] box = { { -5.0f, -5.0f, 0.0f }, { 5.0f, 5.0f, 0.0f } };
	float share = coverage::projected_share(view_projection(), box, 800, 400);
	// Half the height by a quarter of the width is an eighth, and each side gains a pixel's margin.
	float expected = (200.0f + 2.0f) * (200.0f + 2.0f) / (800.0f * 400.0f);
	assert(math::abs(share - expected) < MARGIN_TOLERANCE, "the box covers %g of the frame, not %g", share, expected);
}

fn void what_leaves_the_frame_is_clipped_and_what_reaches_the_eye_is_the_whole_frame() @test
{
	frame::Vec3[] big = { { -500.0f, -500.0f, 0.0f }, { 500.0f, 500.0f, 0.0f } };
	assert(coverage::projected_share(view_projection(), big, 800, 400) == 1.0f, "a box wider than the frame covers all of it");
	frame::Vec3[] behind = { { 0.0f, 0.0f, 0.0f }, { 0.0f, 0.0f, 20.0f } };
	assert(coverage::projected_share(view_projection(), behind, 800, 400) == 1.0f, "a point behind the eye could be anywhere");
	assert(coverage::projected_share(view_projection(), { }, 800, 400) == 0.0f, "nothing covers nothing");
	frame::Vec3[] off = { { 400.0f, 0.0f, 0.0f }, { 500.0f, 5.0f, 0.0f } };
	assert(coverage::projected_share(view_projection(), off, 800, 400) == 0.0f, "a box off to the side covers none of the frame");
}

fn void a_frame_shows_its_subject_between_the_floor_and_the_projection() @test
{
	float floor = coverage::FLOOR_SHARE;
	assert(coverage::shows_subject(floor, 0.2f), "the floor itself is enough");
	assert(!coverage::shows_subject(floor - 0.01f, 0.2f), "a vehicle missing its parts changes too little");
	assert(!coverage::shows_subject(0.0f, 0.0f), "no subject at all is refused whatever it projects to");
	assert(coverage::shows_subject(0.2f, 0.2f), "the projection itself is as much as the subject can");
	assert(!coverage::shows_subject(0.21f, 0.2f), "more than the subject can change means something else changed");
}
