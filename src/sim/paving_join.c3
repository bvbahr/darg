// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The profiles that stand flush against a paved region, which are built into the region's mesh (D-7RFQ2PGYNX7YMBXQ):
// Box3D rests a wheel on a mesh one slop shallower than on a hull, so a hull's toe at a mesh's edge would drop it 5 mm.
// A profile either meets a region as one closed solid can, or meets none, and every other contact is refused by name.
module darg::sim::paving_join;

import darg::sim::course;
import darg::sim::frame;
import darg::sim::paving_geometry;
import darg::sim::paving_slab;
import std::collections::list;
import std::math;

const sz NONE = paving_slab::NONE;

// A face of a profile's solid that stands flush against a region's edge: the profile's `face`th side face, its upper
// edge along the top of a slab of the region rooted at slab `root`.
//
// The face's four corners are snapped to where the slabs' own vertices are, exactly: its upper edge's ends onto the
// slabs' top edge (or their corner, when one is as near as the join's tolerance), its lower edge's straight below at
// the slabs' bottom. The join accepts a face within a tolerance in each direction, and the mesh welds vertices by
// distance in all three; snapping makes the seam closed by construction.
struct Joint
{
	sz element; // into the course's elements
	sz root; // the slab at the root of the region
	sz face;
	frame::Vec3[2] top;
	float[2] bottom;
}

// Finds the faces that every profile of the course stands flush against a region with, and refuses what the course
// cannot join: a profile that meets a region any other way, two regions, or a region together with a slab of none.
// A profile that meets only slabs of no region stays a hull against hulls. The temporary allocator holds them.
fn List{Joint}? find_joints(Slabs* slabs)
{
	List{Joint} joints;
	joints.tinit();
	for (sz i = 0; i < slabs.course.elements.len(); i++)
	{
		if (slabs.course.elements.get_ref(i).shape.kind != PROFILE) continue;
		join(slabs, i, &joints)!;
	}
	keep_joined_apart(slabs, joints.array_view())!;
	keep_clear_of_regions(slabs, joints.array_view())!;
	return joints;
}

// Classifies every contact profile element `i` makes with slab tops and adds the faces that stand flush against a
// region (two slabs or more) to `joints`. A contact is an edge of the profile across its width, level at a slab's
// height and along the slab's top edge with the slab on the other side from the profile. Against a region it needs a
// vertical face of the profile straight down from the edge to the region's bottom, covering all of the edge.
fn void? join(Slabs* slabs, sz i, List{Joint}* joints)
{
	course::Element* e = slabs.course.elements.get_ref(i);
	frame::Vec3[] corners = paving_geometry::solid(slabs.course, e);
	sz n = (sz)corners.len / 2;
	frame::Vec3 centre;
	foreach (q : corners) centre += q / (float)corners.len;
	sz region = NONE;
	bool alone = false;
	for (sz v = 0; v < n; v++)
	{
		frame::Vec3[2] top = { corners[v], corners[n + v] };
		if (math::abs(top[0].y - top[1].y) > paving_geometry::SAME_POINT) continue;
		frame::Vec3 across = paving_geometry::across(top[0], top[1]);
		float side = (centre - top[0]).dot(across);
		sz wall = wall_face(corners, n, v);
		float flush = 0.0f;
		float stranded = 0.0f;
		sz contact = NONE;
		List{sz} against;
		against.tinit();
		for (sz s = 0; s < (sz)slabs.slabs.len; s++)
		{
			Slab* slab = &slabs.slabs[s];
			if (math::abs(slab.top - top[0].y) > paving_geometry::SAME_POINT) continue;
			if (!((slab.centre() - top[0]).dot(across) * side < 0.0f)) continue;
			float along = slab.along_edge(top[0], top[1]);
			if (!(along > paving_geometry::SAME_POINT)) continue;
			if (slabs.size_of(slabs.root(s)) <= 1)
			{
				stranded += along;
				continue;
			}
			if (contact != NONE && slabs.root(contact) != slabs.root(s)) return slabs.refuse_element(i, "meets two paved regions along one edge")~;
			contact = s;
			against.push(s);
			flush += along;
			if (wall == NONE) return slabs.refuse_element(i, "its edge at the top of \"%s\" has no vertical face under it: it cannot stand flush against the slab's end", slabs.id_of(slab.element))~;
			sz low = wall == v ? (v + 1) % n : wall;
			if (math::abs(corners[low].y - slab.bottom) > paving_geometry::SAME_POINT || math::abs(corners[n + low].y - slab.bottom) > paving_geometry::SAME_POINT)
			{
				return slabs.refuse_element(
					i,
					"its face at the top of \"%s\" reaches %g m, but the slab's bottom is at %g m: a profile's face against a paved region is as thick as the region",
					slabs.id_of(slab.element),
					corners[low].y,
					slab.bottom
				)~;
			}
		}
		if (contact != NONE && stranded > paving_geometry::SAME_POINT)
		{
			return slabs.refuse_element(i, "its edge meets a paved region and a slab of none: the mesh would step against the hull")~;
		}
		if (contact == NONE)
		{
			alone = alone || stranded > paving_geometry::SAME_POINT;
			continue;
		}
		float width = (top[1] - top[0]).length();
		if (math::abs(flush - width) > paving_geometry::SAME_POINT)
		{
			return slabs.refuse_element(i, "its face at the top of a paved region is %g m along, but only %g m of it stands against the region's edge", width, flush)~;
		}
		if (region != NONE && region != slabs.root(contact)) return slabs.refuse_element(i, "meets two paved regions")~;
		region = slabs.root(contact);
		Snap first = snapped(slabs, against.array_view(), top[0], top[1], top[0]);
		Snap second = snapped(slabs, against.array_view(), top[0], top[1], top[1]);
		joints.push({ .element = i, .root = region, .face = wall, .top = { first.point, second.point }, .bottom = { first.bottom, second.bottom } });
	}
	if (alone && region != NONE) return slabs.refuse_element(i, "meets a paved region and a slab of none: the mesh would step against the hull")~;
}

