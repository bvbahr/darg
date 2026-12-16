// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// One paved region as one closed triangle mesh whose seams share their vertices, so that a wheel rolls over a seam as
// over a smooth surface (D-PZVM2FTP3H7WUILL): each slab's top as a fan from its centre over its corners and every
// corner of the others that lies on its edges, the same at its bottom, and walls under the edges no other slab shares.
// The profiles joined to the region follow the slabs, with the slabs' walls left out under each joined face
// (D-7RFQ2PGYNX7YMBXQ). Plain data with no world behind it.
module darg::sim::paving_mesh;

import darg::sim::course;
import darg::sim::frame;
import darg::sim::paving_geometry;
import darg::sim::paving_join;
import darg::sim::paving_slab;
import std::collections::list;
import std::math;

// Indices into a mesh's vertices, wound counterclockwise seen from outside.
alias Triangle = int[<3>];

// No vertex made yet.
const int NO_VERTEX = -1;
const sz NONE = paving_slab::NONE;

// A triangle faces upward, as ride surface, when its normal's vertical share is over this (a tenth of a degree).
const float RIDE_SLOPE = 0.001f;

faultdef NO_POINT;

// A region's mesh, in the temporary allocator.
struct Mesh
{
	List{frame::Vec3} vertices;
	List{Triangle} triangles;
	// Each triangle's material, an index into the course's materials.
	List{usz} materials;
	// Each vertex's own vertex at the bottom, made when first needed; NO_VERTEX until then.
	List{int} below;
}

fn void Mesh.init(&self)
{
	self.vertices.tinit();
	self.triangles.tinit();
	self.materials.tinit();
	self.below.tinit();
}

// The mesh's vertex at `q`, added if it has none within SAME_POINT.
fn int Mesh.vertex(&self, frame::Vec3 q)
{
	foreach (i, v : self.vertices)
	{
		if ((v - q).length() <= paving_geometry::SAME_POINT) return (int)i;
	}
	return self.fresh(q);
}

// A new vertex at `q`, apart from any already there.
fn int Mesh.fresh(&self, frame::Vec3 q)
{
	self.vertices.push(q);
	self.below.push(NO_VERTEX);
	return (int)self.vertices.len() - 1;
}

// Vertex `v`'s vertex at height `y`, below it, the same for every slab that shares `v`.
fn int Mesh.under(&self, int v, float y)
{
	if (self.below[v] == NO_VERTEX) self.below[v] = self.fresh(paving_geometry::at_height(self.vertices[v], y));
	return self.below[v];
}

// Adds the triangle, turned to face `out`, of the course material `material`.
fn void Mesh.triangle(&self, Triangle t, frame::Vec3 out, usz material)
{
	frame::Vec3 normal = (self.vertices[t.y] - self.vertices[t.x]).cross(self.vertices[t.z] - self.vertices[t.x]);
	self.triangles.push(normal.dot(out) >= 0.0f ? t : (Triangle) { t.x, t.z, t.y });
	self.materials.push(material);
}

// The region's vertices along each joint's toe, in order from one end of the toe to the other: at the top, and under each
// of them at the bottom. Joint `k`'s run is `starts[k]` to `starts[k + 1]` of both lists. A toe's neighbouring faces
// take these as the vertices of the edge they share with it, so that no search by distance decides which vertices the
// seam holds.
struct Ridges
{
	List{int} top;
	List{int} bottom;
	List{sz} starts;
}

// The slab walls under the toes of the joined faces, each the edge `from` to `to` of a slab's outline under the toe of
// joint `joint`.
struct Wall
{
	sz joint;
	int from;
	int to;
}

// Each slab's outline, as its top's vertices in order, and where each slab's starts.
struct Outlines
{
	List{int} vertices;
	List{sz} starts;
}

fn int[] Outlines.ring(&self, sz m) => self.vertices.array_view()[self.starts[m]:self.starts[m + 1] - self.starts[m]];

