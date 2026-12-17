// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// What the course is drawn as (src/view/course_drawing.c3), held against the course and the simulation and never the
// renderer: every drawn triangle faces out and every body's drawing encloses the volume authored for it, every corner of
// a shape is drawn and nothing else is, the paving is drawn as the triangles it collides as, and each target and prop is
// drawn where the simulation recorded it, between its last two steps. The expected numbers are worked out from what the
// course says, not from what the drawing makes.
module darg::tests::course_drawing_tests;

import darg::physics;
import darg::sim::command;
import darg::sim::content;
import darg::sim::course;
import darg::sim::frame;
import darg::sim::paving;
import darg::sim::pose;
import darg::sim::solid;
import std::collections::list;
import darg::tests::fixtures;
import darg::tests::sim_scene;
import darg::view::course_drawing;
import darg::view::mesh;
import darg::view::scene;
import std::io;
import std::math;

alias Scene = sim_scene::Scene;

const usz CRATE = 0;
const usz CONE = 1;
const usz WEDGE = 2;
// What the fixture's bodies hold, from their records: a 0.6 m cube; a frustum of a 0.5 m square base, a 0.2 m square top
// and 0.6 m height, h / 3 (A1 + A2 + sqrt (A1 A2)); a triangular prism 0.8 m by 0.4 m, half of it, over a metre; and the
// mover's 1 m by 1 m by 2 m box.
const float CRATE_VOLUME = 0.216f;
const float CONE_VOLUME = 0.6f / 3.0f * (0.25f + 0.04f + 0.1f);
const float WEDGE_VOLUME = 0.16f;
const float MOVER_VOLUME = 2.0f;
const float VOLUME_TOLERANCE = 1e-4f;
const float CORNER_TOLERANCE = 1e-5f;
const int THROWN_STEPS = 6;

// The fixture, the lanes and the course as shipped.
fn fixtures::CourseTexts[] courses()
{
	fixtures::CourseTexts[] all = mem::talloc_array(fixtures::CourseTexts, 3);
	all[0] = fixtures::fixture_course_texts();
	all[1] = fixtures::lanes_course_texts();
	all[2] = fixtures::shipped_course_texts();
	return all;
}

// The drawing of `course`, which must build.
fn course_drawing::Drawing drawn(course::Course* course)
{
	course_drawing::Drawing drawing;
	content::Refusal refusal;
	assert(course_drawing::build(course, &drawing, &refusal), "the drawing: %s", refusal.message());
	return drawing;
}

fn frame::Vec3 corner(course_drawing::Triangles* triangles, usz index)
{
	float[] v = triangles.vertices.array_view();
	usz at = index * mesh::FLOATS_PER_VERTEX;
	return { v[at], v[at + 1], v[at + 2] };
}

fn frame::Vec3 normal_of(course_drawing::Triangles* triangles, usz index)
{
	float[] v = triangles.vertices.array_view();
	usz at = index * mesh::FLOATS_PER_VERTEX;
	return { v[at + 3], v[at + 4], v[at + 5] };
}

// The volume a closed mesh encloses, by the divergence theorem over its triangles: positive where they are wound outward.
fn float volume_of(course_drawing::Triangles* triangles)
{
	float volume = 0.0f;
	for (usz t = 0; t < (usz)triangles.count(); t++)
	{
		volume += corner(triangles, t * 3).dot(corner(triangles, t * 3 + 1).cross(corner(triangles, t * 3 + 2))) / 6.0f;
	}
	return volume;
}

// The part that follows the target or prop `index`.
fn course_drawing::Part* following(course_drawing::Drawing* drawing, course_drawing::Follows follows, usz index)
{
	foreach (&part : drawing.parts)
	{
		if (part.follows == follows && (usz)part.index == index) return part;
	}
	unreachable("no part follows %s %d", follows, index);
}

// --- what is drawn ------------------------------------------------------------------------------------------------

