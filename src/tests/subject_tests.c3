// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The showroom's subject without the pinned sources: a stowed item's rotation as a quaternion, the corners a part's model
// bounds are placed at, which parts a selection draws, and a model read by the GLB reader as meshes. What the subject
// holds of the real 4x4 is tested against the pinned sources (src/sources_tests/subject_tests.c3).
module darg::tests::subject_tests;

import darg::model::glb;
import darg::sim::frame;
import darg::sim::mass;
import darg::sim::pose;
import darg::view::colour;
import darg::view::mesh;
import darg::view::model_mesh;
import darg::view::subject;
import darg::view::transform;
import std::math;
import std::math::quaternion;

const float TOLERANCE = 0.0001f;
const Quat QUARTER_TURN_ABOUT_UP = { .v = { 0.0f, 0.70710678f, 0.0f, 0.70710678f } };

// Whether the quaternion's rotation matrix has `columns` for its columns.
fn bool turns_as(Quat rotation, mass::Vec3[3] columns)
{
	Matrix4f matrix = rotation.to_matrix();
	for (usz column = 0; column < 3; column++)
	{
		for (usz row = 0; row < 3; row++)
		{
			if (math::abs(matrix.m[column * 4 + row] - (float)columns[column][row]) > TOLERANCE) return false;
		}
	}
	return true;
}

// Each case is one of the four branches of the conversion, so that none is left to the real 4x4 to reach.
fn void a_rotation_matrix_becomes_the_quaternion_that_turns_alike() @test
{
	mass::Vec3[3] identity = { { 1, 0, 0 }, { 0, 1, 0 }, { 0, 0, 1 } };
	assert(turns_as(subject::turn(identity), identity), "the identity");
	// A quarter turn about y takes x to -z and z to x.
	mass::Vec3[3] about_up = { { 0, 0, -1 }, { 0, 1, 0 }, { 1, 0, 0 } };
	assert(turns_as(subject::turn(about_up), about_up), "a quarter turn about up");
	// Half turns, whose trace is -1, one about each axis: the branches where the largest component is not w.
	mass::Vec3[3] about_x = { { 1, 0, 0 }, { 0, -1, 0 }, { 0, 0, -1 } };
	mass::Vec3[3] about_y = { { -1, 0, 0 }, { 0, 1, 0 }, { 0, 0, -1 } };
	mass::Vec3[3] about_z = { { -1, 0, 0 }, { 0, -1, 0 }, { 0, 0, 1 } };
	assert(turns_as(subject::turn(about_x), about_x), "a half turn about x");
	assert(turns_as(subject::turn(about_y), about_y), "a half turn about y");
	assert(turns_as(subject::turn(about_z), about_z), "a half turn about z");
	// A turn about no axis in particular: a third of a turn about (1, 1, 1) takes x to y, y to z and z to x.
	mass::Vec3[3] about_diagonal = { { 0, 1, 0 }, { 0, 0, 1 }, { 1, 0, 0 } };
	assert(turns_as(subject::turn(about_diagonal), about_diagonal), "a third of a turn about the diagonal");
}

fn subject::Part part_of(usz model, frame::Vec3 at, bool mirror)
{
	pose::Transform pose = pose::IDENTITY;
	pose.position = at;
	return { model, { .pose = pose, .scale = { 1.0f, 1.0f, 1.0f }, .mirror = mirror }, false };
}

fn void a_mirrored_part_has_its_bounds_reflected_across_its_own_x() @test
{
	@pool()
	{
		mesh::Bounds[] bounds = { { { 1.0f, 0.0f, 0.0f }, { 3.0f, 1.0f, 2.0f } } };
		frame::Vec3[] plain = subject::corners({ part_of(0, { 10.0f, 0.0f, 0.0f }, false) }, bounds);
		frame::Vec3[] mirrored = subject::corners({ part_of(0, { 10.0f, 0.0f, 0.0f }, true) }, bounds);
		assert(plain.len == 8 && mirrored.len == 8);
		float plain_low = float::max;
		float plain_high = -float::max;
		float mirrored_low = float::max;
		float mirrored_high = -float::max;
		foreach (i, corner : plain)
		{
			plain_low = math::min(plain_low, corner.x);
			plain_high = math::max(plain_high, corner.x);
			mirrored_low = math::min(mirrored_low, mirrored[i].x);
			mirrored_high = math::max(mirrored_high, mirrored[i].x);
		}
		assert(plain_low == 11.0f && plain_high == 13.0f, "the plain part spans x from %g to %g", plain_low, plain_high);
		assert(mirrored_low == 7.0f && mirrored_high == 9.0f, "the mirrored part spans x from %g to %g", mirrored_low, mirrored_high);
	};
}