// Builds the region of `members` (slabs) with the profiles joined into it (`joints`) into `mesh`, and names the
// profiles in `profiles`, each once, in the order of their first joint. Refused where a toe's slabs do not meet end to
// end along it.
fn void? build_region(Slabs* slabs, Slab[] members, Joint[] joints, Mesh* mesh, List{sz}* profiles)
{
	mesh.init();
	List{frame::Vec3} corners;
	List{frame::Vec3} seams;
	corners.tinit();
	seams.tinit();
	foreach (&s : members) corners.push_all(&s.corners);
	foreach (j : joints)
	{
		if (!profiles.contains(j.element)) profiles.push(j.element);
		corners.push_all(&j.top);
		seams.push(j.top[0]);
		seams.push(j.top[1]);
	}
	Outlines outlines = outline_slabs(mesh, members, corners.array_view());
	keep_pinches_apart(mesh, &outlines);
	keep_seams_whole(slabs, members, &outlines, mesh)!;
	keep_in_one_piece(slabs, members, &outlines, mesh)!;
	List{Wall} walls;
	walls.tinit();
	foreach (m, &s : members)
	{
		sz index = (sz)m;
		frame::Vec3 centre = s.centre();
		int top = mesh.vertex(centre);
		int bottom = mesh.vertex(paving_geometry::at_height(centre, s.bottom));
		int[] ring = outlines.ring(index);
		foreach (k, a : ring)
		{
			int b = ring[(k + 1) % ring.len];
			mesh.triangle({ top, a, b }, frame::UP, s.material);
			int a_low = mesh.under(a, s.bottom);
			int b_low = mesh.under(b, s.bottom);
			mesh.triangle({ bottom, a_low, b_low }, -frame::UP, s.material);
			if (is_seam(&outlines, index, a, b)) continue;
			frame::Vec3 middle = (mesh.vertices[a] + mesh.vertices[b]) / 2.0f;
			sz toe = toe_of(seams.array_view(), middle);
			if (toe != NONE)
			{
				walls.push({ .joint = toe, .from = a, .to = b });
				continue;
			}
			frame::Vec3 flat = paving_geometry::at_height(middle - centre, 0.0f);
			frame::Vec3 out = flat / flat.length();
			mesh.triangle({ a, b, b_low }, out, s.material);
			mesh.triangle({ a, b_low, a_low }, out, s.material);
		}
	}
	List{Joint} seated;
	seated.tinit();
	Ridges ridges;
	ridges.top.tinit();
	ridges.bottom.tinit();
	ridges.starts.tinit();
	ridges.starts.push(0);
	foreach (k, j : joints)
	{
		seated.push(seat(mesh, j));
		List{int} chain;
		chain.tinit();
		if (!ridge(mesh, walls.array_view(), (sz)k, seated[k], &chain))
		{
			return slabs.refuse_element(
				j.element,
				"its toe's slabs do not meet end to end along it: the walls its face replaces are not one chain of the region's edges from one end of the toe to the other"
			)~;
		}
		ridges.top.push_all(chain.array_view());
		foreach (v : chain) ridges.bottom.push(mesh.below[v]);
		ridges.starts.push(ridges.top.len());
	}
	foreach (e : profiles)
	{
		sz first = mesh.triangles.len();
		add_profile(slabs.course, mesh, e, seated.array_view(), &ridges);
		@pool()
		{
			paving_join::keep_clear_of_hulls(slabs, e, emitted_triangles(mesh, first))!;
		};
	}
	@pool()
	{
		paving_join::keep_ride_surface_clear(slabs, members[0].element, ride_triangles(mesh))!;
	};
}

// The points, three to a triangle, of the mesh's upward-facing triangles: the surface a wheel can drive on.
fn frame::Vec3[] ride_triangles(Mesh* mesh)
{
	List{frame::Vec3} points;
	points.tinit();
	foreach (t : mesh.triangles)
	{
		frame::Vec3 normal = (mesh.vertices[t.y] - mesh.vertices[t.x]).cross(mesh.vertices[t.z] - mesh.vertices[t.x]);
		if (!(normal.y > normal.length() * RIDE_SLOPE)) continue;
		points.push(mesh.vertices[t.x]);
		points.push(mesh.vertices[t.y]);
		points.push(mesh.vertices[t.z]);
	}
	return points.array_view();
}

