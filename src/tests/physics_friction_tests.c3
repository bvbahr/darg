// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// How friction is mixed at the pinned Box3D, and that darg's rule, written in C3, is the one the solver uses. A box
// slides on a ground of another friction and slows by mu g; the mu it slows by is the mixing's answer, which tells a
// product (0.4 for 0.5 and 0.8) from Box3D's own square root (0.63). Then C3 is called from the solver's worker
// threads, which the callback is meant to survive.
module darg::tests::physics_friction_tests;

import darg::physics;
import darg::sim::world;
import darg::tests::physics_step;
import std::io;
import std::math;

extern fn float darg_call_friction(FrictionFn callback, float friction_a, ulong material_a, float friction_b, ulong material_b);
extern fn void darg_threads_reset();
extern fn void darg_threads_note();
extern fn CInt darg_threads_count();

const float GROUND_FRICTION = 0.5f;
const float BOX_FRICTION = 0.8f;
const float PRODUCT = GROUND_FRICTION * BOX_FRICTION;
const float SPEED = 5.0f;
const float SLIDE_SECONDS = 0.5f;

enum Install
{
	NONE,
	IN_THE_DEFINITION,
	AFTER_THE_WORLD_EXISTS,
}

// A world definition as the constructor fills it but with no friction rule, for the controls that need a world the
// constructor would not make. The route check (mise-tasks/world-routes) names this file's raw creations: the
// default-mixing and post-creation controls and the worker probe.
fn WorldDef raw_definition(uint workers, bool sleeping)
{
	world::Settings game = physics_step::game_settings();
	WorldDef world_def = physics::default_world_def();
	world_def.gravity = { game.gravity.x, game.gravity.y, game.gravity.z };
	world_def.enable_sleep = sleeping;
	world_def.worker_count = workers;
	return world_def;
}

// The friction a box slides to a stop by on a ground, from how much speed it loses in half a second: mu g t. The
// constructor's own world shows the rule it installs; the other two modes are the controls, with a rule given or not.
fn float measured_friction(Install install, float ground_friction = GROUND_FRICTION, float box_friction = BOX_FRICTION)
{
	WorldId world;
	if (install == Install.IN_THE_DEFINITION)
	{
		world::Settings settings = physics_step::game_settings();
		settings.enable_sleep = false;
		world = world::create(&settings);
	}
	else
	{
		WorldDef world_def = raw_definition(1, false);
		world = physics::create_world(&world_def);
		if (install == Install.AFTER_THE_WORLD_EXISTS) physics::world_set_friction_callback(world, &physics::product_friction);
	}

	BoxHull ground_hull = physics::make_box_hull(50.0f, 1.0f, 50.0f);
	BoxHull box_hull = physics::make_box_hull(0.5f, 0.5f, 0.5f);

	ShapeDef ground_shape = physics::default_shape_def();
	ground_shape.base_material.friction = ground_friction;
	BodyDef ground_def = physics::default_body_def();
	ground_def.position = { 0.0f, -1.0f, 0.0f };
	BodyId ground = physics::create_body(world, &ground_def);
	ShapeId ground_id = physics::create_hull_shape(ground, &ground_shape, &ground_hull.base);

	ShapeDef box_shape = physics::default_shape_def();
	box_shape.base_material.friction = box_friction;
	BodyDef box_def = physics::default_body_def();
	box_def.body_type = BodyType.DYNAMIC;
	box_def.position = { 0.0f, 0.5f, 0.0f };
	BodyId box = physics::create_body(world, &box_def);
	ShapeId box_id = physics::create_hull_shape(box, &box_shape, &box_hull.base);
	assert(physics::shape_get_friction(ground_id) == ground_friction && physics::shape_get_friction(box_id) == box_friction, "the shapes did not keep their frictions");

	physics_step::run_for(world, SLIDE_SECONDS);
	physics::body_set_linear_velocity(box, { SPEED, 0.0f, 0.0f });
	physics_step::run_for(world, SLIDE_SECONDS);

	float lost = SPEED - physics::body_get_linear_velocity(box).x;
	float gravity = -physics::world_get_gravity(world).y;
	physics::destroy_world(world);
	return lost / (gravity * SLIDE_SECONDS);
}

fn void box3d_mixes_by_the_square_root_unless_told_otherwise() @test
{
	float mu = measured_friction(Install.NONE);
	assert(math::abs(mu - math::sqrt(PRODUCT)) < 0.03f, "the default mixing is not the square root of the product");
	assert(math::abs(mu - PRODUCT) > 0.1f, "the default mixing cannot be told from the product");
}

