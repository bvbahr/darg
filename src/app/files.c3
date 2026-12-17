// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// Reading content from disk, which the simulation's modules may not do: they take text, and this hands it to them.
module darg::app::files;

import darg::sim::content;
import darg::sim::course;
import darg::sim::course_read;
import darg::sim::sim;
import darg::sim::tuning;
import darg::sim::vehicle_tuning;
import darg::sources::cache;
import darg::sources::pins;
import darg::sources::vehicle_source;
import darg::view::look;
import std::io;
import std::io::file;

faultdef UNREADABLE;

// Reads the tuning, the look and the course from `directory`; false, after saying why on stderr, if any is unreadable or
// refused. The course is the caller's to free, whatever this returns.
fn bool load_content(String directory, tuning::Tuning* tuning, look::Look* look, course::Course* proving_ground)
{
	content::Refusal refusal;
	@pool()
	{
		String tuning_path = string::tformat("%s/tuning.json", directory);
		String? tuning_text = read(tuning_path);
		if (catch tuning_text)
		{
			io::eprintfn("tuning: cannot read %s", tuning_path);
			return false;
		}
		if (!tuning::load(tuning_text, tuning, &refusal))
		{
			io::eprintfn("%s", refusal.message());
			return false;
		}
		String look_path = string::tformat("%s/look.json", directory);
		String? look_text = read(look_path);
		if (catch look_text)
		{
			io::eprintfn("look: cannot read %s", look_path);
			return false;
		}
		if (!look::load(look_text, look, &refusal))
		{
			io::eprintfn("%s", refusal.message());
			return false;
		}
		// A course the loader refuses stops the game as a bad tuning does.
		if (!read_course(string::tformat("%s/course", directory), proving_ground, &refusal))
		{
			io::eprintfn("%s", refusal.message());
			return false;
		}
	};
	return true;
}

// The 4x4 the game drives, as it was read: the vehicle `tuning.vehicle.blueprint` names, from the pinned sources the fetch
// left verified in the cache, and the vehicle tuning that cites their commit. Everything the simulation is given of it
// is borrowed from here, so this outlives every simulation made of it.
struct Car
{
	pins::Pins pins;
	cache::Cache sources;
	vehicle_source::Driven driven;
	vehicle_tuning::VehicleTuning cited;
}

// Returns what `load_car` allocated.
fn void Car.free(&self, Allocator allocator)
{
	self.driven.free(allocator);
	self.sources.free();
	*self = { };
}

// What `sim::create` builds the car from.
fn sim::CarSource Car.source(&self) => { .assembly = &self.driven.loaded.assembly, .vehicle = &self.driven.driving, .tuning = &self.cited };

// Reads the car `tuning` names into `car`, in `allocator`: its sources from the cache (found as the environment says, so the
// game runs through mise) and its vehicle tuning from `directory`. False, after saying why on stderr, if the cache is not
// there or verified, or anything is unreadable or refused; `car` is then empty.
fn bool load_car(String directory, tuning::Tuning* tuning, Allocator allocator, Car* car)
{
	content::Refusal refusal;
	Car got;
	@pool()
	{
		if (!cache::locate(allocator, &got.pins, &got.sources, &refusal))
		{
			io::eprintfn("%s", refusal.message());
			return false;
		}
		if (!vehicle_source::load_driven(allocator, &got.sources, tuning.vehicle.blueprint.str(), &got.driven, &refusal))
		{
			io::eprintfn("%s", refusal.message());
			got.sources.free();
			return false;
		}
		String path = string::tformat("%s/vehicle_tuning.json", directory);
		String? text = read(path);
		if (catch text)
		{
			io::eprintfn("vehicle tuning: cannot read %s", path);
			got.free(allocator);
			return false;
		}
		if (!vehicle_tuning::load(text, got.pins.commit(), &got.cited, &refusal))
		{
			io::eprintfn("%s", refusal.message());
			got.free(allocator);
			return false;
		}
	};
	*car = got;
	return true;
}

// Reads the course in `directory`: its root document, then each part that names, beside it. False, with the reason in
// `refusal`, if a file is unreadable or the course is refused. The temporary allocator holds the texts, so the caller
// reads inside its `@pool`.
fn bool read_course(String directory, course::Course* loaded, content::Refusal* refusal)
{
	String root_path = string::tformat("%s/%s", directory, course_read::ROOT_FILE);
	String? root_text = read(root_path);
	if (catch root_text) return unreadable(root_path, refusal);
	course::Manifest manifest;
	if (!course_read::read_manifest(root_text, &manifest, refusal)) return false;
	course_read::PartText[] parts = mem::talloc_array(course_read::PartText, (sz)manifest.part_count);
	// By index: a name is viewed in the manifest's own label, which a loop variable would copy.
	for (usz i = 0; i < manifest.part_count; i++)
	{
		String name = manifest.parts[i].str();
		String part_path = string::tformat("%s/%s", directory, name);
		String? part_text = read(part_path);
		if (catch part_text) return unreadable(part_path, refusal);
		parts[i] = { .name = name, .text = part_text };
	}
	return course_read::load(root_text, parts, loaded, refusal);
}

fn bool unreadable(String path, content::Refusal* refusal)
{
	(void)refusal.refuse("course: cannot read %s", path);
	return false;
}

// The whole file at `path`, in the temporary allocator, so the caller reads it inside its `@pool`.
fn String? read(String path)
{
	char[]? bytes = file::load_temp(path);
	if (catch bytes) return UNREADABLE~;
	return (String)bytes;
}