// The points, three to a triangle, of the triangles of the mesh from `first` on: exactly those emitted for a profile.
fn frame::Vec3[] emitted_triangles(Mesh* mesh, sz first)
{
	List{frame::Vec3} points;
	points.tinit();
	for (sz t = first; t < mesh.triangles.len(); t++)
	{
		for (sz k = 0; k < 3; k++) points.push(mesh.vertices[mesh.triangles[t][k]]);
	}
	return points.array_view();
}

// Each slab's outline: its corners in order, and between two the corners of the others that lie on that edge, so a
// seam's two sides share their vertices.
fn Outlines outline_slabs(Mesh* mesh, Slab[] members, frame::Vec3[] corners)
{
	Outlines outlines;
	outlines.vertices.tinit();
	outlines.starts.tinit();
	foreach (&s : members)
	{
		outlines.starts.push(outlines.vertices.len());
		for (sz k = 0; k < 4; k++)
		{
			frame::Vec3 from = s.corners[k];
			frame::Vec3 to = s.corners[(k + 1) % 4];
			outlines.vertices.push(mesh.vertex(from));
			float t = 0.0f;
			while (try next = next_on_edge(corners, from, to, t))
			{
				outlines.vertices.push(mesh.vertex(next));
				t = (next - from).dot(to - from) / (to - from).length();
			}
		}
	}
	outlines.starts.push(outlines.vertices.len());
	return outlines;
}

// The nearest of `points` on the edge `from` to `to` more than SAME_POINT past `t` (a distance along the edge from
// `from`) and more than SAME_POINT short of `to`. The distances are compared as they are, in metres, and not as
// products of lengths, whose rounding is wider than the margin they are held to.
fn frame::Vec3? next_on_edge(frame::Vec3[] points, frame::Vec3 from, frame::Vec3 to, float t)
{
	float along = (to - from).length();
	frame::Vec3 direction = (to - from) / along;
	frame::Vec3 best;
	float best_t = along;
	bool found = false;
	foreach (corner : points)
	{
		if (paving_geometry::off_line(from, direction, corner) > paving_geometry::SAME_POINT) continue;
		float u = (corner - from).dot(direction);
		if (!(u > t + paving_geometry::SAME_POINT && u < best_t - paving_geometry::SAME_POINT)) continue;
		best = corner;
		best_t = u;
		found = true;
	}
	if (!found) return NO_POINT~;
	return best;
}

// Another slab's outline runs from `b` to `a`: the edge is a seam inside the region.
fn bool is_seam(Outlines* outlines, sz m, int a, int b)
{
	for (sz other = 0; other < outlines.starts.len() - 1; other++)
	{
		if (other == m) continue;
		int[] ring = outlines.ring(other);
		foreach (k, v : ring)
		{
			if (v == b && ring[(k + 1) % ring.len] == a) return true;
		}
	}
	return false;
}

// Two slabs that meet edge to edge, as the slabs were written (the adjacency that made them a region), share a seam:
// every edge of one's outline that lies along the other's top edge runs back along it in the other's outline, between
// the same vertices. Slabs whose edges meet within SAME_POINT but whose corners there weld otherwise, to other slabs'
// or not at all, would stand as closed solids that touch and share nothing, each keeping the wall that faces the
// other, and the closure check would accept them. Which of a slab's edges an outline's edge lies along, and where, is
// read off the slab as written, not off the welded vertices, which a weld may move. Refused by name, never closed by
// tolerance.
fn void? keep_seams_whole(Slabs* slabs, Slab[] members, Outlines* outlines, Mesh* mesh)
{
	foreach (m, &slab : members)
	{
		foreach (n, &other : members)
		{
			if (n == m || !paving_slab::share_edge(slab, other)) continue;
			int[] ring = outlines.ring((sz)m);
			foreach (k, a : ring)
			{
				int b = ring[(k + 1) % ring.len];
				frame::Vec3 middle = (mesh.vertices[a] + mesh.vertices[b]) / 2.0f;
				if (!runs_along(slab, other, middle) || runs_back(outlines.ring((sz)n), a, b)) continue;
				return refuse_unwelded(slabs, slab, other)~;
			}
		}
	}
}

