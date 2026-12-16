// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The one place a Box3D world is made and stepped. Every world darg creates, in the game and in the tests, comes from
// `create`, which installs the validated settings and the friction rule (D-G56RCNKVLOCELJNC): installing the rule per
// world by convention would fall back to Box3D's own mixing, without a sign, at any call site that forgot.
// mise-tasks/world-routes refuses raw creation and callback replacement anywhere else but the few controls it names.
// `step` is the game's step (D-WLIIH7NBQGAYV46D), so no test counts at a rate or a sub-step count of its own.
module darg::sim::world;

import darg::physics;
import darg::sim::frame;
import darg::sim::tuning;

// What a world is made and stepped by: the tuning's validated values, and the two Box3D settings no content holds,
// which a test may override and which start at Box3D's own defaults.
struct Settings
{
	int step_hz;
	frame::Vec3 gravity;
	int sub_steps;
	int workers;
	bool enable_sleep;
	bool enable_continuous;
}

// The settings of the game: the validated tuning's, and Box3D's defaults for the rest.
fn Settings settings(tuning::Tuning* tuning)
{
	WorldDef defaults = physics::default_world_def();
	return {
		.step_hz = tuning.step_hz,
		.gravity = tuning.gravity,
		.sub_steps = tuning.sub_steps,
		.workers = tuning.workers,
		.enable_sleep = defaults.enable_sleep,
		.enable_continuous = defaults.enable_continuous,
	};
}

// A world under the settings, with the product friction rule installed. Destroy it with physics::destroy_world.
fn WorldId create(Settings* settings)
{
	WorldDef world_def = physics::default_world_def();
	world_def.gravity = { settings.gravity.x, settings.gravity.y, settings.gravity.z };
	world_def.worker_count = (uint)settings.workers;
	world_def.enable_sleep = settings.enable_sleep;
	world_def.enable_continuous = settings.enable_continuous;
	world_def.friction_callback = &physics::product_friction;
	return physics::create_world(&world_def);
}

// One fixed step of the settings' length, in the settings' solver sub-steps.
fn void step(WorldId world, Settings* settings)
{
	physics::world_step(world, 1.0f / settings.step_hz, settings.sub_steps);
}
