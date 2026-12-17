// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// Reading a hull's points, which Box3D keeps after the hull's header at `point_offset` bytes from its address, as C's
// b3GetHullPoints reads them (src/tests/physics_hull_tests.c3 holds the two to each other).
module darg::physics;

import std::math;

// The vertices of the hull, in the order Box3D keeps them, valid as long as the hull is. A hull's points are its
// vertices: a point given to create_hull that fell inside the others, or on a flat face, is not among them.
fn Vec3[] hull_points(HullData* hull)
{
	if (hull.point_offset == 0) return { };
	Vec3* points = (Vec3*)((iptr)hull + hull.point_offset);
	return points[:hull.vertex_count];
}

// The plane of face `face` of the hull, its normal out of the hull.
<*
 @require face >= 0 && face < hull.face_count
*>
fn Plane hull_face_plane(HullData* hull, int face)
{
	Plane* planes = (Plane*)((iptr)hull + hull.plane_offset);
	return planes[face];
}

// The corners of face `face` of the hull as indices of hull_points, in the order Box3D's half-edges walk round the face
// (counter-clockwise, seen from outside along its plane's normal), in the temporary allocator.
<*
 @require face >= 0 && face < hull.face_count
*>
fn int[] hull_face_corners(HullData* hull, int face)
{
	HullHalfEdge* edges = (HullHalfEdge*)((iptr)hull + hull.edge_offset);
	HullFace* faces = (HullFace*)((iptr)hull + hull.face_offset);
	int[] corners = mem::talloc_array(int, hull.edge_count);
	int count;
	int first = faces[face].edge;
	int edge = first;
	// A face has at most one corner a half-edge, so a walk that is longer than that is a hull that is not closed.
	while (count < hull.edge_count)
	{
		corners[count++] = edges[edge].origin;
		edge = edges[edge].next;
		if (edge == first) break;
	}
	return corners[:count];
}

// The smallest box, on the axes, that holds the hull's vertices, as the hull's own points give it: the lowest and the
// highest corner of an axis-aligned box.
fn Aabb hull_bounds(HullData* hull)
{
	Vec3[] points = hull_points(hull);
	if (points.len == 0) return { };
	Aabb bounds = { points[0], points[0] };
	foreach (point : points)
	{
		bounds.lower_bound = { math::min(bounds.lower_bound.x, point.x), math::min(bounds.lower_bound.y, point.y), math::min(bounds.lower_bound.z, point.z) };
		bounds.upper_bound = { math::max(bounds.upper_bound.x, point.x), math::max(bounds.upper_bound.y, point.y), math::max(bounds.upper_bound.z, point.z) };
	}
	return bounds;
}