// A triangle is wound counter-clockwise seen from outside, which is the way its stored normal points, and its normal is
// a unit one. A winding turned the wrong way is a drawing that is inside out and culled away.
fn void every_triangle_is_wound_outward_with_its_own_normal() @test
{
	foreach (texts : courses())
	{
		course::Course course;
		fixtures::read_course(texts, &course);
		defer course.free();
		course_drawing::Drawing drawing = drawn(&course);
		defer drawing.free();
		assert(drawing.parts.len() > 0);
		foreach (&part : drawing.parts)
		{
			for (usz t = 0; t < (usz)part.triangles.count(); t++)
			{
				frame::Vec3 a = corner(&part.triangles, t * 3);
				frame::Vec3 turned = (corner(&part.triangles, t * 3 + 1) - a).cross(corner(&part.triangles, t * 3 + 2) - a);
				frame::Vec3 normal = normal_of(&part.triangles, t * 3);
				assert(math::abs(normal.length() - 1.0f) < 1e-4f, "a normal is %g long", normal.length());
				assert(turned.dot(normal) > 0.0f, "a triangle is wound against its normal");
				for (usz k = 1; k < 3; k++) assert(normal_of(&part.triangles, t * 3 + k) == normal, "a triangle's corners have different normals");
			}
		}
	}
}

struct Expected
{
	course_drawing::Follows follows;
	usz index;
	float volume;
}

// The bodies' drawings are closed and wound outward, so each encloses what its record gives it: the volume of a box,
// of a frustum and of a prism. A face left out, doubled or turned inside out changes it.
fn void each_body_is_drawn_as_the_solid_it_was_authored_as() @test
{
	Scene scene;
	scene.open(fixtures::fixture_course_texts());
	defer scene.close();
	course_drawing::Drawing drawing = drawn(&scene.course);
	defer drawing.free();
	Expected[4] bodies = {
		{ course_drawing::Follows.PROP, CRATE, CRATE_VOLUME },
		{ course_drawing::Follows.PROP, CONE, CONE_VOLUME },
		{ course_drawing::Follows.PROP, WEDGE, WEDGE_VOLUME },
		{ course_drawing::Follows.TARGET, 0, MOVER_VOLUME },
	};
	foreach (body : bodies)
	{
		float volume = volume_of(&following(&drawing, body.follows, body.index).triangles);
		assert(math::abs(volume - body.volume) < VOLUME_TOLERANCE, "%s %d is drawn as %g m3, authored as %g", body.follows, body.index, volume, body.volume);
	}
}

// A shape is drawn at its corners: each of its authored points is a drawn vertex of the part, and every drawn vertex is
// one of them. The bodies are in their own frames; the fixture's marker is in the world's.
fn void every_corner_of_a_shape_is_drawn_and_nothing_else() @test
{
	Scene scene;
	scene.open(fixtures::fixture_course_texts());
	defer scene.close();
	course_drawing::Drawing drawing = drawn(&scene.course);
	defer drawing.free();
	foreach (i, &prop : scene.course.props)
	{
		course_drawing::Part* part = following(&drawing, course_drawing::Follows.PROP, (usz)i);
		assert(drawn_corners_are(&part.triangles, scene.course.points_of(prop.shape)), "prop %d is not drawn at its corners", i);
	}
	course_drawing::Part* mover = following(&drawing, course_drawing::Follows.TARGET, 0);
	assert(drawn_corners_are(&mover.triangles, scene.course.points_of(scene.course.targets[0].shape)), "the target is not drawn at its corners");
	// The marker is placed in the world, in a part of its own colour and not gridded.
	course::Marker* line = &scene.course.markers[0];
	foreach (&part : drawing.parts)
	{
		if (part.follows != course_drawing::Follows.NOTHING || part.gridded) continue;
		assert(part.colour == linear(line.color), "a part that is not gridded is not the marker's colour");
		frame::Vec3[] points = scene.course.points_of(line.shape);
		frame::Vec3[] placed = mem::talloc_array(frame::Vec3, points.len);
		foreach (k, p : points) placed[k] = line.transform.rotation.rotate_vec3(p) + line.transform.position;
		assert(drawn_corners_are(&part.triangles, placed), "the marker is not drawn at its corners");
	}
}

// Whether the vertices drawn are exactly `corners`, up to repeats.
fn bool drawn_corners_are(course_drawing::Triangles* triangles, frame::Vec3[] corners)
{
	usz drawn = (usz)triangles.count() * 3;
	foreach (c : corners)
	{
		bool found = false;
		for (usz i = 0; i < drawn; i++) found = found || (corner(triangles, i) - c).length() < CORNER_TOLERANCE;
		if (!found) return false;
	}
	for (usz i = 0; i < drawn; i++)
	{
		bool known = false;
		foreach (c : corners) known = known || (corner(triangles, i) - c).length() < CORNER_TOLERANCE;
		if (!known) return false;
	}
	return true;
}