// The slabs that are neighbours and ended in different pieces of the region's mesh, for whatever reason the weld of their
// corners failed in: the invariant the check above holds to some shapes of, held to all of them. The region's slabs are
// one piece, joined where their outlines share a vertex.
fn void? keep_in_one_piece(Slabs* slabs, Slab[] members, Outlines* outlines, Mesh* mesh)
{
	sz[] group = mem::talloc_array(sz, (sz)members.len);
	foreach (i, &g : group) *g = (sz)i;
	sz[] owner = mem::talloc_array(sz, mesh.vertices.len());
	foreach (&o : owner) *o = NONE;
	for (sz m = 0; m < (sz)members.len; m++)
	{
		foreach (v : outlines.ring(m))
		{
			if (owner[v] == NONE)
			{
				owner[v] = m;
				continue;
			}
			sz a = group_root(group, owner[v]);
			sz b = group_root(group, m);
			group[math::max(a, b)] = math::min(a, b);
		}
	}
	foreach (m, &slab : members)
	{
		foreach (n, &other : members)
		{
			if (n <= m || !paving_slab::share_edge(slab, other) || group_root(group, (sz)m) == group_root(group, (sz)n)) continue;
			return refuse_unwelded(slabs, slab, other)~;
		}
	}
}

fn fault refuse_unwelded(Slabs* slabs, Slab* slab, Slab* other)
{
	return slabs.refuse_element(
		slab.element,
		"meets \"%s\" edge to edge, but its corners there are further than %g m from that one's, so no seam joins them: they would stand as two closed solids side by side",
		slabs.id_of(other.element),
		paving_geometry::SAME_POINT
	);
}

// The point `p`, taken to be on an edge of `slab`'s top, is where that edge runs along an edge of `other`'s top.
fn bool runs_along(Slab* slab, Slab* other, frame::Vec3 p)
{
	sz k = edge_nearest(slab, p);
	frame::Vec3 from = slab.corners[k];
	frame::Vec3 to = slab.corners[(k + 1) % 4];
	frame::Vec3 direction = (to - from) / (to - from).length();
	float at = (p - from).dot(direction);
	for (sz l = 0; l < 4; l++)
	{
		frame::Vec3 q = other.corners[l];
		frame::Vec3 r = other.corners[(l + 1) % 4];
		if (!(paving_geometry::run_along(from, to, q, r) > paving_geometry::SAME_POINT)) continue;
		float tq = (q - from).dot(direction);
		float tr = (r - from).dot(direction);
		if (at > math::max(0.0f, math::min(tq, tr)) && at < math::min((to - from).length(), math::max(tq, tr))) return true;
	}
	return false;
}

// The index of the slab's top edge that `p` is nearest to, along its length.
fn sz edge_nearest(Slab* slab, frame::Vec3 p)
{
	sz nearest = 0;
	float least = course::MAX_EXTENT;
	for (sz k = 0; k < 4; k++)
	{
		frame::Vec3 from = slab.corners[k];
		frame::Vec3 edge = slab.corners[(k + 1) % 4] - from;
		frame::Vec3 direction = edge / edge.length();
		float at = (p - from).dot(direction);
		float off = paving_geometry::off_line(from, direction, p);
		if (at < -paving_geometry::SAME_POINT || at > edge.length() + paving_geometry::SAME_POINT || !(off < least)) continue;
		nearest = k;
		least = off;
	}
	return nearest;
}

// An outline runs from vertex `b` to vertex `a`.
fn bool runs_back(int[] ring, int a, int b)
{
	foreach (k, v : ring)
	{
		if (v == b && ring[(k + 1) % ring.len] == a) return true;
	}
	return false;
}

