// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// What Box3D allocates and frees, seen through its allocation hooks (hooks.c3). The hooks are process globals no thread
// guards, and Box3D's byte count covers every allocation in the process, so these tests are a target of their own, run
// in a process of their own after the ordinary tests (`mise run teardown-test`): a test that installs an allocator
// beside the others would count their worlds and race their workers. Box3D keeps a pointer to the mesh a shape was made
// of, so a mesh must be freed after its world; the simulation's tests of that order are in sim_teardown_tests.c3.
module darg::tests::teardown::allocation_tests;

import darg::physics;
import darg::tests::physics_step;
import darg::tests::teardown::hooks;

fn MeshData* one_triangle()
{
	Vec3[3] vertices = { { 0.0f, 0.0f, 0.0f }, { 0.0f, 0.0f, 1.0f }, { 1.0f, 0.0f, 1.0f } };
	CInt[3] indices = { 0, 1, 2 };
	MeshDef def = { .vertices = &vertices, .indices = &indices, .vertex_count = 3, .triangle_count = 1 };
	return physics::create_mesh(&def, null, 0);
}

fn void box3d_allocates_through_the_hooks_it_is_given_and_frees_all_it_took() @test
{
	// Before Box3D allocates anything in this process.
	hooks::install();
	CInt bytes_before = hooks::bytes_held();
	int allocations_before = hooks::allocations;
	int frees_before = hooks::frees;

	WorldId world = physics_step::game_world();
	MeshData* mesh = one_triangle();
	assert(mesh != null, "a triangle makes no mesh");
	BodyDef body_def = physics::default_body_def();
	BodyId body = physics::create_body(world, &body_def);
	ShapeDef shape_def = physics::default_shape_def();
	physics::create_mesh_shape(body, &shape_def, mesh, { 1.0f, 1.0f, 1.0f });

	assert(hooks::allocations > allocations_before, "the world and its mesh were made without one allocation through the hooks");
	assert(hooks::bytes_held() > bytes_before, "the byte count is %d after a world and a mesh, from %d", hooks::bytes_held(), bytes_before);
	assert(hooks::bytes_held() >= mesh.byte_count, "the byte count is %d, less than the mesh's %d", hooks::bytes_held(), mesh.byte_count);

	// The world first, then the mesh its shape pointed at.
	physics::destroy_world(world);
	CInt bytes_with_mesh = hooks::bytes_held();
	assert(bytes_with_mesh >= mesh.byte_count, "destroying the world freed the mesh it does not own: %d bytes left, the mesh is %d", bytes_with_mesh, mesh.byte_count);
	physics::destroy_mesh(mesh);

	assert(hooks::bytes_held() == bytes_before, "%d bytes are still held, from %d", hooks::bytes_held(), bytes_before);
	assert(hooks::frees - frees_before == hooks::allocations - allocations_before, "%d allocations and %d frees", hooks::allocations - allocations_before, hooks::frees - frees_before);
}
