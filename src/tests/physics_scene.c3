// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The little scenes the Box3D call tests set up: bodies carrying one box. Box3D clones a hull into the world when a
// shape is made of it, so the box need not outlive the call that makes it.
module darg::tests::physics_scene;

import darg::physics;

struct Box
{
	BodyId body;
	ShapeId shape;
}

// A box of the given half extents on a new body of the given type at `position`, its filter and material as given.
fn Box add_box(WorldId world, BodyType type, Vec3 position, Vec3 half, ShapeDef* shape_def = null)
{
	BodyDef body_def = physics::default_body_def();
	body_def.body_type = type;
	body_def.position = position;
	BodyId body = physics::create_body(world, &body_def);
	ShapeDef default_def = physics::default_shape_def();
	BoxHull hull = physics::make_box_hull(half.x, half.y, half.z);
	ShapeId shape = physics::create_hull_shape(body, shape_def ?: &default_def, &hull.base);
	return { body, shape };
}

fn bool same_shape(ShapeId a, ShapeId b) => a.index1 == b.index1 && a.world0 == b.world0 && a.generation == b.generation;

fn bool same_body(BodyId a, BodyId b) => a.index1 == b.index1 && a.world0 == b.world0 && a.generation == b.generation;
