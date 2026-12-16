// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// How the Box3D tests make and step a world: as the game does (D-WLIIH7NBQGAYV46D), through `world::create` and
// `world::step` with the settings of the shipped tuning, read through fixtures::read_game_tuning. A time is turned
// into steps by the rate, never counted at an assumed one, and no test holds a copy of the game's sub-steps. A test that
// needs another rate, sub-step count, worker count, sleep or continuous setting copies `game_settings()` and overrides the
// field; it never fills a world definition itself.
module darg::tests::physics_step;

import darg::physics;
import darg::sim::tuning;
import darg::sim::world;
import darg::tests::fixtures;

fn world::Settings game_settings()
{
	tuning::Tuning game = fixtures::read_game_tuning();
	return world::settings(&game);
}

fn int game_step_hz() => game_settings().step_hz;

fn float game_gravity_y() => game_settings().gravity.y;

// A world as the game makes one, its sleep as given.
fn WorldId game_world(bool sleeping = true)
{
	world::Settings settings = game_settings();
	settings.enable_sleep = sleeping;
	return world::create(&settings);
}

// Steps the world for the time given, in the game's steps.
fn void run_for(WorldId world, float seconds)
{
	world::Settings settings = game_settings();
	int steps = (int)(seconds * settings.step_hz + 0.5f);
	for (int i = 0; i < steps; i++) world::step(world, &settings);
}