// Two slabs that touch only at a corner on the region's edge, as two tiles do diagonally beside a gap, would carry both
// their walls down that corner: an edge of four triangles, which is no closed solid. Round each outline vertex, the
// slabs joined by seams through it share it, and every other such group gets a copy of its own at the same point.
fn void keep_pinches_apart(Mesh* mesh, Outlines* outlines)
{
	sz count = mesh.vertices.len();
	sz slab_count = outlines.starts.len() - 1;
	for (int v = 0; v < (int)count; v++)
	{
		List{sz} around;
		around.tinit();
		for (sz m = 0; m < slab_count; m++)
		{
			if (passes_through(outlines.ring(m), v)) around.push(m);
		}
		sz[] group = mem::talloc_array(sz, around.len());
		foreach (i, &g : group) *g = (sz)i;
		for (sz i = 0; i < around.len(); i++)
		{
			for (sz j = i + 1; j < around.len(); j++)
			{
				if (!seam_through(outlines, around[i], around[j], v)) continue;
				sz ri = group_root(group, i);
				sz rj = group_root(group, j);
				group[math::max(ri, rj)] = math::min(ri, rj);
			}
		}
		for (sz i = 1; i < around.len(); i++)
		{
			if (group_root(group, i) != i) continue;
			int copy = mesh.fresh(mesh.vertices[v]);
			for (sz j = 0; j < around.len(); j++)
			{
				if (group_root(group, j) != i) continue;
				for (sz k = outlines.starts[around[j]]; k < outlines.starts[around[j] + 1]; k++)
				{
					if (outlines.vertices[k] == v) outlines.vertices[k] = copy;
				}
			}
		}
	}
}

fn bool passes_through(int[] ring, int v)
{
	foreach (w : ring)
	{
		if (w == v) return true;
	}
	return false;
}

fn sz group_root(sz[] group, sz i)
{
	sz r = i;
	while (group[r] != r) r = group[r];
	return r;
}

// Slabs `m` and `n` share a seam that ends at vertex `v`.
fn bool seam_through(Outlines* outlines, sz m, sz n, int v)
{
	int[] ring = outlines.ring(m);
	int[] other = outlines.ring(n);
	foreach (k, a : ring)
	{
		int b = ring[(k + 1) % ring.len];
		if (a != v && b != v) continue;
		foreach (l, c : other)
		{
			if (c == b && other[(l + 1) % other.len] == a) return true;
		}
	}
	return false;
}

// The joint whose face stands against the wall under the slab edge whose middle is `middle`, or NONE: `seams` holds the
// ends of the joints' upper edges, two to a joint.
fn sz toe_of(frame::Vec3[] seams, frame::Vec3 middle)
{
	for (sz i = 0; i < (sz)seams.len / 2; i++)
	{
		frame::Vec3 from = seams[2 * i];
		frame::Vec3 to = seams[2 * i + 1];
		frame::Vec3 direction = (to - from) / (to - from).length();
		float along = (middle - from).dot(direction);
		if (paving_geometry::off_line(from, direction, middle) <= paving_geometry::SAME_POINT && along > 0.0f && along < (to - from).length()) return i;
	}
	return NONE;
}

// Joint `j` with its toe's corners where the region's vertices are: slabs a hair apart share one vertex at a seam (the
// weld distance), and the top's and the bottom's under it, which the first slab to need them placed, are the slabs'. The
// toe's edges are then the region's own, whichever slab the toe's own corners were snapped to.
fn Joint seat(Mesh* mesh, Joint j)
{
	Joint seated = j;
	for (sz side = 0; side < 2; side++)
	{
		int v = mesh.vertex(j.top[side]);
		seated.top[side] = mesh.vertices[v];
		seated.bottom[side] = mesh.vertices[mesh.under(v, j.bottom[side])].y;
	}
	return seated;
}

