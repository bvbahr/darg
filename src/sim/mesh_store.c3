// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The one owner of the collision meshes a simulation makes. Box3D copies a hull into the world but keeps a pointer to a
// mesh's data, so a mesh must outlive the world its shape is in and be freed after it, exactly once. C3's checks cannot
// see a native free, so the order is one place to read and one test to hold (src/tests/teardown): the store keeps each
// mesh with the world it was made for, and `free` is called after those worlds are destroyed.
//
// The store takes an optional observer, none in the game, told of each mesh with its world as it is created, so that a
// build that is refused later has registered its meshes too.
module darg::sim::mesh_store;

import darg::physics;
import std::collections::list;

// Told of a mesh just made for `world`, with the context the observer was given.
alias Observe = fn void(void* context, WorldId world, MeshData* mesh);

struct Observer
{
	Observe observe;
	void* context;
}

struct Entry
{
	WorldId world;
	MeshData* mesh;
}

struct Store
{
	List{Entry} entries;
	Observer observer;
}

fn void Store.init(&self, Observer observer = { })
{
	self.entries.init(mem);
	self.observer = observer;
}

// The mesh of `def`'s triangles for a shape in `world`, or null where they make none; it is the store's to free.
fn MeshData* Store.make(&self, WorldId world, MeshDef* def)
{
	MeshData* mesh = physics::create_mesh(def, null, 0);
	if (!mesh) return null;
	self.entries.push({ world, mesh });
	if (self.observer.observe) self.observer.observe(self.observer.context, world, mesh);
	return mesh;
}

// Whether `mesh` holds every triangle `def` gave. Box3D leaves out a triangle too small to stand on and says nothing, so
// a mesh made of the paving's triangles that is not whole has a hole a wheel falls through.
fn bool whole(MeshData* mesh, MeshDef* def) => mesh != null && mesh.triangle_count == def.triangle_count;

// Frees every mesh, once, in the order they were made. Every world they were made for is destroyed first: a shape
// still pointing at a freed mesh is read by the next step.
fn void Store.free(&self)
{
	foreach (entry : self.entries) physics::destroy_mesh(entry.mesh);
	self.entries.free();
}
