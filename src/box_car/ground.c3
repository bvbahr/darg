// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// What W6 puts on the scenarios' flat ground (Goose's tests/scenario.goose, `add_slab` and `add_ridge`): a slab, a ridge, and a
// run that records the state the car starts in as well as each step's, as Goose's `run` does.
module darg::box_car::ground;

import darg::box_car::harness;
import darg::box_car::maths;
import darg::box_car::spec;
import darg::box_car::wheel;
import darg::physics;
import std::collections::list;

// The base of a ridge is sunk this far below the ground, so that it never meets the ground's edge on.
const float RIDGE_SUNK = 0.05f;

// A static box with its centre at `centre`, flat on the ground, of half extents `half`, with `friction`.
fn BodyId add_slab(harness::Scenario* scenario, float[<3>] centre, float[<3>] half, float friction)
{
	BodyDef body_def = physics::default_body_def();
	body_def.body_type = BodyType.STATIC;
	body_def.position = maths::plain(centre);
	BodyId body = physics::create_body(scenario.world, &body_def);
	ShapeDef shape_def = physics::default_shape_def();
	shape_def.base_material.friction = friction;
	BoxHull hull = physics::make_box_hull(half.x, half.y, half.z);
	physics::create_hull_shape(body, &shape_def, &hull.base);
	return body;
}

// A static ridge across the road: a triangular prism `length` along z from `z`, `height` high at its middle, and `half_width`
// either side of the midline, in the scenario's ground friction.
fn BodyId add_ridge(harness::Scenario* scenario, float z, float length, float height, float half_width)
{
	Vec3[6] points = {
		{ -half_width, -RIDGE_SUNK, z },
		{ half_width, -RIDGE_SUNK, z },
		{ -half_width, -RIDGE_SUNK, z + length },
		{ half_width, -RIDGE_SUNK, z + length },
		{ -half_width, height, z + 0.5f * length },
		{ half_width, height, z + 0.5f * length },
	};
	BodyDef body_def = physics::default_body_def();
	body_def.body_type = BodyType.STATIC;
	BodyId body = physics::create_body(scenario.world, &body_def);
	HullData* hull = physics::create_hull(&points, points.len, points.len);
	assert(hull != null, "the ridge's points make no hull");
	defer physics::destroy_hull(hull);
	ShapeDef shape_def = physics::default_shape_def();
	shape_def.base_material.friction = scenario.config.ground_friction;
	physics::create_hull_shape(body, &shape_def, hull);
	return body;
}

// The state the scenario is in now and then each of `steps` steps with the wheels held to `commands`, so that the first sample
// is the start, as Goose's `run` has it. The samples are in the temporary allocator.
fn List{harness::Sample} run_from_start(harness::Scenario* scenario, int steps, wheel::Command[spec::WHEELS] commands)
{
	List{harness::Sample} samples;
	samples.tinit();
	samples.push(scenario.sample());
	for (int i = 0; i < steps; i++) samples.push(scenario.step(commands));
	return samples;
}
