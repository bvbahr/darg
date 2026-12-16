// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The course's paved regions: level boxes whose tops meet edge to edge at one height, each triangulated as one closed
// mesh whose seams share their vertices (D-PZVM2FTP3H7WUILL). Box3D smooths an edge only between triangles of one mesh;
// where two bodies butt together, a wheel resting a slop deep meets the next one's top edge as a step and is thrown up,
// 8 to 38 cm at road speed. A profile whose toe stands flush against a region's edge, as a kicker at a lane's end
// does, is built into the region's mesh too (D-7RFQ2PGYNX7YMBXQ). The regions are derived from the course as written,
// so its JSON stays the one source, and drawing and collision both come from these triangles, so they cannot disagree.
//
// Plain data with no world behind it: the simulation builds each region into a body, and the renderer draws the same
// triangles.
module darg::sim::paving;

import darg::sim::content;
import darg::sim::course;
import darg::sim::frame;
import darg::sim::paving_join;
import darg::sim::paving_mesh;
import darg::sim::paving_slab;
import std::collections::list;

// One region's slices of the paving's lists.
struct Region
{
	usz first_member;
	usz member_count;
	usz first_vertex;
	usz vertex_count;
	usz first_triangle;
	usz triangle_count;
}

// No region: the element is built alone.
const sz NO_REGION = -1;

// The regions of a course, whose lists the paving owns until `free`.
struct Paving
{
	List{Region} regions;
	// The elements of each region: its slabs in the course's order, then the profiles joined into it; a region is named
	// by its first.
	List{usz} members;
	// Each element's region, or NO_REGION.
	List{sz} region_of;
	List{frame::Vec3} vertices;
	// Index triples into their region's own vertices, wound counterclockwise seen from outside.
	List{paving_mesh::Triangle} triangles;
	// Each triangle's material, as an index into the course's materials.
	List{usz} materials;
}

// Readies an empty paving whose lists live on the heap, until `free`.
fn void Paving.init(&self)
{
	self.regions.init(mem);
	self.members.init(mem);
	self.region_of.init(mem);
	self.vertices.init(mem);
	self.triangles.init(mem);
	self.materials.init(mem);
}

fn void Paving.free(&self)
{
	self.regions.free();
	self.members.free();
	self.region_of.free();
	self.vertices.free();
	self.triangles.free();
	self.materials.free();
}

// The vertices of `region`, which its triangles index.
fn frame::Vec3[] Paving.vertices_of(&self, Region region) => self.vertices.array_view()[region.first_vertex:region.vertex_count];

// The triangles of `region`, and their materials.
fn paving_mesh::Triangle[] Paving.triangles_of(&self, Region region) => self.triangles.array_view()[region.first_triangle:region.triangle_count];

fn usz[] Paving.materials_of(&self, Region region) => self.materials.array_view()[region.first_triangle:region.triangle_count];

// The elements of `region`.
fn usz[] Paving.members_of(&self, Region region) => self.members.array_view()[region.first_member:region.member_count];

// Finds the course's paved regions and triangulates them into `paving`, which a paved one is first freed from. False,
// with the reason in `refusal`, if the course is refused, and the paving is then empty: where level boxes at one height
// overlap, or meet edge to edge but differ in thickness, as neither can be one closed slab; where a profile's edge
// meets a region's top without standing flush against it, which no closed solid could join; and where a mesh built
// does not close.
fn bool pave(course::Course* course, Paving* paving, content::Refusal* refusal)
{
	refusal.len = 0;
	paving.free();
	*paving = { };
	paving.init();
	@pool()
	{
		if (catch pave_regions(course, paving, refusal))
		{
			paving.free();
			*paving = { };
			paving.init();
			return false;
		}
	};
	return true;
}

fn void? pave_regions(course::Course* course, Paving* paving, content::Refusal* refusal)
{
	for (sz i = 0; i < course.elements.len(); i++) paving.region_of.push(NO_REGION);
	Slabs slabs = paving_slab::find_slabs(course, refusal);
	slabs.merge_regions()!;
	List{Joint} joints = paving_join::find_joints(&slabs)!;
	for (sz a = 0; a < (sz)slabs.slabs.len; a++)
	{
		if (slabs.root(a) != a) continue;
		List{Slab} members;
		members.tinit();
		for (sz b = a; b < (sz)slabs.slabs.len; b++)
		{
			if (slabs.root(b) == a) members.push(slabs.slabs[b]);
		}
		if (members.len() < 2) continue;
		List{Joint} own;
		own.tinit();
		foreach (j : joints)
		{
			if (j.root == a) own.push(j);
		}
		add_region(&slabs, members.array_view(), own.array_view(), paving)!;
	}
}

// Builds one region and adds it to `paving`.
fn void? add_region(Slabs* slabs, Slab[] members, Joint[] joints, Paving* paving)
{
	paving_mesh::Mesh mesh;
	List{sz} profiles;
	profiles.tinit();
	paving_mesh::build_region(slabs, members, joints, &mesh, &profiles)!;
	// A last check on whatever was built, for the case nobody has thought of: a mesh that does not close would throw a
	// wheel off its edge.
	if (!paving_mesh::closed(mesh.triangles.array_view(), mesh.vertices.len()))
	{
		return slabs.refuse_element(members[0].element, "paved region of \"%s\" does not close: some edge of its triangles is not shared by exactly two of them", slabs.id_of(members[0].element))~;
	}
	Region region = {
		.first_member = (usz)paving.members.len(),
		.member_count = members.len + (usz)profiles.len(),
		.first_vertex = (usz)paving.vertices.len(),
		.vertex_count = (usz)mesh.vertices.len(),
		.first_triangle = (usz)paving.triangles.len(),
		.triangle_count = (usz)mesh.triangles.len(),
	};
	sz index = paving.regions.len();
	foreach (&s : members)
	{
		paving.members.push((usz)s.element);
		paving.region_of[s.element] = index;
	}
	foreach (e : profiles)
	{
		paving.members.push((usz)e);
		paving.region_of[e] = index;
	}
	paving.vertices.push_all(mesh.vertices.array_view());
	paving.triangles.push_all(mesh.triangles.array_view());
	paving.materials.push_all(mesh.materials.array_view());
	paving.regions.push(region);
}
