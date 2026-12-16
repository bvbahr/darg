// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// What Box3D allocates and frees, seen through its allocation hooks. The hooks are process globals no thread guards,
// and Box3D's byte count covers every allocation in the process, so these tests are a target of their own, run in a
// process of their own after the ordinary tests (`mise run teardown-test`): a test that installs an allocator beside
// the others would count their worlds and race their workers. Box3D keeps a pointer to the mesh a shape was made of,
// so a mesh must be freed after its world; the simulation's tests of that order are built on this file's hooks.
module darg::tests::teardown::allocation_tests;

import darg::physics;
import darg::tests::physics_step;

// Box3D's memory hooks are process globals that no thread guards, and the byte count covers every allocation Box3D makes
// in the process, so they are declared here, for this test alone: the binding the simulation may import does not hold them.
extern fn void set_allocator(AllocFn alloc, FreeFn free) @cname("b3SetAllocator");
extern fn CInt get_byte_count() @cname("b3GetByteCount");

extern fn void* darg_aligned_alloc(usz alignment, usz size) @cname("aligned_alloc");
extern fn void darg_free(void* memory) @cname("free");

int allocations;
int frees;

fn void* counting_alloc(int size, int alignment)
{
	allocations++;
	// aligned_alloc wants a size that is a multiple of the alignment.
	usz alignment_bytes = (usz)alignment;
	usz rounded = ((usz)size + alignment_bytes - 1) / alignment_bytes * alignment_bytes;
	return darg_aligned_alloc(alignment_bytes, rounded);
}

fn void counting_free(void* memory)
{
	if (memory != null) frees++;
	darg_free(memory);
}

fn MeshData* one_triangle()
{
	Vec3[3] vertices = { { 0.0f, 0.0f, 0.0f }, { 0.0f, 0.0f, 1.0f }, { 1.0f, 0.0f, 1.0f } };
	CInt[3] indices = { 0, 1, 2 };
	MeshDef def = { .vertices = &vertices, .indices = &indices, .vertex_count = 3, .triangle_count = 1 };
	return physics::create_mesh(&def, null, 0);
}

fn void box3d_allocates_through_the_hooks_it_is_given_and_frees_all_it_took() @test
{
	// Set before Box3D allocates anything, and never again in this process.
	set_allocator(&counting_alloc, &counting_free);
	CInt bytes_before = get_byte_count();
	int allocations_before = allocations;

	WorldId world = physics_step::game_world();
	MeshData* mesh = one_triangle();
	assert(mesh != null, "a triangle makes no mesh");
	BodyDef body_def = physics::default_body_def();
	BodyId body = physics::create_body(world, &body_def);
	ShapeDef shape_def = physics::default_shape_def();
	physics::create_mesh_shape(body, &shape_def, mesh, { 1.0f, 1.0f, 1.0f });

	assert(allocations > allocations_before, "the world and its mesh were made without one allocation through the hooks");
	assert(get_byte_count() > bytes_before, "the byte count is %d after a world and a mesh, from %d", get_byte_count(), bytes_before);
	assert(get_byte_count() >= mesh.byte_count, "the byte count is %d, less than the mesh's %d", get_byte_count(), mesh.byte_count);

	// The world first, then the mesh its shape pointed at.
	physics::destroy_world(world);
	CInt bytes_with_mesh = get_byte_count();
	assert(bytes_with_mesh >= mesh.byte_count, "destroying the world freed the mesh it does not own: %d bytes left, the mesh is %d", bytes_with_mesh, mesh.byte_count);
	physics::destroy_mesh(mesh);

	assert(get_byte_count() == bytes_before, "%d bytes are still held, from %d", get_byte_count(), bytes_before);
	assert(frees == allocations, "%d allocations and %d frees", allocations, frees);
}
