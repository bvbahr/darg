// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// How the Box3D tests step a world: as the game does (D-WLIIH7NBQGAYV46D), at the rate and under the gravity of the
// shipped tuning, read through fixtures::read_game_tuning, in the decision's eight solver sub-steps. A time is turned
// into steps by the rate, never counted at an assumed one. Every fixture that steps a world takes its world definition
// and its stepping from here, so the game's step is typed once.
module darg::tests::physics_step;

import darg::physics;
import darg::sim::tuning;
import darg::tests::fixtures;

const CInt SUB_STEPS = 8;

fn int game_step_hz() => fixtures::read_game_tuning().step_hz;

fn float game_gravity_y() => fixtures::read_game_tuning().gravity.y;

// Box3D's default world under the game's gravity.
fn WorldDef game_world_def()
{
	tuning::Tuning game = fixtures::read_game_tuning();
	WorldDef world_def = physics::default_world_def();
	world_def.gravity = { game.gravity.x, game.gravity.y, game.gravity.z };
	return world_def;
}

// A world as the game makes one, on one worker so a test's order is its own: the game's world definition with the friction
// rule installed (D-G56RCNKVLOCELJNC). Temporary and test-only: W's first PR makes worlds in one place, `world::create`
// (src/sim/world.c3), and migrates every test that calls this to it and to the shared game-step entry; until then S3's
// tests (src/tests/physics_query_tests.c3 and the files beside it) make theirs here.
fn WorldId game_world(bool sleeping = true)
{
	WorldDef world_def = game_world_def();
	world_def.friction_callback = &physics::product_friction;
	world_def.enable_sleep = sleeping;
	world_def.worker_count = 1;
	return physics::create_world(&world_def);
}

// Steps the world for the time given, in the game's steps.
fn void run_for(WorldId world, float seconds)
{
	int step_hz = game_step_hz();
	int steps = (int)(seconds * step_hz + 0.5f);
	for (int i = 0; i < steps; i++) physics::world_step(world, 1.0f / step_hz, SUB_STEPS);
}
