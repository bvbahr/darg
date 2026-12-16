// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// A course as bodies of the world: what `sim::create` builds is held against the course's own records and against the
// paving, which each test computes on its own, and the world is then asked what it collides with by rays, dropped
// cubes and a sliding body. The fixtures carry what the shipped course does not (a slope steep enough to slide on), and
// the shipped course is held in the same ways where its size allows.
module darg::tests::course_world_tests;

import darg::physics;
import darg::sim::content;
import darg::sim::course;
import darg::sim::frame;
import darg::sim::paving;
import darg::sim::pose;
import darg::sim::sim;
import darg::sim::solid;
import darg::sim::tuning;
import darg::sim::world;
import darg::tests::fixtures;
import darg::tests::sim_scene;
import std::math;
import std::math::quaternion;

// A corner of a drawn hull is the world hull's to within f32 rounding of the transform.
const float CORNER_TOLERANCE = 0.0001f;
// A ray at a paving triangle's middle hits within this of the triangle's plane.
const float PLANE_TOLERANCE = 0.0001f;
// Two surfaces within a millimetre in height of one another are a flicker for a wheel, as one of them is not the ground.
const float COINCIDENT = 0.001f;
const float CENSUS_STEP = 1.0f;
const float CENSUS_OFFSET = 0.37f;
// A cube dropped on a surface rests on it within this.
const float REST_TOLERANCE = 0.008f;
alias CUBE_HALF = sim_scene::CUBE_HALF;

// A course loaded from `texts`, and a simulation of it standing on the start `start`.
struct Scene
{
	course::Course course;
	sim::Sim sim;
	tuning::Tuning tuning;
}

fn void Scene.open(&self, fixtures::CourseTexts texts, String start)
{
	fixtures::read_course(texts, &self.course);
	self.tuning = sim_scene::game_tuning_at(start);
	self.sim = sim_scene::make(&self.tuning, &self.course);
}

fn void Scene.close(&self)
{
	self.sim.destroy();
	self.course.free();
}

fn void Scene.run(&self, float seconds)
{
	int steps = (int)(seconds * self.tuning.step_hz + 0.5f);
	for (int i = 0; i < steps; i++) world::step(self.sim.world, &self.sim.settings);
}

// The name Box3D holds for `body`.
fn String name_of(BodyId body) => physics::body_get_name(body).str_view();

// The topmost element's surface straight below `x`, `z`.
fn RayResult ground_at(WorldId world, float x, float z)
{
	return physics::world_cast_ray_closest(world, { x, course::MAX_EXTENT, z }, { 0.0f, -2.0f * course::MAX_EXTENT, 0.0f }, solid::seeing(solid::ELEMENT));
}

// Every surface a downward ray meets at `x`, `z`.
struct Column
{
	float[8] height;
	ulong[8] material;
	usz count;
}

fn float collect(ShapeId shape, Pos point, physics::Vec3 normal, float fraction, ulong user_material_id, CInt triangle_index, CInt child_index, void* context)
{
	Column* column = context;
	if (column.count < 8)
	{
		column.height[column.count] = point.y;
		column.material[column.count] = user_material_id;
		column.count++;
	}
	return 1.0f;
}

fn Column column_at(WorldId world, float x, float z)
{
	Column column;
	physics::world_cast_ray(world, { x, course::MAX_EXTENT, z }, { 0.0f, -2.0f * course::MAX_EXTENT, 0.0f }, solid::seeing(solid::ELEMENT), &collect, &column);
	return column;
}

fn void the_bodies_are_the_courses_records_in_order(String name, fixtures::CourseTexts texts, String start)
{
	Scene scene;
	scene.open(texts, start);
	defer scene.close();
	sz count = scene.course.elements.len();
	assert(scene.sim.course.elements.len() == count, "%s: a solid for every element", name);
	int previous = 0;
	for (sz i = 0; i < count; i++)
	{
		BodyId body = scene.sim.course.elements[i].body;
		// A paved region is one body named by its first member: the first element that holds the same body.
		sz first = i;
		for (sz j = i - 1; j >= 0; j--)
		{
			if (scene.sim.course.elements[j].body.index1 == body.index1) first = j;
		}
		assert(name_of(body) == scene.course.elements[first].id.str(), "%s: element %d \"%s\" is on the body named \"%s\"", name, i, scene.course.elements[i].id.str(), name_of(body));
		if (first == i)
		{
			assert(body.index1 > previous, "%s: element \"%s\" was made out of order", name, scene.course.elements[i].id.str());
			previous = body.index1;
		}
	}
	foreach (i, &target : scene.sim.course.targets)
	{
		assert(name_of(target.solid.body) == scene.course.targets[i].id.str(), "%s: target %d is named by its id", name, i);
		assert(target.solid.body.index1 > previous, "%s: the target \"%s\" was made before an element", name, scene.course.targets[i].id.str());
		previous = target.solid.body.index1;
	}
	assert(name_of(scene.sim.stand_in_solid.body) == "stand_in");
	assert(scene.sim.stand_in_solid.body.index1 > previous, "%s: the stand-in is made after the course's bodies", name);
}