// Where a joint's face meets a region's top edge: the point on it, and the bottom of the slab it is on.
struct Snap
{
	frame::Vec3 point;
	float bottom;
}

// The point of the top edges of the slabs `against` (indices into the slabs) that run along the segment `from` to
// `to`, nearest to `p`, and that slab's bottom: a slab's corner where `p` is past the edge's end, so that a corner is
// never missed by a hair.
fn Snap snapped(Slabs* slabs, sz[] against, frame::Vec3 from, frame::Vec3 to, frame::Vec3 p)
{
	Snap best = { .point = p, .bottom = 0.0f };
	float nearest = course::MAX_EXTENT;
	foreach (s : against)
	{
		Slab* slab = &slabs.slabs[s];
		for (sz m = 0; m < 4; m++)
		{
			frame::Vec3 q = slab.corners[m];
			frame::Vec3 r = slab.corners[(m + 1) % 4];
			if (!(paving_geometry::run_along(from, to, q, r) > paving_geometry::SAME_POINT)) continue;
			float t = math::clamp((p - q).dot(r - q) / (r - q).dot(r - q), 0.0f, 1.0f);
			frame::Vec3 at = t <= 0.0f ? q : t >= 1.0f ? r : q + (r - q) * t;
			if (!((at - p).length() < nearest)) continue;
			best = { .point = at, .bottom = slab.bottom };
			nearest = (at - p).length();
		}
	}
	return best;
}

// The outline's segment next to point `v` that is a vertical face under it, or NONE: one whose other end is straight
// below `v` at both sides of the width. The segment is named by its first point.
fn sz wall_face(frame::Vec3[] corners, sz n, sz v)
{
	sz[2] neighbours = { (v + 1) % n, (v + n - 1) % n };
	foreach (w : neighbours)
	{
		if (corners[w].y < corners[v].y - paving_geometry::SAME_POINT && paving_geometry::level_below(corners[v], corners[w]) && paving_geometry::level_below(corners[n + v], corners[n + w]))
		{
			return w == (v + 1) % n ? v : w;
		}
	}
	return NONE;
}

// Two joined profiles must stand apart: where their solids touch, their side faces coincide and share vertices in a
// mesh that would carry four triangles on an edge. Written as one wider profile they are one solid.
fn void? keep_joined_apart(Slabs* slabs, Joint[] joints)
{
	for (sz a = 0; a < (sz)joints.len; a++)
	{
		for (sz b = a + 1; b < (sz)joints.len; b++)
		{
			if (joints[a].root != joints[b].root || joints[a].element == joints[b].element) continue;
			@pool()
			{
				frame::Vec3[] first = paving_geometry::solid(slabs.course, slabs.course.elements.get_ref(joints[a].element));
				frame::Vec3[] second = paving_geometry::solid(slabs.course, slabs.course.elements.get_ref(joints[b].element));
				if (!paving_geometry::separated(first, second, paving_geometry::SAME_POINT))
				{
					return slabs.refuse_element(joints[b].element, "touches profile \"%s\", which is joined to the same paved region: write one profile", slabs.id_of(joints[a].element))~;
				}
			};
		}
	}
}

