// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// A build's mass, centre and inertia by skelly's own rule (vehicleBlueprint.ts, `assembledVehicle` and `inertiaOf`), so
// a vehicle weighs and turns in darg as it does in skelly: each body's mass is spread over its collision boxes by
// volume, each box adds a solid cuboid's inertia about its own centre and the parallel-axis term for its distance from
// the build's centre, and a body with no boxes is a point mass. Only the diagonal is kept: the build's products of
// inertia are under 1 % of it.
//
// It sums in doubles, as skelly does, and the physics is handed floats afterwards, so hundreds of boxes lose nothing to
// float rounding before the golden's tolerance is applied (D-S67DLKNZNYBBPKGY).
module darg::sim::mass;

import std::math;

alias Vec3 = double[<3>];

// An axis-aligned box in the frame of whatever holds it.
struct Box
{
	Vec3 min;
	Vec3 max;
}

// A rigid body as skelly weighs it: a mass at a centre, spread over the boxes `first` to `first + count` of a box list.
struct Body
{
	double mass;
	Vec3 centre;
	usz first;
	usz count;
}

// What a set of bodies adds up to. The inertia is the diagonal, about the centre and along the frame's axes.
struct Properties
{
	double mass;
	Vec3 centre;
	Vec3 inertia;
}

// `bodies` together, their boxes in `boxes`.
fn Properties assembled(Body[] bodies, Box[] boxes)
{
	double total = 0.0;
	Vec3 moment = { };
	foreach (body : bodies)
	{
		total += body.mass;
		moment += body.centre * body.mass;
	}
	// As skelly's `massCentre`: a build that weighs nothing has its centre at the origin.
	Vec3 centre = { };
	if (total > 0.0) centre = moment / total;

	Vec3 inertia = { };
	foreach (body : bodies)
	{
		double volume = 0.0;
		for (usz i = 0; i < body.count; i++) volume += volume_of(boxes[body.first + i]);
		if (volume == 0.0)
		{
			inertia += cuboid(body.mass, { }, body.centre - centre);
			continue;
		}
		for (usz i = 0; i < body.count; i++)
		{
			Box box = boxes[body.first + i];
			inertia += cuboid(body.mass * volume_of(box) / volume, box.max - box.min, (box.min + box.max) * 0.5 - centre);
		}
	}
	return { .mass = total, .centre = centre, .inertia = inertia };
}

// The inertia of `mass` filling a box of `size` evenly, about a point `offset` from the box's centre.
fn Vec3 cuboid(double mass, Vec3 size, Vec3 offset)
{
	Vec3 s = size * size;
	Vec3 d = offset * offset;
	return {
		mass / 12.0 * (s.y + s.z) + mass * (d.y + d.z),
		mass / 12.0 * (s.z + s.x) + mass * (d.z + d.x),
		mass / 12.0 * (s.x + s.y) + mass * (d.x + d.y),
	};
}

fn double volume_of(Box box)
{
	Vec3 size = box.max - box.min;
	return size.x * size.y * size.z;
}

// `point` turned or reflected by the matrix whose columns are `columns`, then moved by `move`.
fn Vec3 posed(Vec3[3] columns, Vec3 move, Vec3 point) => columns[0] * point.x + columns[1] * point.y + columns[2] * point.z + move;

// The smallest axis-aligned box holding `box` turned or reflected by `columns` and moved by `move`: a turned box no longer
// lies on the axes, so it is held by the bounds that hold it.
fn Box placed(Box box, Vec3[3] columns, Vec3 move)
{
	Box out = { .min = { math::DOUBLE_MAX, math::DOUBLE_MAX, math::DOUBLE_MAX }, .max = { -math::DOUBLE_MAX, -math::DOUBLE_MAX, -math::DOUBLE_MAX } };
	for (int corner = 0; corner < 8; corner++)
	{
		Vec3 local = {
			(corner & 1) != 0 ? box.max.x : box.min.x,
			(corner & 2) != 0 ? box.max.y : box.min.y,
			(corner & 4) != 0 ? box.max.z : box.min.z,
		};
		Vec3 at = posed(columns, move, local);
		out.min = { math::min(out.min.x, at.x), math::min(out.min.y, at.y), math::min(out.min.z, at.z) };
		out.max = { math::max(out.max.x, at.x), math::max(out.max.y, at.y), math::max(out.max.z, at.z) };
	}
	return out;
}