// The region's top vertices along joint `k`'s toe, from its first seated end to its second, in `chain`; whether they are
// one chain: the very walls its face replaces, laid end to end by vertex identity. Anything that leaves a wall unused,
// or does not run from one end to the other, is no seam the face can be closed against.
fn bool ridge(Mesh* mesh, Wall[] walls, sz k, Joint j, List{int}* chain)
{
	sz first = NONE;
	sz last = NONE;
	foreach (v, below : mesh.below)
	{
		if (below == NO_VERTEX) continue;
		if (paving_geometry::same_point(mesh.vertices[v], j.top[0])) first = (sz)v;
		if (paving_geometry::same_point(mesh.vertices[v], j.top[1])) last = (sz)v;
	}
	if (first == NONE || last == NONE) return false;
	bool[] taken = mem::temp_array(bool, (sz)walls.len);
	int here = (int)first;
	chain.push(here);
	bool moved = true;
	while (moved)
	{
		moved = false;
		foreach (w, wall : walls)
		{
			if (wall.joint != k || taken[w] || (wall.from != here && wall.to != here)) continue;
			taken[w] = true;
			here = wall.from == here ? wall.to : wall.from;
			chain.push(here);
			moved = true;
			break;
		}
	}
	bool all = here == (int)last;
	foreach (w, wall : walls) all = all && (wall.joint != k || taken[w]);
	return all;
}

// The corners of profile `e`'s solid with each joined face's four snapped to the slabs' vertices.
fn frame::Vec3[] snapped_solid(course::Course* course, sz e, Joint[] joints)
{
	frame::Vec3[] corners = paving_geometry::solid(course, course.elements.get_ref(e));
	sz n = (sz)corners.len / 2;
	foreach (j : joints)
	{
		if (j.element != e) continue;
		sz up = paving_geometry::upper_end(corners, n, j.face);
		sz down = up == j.face ? (j.face + 1) % n : j.face;
		for (sz side = 0; side < 2; side++)
		{
			corners[side * n + up] = j.top[side];
			corners[side * n + down] = paving_geometry::at_height(j.top[side], j.bottom[side]);
		}
	}
	return corners;
}

// Triangulates the faces of profile `e`'s solid other than those joined into the region: each as a fan from its centre
// over its corners and every vertex of the region that lies on its edges, so that it shares its seams with the slabs' as
// they do with each other.
//
// An edge a face shares with a joined face is the toe's: it takes the region's vertices along the toe (`ridges`), and no
// search decides which.
fn void add_profile(course::Course* course, Mesh* mesh, sz e, Joint[] joints, Ridges* ridges)
{
	frame::Vec3[] corners = snapped_solid(course, e, joints);
	sz n = (sz)corners.len / 2;
	frame::Vec3 inside;
	foreach (q : corners) inside += q / (float)corners.len;
	for (sz face = 0; face < n + 2; face++)
	{
		bool joined = false;
		foreach (j : joints) joined = joined || j.element == e && j.face == face;
		if (joined) continue;
		List{int} ring;
		ring.tinit();
		frame::Vec3[] outline = paving_geometry::face_outline(corners, n, face);
		foreach (k, from : outline)
		{
			frame::Vec3 to = outline[(k + 1) % outline.len];
			int[] along_toe = toe_run(joints, ridges, e, from, to);
			if (along_toe.len > 0)
			{
				ring.push_all(along_toe);
				continue;
			}
			int seated = toe_corner(joints, ridges, e, from);
			ring.push(seated != NO_VERTEX ? seated : mesh.vertex(from));
			float t = 0.0f;
			while (try next = next_on_edge(mesh.vertices.array_view(), from, to, t))
			{
				ring.push(mesh.vertex(next));
				t = (next - from).dot(to - from) / (to - from).length();
			}
		}
		frame::Vec3 centre;
		foreach (q : outline) centre += q / (float)outline.len;
		int hub = mesh.vertex(centre);
		foreach (k, a : ring) mesh.triangle({ hub, a, ring[(k + 1) % ring.len()] }, centre - inside, course.elements.get_ref(e).material);
	}
}

