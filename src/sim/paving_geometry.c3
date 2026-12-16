// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The plain geometry paving is made of: points, segments along a line, and whether two prisms are apart. All of it is
// pure and takes what it needs, so each part is read and tested on its own.
//
// Positions within course::MAX_EXTENT are f32 and 3e-5 m apart at worst, so two points closer than SAME_POINT are one
// point as written; the mesh welds them. Whatever welding by distance leaves unsure is refused, not closed by a
// tolerance (D-7RFQ2PGYNX7YMBXQ).
module darg::sim::paving_geometry;

import darg::sim::course;
import darg::sim::frame;
import darg::sim::pose;
import std::collections::list;
import std::math;

// Points closer than this are one point, and tops closer in height are at one height: far above the f32 rounding of
// positions within course::MAX_EXTENT (3e-5 m), far below anything written.
const float SAME_POINT = 0.0001f;

fn frame::Vec3 at_height(frame::Vec3 p, float y) => { p.x, y, p.z };

// `q`, a point in a body's frame, in the world.
fn frame::Vec3 world_point(pose::Transform transform, frame::Vec3 q) => transform.position + transform.rotation.rotate_vec3(q);

// `a` and `b` are the very same point, as one is copied from the other.
fn bool same_point(frame::Vec3 a, frame::Vec3 b) => a.x == b.x && a.y == b.y && a.z == b.z;

// The world corners of profile `e`'s solid: its outline's points at one side of its width, then the same points at the
// other.
fn frame::Vec3[] solid(course::Course* course, course::Element* e)
{
	frame::Vec3[] points = course.points_of(e.shape);
	frame::Vec3[] corners = mem::talloc_array(frame::Vec3, (sz)points.len);
	foreach (i, q : points) corners[i] = world_point(e.transform, q);
	return corners;
}

// The corners of face `face` of a solid whose first `n` corners are its outline at one side: side `face` is the
// quadrilateral over the outline's segment `face`, and `n` and `n + 1` are the outline itself at either side.
fn frame::Vec3[] face_outline(frame::Vec3[] corners, sz n, sz face)
{
	if (face < n)
	{
		sz next = (face + 1) % n;
		frame::Vec3[] quad = mem::talloc_array(frame::Vec3, 4);
		quad[0] = corners[face];
		quad[1] = corners[next];
		quad[2] = corners[n + next];
		quad[3] = corners[n + face];
		return quad;
	}
	return corners[(face - n) * n:n];
}

// The end of the outline's `k`th segment that is higher in the world, as an index of the first side's points.
fn sz upper_end(frame::Vec3[] corners, sz n, sz k)
{
	sz next = (k + 1) % n;
	return corners[next].y > corners[k].y ? next : k;
}

// `low` is straight below `high`.
fn bool level_below(frame::Vec3 high, frame::Vec3 low) => (frame::Vec3) { high.x - low.x, 0.0f, high.z - low.z }.length() <= SAME_POINT;

// A horizontal direction across the line from `a` to `b`.
fn frame::Vec3 across(frame::Vec3 a, frame::Vec3 b) => (b - a).cross(frame::UP);

// How far `p` is from the line through `from` along the unit `direction`.
fn float off_line(frame::Vec3 from, frame::Vec3 direction, frame::Vec3 p)
{
	frame::Vec3 d = p - from;
	return (d - direction * d.dot(direction)).length();
}

// How far the segment `p` to `q` runs along the segment `from` to `to`: zero unless it lies on its line.
fn float run_along(frame::Vec3 from, frame::Vec3 to, frame::Vec3 p, frame::Vec3 q)
{
	float along = (to - from).length();
	frame::Vec3 direction = (to - from) / along;
	if (off_line(from, direction, p) > SAME_POINT || off_line(from, direction, q) > SAME_POINT) return 0.0f;
	float tp = (p - from).dot(direction);
	float tq = (q - from).dot(direction);
	return math::max(0.0f, math::min(along, math::max(tp, tq)) - math::max(0.0f, math::min(tp, tq)));
}

// The range of `points` along `axis`, lowest then highest.
fn float[<2>] extent(frame::Vec3[] points, frame::Vec3 axis)
{
	float[<2>] range = { points[0].dot(axis), points[0].dot(axis) };
	foreach (q : points) range = { math::min(range.x, q.dot(axis)), math::max(range.y, q.dot(axis)) };
	return range;
}

// The triangle `a`, `b`, `c` and the box `box` (its top's four corners in order round it, then its bottom's, each under
// the top's) are apart by more than `margin`: the triangle's normal, a face normal of the box, or an edge of the triangle
// against an edge of the box separates them.
fn bool triangle_apart_from_box(frame::Vec3 a, frame::Vec3 b, frame::Vec3 c, frame::Vec3[] box, float margin)
{
	frame::Vec3[3] corners = { a, b, c };
	frame::Vec3[] triangle = corners[0:3];
	frame::Vec3[3] triangle_edges = { b - a, c - b, a - c };
	frame::Vec3[3] box_edges = { box[1] - box[0], box[2] - box[1], box[4] - box[0] };
	if (apart_along(triangle, box, triangle_edges[0].cross(triangle_edges[1]), margin)) return true;
	foreach (u : box_edges)
	{
		if (apart_along(triangle, box, u, margin)) return true;
		foreach (t : triangle_edges)
		{
			if (apart_along(triangle, box, t.cross(u), margin)) return true;
		}
	}
	return false;
}

// The two solids, each a prism of its outline across its width (its outline's points at one side, then the same at the
// other), are apart by more than `margin` (a negative margin lets them overlap by that much): some face normal or pair
// of edge directions separates them.
fn bool separated(frame::Vec3[] a, frame::Vec3[] b, float margin)
{
	// Each axis is tested as it is made, and only the two short lists of directions are kept, in a pool of this
	// comparison's own, so a course of many pairs holds no more scratch than one.
	@pool()
	{
		sz na = (sz)a.len / 2;
		sz nb = (sz)b.len / 2;
		List{frame::Vec3} directions_a;
		List{frame::Vec3} directions_b;
		directions_a.tinit();
		directions_b.tinit();
		directions_a.push(a[na] - a[0]);
		directions_b.push(b[nb] - b[0]);
		for (sz k = 0; k < na; k++) directions_a.push(a[(k + 1) % na] - a[k]);
		for (sz k = 0; k < nb; k++) directions_b.push(b[(k + 1) % nb] - b[k]);
		foreach (d : directions_a)
		{
			foreach (f : directions_b)
			{
				if (apart_along(a, b, d.cross(f), margin)) return true;
			}
			foreach (f : directions_a)
			{
				if (apart_along(a, b, d.cross(f), margin)) return true;
			}
		}
		foreach (d : directions_b)
		{
			foreach (f : directions_b)
			{
				if (apart_along(a, b, d.cross(f), margin)) return true;
			}
		}
	};
	return false;
}

// The two solids' ranges along `axis` (any length, none if it is nearly zero) are apart by more than `margin`.
fn bool apart_along(frame::Vec3[] a, frame::Vec3[] b, frame::Vec3 axis, float margin)
{
	if (!(axis.length() > SAME_POINT * SAME_POINT)) return false;
	frame::Vec3 unit = axis / axis.length();
	float[<2>] ra = extent(a, unit);
	float[<2>] rb = extent(b, unit);
	return ra.x > rb.y + margin || rb.x > ra.y + margin;
}
