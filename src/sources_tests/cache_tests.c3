// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The pins and the cache: what is read of a pin document, and that the cache hands out only files of a pinned pack, found
// through the digests the pins name. The exact reading and its refusals are held on a synthetic pin document, so that no
// test repeats what toolchain/vehicle-sources.json says; the real pins are held to the real cache and to the golden.
module darg::sources_tests::cache_tests;

import darg::sim::content;
import darg::sources::cache;
import darg::sources::pins;
import darg::sources_tests::support;
import std::os::env;

fn String pin_file() => (String)$embed("../../toolchain/vehicle-sources.json");

// `count` copies of `c`.
fn String repeated(char c, usz count)
{
	char[] chars = alloc::new_array(tmem, char, (sz)count);
	foreach (&each : chars) *each = c;
	return (String)chars;
}

// A pin document of the shape the real one has, whose every digest is a repeated digit.
fn String synthetic()
{
	return string::tformat(
		`{"skelly_assets":{"manifest":"%s","packs":{"pack.one":"%s","pack.two":"%s"}},"skelly":{"commit":"%s","vehicles":{"sha256":"%s"}}}`,
		repeated('1', 64),
		repeated('2', 64),
		repeated('3', 64),
		repeated('4', 40),
		repeated('5', 64)
	);
}

fn String refusal_of_pins(String text)
{
	pins::Pins pins;
	content::Refusal refusal;
	if (pins::read(text, &pins, &refusal)) return "";
	return string::tformat("%s", refusal.message());
}

fn void the_pins_name_the_commit_the_manifest_the_vehicles_and_each_pack() @test
{
	@pool()
	{
		pins::Pins pins;
		content::Refusal refusal;
		assert(pins::read(synthetic(), &pins, &refusal), "the pins are refused: %s", refusal.message());
		assert(pins.commit() == repeated('4', 40));
		assert(pins.vehicles.str() == repeated('5', 64));
		assert(pins.manifest.str() == repeated('1', 64));
		assert(pins.pack_count == 2);
		assert(pins.packs[0].name() == "pack.one" && pins.packs[0].digest.str() == repeated('2', 64));
		assert(pins.packs[1].name() == "pack.two" && pins.packs[1].digest.str() == repeated('3', 64));
	};
}

fn void a_digest_that_is_not_lower_case_hex_of_the_right_length_is_refused() @test
{
	@pool()
	{
		String pinned = synthetic();
		String refusal = refusal_of_pins(support::replaced_once(pinned, repeated('5', 64), repeated('5', 8)));
		assert(refusal.contains("skelly.vehicles.sha256 must be 64 lower-case hex digits"), "got '%s'", refusal);
		refusal = refusal_of_pins(support::replaced_once(pinned, repeated('1', 64), repeated('A', 64)));
		assert(refusal.contains("skelly_assets.manifest must be 64 lower-case hex digits"), "got '%s'", refusal);
		refusal = refusal_of_pins(support::replaced_once(pinned, repeated('2', 64), "xyz"));
		assert(refusal.contains("skelly_assets.packs.pack.one must be 64 lower-case hex digits"), "got '%s'", refusal);
		refusal = refusal_of_pins(support::replaced_once(pinned, repeated('4', 40), repeated('4', 39)));
		assert(refusal.contains("skelly.commit must be 40 lower-case hex digits"), "got '%s'", refusal);
	};
}

fn void a_pin_that_is_missing_is_refused() @test
{
	@pool()
	{
		String refusal = refusal_of_pins(support::replaced_once(synthetic(), `"manifest"`, `"manifesto"`));
		assert(refusal.contains("manifest is missing"), "got '%s'", refusal);
	};
}

fn void a_pack_pinned_twice_is_refused() @test
{
	@pool()
	{
		String refusal = refusal_of_pins(support::replaced_once(synthetic(), `"pack.two"`, `"pack.one"`));
		assert(refusal.contains("pack.one is given 2 times"), "got '%s'", refusal);
	};
}

fn void the_real_pins_are_read_and_the_golden_was_taken_at_their_commit() @test
{
	@pool()
	{
		pins::Pins pins;
		content::Refusal refusal;
		assert(pins::read(pin_file(), &pins, &refusal), "the pins are refused: %s", refusal.message());
		assert(pins.pack_count > 0);
		content::Reader reader = { .document = "golden", .refusal = &refusal };
		content::Node* root = reader.parse(support::golden_text())!!;
		content::Node* produced = reader.object(root, "", "produced")!!;
		assert(reader.name(produced, "produced.", "skelly_commit")!! == pins.commit());
	};
}

fn void a_cache_without_the_pinned_entries_is_refused_naming_the_fetch() @test
{
	@pool()
	{
		pins::Pins pins;
		content::Refusal refusal;
		assert(pins::read(synthetic(), &pins, &refusal));
		cache::Cache sources;
		assert(!cache::open(mem, "/nonexistent-darg-cache", &pins, &sources, &refusal));
		String message = string::tformat("%s", refusal.message());
		assert(message.contains("the cache has no entry for vehicles.json"), "got '%s'", message);
		assert(message.contains("mise run vehicle-sources"), "got '%s'", message);
	};
}

fn void locating_a_cache_that_does_not_open_leaves_the_callers_pins_and_cache_as_they_were() @test
{
	@pool()
	{
		String? before = env::tget_var(cache::CACHE_VARIABLE);
		env::set_var(cache::CACHE_VARIABLE, "/nonexistent-darg-cache");
		defer
		{
			if (try before)
			{
				env::set_var(cache::CACHE_VARIABLE, before);
			}
			else
			{
				env::clear_var(cache::CACHE_VARIABLE);
			}
		}
		pins::Pins pins = { .pack_count = 7 };
		pins.skelly_commit[0] = 'z';
		cache::Cache sources = { .vehicles = "kept" };
		content::Refusal refusal;
		assert(!cache::locate(mem, &pins, &sources, &refusal));
		assert(refusal.message().contains("the cache has no entry"), "got '%s'", refusal.message());
		assert(pins.pack_count == 7 && pins.skelly_commit[0] == 'z', "the pins were written before the cache opened");
		assert(sources.vehicles == "kept", "the cache was written though it did not open");
	};
}

fn void the_cache_reads_a_file_of_a_pinned_pack_and_no_other() @test
{
	@pool()
	{
		pins::Pins pins;
		cache::Cache sources;
		support::open(&pins, &sources);
		defer sources.free();
		String pack = pins.packs[0].name();
		assert(sources.read_pack(pack, "vehicles/classic_4x4.placements.json")!!.len > 0);
		assert(@catch(sources.read_pack("not.a.pinned.pack", "vehicles/classic_4x4.placements.json")) == cache::NOT_PINNED);
		assert(@catch(sources.read_pack(pack, "../vehicles.json")) == cache::OUTSIDE_THE_PACK);
		assert(@catch(sources.read_pack(pack, "/etc/passwd")) == cache::OUTSIDE_THE_PACK);
		assert(@catch(sources.read_pack(pack, "things//x")) == cache::OUTSIDE_THE_PACK);
		assert(@catch(sources.read_pack(pack, "things/nothing.json")) != cache::NOT_PINNED);
	};
}

fn void a_path_stays_inside_its_pack_when_no_segment_is_empty_or_a_step_up() @test
{
	assert(cache::inside("things/a.model.json"));
	assert(cache::inside("a"));
	assert(!cache::inside(""));
	assert(!cache::inside("a/../b"));
	assert(!cache::inside("./a"));
	assert(!cache::inside("a/"));
	assert(!cache::inside("/a"));
}
