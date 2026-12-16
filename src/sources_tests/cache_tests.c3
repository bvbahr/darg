// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The pins and the cache: what is read of toolchain/vehicle-sources.json, and that the cache hands out only files of a
// pinned pack, found through the digests the pins name.
module darg::sources_tests::cache_tests;

import darg::sim::content;
import darg::sources::cache;
import darg::sources::pins;
import darg::sources_tests::support;

fn String pin_file() => (String)$embed("../../toolchain/vehicle-sources.json");

fn String refusal_of_pins(String text)
{
	pins::Pins pins;
	content::Refusal refusal;
	if (pins::read(text, &pins, &refusal)) return "";
	return string::tformat("%s", refusal.message());
}

fn void the_pins_name_the_commit_the_manifest_the_vehicles_and_each_pack() @test
{
	pins::Pins pins;
	content::Refusal refusal;
	assert(pins::read(pin_file(), &pins, &refusal), "the pins are refused: %s", refusal.message());
	assert(pins.commit() == "2fef84e1f1f1b199e4f4ebc94c8db9ffcfde8fa5");
	assert(pins.vehicles.str() == "4a29863bb6f3a999d5f379dcb423fe4c6734a28b8665519bd082cb7d210d8080");
	assert(pins.manifest.str() == "bf36ab058de4776528a20c3be7720a5a090bad9de0639c151ee3e92a79cd6a77");
	assert(pins.pack_count == 1);
	assert(pins.packs[0].name() == "skelly.ground-vehicles");
	assert(pins.packs[0].digest.str() == "b0572dd8a4a54a39e848a8435aa22146c5ab4a5620f0090f51d74c8185ef181f");
}

fn void a_digest_that_is_not_lower_case_hex_of_the_right_length_is_refused() @test
{
	String pinned = pin_file();
	String refusal = refusal_of_pins(support::replaced_once(pinned, "4a29863bb6f3a999d5f379dcb423fe4c6734a28b8665519bd082cb7d210d8080", "4a29863b"));
	assert(refusal.contains("skelly.vehicles.sha256 must be 64 lower-case hex digits"), "got '%s'", refusal);
	refusal = refusal_of_pins(support::replaced_once(pinned, "bf36ab058de4776528a20c3be7720a5a090bad9de0639c151ee3e92a79cd6a77", "BF36AB058DE4776528A20C3BE7720A5A090BAD9DE0639C151EE3E92A79CD6A77"));
	assert(refusal.contains("skelly_assets.manifest must be 64 lower-case hex digits"), "got '%s'", refusal);
	refusal = refusal_of_pins(support::replaced_once(pinned, "b0572dd8a4a54a39e848a8435aa22146c5ab4a5620f0090f51d74c8185ef181f", "xyz"));
	assert(refusal.contains("skelly_assets.packs.skelly.ground-vehicles must be 64 lower-case hex digits"), "got '%s'", refusal);
}

fn void a_pin_that_is_missing_is_refused() @test
{
	String refusal = refusal_of_pins(support::replaced_once(pin_file(), `"manifest"`, `"manifesto"`));
	assert(refusal.contains("manifest"), "got '%s'", refusal);
}

fn void a_pack_pinned_twice_is_refused() @test
{
	String pinned = pin_file();
	String twice = support::replaced_once(
		pinned,
		`"skelly.ground-vehicles": "b0572dd8a4a54a39e848a8435aa22146c5ab4a5620f0090f51d74c8185ef181f"`,
		`"skelly.ground-vehicles": "b0572dd8a4a54a39e848a8435aa22146c5ab4a5620f0090f51d74c8185ef181f", "skelly.ground-vehicles": "b0572dd8a4a54a39e848a8435aa22146c5ab4a5620f0090f51d74c8185ef181f"`
	);
	String refusal = refusal_of_pins(twice);
	assert(refusal != "", "a pack pinned twice is accepted");
}

fn void a_cache_without_the_pinned_entries_is_refused_naming_the_fetch() @test
{
	@pool()
	{
		pins::Pins pins;
		content::Refusal refusal;
		assert(pins::read(pin_file(), &pins, &refusal));
		cache::Cache sources;
		assert(!cache::open(mem, "/nonexistent-darg-cache", &pins, &sources, &refusal));
		String message = string::tformat("%s", refusal.message());
		assert(message.contains("the cache has no entry for vehicles.json"), "got '%s'", message);
		assert(message.contains("mise run vehicle-sources"), "got '%s'", message);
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
		assert(sources.read_pack("skelly.ground-vehicles", "vehicles/classic_4x4.placements.json")!!.len > 0);
		assert(@catch(sources.read_pack("skelly.other", "vehicles/classic_4x4.placements.json")) == cache::NOT_PINNED);
		assert(@catch(sources.read_pack("skelly.ground-vehicles", "../vehicles.json")) == cache::OUTSIDE_THE_PACK);
		assert(@catch(sources.read_pack("skelly.ground-vehicles", "/etc/passwd")) == cache::OUTSIDE_THE_PACK);
		assert(@catch(sources.read_pack("skelly.ground-vehicles", "things//x")) == cache::OUTSIDE_THE_PACK);
		assert(@catch(sources.read_pack("skelly.ground-vehicles", "things/nothing.json")) != cache::NOT_PINNED);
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
