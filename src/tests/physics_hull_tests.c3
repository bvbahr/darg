// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// Hulls built from points and read back from the shape that keeps them: the course draws and checks each hull from the
// points that built it, so the points a shape's hull reports must be the authored ones. The offset they are read at is
// held against C's own accessor (physics/probe/hull.c3), since a Box3D bump that moved it would read other bytes
// without a fault.
module darg::tests::physics_hull_tests;

import darg::physics;
import darg::tests::physics_step;
import std::math;

// std::math has a Vec3 of its own; this is the binding's.
alias Vec3 = physics::Vec3;

extern fn void* darg_c_hull_points(HullData* hull);

const float TOLERANCE = 1e-6f;
const CInt MAX_HULL_VERTICES = 128;

// A triangular prism, its sloping face towards +x: six corners, none of them inside the others.
const Vec3[6] WEDGE_CORNERS = {
	{ 0.0f, 0.0f, 0.0f },
	{ 2.0f, 0.0f, 0.0f },
	{ 0.0f, 3.0f, 0.0f },
	{ 0.0f, 0.0f, 4.0f },
	{ 2.0f, 0.0f, 4.0f },
	{ 0.0f, 3.0f, 4.0f },
};

fn bool near(Vec3 a, Vec3 b) => math::abs(a.x - b.x) <= TOLERANCE && math::abs(a.y - b.y) <= TOLERANCE && math::abs(a.z - b.z) <= TOLERANCE;

fn bool has_point(Vec3[] points, Vec3 wanted)
{
	foreach (point : points) if (near(point, wanted)) return true;
	return false;
}

fn ShapeId shape_of_hull(WorldId world, HullData* hull)
{
	BodyDef body_def = physics::default_body_def();
	BodyId body = physics::create_body(world, &body_def);
	ShapeDef shape_def = physics::default_shape_def();
	return physics::create_hull_shape(body, &shape_def, hull);
}

fn void a_shapes_hull_has_the_points_that_built_it() @test
{
	Vec3[6] corners = WEDGE_CORNERS;
	HullData* made = physics::create_hull(&corners, corners.len, MAX_HULL_VERTICES);
	assert(made != null, "six corners of a prism make no hull");

	WorldId world = physics_step::game_world();
	ShapeId shape = shape_of_hull(world, made);
	HullData* kept = physics::shape_get_hull(shape);
	assert(kept != null, "a hull shape reports no hull");
	assert(kept != made, "Box3D keeps the caller's own hull and not a copy of it");
	assert(physics::hull_points(kept).len == corners.len, "the hull has %d vertices of the %d corners", physics::hull_points(kept).len, corners.len);
	foreach (corner : corners) assert(has_point(physics::hull_points(kept), corner), "the corner (%f, %f, %f) is not a vertex of the hull", corner.x, corner.y, corner.z);
	foreach (point : physics::hull_points(kept)) assert(has_point(corners[..], point), "the vertex (%f, %f, %f) is none of the corners", point.x, point.y, point.z);

	// The world's copy stands on its own: the hull the caller made can go, and the shape still reads back.
	physics::destroy_hull(made);
	assert(physics::hull_points(physics::shape_get_hull(shape)).len == corners.len, "the shape's hull went with the caller's");
	physics::destroy_world(world);
}

fn void the_points_are_found_where_c_finds_them() @test
{
	Vec3[6] corners = WEDGE_CORNERS;
	HullData* made = physics::create_hull(&corners, corners.len, MAX_HULL_VERTICES);
	assert(made != null, "six corners of a prism make no hull");
	Vec3[] points = physics::hull_points(made);
	assert((void*)points.ptr == darg_c_hull_points(made), "the points are at offset %d, where C's accessor does not find them", made.point_offset);
	assert(made.point_offset > 0 && made.vertex_count == points.len, "the point offset is %d and the vertex count %d", made.point_offset, made.vertex_count);

	// Box3D's own box, built in one piece, is read at its own offset and no other.
	BoxHull box = physics::make_box_hull(1.0f, 2.0f, 3.0f);
	assert((void*)physics::hull_points(&box.base).ptr == darg_c_hull_points(&box.base), "a box's points are not where C finds them");
	assert(physics::hull_points(&box.base).len == 8 && has_point(physics::hull_points(&box.base), { -1.0f, 2.0f, -3.0f }), "a box has eight corners");
	physics::destroy_hull(made);
}

fn void a_point_inside_the_others_is_no_vertex() @test
{
	Vec3[8] points = {
		{ 0.0f, 0.0f, 0.0f },
		{ 2.0f, 0.0f, 0.0f },
		{ 0.0f, 2.0f, 0.0f },
		{ 0.0f, 0.0f, 2.0f },
		{ 0.2f, 0.2f, 0.2f },
		{ 1.0f, 0.0f, 0.0f },
		{ 0.5f, 0.5f, 0.0f },
		{ 0.0f, 0.5f, 0.5f },
	};
	HullData* hull = physics::create_hull(&points, points.len, MAX_HULL_VERTICES);
	assert(hull != null, "a tetrahedron with points inside it makes no hull");
	assert(physics::hull_points(hull).len == 4, "the tetrahedron has %d vertices, and no point on its edges, faces or inside it is one", physics::hull_points(hull).len);
	physics::destroy_hull(hull);
}

fn void points_that_make_no_hull_give_none() @test
{
	Vec3[4] flat = { { 0.0f, 0.0f, 0.0f }, { 1.0f, 0.0f, 0.0f }, { 0.0f, 0.0f, 1.0f }, { 1.0f, 0.0f, 1.0f } };
	assert(physics::create_hull(&flat, flat.len, MAX_HULL_VERTICES) == null, "four points of one plane make a hull");
	Vec3[3] few = { { 0.0f, 0.0f, 0.0f }, { 1.0f, 0.0f, 0.0f }, { 0.0f, 1.0f, 0.0f } };
	assert(physics::create_hull(&few, few.len, MAX_HULL_VERTICES) == null, "three points make a hull");
}

fn void a_hull_holds_to_the_vertex_limit_it_is_given() @test
{
	// A box's corners made into a hull of at most four vertices: Box3D drops vertices to keep to the limit.
	BoxHull box = physics::make_box_hull(1.0f, 1.0f, 1.0f);
	Vec3[] corners = physics::hull_points(&box.base);
	HullData* limited = physics::create_hull(corners.ptr, (CInt)corners.len, 4);
	assert(limited != null && physics::hull_points(limited).len <= 4, "a limit of four vertices gives a hull of %d", limited == null ? -1 : physics::hull_points(limited).len);
	physics::destroy_hull(limited);
}
