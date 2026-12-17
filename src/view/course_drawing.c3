// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// What the course looks like, as plain triangles: each hull from the points that built it, each paved region from the
// triangles its collision mesh holds (D-LP6OOQFXMUU32H5P), so what is drawn is what collides. The static elements and
// the paving come in one mesh a material, the markers in one a colour, both in the world's frame; every target and prop
// is a mesh of its own in its body's frame, placed each frame at the pose the simulation recorded for it, between its
// last two steps. No GPU is behind it, so a test can hold the drawing against the course and the simulation; the app
// uploads each part once and asks for the frame's draws.
module darg::view::course_drawing;

import darg::physics;
import darg::sim::content;
import darg::sim::course;
import darg::sim::frame;
import darg::sim::paving;
import darg::sim::pose;
import darg::sim::sim;
import darg::sim::solid;
import darg::view::colour;
import darg::view::mesh;
import darg::view::scene;
import darg::view::transform;
import std::collections::list;
import std::math;

// What a part is placed by.
enum Follows
{
	NOTHING, // its triangles are in the world's frame already
	TARGET, // the pose of the course's target `index`
	PROP, // the pose of the course's prop `index`
}

// Flat-shaded triangles, three vertices each and no vertex shared, in the layout of mesh::Mesh.
struct Triangles
{
	List{float} vertices;
	List{uint} indices;
	mesh::Bounds bounds;
}

fn void Triangles.init(&self)
{
	self.vertices.init(mem);
	self.indices.init(mem);
}

fn void Triangles.free(&self)
{
	self.vertices.free();
	self.indices.free();
}

// The triangles as a mesh, valid until `self` grows or is freed.
fn mesh::Mesh Triangles.mesh(&self) => { .vertices = self.vertices.array_view(), .indices = self.indices.array_view(), .bounds = self.bounds };

fn sz Triangles.count(&self) => self.indices.len() / 3;

// Appends the triangle `a`, `b`, `c`, wound counter-clockwise seen from outside, with its own flat normal.
fn void Triangles.add(&self, frame::Vec3 a, frame::Vec3 b, frame::Vec3 c)
{
	frame::Vec3 normal = (b - a).cross(c - a);
	float length = normal.length();
	if (length > 0.0f) normal /= length;
	self.add_facing(a, b, c, normal);
}

fn void Triangles.add_facing(&self, frame::Vec3 a, frame::Vec3 b, frame::Vec3 c, frame::Vec3 normal)
{
	frame::Vec3[3] corners = { a, b, c };
	foreach (corner : corners)
	{
		if (self.vertices.len() == 0) self.bounds = { corner, corner };
		self.bounds.min = { math::min(self.bounds.min.x, corner.x), math::min(self.bounds.min.y, corner.y), math::min(self.bounds.min.z, corner.z) };
		self.bounds.max = { math::max(self.bounds.max.x, corner.x), math::max(self.bounds.max.y, corner.y), math::max(self.bounds.max.z, corner.z) };
		self.indices.push((uint)(self.vertices.len() / (sz)mesh::FLOATS_PER_VERTEX));
		self.vertices.push(corner.x);
		self.vertices.push(corner.y);
		self.vertices.push(corner.z);
		self.vertices.push(normal.x);
		self.vertices.push(normal.y);
		self.vertices.push(normal.z);
	}
}

// Appends the faces of `hull`, each a fan of triangles, placed by `at`.
fn void Triangles.add_hull(&self, physics::HullData* hull, pose::Transform at)
{
	physics::Vec3[] points = physics::hull_points(hull);
	for (int face = 0; face < hull.face_count; face++)
	{
		@pool()
		{
			int[] corners = physics::hull_face_corners(hull, face);
			frame::Vec3 normal = at.rotation.rotate_vec3(solid::vec_from_box3d(physics::hull_face_plane(hull, face).normal));
			for (usz i = 1; i + 1 < corners.len; i++)
			{
				frame::Vec3 a = placed(points[corners[0]], at);
				frame::Vec3 b = placed(points[corners[i]], at);
				frame::Vec3 c = placed(points[corners[i + 1]], at);
				// The face's plane says which way is out, and a triangle is wound to face that way whatever order the
				// half-edges walk the face in.
				bool backwards = (b - a).cross(c - a).dot(normal) < 0.0f;
				self.add_facing(a, backwards ? c : b, backwards ? b : c, normal);
			}
		};
	}
}

fn frame::Vec3 placed(physics::Vec3 point, pose::Transform at) => at.rotation.rotate_vec3(solid::vec_from_box3d(point)) + at.position;

// One mesh of the course and how it is drawn.
struct Part
{
	Triangles triangles;
	frame::Vec3 colour; // linear light: the course authors its colours on screen, and they are decoded once, as built
	bool gridded;
	Follows follows;
	sz index; // of the target or prop the part follows
}

struct Drawing
{
	List{Part} parts;
}

fn void Drawing.free(&self)
{
	foreach (&part : self.parts) part.triangles.free();
	self.parts.free();
}

