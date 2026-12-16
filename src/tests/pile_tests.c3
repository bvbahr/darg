// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// Beside W9 (src/sources_tests/stability_tests.c3), supplementary and never asserted but for its structure: a pile of 400 boxes
// dropped on a ground, run with 1 worker and with 4, and every component of every body's transform compared bit for bit. W9's
// one car gives Box3D too few contacts to hand a second worker any, so its 1-against-4 comparison cannot show the workers
// agreeing; a pile of many contacts can. The friction rule's concurrency is the 400-box probe's (physics_friction_tests.c3),
// which counts the threads it ran on.
module darg::tests::pile_tests;

import darg::physics;
import darg::sim::world;
import darg::tests::physics_step;
import std::io;
import std::math;

const int ROWS = 10;
const int LAYERS = 4;
const int BOXES = ROWS * ROWS * LAYERS;
const float SECONDS = 2.0f;
const int WORKERS = 4;
const int COMPONENTS = 7;

fn bool same_bits(float a, float b) => bitcast(a, uint) == bitcast(b, uint);

// How many of the transform's seven components are not the same bits in `a` and `b`.
fn int components_apart(Transform a, Transform b)
{
	float[COMPONENTS] left = { a.p.x, a.p.y, a.p.z, a.q.v.x, a.q.v.y, a.q.v.z, a.q.s };
	float[COMPONENTS] right = { b.p.x, b.p.y, b.p.z, b.q.v.x, b.q.v.y, b.q.v.z, b.q.s };
	int apart;
	for (int i = 0; i < COMPONENTS; i++)
	{
		if (!same_bits(left[i], right[i])) apart++;
	}
	return apart;
}

// The pile dropped in a world of `workers`, run for SECONDS in the game's steps: every box's transform at the end.
fn void drop_pile(int workers, Transform[BOXES]* ends, float* highest)
{
	world::Settings settings = physics_step::game_settings();
	settings.workers = workers;
	settings.enable_sleep = false;
	WorldId world = world::create(&settings);
	defer physics::destroy_world(world);
	assert(physics::world_get_worker_count(world) == (CInt)workers, "the world did not keep its worker count");

	BoxHull ground_hull = physics::make_box_hull(50.0f, 1.0f, 50.0f);
	BoxHull box_hull = physics::make_box_hull(0.5f, 0.5f, 0.5f);
	ShapeDef shape_def = physics::default_shape_def();
	BodyDef ground_def = physics::default_body_def();
	ground_def.position = { 0.0f, -1.0f, 0.0f };
	physics::create_hull_shape(physics::create_body(world, &ground_def), &shape_def, &ground_hull.base);
	BodyId[BOXES] boxes;
	int made;
	for (int layer = 0; layer < LAYERS; layer++)
	{
		for (int x = 0; x < ROWS; x++)
		{
			for (int z = 0; z < ROWS; z++)
			{
				BodyDef box_def = physics::default_body_def();
				box_def.body_type = BodyType.DYNAMIC;
				box_def.position = { x * BOX_SPACING - 5.0f, FIRST_HEIGHT + layer * BOX_SPACING, z * BOX_SPACING - 5.0f };
				boxes[made] = physics::create_body(world, &box_def);
				physics::create_hull_shape(boxes[made], &shape_def, &box_hull.base);
				made++;
			}
		}
	}
	assert(made == BOXES, "the pile is not the boxes it counts");
	int steps = (int)(SECONDS * (float)settings.step_hz + 0.5f);
	for (int i = 0; i < steps; i++) world::step(world, &settings);
	*highest = 0.0f;
	foreach (i, box : boxes)
	{
		(*ends)[i] = physics::body_get_transform(box);
		*highest = (*ends)[i].p.y > *highest ? (*ends)[i].p.y : *highest;
	}
}

const float BOX_HALF = 0.5f;
const float BOX_SPACING = 1.05f; // the drop's pitch in a column and a row
const float FIRST_HEIGHT = 0.6f; // the lowest layer's centres at the start, the ground's top at 0
// How far a box's rest may sit off the height its support gives it: a few contact slops, never a box's worth.
const float SUPPORT_SLACK = 0.03f;

// Whether the pile that `name` ran fell and stands: every box is below where it started, the lowest layer rests on the
// ground's top (so a pile that never stepped, fell through the ground or hung in the air fails), and each box above sits
// one box's height over the one under it in its column. How much the bits agree is not judged here, but a pile that never
// moved would agree with itself and say nothing.
fn void stands(String name, Transform[BOXES]* ends)
{
	int below = ROWS * ROWS;
	int unfallen;
	int unsupported;
	for (int i = 0; i < BOXES; i++)
	{
		int layer = i / below;
		float start = FIRST_HEIGHT + (float)layer * BOX_SPACING;
		float end = (*ends)[i].p.y;
		// Written so that a height that is not a number fails.
		if (!(end < start - 0.5f * (BOX_SPACING - 2.0f * BOX_HALF))) unfallen++;
		// The lowest layer on the ground, each higher box one box's height over the one under it.
		float rest = layer == 0 ? BOX_HALF : (*ends)[i - below].p.y + 2.0f * BOX_HALF;
		if (!(math::abs(end - rest) < SUPPORT_SLACK)) unsupported++;
	}
	io::printfn("     pile: %s, boxes that did not fall %d, boxes not on their support %d", name, unfallen, unsupported);
	assert(unfallen == 0, "a box of the pile did not fall");
	assert(unsupported == 0, "a box of the pile is not resting on the ground or the box under it");
}

fn void a_pile_runs_the_same_across_workers() @test
{
	Transform[BOXES] one;
	Transform[BOXES] many;
	Transform[BOXES] again;
	float one_top;
	float many_top;
	float again_top;
	drop_pile(1, &one, &one_top);
	drop_pile(WORKERS, &many, &many_top);
	drop_pile(1, &again, &again_top);
	stands("1 worker", &one);
	stands("4 workers", &many);
	stands("1 worker again", &again);
	int bodies_apart;
	int components;
	int repeat_apart;
	for (int i = 0; i < BOXES; i++)
	{
		int apart = components_apart(one[i], many[i]);
		components += apart;
		if (apart > 0) bodies_apart++;
		if (components_apart(one[i], again[i]) > 0) repeat_apart++;
	}
	io::printfn("     pile: boxes %d, bodies whose transform differs between 1 worker and %d = %d (components %d of %d)", BOXES, WORKERS, bodies_apart, components, BOXES * COMPONENTS);
	io::printfn("     pile: bodies whose transform differs between two runs of 1 worker = %d", repeat_apart);
	io::printfn("     pile: highest box at the end, 1 worker %g, %d workers %g", one_top, WORKERS, many_top);
}