// Every contact a profile makes with a paved region is one of its joints. A profile keeps clear of the slabs of every
// region it is not joined to, and a joined profile meets its region's slabs only at its toe: it overlaps no slab's
// volume and touches none it does not stand against. Touching one along a face, a line or at a point would put the
// profile's own edge on the slab's, where the mesh carries the profile's faces and the slab's walls on one edge: four
// triangles. This looks at the solids and not at the joints found, so a contact that found no toe is not missed. Slabs
// of no region are hulls like the profiles, and a profile that is joined keeps off them as well (`keep_clear_of_hulls`,
// once the mesh has snapped its toes). Every comparison is made in scratch of its own, and only of the slabs whose
// bounds come near the profile's.
fn void? keep_clear_of_regions(Slabs* slabs, Joint[] joints)
{
	// The joints are in the order of their profiles' elements.
	sz next = 0;
	for (sz i = 0; i < slabs.course.elements.len(); i++)
	{
		course::Element* e = slabs.course.elements.get_ref(i);
		if (e.shape.kind != PROFILE) continue;
		sz first = next;
		while (next < (sz)joints.len && joints[next].element == i) next++;
		Joint[] mine = joints[first:next - first];
		@pool()
		{
			frame::Vec3[] profile = paving_geometry::solid(slabs.course, e);
			for (sz s = 0; s < (sz)slabs.slabs.len; s++)
			{
				@pool()
				{
					if (slabs.size_of(slabs.root(s)) <= 1 || !comes_near(profile, slabs.slabs[s].solid())) continue;
					keep_clear_of(slabs, i, profile, mine, s)!;
				};
			}
		};
	}
}

// The profile `e` as the mesh emits it rests on every slab of no region it touches or touches none: `triangles` (three
// points to each) are what the physics will see, and not the solid the course wrote, which may be a tolerance off it, nor
// a hull of chosen corners, which leaves out the vertices a fan reaches. Nothing else is read: the support too is
// judged on these points, so that no snap or fan makes a contact never looked at.
fn void? keep_clear_of_hulls(Slabs* slabs, sz e, frame::Vec3[] triangles)
{
	for (sz s = 0; s < (sz)slabs.slabs.len; s++)
	{
		if (slabs.size_of(slabs.root(s)) > 1) continue;
		@pool()
		{
			Slab* slab = &slabs.slabs[s];
			frame::Vec3[] box = slab.solid();
			if (!comes_near(triangles, box) || supports(slab, triangles)) continue;
			for (sz k = 0; k + 2 < (sz)triangles.len; k += 3)
			{
				if (paving_geometry::triangle_apart_from_box(triangles[k], triangles[k + 1], triangles[k + 2], box, paving_geometry::SAME_POINT)) continue;
				return slabs.refuse_element(e, "touches slab \"%s\", which is no region's, as well as a paved region: the mesh would step against the hull", slabs.id_of(slab.element))~;
			}
		};
	}
}

// The bounds of the points of two solids come within SAME_POINT of each other along every axis of the world: a quick
// test that leaves out what cannot touch.
fn bool comes_near(frame::Vec3[] profile, frame::Vec3[] slab)
{
	frame::Vec3 low = profile[0];
	frame::Vec3 high = profile[0];
	foreach (q : profile)
	{
		low = { math::min(low.x, q.x), math::min(low.y, q.y), math::min(low.z, q.z) };
		high = { math::max(high.x, q.x), math::max(high.y, q.y), math::max(high.z, q.z) };
	}
	frame::Vec3 slab_low = slab[0];
	frame::Vec3 slab_high = slab[0];
	foreach (q : slab)
	{
		slab_low = { math::min(slab_low.x, q.x), math::min(slab_low.y, q.y), math::min(slab_low.z, q.z) };
		slab_high = { math::max(slab_high.x, q.x), math::max(slab_high.y, q.y), math::max(slab_high.z, q.z) };
	}
	float near = paving_geometry::SAME_POINT;
	return low.x <= slab_high.x + near && slab_low.x <= high.x + near && low.y <= slab_high.y + near && slab_low.y <= high.y + near && low.z <= slab_high.z + near && slab_low.z <= high.z + near;
}