// Builds the drawing of `course` into `drawing`, which must be empty, and false, with the reason in `refusal`, if a shape's
// points make no hull. The paving is made again from the course as the simulation made it, so the regions drawn are
// the regions that collide; `drawing` is then empty.
fn bool build(course::Course* course, Drawing* drawing, content::Refusal* refusal)
{
	refusal.len = 0;
	*drawing = { };
	drawing.parts.init(mem);
	paving::Paving paved;
	paved.init();
	defer paved.free();
	if (!paving::pave(course, &paved, refusal) || !add_all(course, &paved, drawing, refusal))
	{
		drawing.free();
		*drawing = { };
		return false;
	}
	return true;
}

fn bool add_all(course::Course* course, paving::Paving* paved, Drawing* drawing, content::Refusal* refusal)
{
	// The static elements and the paving, a mesh to each material.
	foreach (m, &material : course.materials)
	{
		Part part = { .colour = colour::vec3_to_linear(material.color), .gridded = true };
		part.triangles.init();
		foreach (e, &element : course.elements)
		{
			if (element.material != (usz)m || paved.region_of[e] != paving::NO_REGION) continue;
			if (!add_shape(course, element.shape, element.transform, &part.triangles))
			{
				part.triangles.free();
				return no_hull(course, element.origin, refusal);
			}
		}
		foreach (&region : paved.regions)
		{
			frame::Vec3[] vertices = paved.vertices_of(*region);
			foreach (t, triangle : paved.triangles_of(*region))
			{
				if (paved.materials_of(*region)[t] != (usz)m) continue;
				part.triangles.add(vertices[triangle.x], vertices[triangle.y], vertices[triangle.z]);
			}
		}
		keep(drawing, part);
	}
	// The markers, a mesh to each colour.
	foreach (i, &marker : course.markers)
	{
		bool first = true;
		for (sz k = 0; k < i; k++) first = first && course.markers[k].color != marker.color;
		if (!first) continue;
		Part part = { .colour = colour::vec3_to_linear(marker.color) };
		part.triangles.init();
		foreach (&same : course.markers.array_view()[i..])
		{
			if (same.color != marker.color) continue;
			if (!add_shape(course, same.shape, same.transform, &part.triangles))
			{
				part.triangles.free();
				return no_hull(course, same.origin, refusal);
			}
		}
		keep(drawing, part);
	}
	// The moving bodies, each in its own frame.
	foreach (i, &target : course.targets)
	{
		Part part = { .colour = colour::vec3_to_linear(course.materials[(sz)target.material].color), .follows = TARGET, .index = i };
		part.triangles.init();
		if (!add_shape(course, target.shape, pose::IDENTITY, &part.triangles))
		{
			part.triangles.free();
			return no_hull(course, target.origin, refusal);
		}
		keep(drawing, part);
	}
	foreach (i, &prop : course.props)
	{
		Part part = { .colour = colour::vec3_to_linear(course.materials[(sz)prop.material].color), .follows = PROP, .index = i };
		part.triangles.init();
		if (!add_shape(course, prop.shape, pose::IDENTITY, &part.triangles))
		{
			part.triangles.free();
			return no_hull(course, prop.origin, refusal);
		}
		keep(drawing, part);
	}
	return true;
}

// Keeps `part` if it has triangles, and frees it if it has none.
fn void keep(Drawing* drawing, Part part)
{
	if (part.triangles.count() == 0)
	{
		part.triangles.free();
		return;
	}
	drawing.parts.push(part);
}

fn bool no_hull(course::Course* course, course::Origin origin, content::Refusal* refusal)
{
	(void)refusal.refuse("course: %s: the shape's points make no hull to draw", course.place(origin));
	return false;
}

// Appends the hull of `shape`'s points, placed by `at`; false if the points make no hull.
fn bool add_shape(course::Course* course, course::Shape shape, pose::Transform at, Triangles* triangles)
{
	@pool()
	{
		frame::Vec3[] points = course.points_of(shape);
		physics::Vec3[] corners = mem::talloc_array(physics::Vec3, points.len);
		foreach (i, p : points) corners[i] = solid::vec_to_box3d(p);
		physics::HullData* hull = physics::create_hull(corners.ptr, (CInt)corners.len, (CInt)course::MAX_HULL_POINTS);
		if (!hull) return false;
		defer physics::destroy_hull(hull);
		triangles.add_hull(hull, at);
		return true;
	};
}

// The pose a part is drawn at: none for a part whose triangles are in the world's frame already, and for a target or a
// prop its body's pose `alpha` of the way from the step before the latest to the latest.
fn pose::Transform Part.pose(&self, sim::Sim* sim, float alpha)
{
	switch (self.follows)
	{
		case NOTHING: return pose::IDENTITY;
		case TARGET:  return sim.course.targets[self.index].pose.between(alpha);
		case PROP:    return sim.course.props[self.index].pose.between(alpha);
	}
}

// The draws of one frame, in the temporary allocator: the part `i` is drawn with the mesh `mesh_ids[i]` the renderer holds
// it as, at `alpha` of the way between the simulation's last two steps.
fn scene::Draw[] Drawing.draws(&self, sim::Sim* sim, float alpha, usz[] mesh_ids)
{
	scene::Draw[] draws = mem::talloc_array(scene::Draw, self.parts.len());
	foreach (i, &part : self.parts)
	{
		draws[i] = {
			.mesh = mesh_ids[i],
			.placement = transform::plain(part.pose(sim, alpha), { 1.0f, 1.0f, 1.0f }),
			.colour = colour::opaque(part.colour),
			.gridded = part.gridded,
		};
	}
	return draws;
}
