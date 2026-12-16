// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// A mesh built from triangles and made into a static shape with a list of surface materials, the way the course paves
// a region. A shape of a mesh answers its base material for every triangle, so a probe reads a triangle's material
// through the hit's user material id and that id's entry in the shape's list. The mesh is Box3D's to read for as long
// as a shape holds it, so it is freed after the world.
module darg::tests::physics_mesh_tests;

import darg::physics;
import darg::tests::physics_scene;
import darg::tests::physics_step;
import std::math;

alias Vec3 = physics::Vec3;

const float TOLERANCE = 1e-4f;
const float HALF_SIDE = 2.0f;
const float BASE_FRICTION = 0.5f;

// A square of side 4 in the plane y = 0, split along the diagonal from its corner (-2, -2) to (2, 2): the triangle on
// the z > x side is made of the first material and the other of the second.
const Vec3[4] CORNERS = { { -2.0f, 0.0f, -2.0f }, { -2.0f, 0.0f, 2.0f }, { 2.0f, 0.0f, 2.0f }, { 2.0f, 0.0f, -2.0f } };
const CInt[6] INDICES = { 0, 1, 2, 0, 2, 3 };
const char[2] MATERIAL_OF_TRIANGLE = { 0, 1 };
const float[2] FRICTION_OF_MATERIAL = { 0.3f, 0.8f };

struct Floor
{
	WorldId world;
	MeshData* mesh;
	ShapeId shape;
	BodyId body;
}

// The floor's mesh, made from arrays that go out of scope as the call returns: the definition keeps no pointer. With
// the third triangle, which joins two opposite corners through a point between them, it has one of no area.
fn MeshData* floor_mesh(CInt* degenerate = null, CInt degenerate_capacity = 0, bool with_degenerate = false)
{
	Vec3[5] vertices = { CORNERS[0], CORNERS[1], CORNERS[2], CORNERS[3], { 0.0f, 0.0f, 0.0f } };
	CInt[9] indices = { INDICES[0], INDICES[1], INDICES[2], INDICES[3], INDICES[4], INDICES[5], 0, 4, 2 };
	char[3] materials = { MATERIAL_OF_TRIANGLE[0], MATERIAL_OF_TRIANGLE[1], 0 };
	MeshDef def = {
		.vertices = &vertices,
		.indices = &indices,
		.material_indices = &materials,
		.vertex_count = with_degenerate ? 5 : 4,
		.triangle_count = with_degenerate ? 3 : 2,
	};
	return physics::create_mesh(&def, degenerate, degenerate_capacity);
}

fn Floor make_floor(MeshData* mesh)
{
	WorldId world = physics_step::game_world();
	BodyDef body_def = physics::default_body_def();
	BodyId body = physics::create_body(world, &body_def);

	SurfaceMaterial[2] materials;
	foreach (i, &material : materials)
	{
		*material = physics::default_shape_def().base_material;
		material.friction = FRICTION_OF_MATERIAL[i];
		material.user_material_id = (ulong)i;
	}
	ShapeDef shape_def = physics::default_shape_def();
	shape_def.base_material.friction = BASE_FRICTION;
	shape_def.materials = &materials;
	shape_def.material_count = 2;
	ShapeId shape = physics::create_mesh_shape(body, &shape_def, mesh, { 1.0f, 1.0f, 1.0f });
	return { world, mesh, shape, body };
}

fn bool near(float a, float b) => math::abs(a - b) <= TOLERANCE;

fn RayResult probe(Floor* floor, float x, float z) => physics::world_cast_ray_closest(floor.world, { x, 5.0f, z }, { 0.0f, -10.0f, 0.0f }, physics::default_query_filter());

fn void a_mesh_is_built_from_triangles() @test
{
	MeshData* mesh = floor_mesh();
	assert(mesh != null, "two triangles make no mesh");
	assert(mesh.triangle_count == 2 && mesh.vertex_count == 4, "the mesh has %d triangles of %d vertices", mesh.triangle_count, mesh.vertex_count);
	assert(mesh.material_count == 2, "the mesh has %d materials, not the two indexed", mesh.material_count);
	assert(mesh.degenerate_count == 0 && mesh.byte_count > 0, "the mesh has %d degenerate triangles in %d bytes", mesh.degenerate_count, mesh.byte_count);
	assert(near(mesh.bounds.lower_bound.x, -HALF_SIDE) && near(mesh.bounds.upper_bound.z, HALF_SIDE), "the mesh's bounds are off");
	assert(near(mesh.surface_area, 4.0f * HALF_SIDE * HALF_SIDE), "the mesh's area is %f, not 16", mesh.surface_area);
	physics::destroy_mesh(mesh);
}

