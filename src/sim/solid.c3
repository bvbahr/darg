// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// What the simulation holds of a body it made in the world, and the one place the simulation's frame meets Box3D's:
// the conversions of vectors and transforms, and the filter categories that say what a body is. A query asks for the
// categories it means, so a target or a prop over a census point or a start is never ground (pomar D-7PMXWC7SC7EMXMQR).
module darg::sim::solid;

import darg::physics;
import darg::sim::frame;
import darg::sim::pose;

// What a shape is, as its filter's category. Each is a bit of its own, so a query's mask names the kinds it sees.
const ulong ELEMENT = 0x1;
const ulong TARGET = 0x2;
const ulong PROP = 0x4;
const ulong STAND_IN = 0x8;
const ulong EVERYTHING = ~(ulong)0;

// A body and the one shape it carries.
struct Solid
{
	BodyId body;
	ShapeId shape;
}

fn physics::Vec3 vec_to_box3d(frame::Vec3 v) => { v.x, v.y, v.z };

fn frame::Vec3 vec_from_box3d(physics::Vec3 v) => { v.x, v.y, v.z };

// The std quaternion keeps its vector part first and its scalar last, as Box3D does, so the four numbers carry over.
fn physics::Transform to_box3d(pose::Transform t)
{
	return {
		.p = vec_to_box3d(t.position),
		.q = { .v = { t.rotation.v[0], t.rotation.v[1], t.rotation.v[2] }, .s = t.rotation.v[3] },
	};
}

fn pose::Transform from_box3d(physics::Transform t)
{
	return {
		.position = vec_from_box3d(t.p),
		.rotation = { .v = { t.q.v.x, t.q.v.y, t.q.v.z, t.q.s } },
	};
}

// The transform the world holds for `body` now.
fn pose::Transform Solid.transform(&self) => from_box3d(physics::body_get_transform(self.body));

// A query that sees only the shapes of the categories in `mask`.
fn QueryFilter seeing(ulong mask)
{
	QueryFilter filter = physics::default_query_filter();
	filter.mask_bits = mask;
	return filter;
}
