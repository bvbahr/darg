// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// Where the pinned vehicle sources are on this machine, and the reading of them. `mise run vehicle-sources` fetches what
// toolchain/vehicle-sources.json pins into DARG_CACHE, each source verified by its digest and kept under it, and every
// task that reads the sources depends on it. The fetch is the one verifier: it compares each extracted pack with its
// archive byte for byte on every run, and this reads the extracted tree and does not hash again.
//
// Each entry of the cache is a link to a complete version folder, swapped whole by one rename, so the link is resolved
// once, here, and every file is read through the folder it named: a repair that replaces the entry while a vehicle loads
// cannot mix two versions in it, as the replaced one is kept until an explicit prune (D-HPCNBJNQ2VAZGZYY).
//
// A path comes from the pins and from the sources' own ids, never from a search. The assets stay out of the repo and out
// of any published artefact (D-JO7PNQYUUANSDMVD); this only reads them.
module darg::sources::cache;

import darg::sim::content;
import darg::sources::pins;
import std::io::file;
import std::io::path;
import std::os::env;

const String CACHE_VARIABLE = "DARG_CACHE";
// The folder of the cache that the fetch keeps its entries in, by digest, and the folder inside it of the versions the
// entries link to.
const String ENTRIES = "by-sha256";
const String VERSIONS = "versions/";
const String VEHICLES_FILE = "vehicles.json";
const String MANIFEST_FILE = "manifest.json";
const String FETCH = "run `mise run vehicle-sources`";

faultdef UNREADABLE, NOT_PINNED, OUTSIDE_THE_PACK;

// The folder each source was resolved to, and the pack each of the packs' folders belongs to.
struct Cache
{
	Allocator allocator;
	String vehicles;
	String manifest;
	String[] pack_names;
	String[] pack_folders;
}

// Returns what `open` allocated.
fn void Cache.free(&self)
{
	alloc::free(self.allocator, self.vehicles.ptr);
	alloc::free(self.allocator, self.manifest.ptr);
	foreach (i, name : self.pack_names)
	{
		alloc::free(self.allocator, name.ptr);
		alloc::free(self.allocator, self.pack_folders[i].ptr);
	}
	alloc::free(self.allocator, self.pack_names.ptr);
	alloc::free(self.allocator, self.pack_folders.ptr);
	*self = { };
}

// Reads the pin file and finds the cache as the environment says (`mise run` sets DARG_CACHE), then opens it. False, with
// the reason in `refusal`, leaves `cache` and `pins` as they were.
fn bool locate(Allocator allocator, Pins* pins, Cache* cache, content::Refusal* refusal)
{
	refusal.len = 0;
	@pool()
	{
		String? folder = env::tget_var(CACHE_VARIABLE);
		if (catch folder)
		{
			refusal.refuse("%s is not set: run through mise, which sets it", CACHE_VARIABLE);
			return false;
		}
		char[]? text = file::load_temp(pins::PATH);
		if (catch text)
		{
			refusal.refuse("cannot read %s", pins::PATH);
			return false;
		}
		// Both outputs are published together, once the cache has opened against the pins that were read.
		Pins read;
		if (!pins::read((String)text, &read, refusal)) return false;
		if (!open(allocator, folder, &read, cache, refusal)) return false;
		*pins = read;
		return true;
	};
}

// Resolves each source's entry in the cache at `folder`, once. False, with the reason in `refusal`, leaves `cache` as it was.
fn bool open(Allocator allocator, String folder, Pins* pins, Cache* cache, content::Refusal* refusal)
{
	refusal.len = 0;
	Cache opened = { .allocator = allocator };
	@pool()
	{
		String? vehicles = resolve(allocator, refusal, folder, pins.vehicles.str(), VEHICLES_FILE);
		if (catch vehicles) return false;
		opened.vehicles = vehicles;
		String? manifest = resolve(allocator, refusal, folder, pins.manifest.str(), MANIFEST_FILE);
		if (catch manifest)
		{
			opened.free();
			return false;
		}
		opened.manifest = manifest;
		opened.pack_names = alloc::new_array(allocator, String, (sz)pins.pack_count);
		opened.pack_folders = alloc::new_array(allocator, String, (sz)pins.pack_count);
		for (usz i = 0; i < pins.pack_count; i++)
		{
			String? tree = resolve(allocator, refusal, folder, pins.packs[i].digest.str(), pins.packs[i].name());
			if (catch tree)
			{
				// What was resolved so far is released with what was not.
				opened.pack_names = opened.pack_names[:i];
				opened.pack_folders = opened.pack_folders[:i];
				opened.free();
				return false;
			}
			opened.pack_names[i] = (String)alloc::clone_slice(allocator, (char[])pins.packs[i].name());
			opened.pack_folders[i] = tree;
		}
	};
	*cache = opened;
	return true;
}

// The folder the entry of `digest` links to, named for `what` it holds.
fn String? resolve(Allocator allocator, content::Refusal* refusal, String folder, String digest, String what)
{
	String entry = string::tformat("%s/%s/%s", folder, ENTRIES, digest);
	String? target = path::treadlink(entry);
	if (catch target) return refusal.refuse("the cache has no entry for %s, %s: %s", what, digest, FETCH)~;
	if (!target.starts_with(VERSIONS) || target.contains(".."))
	{
		return refusal.refuse("the cache's entry for %s is not a link to one of the fetch's versions, %s: %s", what, digest, FETCH)~;
	}
	return string::format(allocator, "%s/%s/%s", folder, ENTRIES, target);
}

// skelly's vehicles.json at the pinned commit.
fn char[]? Cache.read_vehicles(&self) => file::load_temp(string::tformat("%s/%s", self.vehicles, VEHICLES_FILE));

// The release's manifest.json.
fn char[]? Cache.read_manifest(&self) => file::load_temp(string::tformat("%s/%s", self.manifest, MANIFEST_FILE));

// `path` inside `pack`, one of the pins' packs and read through the folder this resolved it to: the file's bytes, in the
// temporary allocator.
fn char[]? Cache.read_pack(&self, String pack, String path)
{
	if (!inside(path)) return OUTSIDE_THE_PACK~;
	foreach (i, name : self.pack_names)
	{
		if (name == pack) return file::load_temp(string::tformat("%s/%s/%s", self.pack_folders[i], pack, path));
	}
	return NOT_PINNED~;
}

// Whether `path` stays inside the folder it is joined to: '/'-separated names, none empty, ".", or "..".
fn bool inside(String path)
{
	usz start = 0;
	for (usz i = 0; i <= path.len; i++)
	{
		if (i < path.len && path[i] != '/') continue;
		String segment = path[start:i - start];
		if (segment.len == 0 || segment == "." || segment == "..") return false;
		start = i + 1;
	}
	return true;
}