// The vertices along the edge `from` to `to` if it is the top or the bottom of a toe of profile `e`, either way round,
// from `from` up to but not `to`; none otherwise.
fn int[] toe_run(Joint[] joints, Ridges* ridges, sz e, frame::Vec3 from, frame::Vec3 to)
{
	List{int} run;
	run.tinit();
	foreach (k, j : joints)
	{
		if (j.element != e) continue;
		frame::Vec3[2] lower = { paving_geometry::at_height(j.top[0], j.bottom[0]), paving_geometry::at_height(j.top[1], j.bottom[1]) };
		sz first = ridges.starts[k];
		sz last = ridges.starts[k + 1] - 1;
		for (sz edge = 0; edge < 4; edge++)
		{
			frame::Vec3[2] line = edge < 2 ? j.top : lower;
			bool forward = edge % 2 == 0;
			if (!(paving_geometry::same_point(from, forward ? line[0] : line[1]) && paving_geometry::same_point(to, forward ? line[1] : line[0]))) continue;
			List{int}* along = edge < 2 ? &ridges.top : &ridges.bottom;
			if (forward)
			{
				for (sz i = first; i < last; i++) run.push((*along)[i]);
			}
			else
			{
				for (sz i = 0; i < last - first; i++) run.push((*along)[last - i]);
			}
		}
	}
	return run.array_view();
}

// The vertex at corner `q` of a toe of profile `e`, or NO_VERTEX if `q` is none of a toe's four.
fn int toe_corner(Joint[] joints, Ridges* ridges, sz e, frame::Vec3 q)
{
	foreach (k, j : joints)
	{
		if (j.element != e) continue;
		sz last = ridges.starts[k + 1] - 1;
		if (paving_geometry::same_point(q, j.top[0])) return ridges.top[ridges.starts[k]];
		if (paving_geometry::same_point(q, j.top[1])) return ridges.top[last];
		if (paving_geometry::same_point(q, paving_geometry::at_height(j.top[0], j.bottom[0]))) return ridges.bottom[ridges.starts[k]];
		if (paving_geometry::same_point(q, paving_geometry::at_height(j.top[1], j.bottom[1]))) return ridges.bottom[last];
	}
	return NO_VERTEX;
}

// Every edge of the triangles over `vertex_count` vertices is crossed once each way, so the mesh is closed, wound one
// way and has no edge of three triangles or more, and no triangle has a vertex twice. Counted from each vertex's
// outgoing edges, in one pass.
fn bool closed(Triangle[] triangles, sz vertex_count)
{
	sz[] first = mem::temp_array(sz, vertex_count + 1);
	foreach (t : triangles)
	{
		for (sz k = 0; k < 3; k++) first[corner(t, k) + 1]++;
	}
	for (sz v = 0; v < vertex_count; v++) first[v + 1] += first[v];
	sz[] fill = mem::temp_array(sz, vertex_count + 1);
	fill[..] = first[..];
	int[] to = mem::talloc_array(int, (sz)triangles.len * 3);
	foreach (t : triangles)
	{
		for (sz k = 0; k < 3; k++)
		{
			int a = corner(t, k);
			to[fill[a]] = corner(t, (k + 1) % 3);
			fill[a]++;
		}
	}
	foreach (t : triangles)
	{
		if (t.x == t.y || t.y == t.z || t.z == t.x) return false;
		for (sz k = 0; k < 3; k++)
		{
			int a = corner(t, k);
			int b = corner(t, (k + 1) % 3);
			sz forward = 0;
			for (sz i = first[a]; i < first[a + 1]; i++)
			{
				if (to[i] == b) forward++;
			}
			sz back = 0;
			for (sz i = first[b]; i < first[b + 1]; i++)
			{
				if (to[i] == a) back++;
			}
			if (forward != 1 || back != 1) return false;
		}
	}
	return true;
}

fn int corner(Triangle t, sz k) => k == 0 ? t.x : k == 1 ? t.y : t.z;