fn void a_world_from_the_constructor_mixes_by_the_product() @test
{
	float mu = measured_friction(Install.IN_THE_DEFINITION);
	assert(math::abs(mu - PRODUCT) < 0.03f, "the solver did not mix by the product");
}

// The tyre of the vehicle's content over a raised patch, as W3.4 meets them: 0.775 against 0.4 mixes to 0.31, where the
// square root would give 0.557.
fn void a_world_from_the_constructor_mixes_a_tyre_over_a_patch_by_the_product() @test
{
	const float TYRE = 0.775f;
	const float PATCH = 0.4f;
	float mu = measured_friction(Install.IN_THE_DEFINITION, PATCH, TYRE);
	assert(math::abs(mu - 0.31f) < 0.03f, "the constructor's world mixed 0.4 and 0.775 to %g, not 0.31", mu);
}

fn void the_rule_set_on_a_world_is_the_one_the_solver_uses() @test
{
	float mu = measured_friction(Install.AFTER_THE_WORLD_EXISTS);
	assert(math::abs(mu - PRODUCT) < 0.03f, "the solver did not mix by the product");
}

fn void c_can_call_the_rule() @test
{
	assert(darg_call_friction(&physics::product_friction, 0.5f, 1, 0.8f, 2) == PRODUCT, "C got another answer from the C3 rule");
}

// The production rule behind a note of the thread it runs on: it records the thread and answers with what
// physics::product_friction answers, so the threads counted are the ones the production rule would run on. It asserts
// nothing, as a failed assertion in a callback would unwind across Box3D's threads.
fn float noting_product(float friction_a, ulong user_material_id_a, float friction_b, ulong user_material_id_b)
{
	darg_threads_note();
	return physics::product_friction(friction_a, user_material_id_a, friction_b, user_material_id_b);
}

const int PILE_ROWS = 10;
const int PILE_LAYERS = 4;
const float PILE_SECONDS = 2.0f;
const int WORKERS = 4;
const int RUNS = 10;

// A pile of boxes dropped on a ground in a world with workers of its own: how many threads the rule ran on.
fn int threads_the_rule_ran_on(uint workers)
{
	darg_threads_reset();
	// Raw, since the production rule is replaced by its noting twin.
	WorldDef world_def = raw_definition(workers, true);
	world_def.friction_callback = &noting_product;
	WorldId world = physics::create_world(&world_def);

	BoxHull ground_hull = physics::make_box_hull(50.0f, 1.0f, 50.0f);
	BoxHull box_hull = physics::make_box_hull(0.5f, 0.5f, 0.5f);
	ShapeDef shape_def = physics::default_shape_def();
	BodyDef ground_def = physics::default_body_def();
	ground_def.position = { 0.0f, -1.0f, 0.0f };
	physics::create_hull_shape(physics::create_body(world, &ground_def), &shape_def, &ground_hull.base);
	for (int layer = 0; layer < PILE_LAYERS; layer++)
	{
		for (int x = 0; x < PILE_ROWS; x++)
		{
			for (int z = 0; z < PILE_ROWS; z++)
			{
				BodyDef box_def = physics::default_body_def();
				box_def.body_type = BodyType.DYNAMIC;
				box_def.position = { x * 1.05f - 5.0f, 0.6f + layer * 1.05f, z * 1.05f - 5.0f };
				physics::create_hull_shape(physics::create_body(world, &box_def), &shape_def, &box_hull.base);
			}
		}
	}
	assert(physics::world_get_worker_count(world) == (CInt)workers, "the world did not keep its worker count");
	physics_step::run_for(world, PILE_SECONDS);
	physics::destroy_world(world);
	return darg_threads_count();
}

fn void the_rule_runs_with_one_worker() @test
{
	assert(threads_the_rule_ran_on(1) >= 1, "the rule was never called");
}

fn void the_rule_runs_on_box3ds_worker_threads() @test
{
	int most = 0;
	int fewest = 1000;
	for (int run = 0; run < RUNS; run++)
	{
		int threads = threads_the_rule_ran_on(WORKERS);
		most = math::max(most, threads);
		fewest = math::min(fewest, threads);
	}
	io::printfn("the rule ran on %d to %d threads over %d runs of %d workers", fewest, most, RUNS, WORKERS);
	assert(fewest >= 1, "the rule was never called");
	assert(most > 1, "the rule never ran off the thread that stepped the world");
}