fn void a_triangle_with_no_area_is_left_out_and_reported() @test
{
	CInt[4] degenerate = { -1, -1, -1, -1 };
	MeshData* mesh = floor_mesh(&degenerate, degenerate.len, true);
	assert(mesh != null, "three triangles, one of no area, make no mesh");
	assert(mesh.degenerate_count == 1 && mesh.triangle_count == 2, "the mesh has %d triangles and %d degenerate", mesh.triangle_count, mesh.degenerate_count);
	assert(degenerate[0] == 2 && degenerate[1] == -1, "the degenerate triangle was reported as %d, %d", degenerate[0], degenerate[1]);
	physics::destroy_mesh(mesh);
}

fn void a_ray_finds_each_triangle_by_its_material() @test
{
	Floor floor = make_floor(floor_mesh());
	// The z > x side is the first triangle, the other the second.
	RayResult first = probe(&floor, -1.0f, 1.0f);
	RayResult second = probe(&floor, 1.0f, -1.0f);
	assert(first.hit && second.hit, "a ray over the floor missed it");
	assert(physics_scene::same_shape(first.shape_id, floor.shape) && physics_scene::same_shape(second.shape_id, floor.shape), "the hit is not the floor's shape");
	assert(first.triangle_index >= 0 && second.triangle_index >= 0 && first.triangle_index != second.triangle_index, "the triangles hit are %d and %d", first.triangle_index, second.triangle_index);
	assert(near(first.normal.y, 1.0f) && near(first.point.y, 0.0f) && near(first.fraction, 0.5f), "the first hit is at y %f with normal y %f", first.point.y, first.normal.y);
	assert(first.user_material_id == 0 && second.user_material_id == 1, "the triangles' user material ids are %d and %d", first.user_material_id, second.user_material_id);

	// The friction of the triangle's material is read through the id the hit gives, and it is neither the other's
	// nor the shape's base friction, which a mesh answers for every triangle.
	float first_friction = physics::shape_get_mesh_surface_material(floor.shape, (CInt)first.user_material_id).friction;
	float second_friction = physics::shape_get_mesh_surface_material(floor.shape, (CInt)second.user_material_id).friction;
	assert(near(first_friction, FRICTION_OF_MATERIAL[0]) && near(second_friction, FRICTION_OF_MATERIAL[1]), "the triangles' frictions are %f and %f", first_friction, second_friction);
	// The shape's own friction, whatever its base material says, is its first material's: it is no way to tell
	// the triangle that was hit.
	assert(near(physics::shape_get_friction(floor.shape), FRICTION_OF_MATERIAL[0]), "the shape's own friction is %f", physics::shape_get_friction(floor.shape));
	physics::destroy_world(floor.world);
	physics::destroy_mesh(floor.mesh);
}

fn void a_mesh_shape_belongs_to_its_body() @test
{
	Floor floor = make_floor(floor_mesh());
	assert(physics_scene::same_body(physics::shape_get_body(floor.shape), floor.body), "the mesh shape reports another body");
	physics::destroy_world(floor.world);
	physics::destroy_mesh(floor.mesh);
}

fn void a_ray_from_below_passes_through_a_mesh() @test
{
	Floor floor = make_floor(floor_mesh());
	RayResult below = physics::world_cast_ray_closest(floor.world, { 1.0f, -5.0f, -1.0f }, { 0.0f, 10.0f, 0.0f }, physics::default_query_filter());
	assert(!below.hit, "a ray from below hit the mesh's back side");
	physics::destroy_world(floor.world);
	physics::destroy_mesh(floor.mesh);
}

fn void a_box_rests_on_a_mesh() @test
{
	Floor floor = make_floor(floor_mesh());
	Box box = physics_scene::add_box(floor.world, BodyType.DYNAMIC, { -1.0f, 1.0f, 1.0f }, { 0.25f, 0.25f, 0.25f });
	physics_step::run_for(floor.world, 2.0f);
	float rest = physics::body_get_position(box.body).y;
	assert(math::abs(rest - 0.25f) < 0.01f, "the box rests at y %f on the mesh, not 0.25", rest);
	physics::destroy_world(floor.world);
	physics::destroy_mesh(floor.mesh);
}
