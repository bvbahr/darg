// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// A vehicle of the pinned sources, assembled and with every GLB it draws read: the assembly says which models the
// vehicle holds and where each one's GLB is (src/sim/vehicle/assembly.c3), the cache reads the files, and the GLB reader
// (src/model/glb.c3) turns each into a mesh. It is the one place the three meet, and stays out of the simulation: it
// reads files, and the meshes are the renderer's.
module darg::sources::vehicle;

import darg::model::glb;
import darg::sim::assembly;
import darg::sim::content;
import darg::sources::cache;

// An assembled vehicle and its meshes, one for each of the assembly's models, in the same order.
struct Loaded
{
	assembly::Assembly assembly;
	glb::Model[] meshes;
}

// Returns what `load` allocated.
fn void Loaded.free(&self, Allocator allocator)
{
	foreach (&mesh : self.meshes) mesh.free(allocator);
	alloc::free(allocator, self.meshes.ptr);
	self.assembly.free();
	*self = { };
}

// Loads `vehicle` of the cache's sources into `loaded`, in `allocator`. False, with the reason in `refusal` naming the file
// and what it is refused for, leaves `loaded` as it was and allocates nothing that stays.
fn bool load(Allocator allocator, cache::Cache* sources, String vehicle, Loaded* loaded, content::Refusal* refusal)
{
	refusal.len = 0;
	@pool()
	{
		char[]? vehicles = sources.read_vehicles();
		if (catch vehicles)
		{
			refusal.refuse("cannot read %s in %s: %s", cache::VEHICLES_FILE, sources.vehicles, cache::FETCH);
			return false;
		}
		char[]? manifest = sources.read_manifest();
		if (catch manifest)
		{
			refusal.refuse("cannot read %s in %s: %s", cache::MANIFEST_FILE, sources.manifest, cache::FETCH);
			return false;
		}
		assembly::Documents documents = { .vehicles = (String)vehicles, .manifest = (String)manifest, .fetch = &read, .context = sources };
		return load_documents(allocator, &documents, vehicle, loaded, refusal);
	};
}

// As `load`, from documents and a way to fetch the pack files they name: the GLBs are fetched as the sidecars are.
fn bool load_documents(Allocator allocator, assembly::Documents* documents, String vehicle, Loaded* loaded, content::Refusal* refusal)
{
	Loaded read_loaded;
	if (!assembly::assemble(allocator, documents, vehicle, &read_loaded.assembly, refusal)) return false;
	read_loaded.meshes = alloc::new_array(allocator, glb::Model, read_loaded.assembly.models.len());
	foreach (i, &model : read_loaded.assembly.models)
	{
		if (!read_mesh(allocator, documents, model, &read_loaded.meshes[i], refusal))
		{
			// The meshes read before this one are released with the assembly.
			read_loaded.meshes = read_loaded.meshes[:i];
			read_loaded.free(allocator);
			return false;
		}
	}
	*loaded = read_loaded;
	return true;
}

// The mesh of the model's GLB, its body node's.
fn bool read_mesh(Allocator allocator, assembly::Documents* documents, assembly::Model* model, glb::Model* mesh, content::Refusal* refusal)
{
	@pool()
	{
		String file = string::tformat("%s/%s", model.pack.str(), model.file.str());
		char[]? bytes = documents.fetch(documents.context, model.pack.str(), model.file.str());
		if (catch bytes)
		{
			refusal.refuse("cannot read %s: %s", file, cache::FETCH);
			return false;
		}
		return glb::load(allocator, bytes, model.body_node.str(), file, mesh, refusal);
	};
}

// What the assembly asks the cache for: a file of a pack.
fn char[]? read(void* context, String pack, String path)
{
	cache::Cache* sources = context;
	return sources.read_pack(pack, path);
}