fn void a_turned_part_has_its_bounds_turned() @test
{
	@pool()
	{
		mesh::Bounds[] bounds = { { { 1.0f, 0.0f, 0.0f }, { 3.0f, 1.0f, 2.0f } } };
		subject::Part part = part_of(0, { 0.0f, 0.0f, 0.0f }, false);
		part.placement.pose.rotation = QUARTER_TURN_ABOUT_UP;
		// A quarter turn about up takes x to -z and z to x: x from 1 to 3 becomes z from -3 to -1, z from 0 to 2 x from 0 to 2.
		float low_x = float::max;
		float high_x = -float::max;
		float low_z = float::max;
		float high_z = -float::max;
		foreach (corner : subject::corners({ part }, bounds))
		{
			low_x = math::min(low_x, corner.x);
			high_x = math::max(high_x, corner.x);
			low_z = math::min(low_z, corner.z);
			high_z = math::max(high_z, corner.z);
		}
		assert(math::abs(low_x) < TOLERANCE && math::abs(high_x - 2.0f) < TOLERANCE, "x spans %g to %g", low_x, high_x);
		assert(math::abs(low_z + 3.0f) < TOLERANCE && math::abs(high_z + 1.0f) < TOLERANCE, "z spans %g to %g", low_z, high_z);
	};
}

fn void a_selection_draws_all_the_road_wheels_only_or_nothing() @test
{
	@pool()
	{
		subject::Part wheel = part_of(0, { }, false);
		wheel.road_wheel = true;
		subject::Subject shown = { .parts = { part_of(1, { }, false), wheel, part_of(2, { }, true) } };
		assert(shown.select(subject::Selection.ALL).len == 3);
		subject::Part[] wheels = shown.select(subject::Selection.ROAD_WHEELS);
		assert(wheels.len == 1 && wheels[0].road_wheel);
		assert(shown.select(subject::Selection.NONE).len == 0);
	};
}

// One triangle, its corners' normals facing +z, and a lone corner away from it, as read-only data that the primitives made
// of them point at.
const glb::Vertex[3] CORNERS = {
	{ .position = { 0.0f, 0.0f, 0.0f }, .normal = { 0.0f, 0.0f, 1.0f } },
	{ .position = { 2.0f, 0.0f, 1.0f }, .normal = { 0.0f, 0.0f, 1.0f } },
	{ .position = { 0.0f, 3.0f, -1.0f }, .normal = { 0.0f, 0.0f, 1.0f } },
};
const glb::Vertex[1] LONE_CORNER = { { .position = { 5.0f, -4.0f, 0.0f }, .normal = { 0.0f, 0.0f, 1.0f } } };
const uint[3] TRIANGLE = { 0, 1, 2 };

// The triangle in a material with an alpha.
fn glb::Primitive triangle()
{
	return { .vertices = &CORNERS, .indices = &TRIANGLE, .material = { .colour = { 0.25f, 0.5f, 0.75f, 0.4f }, .blend = true } };
}

fn void a_primitive_becomes_a_mesh_of_interleaved_positions_and_normals() @test
{
	@pool()
	{
		glb::Primitive primitive = triangle();
		mesh::Mesh made = model_mesh::of(&primitive);
		assert(made.vertices.len == 3 * mesh::FLOATS_PER_VERTEX && made.indices.len == 3);
		float[] expected = { 0, 0, 0, 0, 0, 1, 2, 0, 1, 0, 0, 1, 0, 3, -1, 0, 0, 1 };
		assert(made.vertices == expected, "the corners are not interleaved as position then normal");
		assert(made.bounds.min == (frame::Vec3) { 0.0f, 0.0f, -1.0f } && made.bounds.max == (frame::Vec3) { 2.0f, 3.0f, 1.0f }, "the mesh's bounds are off");
	};
}

fn void a_model_s_bounds_cover_every_primitive_and_its_colour_is_the_materials() @test
{
	@pool()
	{
		glb::Primitive far = triangle();
		far.vertices = &LONE_CORNER;
		glb::Primitive near = triangle();
		glb::Primitive[2] both = { near, far };
		glb::Model model = { .primitives = &both };
		mesh::Bounds bounds = model_mesh::bounds_of(&model);
		assert(bounds.min == (frame::Vec3) { 0.0f, -4.0f, -1.0f } && bounds.max == (frame::Vec3) { 5.0f, 3.0f, 1.0f }, "the model's bounds are off");
		colour::Colour colour = model_mesh::colour_of(&near);
		assert(colour.r == 0.25f && colour.g == 0.5f && colour.b == 0.75f && colour.a == 0.4f, "the primitive is not drawn in its material's colour");
	};
}
