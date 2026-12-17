// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// A simulation frees what it made, in the order Box3D needs: Box3D copies a hull into its world but keeps a pointer to
// the mesh a shape was made of, so each mesh is freed once, after the world that points at it is gone, and the bytes
// Box3D holds come back to what they were. Every mesh is registered with its world as it is made (the simulation's
// observer), and each free Box3D's allocator sees is asked whether the block is a registered mesh and whether that mesh's
// world is still valid. A process of its own, after the others (`mise run teardown-test`), as the hooks are the process's.
module darg::tests::teardown::sim_teardown_tests;

import darg::physics;
import darg::sim::command;
import darg::sim::content;
import darg::sim::course;
import darg::sim::sim;
import darg::sim::tuning;
import darg::tests::fixtures;
import darg::tests::pinned_car;
import darg::tests::sim_scene;
import darg::tests::teardown::hooks;

const usz MAX_MESHES = 64;

struct Registered
{
	WorldId world;
	MeshData* mesh;
	int frees;
	// Whether the world was still valid at any of this mesh's frees.
	bool freed_under_a_live_world;
	// Set when its address was handed out again after its free: later frees there are another block's.
	bool address_reused;
}

Registered[MAX_MESHES] registered;
usz registered_count;

fn void register_mesh(void* context, WorldId world, MeshData* mesh)
{
	assert(registered_count < MAX_MESHES);
	registered[registered_count] = { .world = world, .mesh = mesh };
	registered_count++;
}

// A block handed out at a registered mesh's address means the mesh's own block was given back, and that this is another.
fn void on_alloc(void* context, void* memory)
{
	for (usz i = 0; i < registered_count; i++)
	{
		if ((void*)registered[i].mesh == memory) registered[i].address_reused = true;
	}
}

fn void on_free(void* context, void* memory)
{
	for (usz i = 0; i < registered_count; i++)
	{
		if ((void*)registered[i].mesh != memory || registered[i].address_reused) continue;
		registered[i].frees++;
		if (physics::world_is_valid(registered[i].world)) registered[i].freed_under_a_live_world = true;
	}
}

fn void begin()
{
	hooks::install();
	registered_count = 0;
	hooks::watcher = &on_free;
	hooks::alloc_watcher = &on_alloc;
	hooks::watcher_context = null;
}

fn void end()
{
	hooks::watcher = null;
	hooks::alloc_watcher = null;
}

// Every mesh made since `begin` was freed once and not under its world, and Box3D holds `bytes` again.
fn void assert_torn_down(String what, CInt bytes, usz meshes_at_least)
{
	assert(registered_count >= meshes_at_least, "%s: %d meshes were made, at least %d expected, or this holds nothing", what, registered_count, meshes_at_least);
	for (usz i = 0; i < registered_count; i++)
	{
		assert(registered[i].frees == 1, "%s: mesh %d was freed %d times", what, i, registered[i].frees);
		assert(!registered[i].freed_under_a_live_world, "%s: mesh %d was freed while its world was alive", what, i);
	}
	assert(hooks::bytes_held() == bytes, "%s: Box3D holds %d bytes, from %d", what, hooks::bytes_held(), bytes);
}

fn sim::Sim make(tuning::Tuning* tuning, course::Course* course)
{
	sim::Sim made;
	content::Refusal refusal;
	assert(sim::create(tuning, course, pinned_car::source(), &made, &refusal, { .observe = &register_mesh, .context = null }), "%s", refusal.message());
	return made;
}

fn void a_simulation_frees_its_meshes_after_its_world() @test
{
	begin();
	defer end();
	CInt bytes = hooks::bytes_held();
	course::Course lanes;
	fixtures::read_course(fixtures::lanes_course_texts(), &lanes);
	tuning::Tuning tuning = sim_scene::game_tuning_at("run_up");
	sim::Sim sim = make(&tuning, &lanes);
	for (int i = 0; i < 60; i++) sim.step({ .throttle = 1.0f });
	sim.destroy();
	lanes.free();
	assert_torn_down("a destroyed simulation", bytes, 1);
}

// A course refused at stage 3 has made its meshes by then, and gives them back at once.
fn void a_build_refused_after_its_meshes_frees_them() @test
{
	begin();
	defer end();
	CInt bytes = hooks::bytes_held();
	course::Course lanes;
	fixtures::CourseTexts floating = fixtures::lanes_course_texts().mutated("lanes.json", "\"position\": [0.0, 0.02, -5.0]", "\"position\": [0.0, 0.5, -5.0]");
	fixtures::read_course(floating, &lanes);
	tuning::Tuning tuning = sim_scene::game_tuning_at("run_up");
	sim::Sim refused;
	content::Refusal refusal;
	assert(!sim::create(&tuning, &lanes, pinned_car::source(), &refused, &refusal, { .observe = &register_mesh, .context = null }));
	assert(refusal.message().contains("course: lanes.json: starts[0] \"run_up\": the ground at (0, -5) is"), "refused with '%s'", refusal.message());
	lanes.free();
	assert_torn_down("a refused build", bytes, 1);
}

// A replacement is built beside the running simulation, which is destroyed once the new one stands.
fn void a_replaced_simulation_frees_its_meshes_in_turn() @test
{
	begin();
	defer end();
	CInt bytes = hooks::bytes_held();
	course::Course lanes;
	fixtures::read_course(fixtures::lanes_course_texts(), &lanes);
	tuning::Tuning tuning = sim_scene::game_tuning_at("run_up");
	sim::Sim first = make(&tuning, &lanes);
	sim::Sim second = make(&tuning, &lanes);
	first.destroy();
	usz made_by_the_first = registered_count / 2;
	for (usz i = 0; i < made_by_the_first; i++) assert(registered[i].frees == 1, "the first simulation's mesh %d was freed %d times", i, registered[i].frees);
	for (usz i = made_by_the_first; i < registered_count; i++) assert(registered[i].frees == 0, "the second simulation's mesh %d was freed by the first's destruction", i);
	for (int i = 0; i < 60; i++) second.step({ .throttle = 1.0f });
	second.destroy();
	lanes.free();
	assert_torn_down("a replaced simulation", bytes, 2);
}