// What collides is what is drawn: every triangle of the paving is among the triangles of a gridded part of its material,
// and the elements the paving took in are not drawn a second time.
fn void the_paving_is_drawn_as_the_triangles_it_collides_as() @test
{
	usz paved_anywhere = 0;
	usz loose_anywhere = 0;
	foreach (texts : courses())
	{
		course::Course course;
		fixtures::read_course(texts, &course);
		defer course.free();
		course_drawing::Drawing drawing = drawn(&course);
		defer drawing.free();
		paving::Paving paved;
		paved.init();
		defer paved.free();
		content::Refusal refusal;
		assert(paving::pave(&course, &paved, &refusal), "the paving: %s", refusal.message());
		usz paving_triangles = 0;
		foreach (&region : paved.regions)
		{
			frame::Vec3[] vertices = paved.vertices_of(*region);
			foreach (t, triangle : paved.triangles_of(*region))
			{
				paving_triangles++;
				frame::Vec3 colour = linear(course.materials[(sz)paved.materials_of(*region)[t]].color);
				bool found = false;
				foreach (&part : drawing.parts)
				{
					if (!part.gridded || part.colour != colour) continue;
					for (usz k = 0; k < (usz)part.triangles.count(); k++)
					{
						frame::Vec3 a = corner(&part.triangles, k * 3);
						frame::Vec3 b = corner(&part.triangles, k * 3 + 1);
						frame::Vec3 c = corner(&part.triangles, k * 3 + 2);
						found = found || (a == vertices[triangle.x] && b == vertices[triangle.y] && c == vertices[triangle.z]);
					}
				}
				assert(found, "a paved triangle is not drawn");
			}
		}
		// Each material's part holds exactly the paving's triangles of that material and the hulls of the elements the paving
		// did not take in, no more: an element drawn as itself and as a part of its region is drawn twice. Every corner of
		// those hulls is drawn where the element stands, and no vertex is drawn that is neither a paving vertex nor one.
		foreach (m, &material : course.materials)
		{
			frame::Vec3 shown = linear(material.color);
			course_drawing::Part* part = null;
			usz parts;
			foreach (&candidate : drawing.parts)
			{
				if (!candidate.gridded || candidate.colour != shown) continue;
				part = candidate;
				parts++;
			}
			List{frame::Vec3} allowed;
			allowed.tinit();
			List{Tri} wanted;
			wanted.tinit();
			foreach (&region : paved.regions)
			{
				frame::Vec3[] vertices = paved.vertices_of(*region);
				foreach (t, triangle : paved.triangles_of(*region))
				{
					if (paved.materials_of(*region)[t] != (usz)m) continue;
					wanted.push({ vertices[triangle.x], vertices[triangle.y], vertices[triangle.z] });
					paved_anywhere++;
					allowed.push(vertices[triangle.x]);
					allowed.push(vertices[triangle.y]);
					allowed.push(vertices[triangle.z]);
				}
			}
			foreach (e, &element : course.elements)
			{
				if (element.material != (usz)m || paved.region_of[e] != paving::NO_REGION) continue;
				loose_anywhere++;
				add_hull_triangles(&course, element, &wanted);
				foreach (point : course.points_of(element.shape)) allowed.push(element.transform.rotation.rotate_vec3(point) + element.transform.position);
			}
			usz expected = (usz)wanted.len();
			if (expected == 0)
			{
				assert(parts == 0, "material %d has nothing to draw, and %d parts", m, parts);
				continue;
			}
			assert(parts == 1, "material %d is drawn as %d parts, not one", m, parts);
			assert((usz)part.triangles.count() == expected, "material %d is drawn as %d triangles, the paving and the hulls give %d", m, part.triangles.count(), expected);
			assert(drawn_corners_are(&part.triangles, allowed.array_view()), "material %d's part is not drawn at the corners of its paving and its elements", m);
			// And they are the very triangles, each once: a face drawn twice and another left out has the right count and the
			// right corners, and a hole.
			assert(same_triangles(&part.triangles, wanted.array_view()), "material %d is not drawn as the triangles of its paving and its hulls' faces", m);
		}
	}
	assert(paved_anywhere > 0 && loose_anywhere > 0, "no course has both paving and a loose element, so this holds nothing");
}

