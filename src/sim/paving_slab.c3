// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The level boxes of a course (its slabs) and which of them are one paved region: slabs whose tops meet edge to edge
// at one height (D-PZVM2FTP3H7WUILL). A slab is found from its box's world corners however the box is turned, so one
// rolled over or on its side is a slab if its level face is.
module darg::sim::paving_slab;

import darg::sim::content;
import darg::sim::course;
import darg::sim::frame;
import darg::sim::paving_geometry;
import darg::sim::pose;
import std::collections::list;
import std::math;

// No slab, no face and no region.
const sz NONE = -1;

// A level box: its top's corners in order round it, the corners of its bottom, each as the box has it in the world and
// each under the top's corner of the same index, and the heights of its faces.
struct Slab
{
	sz element; // into the course's elements
	usz material;
	frame::Vec3[4] corners;
	frame::Vec3[4] bottoms;
	float top;
	float bottom;
}

// The slabs of a course, which of them are one region, and what a refusal of the course says. A slab's `parent` leads
// to the first slab of its region, whose own parent it is, and `sizes` holds at a region's first slab how many slabs it
// has.
struct Slabs
{
	course::Course* course;
	content::Refusal* refusal;
	Slab[] slabs;
	sz[] parent;
	sz[] sizes;
}

// Refuses the course for the element at `index`: `course: <file>: <path>: <what>`.
fn fault Slabs.refuse_element(&self, sz index, String format, args...)
{
	String what = string::tformat(format, ...args);
	return self.refusal.refuse("course: %s: %s", self.course.place(self.course.elements.get_ref(index).origin), what);
}

// The id of the element at `index`.
fn String Slabs.id_of(&self, sz index) => self.course.elements.get_ref(index).id.str();

fn sz Slabs.root(&self, sz i)
{
	sz r = i;
	while (self.parent[r] != r) r = self.parent[r];
	return r;
}

// How many slabs are rooted at `r`.
fn sz Slabs.size_of(&self, sz r) => self.sizes[r];

// Finds the slabs of `course`, each its own region until `Slabs.merge_regions` joins them. The temporary allocator
// holds them.
fn Slabs find_slabs(course::Course* course, content::Refusal* refusal)
{
	List{Slab} found;
	found.tinit();
	for (sz i = 0; i < course.elements.len(); i++)
	{
		Slab slab;
		if (slab_of(course, i, &slab)) found.push(slab);
	}
	Slabs slabs = { .course = course, .refusal = refusal, .slabs = found.array_view() };
	slabs.parent = mem::talloc_array(sz, (sz)slabs.slabs.len);
	slabs.sizes = mem::talloc_array(sz, (sz)slabs.slabs.len);
	foreach (i, &slab : slabs.slabs)
	{
		slabs.parent[i] = (sz)i;
		slabs.sizes[i] = 1;
	}
	return slabs;
}

// Joins the slabs that meet edge to edge at one height into regions, each rooted at its first slab. Refused where two
// slabs at one height overlap, or meet edge to edge but differ in thickness, as neither can be one closed slab.
fn void? Slabs.merge_regions(&self)
{
	for (sz a = 0; a < (sz)self.slabs.len; a++)
	{
		for (sz b = a + 1; b < (sz)self.slabs.len; b++)
		{
			Slab* sa = &self.slabs[a];
			Slab* sb = &self.slabs[b];
			if (math::abs(sa.top - sb.top) > paving_geometry::SAME_POINT) continue;
			if (overlap(sa, sb))
			{
				return self.refuse_element(sa.element, "overlaps element \"%s\" at the height of its top: level boxes at one height meet edge to edge or not at all", self.id_of(sb.element))~;
			}
			if (!share_edge(sa, sb)) continue;
			if (math::abs(sa.bottom - sb.bottom) > paving_geometry::SAME_POINT)
			{
				return self.refuse_element(
					sa.element,
					"meets element \"%s\" edge to edge at its top, but its bottom is at %g m and that one's at %g m: a paved region is one slab thick",
					self.id_of(sb.element),
					sa.bottom,
					sb.bottom
				)~;
			}
			sz ra = self.root(a);
			sz rb = self.root(b);
			self.parent[math::max(ra, rb)] = math::min(ra, rb);
		}
	}
	// Each slab then points at its region's first, which knows how many there are.
	foreach (&size : self.sizes) *size = 0;
	for (sz i = 0; i < (sz)self.slabs.len; i++)
	{
		self.parent[i] = self.root(i);
		self.sizes[self.parent[i]]++;
	}
}

// The corner of the box's bottom, at its lowest height, that is straight below the top's corner `corner`, to within
// SAME_POINT: a slab's sides are upright, as the prism a slab is taken for is. A box turned a hair off level has its top
// level to the weld and its bottom a long way from under it.
fn bool bottom_under(pose::Transform transform, frame::Vec3[] points, frame::Vec3 corner, float low, frame::Vec3* found)
{
	foreach (q : points)
	{
		frame::Vec3 p = paving_geometry::world_point(transform, q);
		if (math::abs(p.y - low) <= paving_geometry::SAME_POINT && paving_geometry::at_height(p - corner, 0.0f).length() <= paving_geometry::SAME_POINT)
		{
			*found = p;
			return true;
		}
	}
	return false;
}

