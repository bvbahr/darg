// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// Reading content from disk, which the simulation's modules may not do: they take text, and this hands it to them.
module darg::app::files;

import darg::input::script;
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

// Reads the tuning of `directory`, `override_path` laid over it when that is not empty (D-XNEH4PPE6B2WOPZU), into `tuning`,
// and the tuning in force as compact JSON into `json`, in `allocator`, which the caller frees. False, with the reason in
// `refusal`, if either file is unreadable or refused; `tuning` is then not to be used and `json` is empty.
fn bool read_tuning(String directory, String override_path, Allocator allocator, tuning::Tuning* tuning, String* json, content::Refusal* refusal)
{
	*json = { };
	@pool()
	{
		String path = string::tformat("%s/tuning.json", directory);
		String? text = read(path);
		if (catch text) return refuse_unreadable("tuning", path, refusal);
		if (override_path.len == 0) return tuning::load_effective(text, null, json, allocator, tuning, refusal);
		String? partial = read(override_path);
		if (catch partial) return refuse_unreadable(tuning::OVERRIDE_DOCUMENT, override_path, refusal);
		return tuning::load_effective(text, &partial, json, allocator, tuning, refusal);
	};
}

// Reads the script at `path` into `script`. False, with the reason in `refusal`, if it is unreadable or refused.
fn bool read_script(String path, script::Script* script, content::Refusal* refusal)
{
	@pool()
	{
		String? text = read(path);
		if (catch text) return refuse_unreadable(script::DOCUMENT, path, refusal);
		return script::load(text, script, refusal);
	};
}

// Reads the look of `directory` into `look`. False, with the reason in `refusal`, if it is unreadable or refused.
fn bool read_look(String directory, look::Look* look, content::Refusal* refusal)
{
	@pool()
	{
		String path = string::tformat("%s/look.json", directory);
		String? text = read(path);
		if (catch text) return refuse_unreadable("look", path, refusal);
		return look::load(text, look, refusal);
	};
}

// The font the overlay is baked from, in the content directory, beside its licence.
const String FONT_FILE = "fonts/ProggyClean.ttf";

// Reads the overlay's font of `directory` into `font`, which the caller frees (`free(font.ptr)`). False, with the reason in
// `refusal`, if it is unreadable.
fn bool read_font(String directory, char[]* font, content::Refusal* refusal)
{
	@pool()
	{
		String path = string::tformat("%s/%s", directory, FONT_FILE);
		char[]? bytes = file::load(mem, path);
		if (catch bytes) return refuse_unreadable("overlay font", path, refusal);
		*font = bytes;
		return true;
	};
}

// Reads the course of `directory` into `proving_ground`. False, with the reason in `refusal`, if a file is unreadable or the
// course is refused; the course is the caller's to free, whatever this returns.
fn bool read_course_of(String directory, course::Course* proving_ground, content::Refusal* refusal)
{
	@pool()
	{
		return read_course(string::tformat("%s/course", directory), proving_ground, refusal);
	};
}

// Reads the tuning (with the override at `override_path` laid over it, unless that is empty), the look and the course from
// `directory`; false, after saying why on stderr, if any is unreadable or refused. The course is the caller's to free,
// whatever this returns.
fn bool load_content(String directory, String override_path, tuning::Tuning* tuning, look::Look* look, course::Course* proving_ground)
{
	content::Refusal refusal;
	// A course the loader refuses stops the game as a bad tuning does.
	bool tuned;
	@pool()
	{
		String effective;
		tuned = read_tuning(directory, override_path, tmem, tuning, &effective, &refusal);
	};
	if (!tuned || !read_look(directory, look, &refusal) || !read_course_of(directory, proving_ground, &refusal))
	{
		io::eprintfn("%s", refusal.message());
		return false;
	}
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
// game runs through mise) and its vehicle tuning from `directory`. False, with the reason in `refusal`, if the cache is not
// there or verified, or anything is unreadable or refused; `car` is then as it was and nothing is left allocated.
fn bool load_car(String directory, tuning::Tuning* tuning, Allocator allocator, Car* car, content::Refusal* refusal)
{
	Car got;
	@pool()
	{
		if (!cache::locate(allocator, &got.pins, &got.sources, refusal)) return false;
		if (!vehicle_source::load_driven(allocator, &got.sources, tuning.vehicle.blueprint.str(), &got.driven, refusal))
		{
			got.sources.free();
			return false;
		}
		String path = string::tformat("%s/vehicle_tuning.json", directory);
		String? text = read(path);
		if (catch text)
		{
			got.free(allocator);
			return refuse_unreadable("vehicle tuning", path, refusal);
		}
		if (!vehicle_tuning::load(text, got.pins.commit(), &got.cited, refusal))
		{
			got.free(allocator);
			return false;
		}
	};
	*car = got;
	return true;
}

fn bool refuse_unreadable(String document, String path, content::Refusal* refusal)
{
	(void)refusal.refuse("%s: cannot read %s", document, path);
	return false;
}

// Reads the course in `directory`: its root document, then each part that names, beside it. False, with the reason in
// `refusal`, if a file is unreadable or the course is refused. The temporary allocator holds the texts, so the caller
// reads inside its `@pool`.
fn bool read_course(String directory, course::Course* loaded, content::Refusal* refusal)
{
	String root_path = string::tformat("%s/%s", directory, course_read::ROOT_FILE);
	String? root_text = read(root_path);
	if (catch root_text) return refuse_unreadable("course", root_path, refusal);
	course::Manifest manifest;
	if (!course_read::read_manifest(root_text, &manifest, refusal)) return false;
	course_read::PartText[] parts = mem::talloc_array(course_read::PartText, (sz)manifest.part_count);
	// By index: a name is viewed in the manifest's own label, which a loop variable would copy.
	for (usz i = 0; i < manifest.part_count; i++)
	{
		String name = manifest.parts[i].str();
		String part_path = string::tformat("%s/%s", directory, name);
		String? part_text = read(part_path);
		if (catch part_text) return refuse_unreadable("course", part_path, refusal);
		parts[i] = { .name = name, .text = part_text };
	}
	return course_read::load(root_text, parts, loaded, refusal);
}

// The whole file at `path`, in the temporary allocator, so the caller reads it inside its `@pool`.
fn String? read(String path)
{
	char[]? bytes = file::load_temp(path);
	if (catch bytes) return UNREADABLE~;
	return (String)bytes;
}