// A slab that is no region's holds the profile whose emitted `triangles` (three points to each) these are up only if every
// vertex is inside the slab's four side planes and above its floor's plane, and no triangle facing up at all (any positive
// share of the slab's up) has a vertex below its top face's plane: the box is convex, so the profile then lies in its
// side-and-floor prism and its top stays under the ride surface, and whatever of the profile is buried there harms
// neither. Any other contact with a paved region is a hull against a mesh. All of it is plane tests from the slab's own
// oriented box, to within SAME_POINT.
//
// `keep_ride_surface_clear` is the other half and holds every slab of none, support or not, against every region's ride
// surface; it cannot stand in for the third condition. It tests by SAT with a margin along a triangle's normal, and a
// face nearly vertical or nearly flat to the slab's top enters it by far less along that normal than the slab rises
// over the profile's toe, while the plane test here has no such blind spot.
fn bool supports(Slab* slab, frame::Vec3[] triangles)
{
	frame::Vec3 up = (slab.corners[1] - slab.corners[0]).cross(slab.corners[2] - slab.corners[1]);
	up = (up.y < 0.0f ? -up : up) / up.length();
	foreach (p : triangles)
	{
		if (!inside_sides(slab, p) || (p - slab.bottoms[0]).dot(up) < -paving_geometry::SAME_POINT) return false;
	}
	for (sz k = 0; k + 2 < (sz)triangles.len; k += 3)
	{
		frame::Vec3 normal = (triangles[k + 1] - triangles[k]).cross(triangles[k + 2] - triangles[k]);
		if (!(normal.dot(up) > 0.0f)) continue;
		for (sz m = k; m < k + 3; m++)
		{
			if ((triangles[m] - slab.corners[0]).dot(up) < -paving_geometry::SAME_POINT) return false;
		}
	}
	return true;
}

// No slab of none is entered by the ride surface of the region whose first member is element `region`: `ride` holds the upward-facing
// triangles of the region's finished mesh, joined profiles included (three points to each), and a slab that any of them
// enters by more than SAME_POINT rises through what a wheel drives on, whether it holds a profile up or not. A slab
// under the region, touching only its bottoms and walls, is no part of this.
fn void? keep_ride_surface_clear(Slabs* slabs, sz region, frame::Vec3[] ride)
{
	for (sz s = 0; s < (sz)slabs.slabs.len; s++)
	{
		if (slabs.size_of(slabs.root(s)) > 1) continue;
		@pool()
		{
			Slab* slab = &slabs.slabs[s];
			frame::Vec3[] box = slab.solid();
			if (!comes_near(ride, box)) continue;
			for (sz k = 0; k + 2 < (sz)ride.len; k += 3)
			{
				if (paving_geometry::triangle_apart_from_box(ride[k], ride[k + 1], ride[k + 2], box, -paving_geometry::SAME_POINT)) continue;
				return slabs.refuse_element(slab.element, "rises through the ride surface of the paved region of \"%s\"", slabs.id_of(region))~;
			}
		};
	}
}

// The point `p` is on the inner side of each of the slab's four side planes, each through a top edge and the bottom
// corner under its start, to within SAME_POINT.
fn bool inside_sides(Slab* slab, frame::Vec3 p)
{
	frame::Vec3 centre = slab.centre() + (slab.bottoms[0] + slab.bottoms[1] + slab.bottoms[2] + slab.bottoms[3]) / 4.0f;
	centre = centre / 2.0f;
	for (sz k = 0; k < 4; k++)
	{
		frame::Vec3 from = slab.corners[k];
		frame::Vec3 out = (slab.corners[(k + 1) % 4] - from).cross(slab.bottoms[k] - from);
		out = out.dot(from - centre) < 0.0f ? -out : out;
		if ((p - from).dot(out) / out.length() > paving_geometry::SAME_POINT) return false;
	}
	return true;
}

// Profile element `i`, whose solid is `profile` and whose joints are `mine`, meets slab `s` as the rules above allow.
fn void? keep_clear_of(Slabs* slabs, sz i, frame::Vec3[] profile, Joint[] mine, sz s)
{
	Slab* slab = &slabs.slabs[s];
	sz root = slabs.root(s);
	bool joined = false;
	bool toe = false;
	foreach (j : mine)
	{
		if (j.root != root) continue;
		joined = true;
		toe = toe || math::abs(slab.top - j.top[0].y) <= paving_geometry::SAME_POINT && slab.along_edge(j.top[0], j.top[1]) > paving_geometry::SAME_POINT;
	}
	@pool()
	{
		frame::Vec3[] prism = slab.solid();
		bool overlapping = !paving_geometry::separated(profile, prism, -paving_geometry::SAME_POINT);
		bool touching = !paving_geometry::separated(profile, prism, paving_geometry::SAME_POINT);
		if (!joined && touching)
		{
			return slabs.refuse_element(i, "touches slab \"%s\" of a paved region without standing flush against its edge", slabs.id_of(slab.element))~;
		}
		else if (joined && overlapping)
		{
			return slabs.refuse_element(i, "overlaps slab \"%s\" of its paved region", slabs.id_of(slab.element))~;
		}
		else if (joined && !toe && touching)
		{
			return slabs.refuse_element(i, "touches slab \"%s\" of its paved region beside its toe", slabs.id_of(slab.element))~;
		}
	};
}
