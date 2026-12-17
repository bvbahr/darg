// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// A vehicle of the pinned sources, assembled and with every GLB it draws read: the assembly says which pack files the
// vehicle leads to (src/sim/vehicle/assembly.c3), the cache is asked for them here and handed to it whole, and the GLB
// reader (src/model/glb.c3) turns each model's GLB into a mesh. It is the one place the three meet, and stays out of the
// simulation: it reads files, and the meshes are the renderer's.
module darg::sources::vehicle_source;

import darg::model::glb;
import darg::sim::assembly;
import darg::sim::content;
import darg::sim::vehicle;
import darg::sources::cache;
import std::collections::list;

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
		assembly::Documents documents;
		if (!gather(sources, vehicle, &documents, refusal)) return false;
		return load_documents(allocator, sources, &documents, vehicle, loaded, refusal);
	};
}

// A vehicle to drive: what `load` gives, and the typed vehicle the same sources' vehicles document gives of it.
struct Driven
{
	Loaded loaded;
	vehicle::Vehicle driving;
}

// Returns what `load_driven` allocated.
fn void Driven.free(&self, Allocator allocator)
{
	self.driving.free();
	self.loaded.free(allocator);
	*self = { };
}

// As `load`, and the vehicle read as well: what a game or a test hands the simulation to build the car from. False leaves
// `driven` as it was and allocates nothing that stays.
fn bool load_driven(Allocator allocator, cache::Cache* sources, String blueprint, Driven* driven, content::Refusal* refusal)
{
	refusal.len = 0;
	@pool()
	{
		assembly::Documents documents;
		if (!gather(sources, blueprint, &documents, refusal)) return false;
		Loaded loaded;
		if (!load_documents(allocator, sources, &documents, blueprint, &loaded, refusal)) return false;
		vehicle::Vehicle driving;
		if (!vehicle::read(allocator, &loaded.assembly, documents.vehicles, &driving, refusal))
		{
			loaded.free(allocator);
			return false;
		}
		*driven = { .loaded = loaded, .driving = driving };
		return true;
	};
}

// The documents `vehicle` is assembled from, all of them read from the cache, in the temporary allocator.
fn bool gather(cache::Cache* sources, String vehicle, assembly::Documents* documents, content::Refusal* refusal)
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
	documents.vehicles = (String)vehicles;
	documents.manifest = (String)manifest;

	assembly::Needs needs;
	needs.models.tinit();
	if (!assembly::needs(documents, vehicle, &needs, refusal)) return false;
	char[]? placements = sources.read_pack(needs.placements_pack.str(), needs.placements_path.str());
	if (catch placements)
	{
		refusal.refuse("cannot read %s/%s: %s", needs.placements_pack.str(), needs.placements_path.str(), cache::FETCH);
		return false;
	}
	documents.placements = (String)placements;

	List{assembly::Sidecar} sidecars;
	sidecars.tinit();
	foreach (&wanted : needs.models)
	{
		String path = assembly::sidecar_path(wanted.id.str());
		char[]? text = sources.read_pack(wanted.pack.str(), path);
		if (catch text)
		{
			refusal.refuse("cannot read %s/%s: %s", wanted.pack.str(), path, cache::FETCH);
			return false;
		}
		sidecars.push({ .id = wanted.id.str(), .text = (String)text });
	}
	documents.sidecars = sidecars.array_view();
	return true;
}

// As `load`, from documents read already: the models' GLBs are read from the cache.
fn bool load_documents(Allocator allocator, cache::Cache* sources, assembly::Documents* documents, String vehicle, Loaded* loaded, content::Refusal* refusal)
{
	Loaded read_loaded;
	if (!assembly::assemble(allocator, documents, vehicle, &read_loaded.assembly, refusal)) return false;
	read_loaded.meshes = alloc::new_array(allocator, glb::Model, read_loaded.assembly.models.len());
	foreach (i, &model : read_loaded.assembly.models)
	{
		if (!read_mesh(allocator, sources, model, &read_loaded.meshes[i], refusal))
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
fn bool read_mesh(Allocator allocator, cache::Cache* sources, assembly::Model* model, glb::Model* mesh, content::Refusal* refusal)
{
	@pool()
	{
		String file = string::tformat("%s/%s", model.pack.str(), model.file.str());
		char[]? bytes = sources.read_pack(model.pack.str(), model.file.str());
		if (catch bytes)
		{
			refusal.refuse("cannot read %s: %s", file, cache::FETCH);
			return false;
		}
		return glb::load(allocator, bytes, model.body_node.str(), file, mesh, refusal);
	};
}