struct Tri
{
	frame::Vec3 a, b, c;
}

// Appends the triangles of the element's hull as its faces make them: each face fanned from its first corner and wound
// to face along the plane's normal, placed where the element stands. Worked from Box3D's own faces, not the drawing.
fn void add_hull_triangles(course::Course* course, course::Element* element, List{Tri}* out)
{
	frame::Vec3[] points = course.points_of(element.shape);
	physics::Vec3[] corners = mem::talloc_array(physics::Vec3, points.len);
	foreach (i, p : points) corners[i] = solid::vec_to_box3d(p);
	physics::HullData* hull = physics::create_hull(corners.ptr, (CInt)corners.len, (CInt)course::MAX_HULL_POINTS);
	assert(hull != null, "a shape of the course makes no hull");
	defer physics::destroy_hull(hull);
	physics::Vec3[] vertices = physics::hull_points(hull);
	for (int face = 0; face < hull.face_count; face++)
	{
		int[] ring = physics::hull_face_corners(hull, face);
		frame::Vec3 normal = element.transform.rotation.rotate_vec3(solid::vec_from_box3d(physics::hull_face_plane(hull, face).normal));
		for (usz i = 1; i + 1 < ring.len; i++)
		{
			frame::Vec3 a = element.transform.rotation.rotate_vec3(solid::vec_from_box3d(vertices[ring[0]])) + element.transform.position;
			frame::Vec3 b = element.transform.rotation.rotate_vec3(solid::vec_from_box3d(vertices[ring[i]])) + element.transform.position;
			frame::Vec3 c = element.transform.rotation.rotate_vec3(solid::vec_from_box3d(vertices[ring[i + 1]])) + element.transform.position;
			bool against = (b - a).cross(c - a).dot(normal) < 0.0f;
			out.push(against ? (Tri) { a, c, b } : (Tri) { a, b, c });
		}
	}
}

// Whether `triangle` is the triangle at drawn index `t`, from any of its three corners round, in the same winding.
fn bool is_drawn_triangle(course_drawing::Triangles* triangles, usz t, Tri wanted)
{
	frame::Vec3[3] drawn = { corner(triangles, t * 3), corner(triangles, t * 3 + 1), corner(triangles, t * 3 + 2) };
	frame::Vec3[3] want = { wanted.a, wanted.b, wanted.c };
	for (usz turn = 0; turn < 3; turn++)
	{
		bool same = true;
		for (usz k = 0; k < 3; k++) same = same && (drawn[k] - want[(k + turn) % 3]).length() < CORNER_TOLERANCE * 10.0f;
		if (same) return true;
	}
	return false;
}

// Whether the drawn triangles are `wanted`, each exactly once and in any order.
fn bool same_triangles(course_drawing::Triangles* triangles, Tri[] wanted)
{
	usz count = (usz)triangles.count();
	if (count != wanted.len) return false;
	bool[] taken = mem::talloc_array(bool, (sz)count);
	foreach (&flag : taken) *flag = false;
	foreach (&tri : wanted)
	{
		bool found = false;
		for (usz t = 0; t < count && !found; t++)
		{
			if (taken[t] || !is_drawn_triangle(triangles, t, *tri)) continue;
			taken[t] = true;
			found = true;
		}
		if (!found) return false;
	}
	return true;
}

// The linear light of a colour authored on screen, worked out here from the sRGB formula: the 0.04045 break and the 2.4
// power, which a plain gamma of 2.2 or none at all does not give.
fn float linear_of(float channel) => channel <= 0.04045f ? channel / 12.92f : math::pow((channel + 0.055f) / 1.055f, 2.4f);

fn frame::Vec3 linear(frame::Vec3 screen) => { linear_of(screen.x), linear_of(screen.y), linear_of(screen.z) };