fn void bodies_are_its_records_on_the_fixture() @test
{
	the_bodies_are_the_courses_records_in_order("fixture", fixtures::fixture_course_texts(), "start");
}

fn void bodies_are_its_records_on_the_lanes() @test
{
	the_bodies_are_the_courses_records_in_order("lanes", fixtures::lanes_course_texts(), "run_up");
}

fn void bodies_are_its_records_on_the_shipped_course() @test
{
	the_bodies_are_the_courses_records_in_order("shipped", fixtures::shipped_course_texts(), "s5a_standing_runup");
}

// One body for each of the paved region's members, and one per element else.
fn void a_paved_region_is_one_body() @test
{
	Scene scene;
	scene.open(fixtures::lanes_course_texts(), "run_up");
	defer scene.close();
	paving::Paving paved;
	paved.init();
	defer paved.free();
	content::Refusal refusal;
	assert(paving::pave(&scene.course, &paved, &refusal), "%s", refusal.message());
	assert(paved.regions.len() > 0, "the lanes pave a region, or this test holds nothing");
	foreach (region : paved.regions)
	{
		usz[] members = paved.members_of(region);
		assert(members.len > 1);
		foreach (member : members)
		{
			assert(scene.sim.course.elements[(sz)member].body.index1 == scene.sim.course.elements[(sz)members[0]].body.index1, "member %d is on its own body", member);
		}
	}
	foreach (i, region_of : paved.region_of)
	{
		if (region_of != paving::NO_REGION) continue;
		foreach (j, other : scene.sim.course.elements)
		{
			assert(j == i || other.body.index1 != scene.sim.course.elements[i].body.index1, "element %d shares its body with %d", i, j);
		}
	}
}

// The corners the world holds are the course's points: each record point is a vertex of the world's hull and each vertex
// of the hull a record point, in the body's frame, and the body stands where the record put it.
fn void every_drawn_hull_corner_is_the_worlds(String name, fixtures::CourseTexts texts, String start)
{
	Scene scene;
	scene.open(texts, start);
	defer scene.close();
	paving::Paving paved;
	paved.init();
	defer paved.free();
	content::Refusal refusal;
	assert(paving::pave(&scene.course, &paved, &refusal), "%s", refusal.message());
	int checked = 0;
	foreach (i, &element : scene.course.elements)
	{
		if (paved.region_of[i] != paving::NO_REGION) continue;
		solid::Solid made = scene.sim.course.elements[i];
		HullData* hull = physics::shape_get_hull(made.shape);
		assert(hull != null, "%s: element \"%s\" has no hull", name, element.id.str());
		physics::Vec3[] hull_corners = physics::hull_points(hull);
		frame::Vec3[] points = scene.course.points_of(element.shape);
		// Both sets in the world's frame, in metres: what is drawn (the authored points through the record's transform)
		// against what collides (the hull's corners through the body's transform in the world). An angle's error shows
		// as the distance it moves a corner, a degree of 1 m of lever being 17 mm.
		pose::Transform at = made.transform();
		frame::Vec3[] drawn = mem::talloc_array(frame::Vec3, points.len);
		foreach (k, p : points) drawn[k] = element.transform.rotation.rotate_vec3(p) + element.transform.position;
		frame::Vec3[] collided = mem::talloc_array(frame::Vec3, hull_corners.len);
		foreach (k, corner : hull_corners) collided[k] = at.rotation.rotate_vec3(solid::vec_from_box3d(corner)) + at.position;
		foreach (p : drawn)
		{
			float nearest = math::FLOAT_MAX;
			foreach (corner : collided) nearest = math::min(nearest, (corner - p).length());
			assert(nearest < CORNER_TOLERANCE, "%s: a point of \"%s\" is %g m from the nearest corner", name, element.id.str(), nearest);
		}
		foreach (corner : collided)
		{
			float nearest = math::FLOAT_MAX;
			foreach (p : drawn) nearest = math::min(nearest, (corner - p).length());
			assert(nearest < CORNER_TOLERANCE, "%s: a corner of \"%s\" is %g m from the nearest point", name, element.id.str(), nearest);
		}
		checked++;
	}
	assert(checked > 0, "%s: no hull was checked", name);
}

fn void drawn_hull_corners_are_the_worlds_on_the_fixture() @test
{
	every_drawn_hull_corner_is_the_worlds("fixture", fixtures::fixture_course_texts(), "start");
}

