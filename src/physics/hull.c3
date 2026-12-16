// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// Reading a hull's points, which Box3D keeps after the hull's header at `point_offset` bytes from its address, as C's
// b3GetHullPoints reads them (src/tests/physics_hull_tests.c3 holds the two to each other).
module darg::physics;

// The vertices of the hull, in the order Box3D keeps them, valid as long as the hull is. A hull's points are its
// vertices: a point given to create_hull that fell inside the others, or on a flat face, is not among them.
fn Vec3[] hull_points(HullData* hull)
{
	if (hull.point_offset == 0) return { };
	Vec3* points = (Vec3*)((iptr)hull + hull.point_offset);
	return points[:hull.vertex_count];
}