// The parts of the fixture: a part for each of its materials that has triangles, the marker's, the target's and the
// three props'; each body's colour is its material's.
fn void the_parts_are_the_materials_the_markers_the_targets_and_the_props() @test
{
	Scene scene;
	scene.open(fixtures::fixture_course_texts());
	defer scene.close();
	course_drawing::Drawing drawing = drawn(&scene.course);
	defer drawing.free();
	usz gridded, markers, targets, props;
	foreach (&part : drawing.parts)
	{
		switch (part.follows)
		{
			case NOTHING:
				if (part.gridded)
				{
					gridded++;
				}
				else
				{
					markers++;
				}
			case TARGET: targets++;
			case PROP:   props++;
		}
	}
	assert(gridded == 2 && markers == 1 && targets == 1 && props == 3, "%d gridded, %d marker, %d target, %d prop parts", gridded, markers, targets, props);
	foreach (i, &prop : scene.course.props)
	{
		course_drawing::Part* part = following(&drawing, course_drawing::Follows.PROP, (usz)i);
		assert(part.colour == linear(scene.course.materials[(sz)prop.material].color) && !part.gridded, "prop %d is not its material's colour", i);
	}
}

// The course authors its colours as they look on screen, and the renderer lights linear light: the shipped dry asphalt,
// (0.42, 0.42, 0.43) on screen, is about (0.1473, 0.1473, 0.1549) in linear light by the sRGB formula worked out by hand,
// and that is what is drawn, not the 0.42 the file says.
fn void the_courses_colours_reach_the_renderer_as_linear_light() @test
{
	Scene scene;
	scene.open(fixtures::shipped_course_texts(), "s5a_standing_runup");
	defer scene.close();
	course_drawing::Drawing drawing = drawn(&scene.course);
	defer drawing.free();
	usz[] ids = mem::talloc_array(usz, drawing.parts.len());
	foreach (i, &p : drawing.parts) ids[i] = (usz)i;
	scene::Draw[] draws = drawing.draws(&scene.sim, 0.5f, ids);
	usz asphalt;
	foreach (i, &part : drawing.parts)
	{
		if (!part.gridded || math::abs(draws[i].colour.r - 0.1473f) > 1e-3f) continue;
		assert(math::abs(
			draws[i].colour.g - 0.1473f
		) < 1e-3f && math::abs(draws[i].colour.b - 0.1549f) < 1e-3f && draws[i].colour.a == 1.0f, "the dry asphalt is drawn as (%g, %g, %g)", draws[i].colour.r, draws[i].colour.g, draws[i].colour.b);
		asphalt++;
	}
	assert(asphalt == 1, "%d parts are drawn as the dry asphalt, not one", asphalt);
	// A marker is decoded as the materials are: the fixture's line is a screen 0.95, which is 0.890 in linear light.
	course::Course fixture;
	fixtures::read_course(fixtures::fixture_course_texts(), &fixture);
	defer fixture.free();
	course_drawing::Drawing lines = drawn(&fixture);
	defer lines.free();
	usz found;
	foreach (&part : lines.parts)
	{
		if (part.follows != course_drawing::Follows.NOTHING || part.gridded) continue;
		assert(math::abs(part.colour.x - 0.890f) < 1e-3f, "the marker is drawn as %g, a screen 0.95 is 0.890 in linear light", part.colour.x);
		found++;
	}
	assert(found == 1);
}

// --- poses --------------------------------------------------------------------------------------------------------

fn float position_gap(frame::Vec3 a, frame::Vec3 b) => (a - b).length();

// Part `i` of the drawing's draws, at `alpha`.
fn pose::Transform drawn_at(course_drawing::Drawing* drawing, Scene* scene, usz part, float alpha)
{
	usz[] ids = mem::talloc_array(usz, drawing.parts.len());
	foreach (i, &p : drawing.parts) ids[i] = (usz)i + 100;
	scene::Draw[] draws = drawing.draws(&scene.sim, alpha, ids);
	assert(draws[part].mesh == part + 100, "part %d is drawn with the mesh of part %d", part, draws[part].mesh - 100);
	return draws[part].placement.pose;
}

fn usz part_of(course_drawing::Drawing* drawing, course_drawing::Part* part)
{
	foreach (i, &p : drawing.parts)
	{
		if (p == part) return (usz)i;
	}
	unreachable();
}