fn void drawn_hull_corners_are_the_worlds_on_the_lanes_and_the_turns() @test
{
	every_drawn_hull_corner_is_the_worlds("lanes", fixtures::lanes_course_texts(), "run_up");
	every_drawn_hull_corner_is_the_worlds("turns", fixtures::turns_course_texts(), "start");
}

fn void drawn_hull_corners_are_the_worlds_on_the_shipped_course() @test
{
	every_drawn_hull_corner_is_the_worlds("shipped", fixtures::shipped_course_texts(), "s5a_standing_runup");
}

// Every triangle of every paved region, up, down or aside, is a surface of the world: a ray along its inward normal
// from half a metre out on its outward side meets the region's mesh at the triangle's middle, facing the way it does,
// on a triangle of the same material whose friction is the course's record of it; or another element stands between.
const float PROBE_STANDOFF = 0.5f;
fn void every_paving_triangle_is_probed(String name, fixtures::CourseTexts texts, String start)
{
	Scene scene;
	scene.open(texts, start);
	defer scene.close();
	paving::Paving paved;
	paved.init();
	defer paved.free();
	content::Refusal refusal;
	assert(paving::pave(&scene.course, &paved, &refusal), "%s", refusal.message());
	int faces_up = 0;
	int faces_down = 0;
	int faces_aside = 0;
	int covered = 0;
	int highest_material = 0;
	foreach (r, region : paved.regions)
	{
		solid::Solid made = scene.sim.course.elements[(sz)paved.members_of(region)[0]];
		frame::Vec3[] vertices = paved.vertices_of(region);
		usz[] materials = paved.materials_of(region);
		foreach (t, triangle : paved.triangles_of(region))
		{
			frame::Vec3 a = vertices[triangle.x];
			frame::Vec3 b = vertices[triangle.y];
			frame::Vec3 c = vertices[triangle.z];
			frame::Vec3 normal = (b - a).cross(c - a);
			float length = normal.length();
			if (length == 0.0f) continue;
			normal = normal / length;
			frame::Vec3 middle = (a + b + c) / 3.0f;
			// From the triangle's outward side, whichever way it faces, along its normal.
			frame::Vec3 from = middle + normal * PROBE_STANDOFF;
			frame::Vec3 toward = normal * -(2.0f * PROBE_STANDOFF);
			RayResult hit = physics::world_cast_ray_closest(scene.sim.world, { from.x, from.y, from.z }, { toward.x, toward.y, toward.z }, solid::seeing(solid::ELEMENT));
			assert(hit.hit, "%s: a ray at triangle %d of region %d meets nothing", name, t, r);
			frame::Vec3 at = { hit.point.x, hit.point.y, hit.point.z };
			if (hit.shape_id.index1 != made.shape.index1)
			{
				// Covered by another element, which then must stand between the probe and the triangle.
				assert((at - from).length() < PROBE_STANDOFF - PLANE_TOLERANCE, "%s: triangle %d of region %d has a surface behind it that is not in front", name, t, r);
				covered++;
				continue;
			}
			assert(math::abs((at - middle).dot(normal)) < PLANE_TOLERANCE, "%s: the ray meets triangle %d of region %d off its plane", name, t, r);
			assert((at - middle).length() < PLANE_TOLERANCE, "%s: the ray meets triangle %d of region %d away from its middle", name, t, r);
			frame::Vec3 hit_normal = { hit.normal.x, hit.normal.y, hit.normal.z };
			assert(hit_normal.dot(normal) > 0.999f, "%s: triangle %d of region %d faces another way", name, t, r);
			assert(hit.user_material_id == (ulong)materials[t], "%s: triangle %d of region %d is of material %d, the world says %d", name, t, r, materials[t], hit.user_material_id);
			SurfaceMaterial surface = physics::shape_get_mesh_surface_material(made.shape, (CInt)hit.user_material_id);
			assert(surface.friction == scene.course.materials[(sz)materials[t]].friction, "%s: triangle %d of region %d has friction %g", name, t, r, surface.friction);
			assert(surface.user_material_id == (ulong)materials[t]);
			highest_material = math::max(highest_material, (int)materials[t]);
			if (normal.y > 0.5f)
			{
				faces_up++;
			}
			else if (normal.y < -0.5f)
			{
				faces_down++;
			}
			else
			{
				faces_aside++;
			}
		}
	}
	assert(faces_up > 0 && faces_down > 0
		&& faces_aside > 0, "%s: %d triangles up, %d down and %d aside were probed uncovered, all three kinds are wanted (%d covered)", name, faces_up, faces_down, faces_aside, covered);
	assert(highest_material > 0, "%s: only material 0 was seen, so the material index is not held", name);
}