// Element `index` as a level box, if it is one: a box whose upper face has all its corners at the box's highest point
// in the world, whichever local axis that face is across, and whose sides are upright. A box that is not, however near
// level, is a hull like any other.
fn bool slab_of(course::Course* course, sz index, Slab* slab)
{
	course::Element* e = course.elements.get_ref(index);
	if (e.shape.kind != BOX) return false;
	frame::Vec3[] points = course.points_of(e.shape);
	float high = paving_geometry::world_point(e.transform, points[0]).y;
	float low = high;
	foreach (q : points)
	{
		float y = paving_geometry::world_point(e.transform, q).y;
		high = math::max(high, y);
		low = math::min(low, y);
	}
	frame::Vec3[4] corners = upper_face(e.transform, points);
	frame::Vec3[4] bottoms;
	foreach (k, corner : corners)
	{
		if (high - corner.y > paving_geometry::SAME_POINT || !bottom_under(e.transform, points, corner, low, &bottoms[k])) return false;
	}
	*slab = { .element = index, .material = e.material, .corners = corners, .bottoms = bottoms, .top = high, .bottom = low };
	return true;
}

// The world corners of the face of a box (its corner `points` about `transform`) whose outward normal points most
// nearly up, wound as face_corners winds them.
fn frame::Vec3[4] upper_face(pose::Transform transform, frame::Vec3[] points)
{
	sz best = 0;
	float up = -2.0f;
	for (sz face = 0; face < 6; face++)
	{
		frame::Vec3 normal = transform.rotation.rotate_vec3(on_face(face, 0.0f, 0.0f));
		if (normal.y > up)
		{
			best = face;
			up = normal.y;
		}
	}
	return face_corners(transform, points, best);
}

// A point of the unit box: on face `face` (across local axis face / 2, on its negative side for an even face) at (u, v)
// along the other two axes in order.
fn frame::Vec3 on_face(sz face, float u, float v)
{
	float side = face % 2 == 0 ? -1.0f : 1.0f;
	switch (face / 2)
	{
		case 0:  return { side, u, v };
		case 1:  return { u, side, v };
		default: return { u, v, side };
	}
}

// The world corners of a box's face `face`. Seen from above they run round the face the one way every slab's do, an
// upright box's top's, so that two slabs cross a seam they share in opposite directions.
fn frame::Vec3[4] face_corners(pose::Transform transform, frame::Vec3[] points, sz face)
{
	frame::Vec3 h;
	foreach (q : points) h = { math::max(h.x, q.x), math::max(h.y, q.y), math::max(h.z, q.z) };
	float[<2>][4] around = { { -1.0f, -1.0f }, { -1.0f, 1.0f }, { 1.0f, 1.0f }, { 1.0f, -1.0f } };
	frame::Vec3[4] corners;
	for (sz k = 0; k < 4; k++) corners[k] = paving_geometry::world_point(transform, on_face(face, around[k].x, around[k].y) * h);
	if ((corners[1] - corners[0]).cross(corners[2] - corners[1]).y < 0.0f) return corners;
	return { corners[0], corners[3], corners[2], corners[1] };
}

// The tops overlap over more than a seam: no edge of either separates them (seen from above).
fn bool overlap(Slab* a, Slab* b)
{
	Slab*[2] both = { a, b };
	foreach (slab : both)
	{
		for (sz k = 0; k < 4; k++)
		{
			frame::Vec3 edge = slab.corners[(k + 1) % 4] - slab.corners[k];
			frame::Vec3 axis = { -edge.z, 0.0f, edge.x };
			float[<2>] ra = paving_geometry::extent(&a.corners, axis);
			float[<2>] rb = paving_geometry::extent(&b.corners, axis);
			if (math::min(ra.y, rb.y) - math::max(ra.x, rb.x) <= paving_geometry::SAME_POINT * axis.length()) return false;
		}
	}
	return true;
}

// Some edge of one top runs along some edge of the other for more than a point.
fn bool share_edge(Slab* a, Slab* b)
{
	for (sz i = 0; i < 4; i++)
	{
		for (sz k = 0; k < 4; k++)
		{
			if (paving_geometry::run_along(a.corners[i], a.corners[(i + 1) % 4], b.corners[k], b.corners[(k + 1) % 4]) > paving_geometry::SAME_POINT) return true;
		}
	}
	return false;
}

// How far the slab's top edges run along the segment `from` to `to`.
fn float Slab.along_edge(&self, frame::Vec3 from, frame::Vec3 to)
{
	float along = 0.0f;
	for (sz m = 0; m < 4; m++) along += paving_geometry::run_along(from, to, self.corners[m], self.corners[(m + 1) % 4]);
	return along;
}

fn frame::Vec3 Slab.centre(&self) => (self.corners[0] + self.corners[1] + self.corners[2] + self.corners[3]) / 4.0f;

// The slab as a prism like a profile's: its top's corners, then its bottom's, each as the box has them in the world.
fn frame::Vec3[] Slab.solid(&self)
{
	frame::Vec3[] corners = mem::talloc_array(frame::Vec3, 8);
	for (sz k = 0; k < 4; k++)
	{
		corners[k] = self.corners[k];
		corners[4 + k] = self.bottoms[k];
	}
	return corners;
}