// A prop is thrown, spinning, and a target runs: after each step the draw of each at alpha 0 is the pose the body had
// before the step, at alpha 1 the pose after it, and at a half the middle between them. The body's own transform is read
// around the step, never the record the drawing reads.
fn void props_and_targets_are_drawn_where_the_simulation_put_them() @test
{
	Scene scene;
	scene.open(fixtures::fixture_course_texts());
	defer scene.close();
	course_drawing::Drawing drawing = drawn(&scene.course);
	defer drawing.free();
	usz cone = part_of(&drawing, following(&drawing, course_drawing::Follows.PROP, CONE));
	usz mover = part_of(&drawing, following(&drawing, course_drawing::Follows.TARGET, 0));
	usz crate = part_of(&drawing, following(&drawing, course_drawing::Follows.PROP, CRATE));
	physics::body_set_linear_velocity(scene.sim.course.props[CONE].solid.body, { 1.0f, 5.0f, 0.0f });
	physics::body_set_angular_velocity(scene.sim.course.props[CONE].solid.body, { 8.0f, 5.0f, 3.0f });
	for (int i = 0; i < THROWN_STEPS; i++)
	{
		pose::Transform cone_before = scene.sim.course.props[CONE].solid.transform();
		pose::Transform mover_before = scene.sim.course.targets[0].solid.transform();
		scene.sim.step(command::IDLE);
		pose::Transform cone_after = scene.sim.course.props[CONE].solid.transform();
		pose::Transform mover_after = scene.sim.course.targets[0].solid.transform();
		assert(sim_scene::same_transform_bits(drawn_at(&drawing, &scene, cone, 0.0f), cone_before), "step %d: the cone at alpha 0 is not where it was", i);
		assert(sim_scene::same_transform_bits(drawn_at(&drawing, &scene, cone, 1.0f), cone_after), "step %d: the cone at alpha 1 is not where it is", i);
		frame::Vec3 middle = (cone_before.position + cone_after.position) * 0.5f;
		assert(position_gap(drawn_at(&drawing, &scene, cone, 0.5f).position, middle) < 1e-6f, "step %d: the cone at alpha 0.5 is not half way", i);
		assert(sim_scene::same_transform_bits(drawn_at(&drawing, &scene, mover, 0.0f), mover_before), "step %d: the target at alpha 0 is not where it was", i);
		assert(sim_scene::same_transform_bits(drawn_at(&drawing, &scene, mover, 1.0f), mover_after), "step %d: the target at alpha 1 is not where it is", i);
		assert(position_gap(drawn_at(&drawing, &scene, mover, 0.5f).position, (mover_before.position + mover_after.position) * 0.5f) < 1e-6f, "step %d: the target at alpha 0.5 is not half way", i);
		// The crate has been left alone, so it stays at its authored place and not at the origin of its frame.
		assert(position_gap(drawn_at(&drawing, &scene, crate, 1.0f).position, scene.course.props[CRATE].transform.position) < 0.01f, "step %d: the crate is not drawn where it was put", i);
	}
	assert(position_gap(drawn_at(&drawing, &scene, cone, 1.0f).position, scene.course.props[CONE].transform.position) > 0.01f, "the cone did not leave where it was put, so this holds nothing");
}

// The static parts are not placed.
fn void the_static_parts_are_not_moved() @test
{
	Scene scene;
	scene.open(fixtures::fixture_course_texts());
	defer scene.close();
	course_drawing::Drawing drawing = drawn(&scene.course);
	defer drawing.free();
	foreach (i, &part : drawing.parts)
	{
		if (part.follows != course_drawing::Follows.NOTHING) continue;
		pose::Transform at = drawn_at(&drawing, &scene, (usz)i, 0.5f);
		assert(sim_scene::same_transform_bits(at, pose::IDENTITY), "the world's part %d is placed", i);
	}
}

// --- refusals -----------------------------------------------------------------------------------------------------

// A shape whose points are in one plane makes no hull: the drawing is refused, naming the file and the record, and
// nothing is left built. The course's own checks keep such a shape from being read, so this guards a course made another way.
fn void a_shape_with_no_hull_is_refused_naming_its_record() @test
{
	course::Course course;
	fixtures::read_course(fixtures::fixture_course_texts(), &course);
	defer course.free();
	// The course's own checks refuse such a shape when it is read, so the points are flattened after it is.
	foreach (&point : course.points_of(course.props[CONE].shape)) point.y = 0.0f;
	course_drawing::Drawing drawing;
	content::Refusal refusal;
	assert(!course_drawing::build(&course, &drawing, &refusal), "a flat shape was drawn");
	String message = refusal.message();
	assert(message.contains("ground.json") && message.contains("cone") && message.contains("no hull"), "the refusal is \"%s\"", message);
	assert(drawing.parts.len() == 0, "a refused drawing holds %d parts", drawing.parts.len());
}