fn void paving_triangles_are_probed_on_the_lanes() @test
{
	every_paving_triangle_is_probed("lanes", fixtures::lanes_course_texts(), "run_up");
}

fn void paving_triangles_are_probed_on_the_shipped_course() @test
{
	every_paving_triangle_is_probed("shipped", fixtures::shipped_course_texts(), "s5a_standing_runup");
}

// The ground the base element spans, from its authored points and where it stands (the base is not turned).
struct Footprint
{
	float x0;
	float x1;
	float z0;
	float z1;
}

fn Footprint footprint_of(course::Course* course, String id)
{
	foreach (&element : course.elements)
	{
		if (element.id.str() != id) continue;
		Footprint span = { math::FLOAT_MAX, -math::FLOAT_MAX, math::FLOAT_MAX, -math::FLOAT_MAX };
		foreach (p : course.points_of(element.shape))
		{
			frame::Vec3 at = p + element.transform.position;
			span.x0 = math::min(span.x0, at.x);
			span.x1 = math::max(span.x1, at.x);
			span.z0 = math::min(span.z0, at.z);
			span.z1 = math::max(span.z1, at.z);
		}
		return span;
	}
	unreachable("the course has no element %s", id);
}

// At every metre of a grid over the base (offset so that it meets no authored edge), the world has ground, and its
// surface is a single one: no two shapes are within a millimetre in height with different materials.
fn void the_census_finds_no_flicker(String name, fixtures::CourseTexts texts, String start)
{
	Scene scene;
	scene.open(texts, start);
	defer scene.close();
	Footprint base = footprint_of(&scene.course, "base");
	int points = 0;
	for (float x = base.x0 + CENSUS_OFFSET; x < base.x1; x += CENSUS_STEP)
	{
		for (float z = base.z0 + CENSUS_OFFSET; z < base.z1; z += CENSUS_STEP)
		{
			Column column = column_at(scene.sim.world, x, z);
			assert(column.count > 0, "%s: no ground at (%g, %g) of the base", name, x, z);
			for (usz i = 0; i < column.count; i++)
			{
				for (usz j = i + 1; j < column.count; j++)
				{
					bool near = math::abs(column.height[i] - column.height[j]) < COINCIDENT;
					assert(!near
						|| column.material[i] == column.material[j], "%s: surfaces of different materials %d and %d are %g apart at (%g, %g)", name, column.material[i], column.material[j], math::abs(
						column.height[i] - column.height[j]
					), x, z);
				}
			}
			points++;
		}
	}
	// A grid of every metre over the whole footprint, less the metre each side loses to the offset.
	int least = (int)((base.x1 - base.x0 - CENSUS_STEP) * (base.z1 - base.z0 - CENSUS_STEP));
	assert(points >= least, "%s: the census held %d points, under the %d the base's footprint holds", name, points, least);
}

fn void the_census_on_the_lanes() @test
{
	the_census_finds_no_flicker("lanes", fixtures::lanes_course_texts(), "run_up");
}

fn void the_census_on_the_shipped_course() @test
{
	the_census_finds_no_flicker("shipped", fixtures::shipped_course_texts(), "s5a_standing_runup");
}

// Cubes dropped on the lanes come to rest on the surface, never below it.
fn void dropped_cubes_rest_on_the_surface() @test
{
	Scene scene;
	scene.open(fixtures::lanes_course_texts(), "run_up");
	defer scene.close();
	float[4] lanes = { 8.0f, 4.0f, 0.0f, -4.0f };
	BodyId[4] cubes;
	float[4] tops;
	foreach (i, x : lanes)
	{
		RayResult ground = ground_at(scene.sim.world, x, 20.0f);
		assert(ground.hit);
		tops[i] = ground.point.y;
		cubes[i] = sim_scene::drop_cube(scene.sim.world, { x, ground.point.y + CUBE_HALF + 0.2f, 20.0f }, { 0.0f, 0.0f, 0.0f });
	}
	float lowest = math::FLOAT_MAX;
	int steps = 2 * scene.tuning.step_hz;
	for (int s = 0; s < steps; s++)
	{
		world::step(scene.sim.world, &scene.sim.settings);
		foreach (i, cube : cubes) lowest = math::min(lowest, physics::body_get_position(cube).y - CUBE_HALF - tops[i]);
	}
	assert(lowest > -0.001f, "a cube sank %g below its surface", -lowest);
	foreach (i, cube : cubes)
	{
		float rest = physics::body_get_position(cube).y - CUBE_HALF - tops[i];
		assert(math::abs(rest) < REST_TOLERANCE, "cube %d rests %g from its surface", i, rest);
	}
}
