// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// Opaque draws come first in their own order, see-through ones after, farthest first by the placed centre of their mesh.
module darg::tests::scene_tests;

import darg::sim::frame;
import darg::sim::pose;
import darg::view::colour;
import darg::view::mesh;
import darg::view::scene;
import darg::view::transform;

const frame::Vec3 EYE = { 0.0f, 0.0f, 10.0f };
const mesh::Bounds AT_ORIGIN = { { -0.5f, -0.5f, -0.5f }, { 0.5f, 0.5f, 0.5f } };
// A mesh whose origin is not its middle: a pane held 3 m behind its own origin.
const mesh::Bounds BEHIND_ITS_ORIGIN = { { -0.5f, -0.5f, -3.5f }, { 0.5f, 0.5f, -2.5f } };

fn scene::Draw draw(usz mesh, frame::Vec3 at, bool blend, bool mirror = false)
{
	return {
		.mesh = mesh,
		.placement = { .pose = { .position = at, .rotation = pose::IDENTITY.rotation }, .scale = { 1.0f, 1.0f, 1.0f }, .mirror = mirror },
		.colour = { 1.0f, 1.0f, 1.0f, blend ? 0.5f : 1.0f },
		.blend = blend,
	};
}

fn void opaque_draws_come_first_in_draw_order() @test
{
	@pool()
	{
		scene::Draw[] draws = { draw(0, { 0, 0, 4 }, true), draw(0, { 0, 0, -9 }, false), draw(0, { 0, 0, 5 }, false) };
		usz[] order = scene::order(draws, { AT_ORIGIN }, EYE);
		assert(order[0] == 1 && order[1] == 2, "the opaque draws came as %d, %d", order[0], order[1]);
		assert(order[2] == 0);
	};
}

fn void see_through_draws_follow_farthest_first() @test
{
	@pool()
	{
		scene::Draw[] draws = { draw(0, { 0, 0, 6 }, true), draw(0, { 0, 0, -4 }, true), draw(0, { 0, 0, 0 }, true), draw(0, { 3, 0, 8 }, true) };
		usz[] order = scene::order(draws, { AT_ORIGIN }, EYE);
		usz[4] expected = { 1, 2, 0, 3 };
		foreach (i, e : expected) assert(order[i] == e, "place %d holds draw %d, not %d", i, order[i], e);
	};
}

fn void equally_far_see_through_draws_keep_their_draw_order() @test
{
	@pool()
	{
		scene::Draw[] draws = { draw(0, { 2, 0, 0 }, true), draw(0, { -2, 0, 0 }, true), draw(0, { 0, 0, 0 }, true) };
		usz[] order = scene::order(draws, { AT_ORIGIN }, EYE);
		// The first two are as far as each other and farther than the third.
		assert(order[0] == 0 && order[1] == 1 && order[2] == 2, "the order was %d, %d, %d", order[0], order[1], order[2]);
	};
}

fn void a_mesh_is_placed_by_its_bounds_centre_and_not_by_its_origin() @test
{
	@pool()
	{
		// Both draws have their origin at the same place, 10 m from the eye; the second mesh's middle lies 3 m behind it.
		scene::Draw[] draws = { draw(0, { 0, 0, 0 }, true), draw(1, { 0, 0, 0 }, true) };
		usz[] order = scene::order(draws, { AT_ORIGIN, BEHIND_ITS_ORIGIN }, EYE);
		assert(order[0] == 1 && order[1] == 0, "the pane behind its origin came %d, %d", order[0], order[1]);
	};
}

fn void the_centre_goes_through_a_mirrored_placement() @test
{
	@pool()
	{
		// A mesh whose middle is 4 m to its +x sits 4 m the other side of its origin once mirrored.
		mesh::Bounds off_to_the_side = { { 3.5f, -0.5f, -0.5f }, { 4.5f, 0.5f, 0.5f } };
		frame::Vec3 eye = { 4.0f, 0.0f, 0.0f };
		scene::Draw[] draws = { draw(0, { 0, 0, 0 }, true, false), draw(0, { 0, 0, 0 }, true, true) };
		usz[] order = scene::order(draws, { off_to_the_side }, eye);
		// The plain one (listed first) is at x = 4, on the eye; the mirrored one at x = -4, far, so it is drawn first. Were
		// the reflection ignored, both would be as near and the stable order would keep [0, 1].
		assert(order[0] == 1 && order[1] == 0, "the order was %d, %d", order[0], order[1]);
	};
}
