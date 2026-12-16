// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The tuning that stands in for skelly's code constants cites where each value comes from, and bad tuning is refused at load,
// naming the key. The mutations are made to the tests' own fixture, which cites a commit of its own; that the shipped tuning
// cites the pinned commit is tested with the pins (src/sources_tests/driving_tests.c3).
module darg::tests::vehicle_tuning_tests;

import darg::sim::content;
import darg::sim::vehicle_tuning;
import darg::tests::fixtures;

// The commit the fixture's citations name.
const String FIXTURE_COMMIT = "0123456789abcdef0123456789abcdef01234567";
const String LOCK_CITATION = "\"skelly\": { \"commit\": \"0123456789abcdef0123456789abcdef01234567\", \"file\": \"fixture/lock.ts\", \"symbol\": \"LOCK\" }";

fn void refuses(String name, String from, String to, String mentions)
{
	@pool()
	{
		String text = fixtures::replaced(fixtures::vehicle_tuning_text(), from, to);
		vehicle_tuning::VehicleTuning loaded;
		content::Refusal refusal;
		assert(!vehicle_tuning::load(text, FIXTURE_COMMIT, &loaded, &refusal), "%s: the tuning loaded", name);
		assert(refusal.message().contains(mentions), "%s: refused with '%s', which does not mention '%s'", name, refusal.message(), mentions);
	};
}

fn void the_fixture_is_read() @test
{
	vehicle_tuning::VehicleTuning loaded;
	content::Refusal refusal;
	assert(vehicle_tuning::load(fixtures::vehicle_tuning_text(), FIXTURE_COMMIT, &loaded, &refusal), "%s", refusal.message());
	assert(loaded.steering_lock == 0.6f && loaded.spring_hz == 1.5f && loaded.damping_ratio == 0.5f && loaded.parked_length == 0.2f);
	assert(loaded.drag_coefficient == 0.3f && loaded.air_density == 1.0f && loaded.rolling_resistance == 0.02f && loaded.min_load_share == 0.05f);
}

fn void citations_of_another_commit_than_the_pinned_one_are_refused() @test
{
	vehicle_tuning::VehicleTuning loaded;
	content::Refusal refusal;
	assert(!vehicle_tuning::load(fixtures::vehicle_tuning_text(), "fedcba9876543210fedcba9876543210fedcba98", &loaded, &refusal));
	assert(refusal.message().contains("steering_lock.skelly.commit must be the skelly commit the vehicle sources pin"), "%s", refusal.message());
}

fn void a_value_with_a_bad_citation_is_refused() @test
{
	refuses("a value without its source", string::tformat(",\n    %s", LOCK_CITATION), "", "steering_lock.skelly is missing");
	refuses("a source as one string", LOCK_CITATION, "\"skelly\": \"fixture/lock.ts LOCK\"", "steering_lock.skelly must be an object");
	refuses(
		"a source without its commit",
		"\"skelly\": { \"commit\": \"0123456789abcdef0123456789abcdef01234567\", \"file\": \"fixture/lock.ts\"",
		"\"skelly\": { \"file\": \"fixture/lock.ts\"",
		"steering_lock.skelly.commit is missing"
	);
	refuses(
		"a commit cut short",
		"\"commit\": \"0123456789abcdef0123456789abcdef01234567\", \"file\": \"fixture/lock.ts\"",
		"\"commit\": \"01234567\", \"file\": \"fixture/lock.ts\"",
		"steering_lock.skelly.commit must be"
	);
	refuses(
		"a commit that is a number",
		"\"commit\": \"0123456789abcdef0123456789abcdef01234567\", \"file\": \"fixture/lock.ts\"",
		"\"commit\": 1, \"file\": \"fixture/lock.ts\"",
		"steering_lock.skelly.commit must be a string"
	);
	refuses("a source without its file", "\"file\": \"fixture/lock.ts\", ", "", "steering_lock.skelly.file is missing");
	refuses("an empty file", "\"fixture/lock.ts\"", "\"\"", "steering_lock.skelly.file must be a path");
	refuses("a file outside the repository", "\"fixture/lock.ts\"", "\"../lock.ts\"", "steering_lock.skelly.file must be a path");
	refuses("an absolute file", "\"fixture/lock.ts\"", "\"/fixture/lock.ts\"", "steering_lock.skelly.file must be a path");
	refuses("a file and a symbol in one", "\"fixture/lock.ts\"", "\"fixture/lock.ts LOCK\"", "steering_lock.skelly.file must be a path");
	refuses("a source without its symbol", ", \"symbol\": \"LOCK\"", "", "steering_lock.skelly.symbol is missing");
	refuses("an empty symbol", "\"symbol\": \"LOCK\"", "\"symbol\": \"\"", "steering_lock.skelly.symbol must be a name");
	refuses("a symbol with an empty part", "\"SPRING.hz\"", "\"SPRING..hz\"", "spring_hz.skelly.symbol must be a name");
	refuses("a symbol starting with a digit", "\"symbol\": \"LOCK\"", "\"symbol\": \"9LOCK\"", "steering_lock.skelly.symbol must be a name");
	refuses("an unknown key in a source", "\"symbol\": \"LOCK\"", "\"symbol\": \"LOCK\", \"line\": 3", "steering_lock.skelly.line is not a known key");
}

fn void a_value_out_of_range_is_refused() @test
{
	refuses("a lock past a right angle", "\"value\": 0.6", "\"value\": 1.6", "steering_lock.value must be between");
	refuses("a lock of none", "\"value\": 0.6", "\"value\": 0", "steering_lock.value must be between");
	refuses("a spring that does not spring", "\"value\": 1.5", "\"value\": 0", "spring_hz.value must be greater than 0");
	refuses("a damping of none", "\"value\": 0.5", "\"value\": 0", "damping_ratio.value must be greater than 0");
	refuses("a spring with no length", "\"value\": 0.2", "\"value\": 0", "parked_length.value must be greater than 0");
	refuses("a negative drag", "\"value\": 0.3", "\"value\": -0.3", "drag_coefficient.value must not be negative");
	refuses("a negative air density", "\"value\": 1.0", "\"value\": -1.0", "air_density.value must not be negative");
	refuses("a negative rolling resistance", "\"value\": 0.02", "\"value\": -0.02", "rolling_resistance.value must not be negative");
	refuses("a least share of the whole weight", "\"value\": 0.05", "\"value\": 1.0", "min_load_share.value must be from 0 up to but not including 1");
	refuses("a value that is no number", "\"value\": 0.6", "\"value\": \"0.6\"", "steering_lock.value must be a number");
	refuses("a value beyond float", "\"value\": 1.5", "\"value\": 1e100", "spring_hz.value is out of range");
}

fn void a_key_the_file_lacks_or_does_not_know_is_refused() @test
{
	refuses("an unknown key", "\"rolling_resistance\"", "\"rolling\"", "rolling is not a known key");
	refuses("an extra key", "\"min_load_share\"", "\"traction\": { \"value\": 1 }, \"min_load_share\"", "traction is not a known key");
	refuses("a stand-in without its value", "\"value\": 0.6,\n    ", "", "steering_lock.value is missing");
	refuses("a key of an entry unknown", "\"value\": 0.6", "\"value\": 0.6, \"unit\": 1", "steering_lock.unit is not a known key");
	refuses("a stand-in given twice", "\"value\": 0.6", "\"value\": 0.6, \"value\": 0.7", "steering_lock.value is given 2 times");
	refuses("a citation key given twice", "\"symbol\": \"LOCK\"", "\"symbol\": \"LOCK\", \"symbol\": \"LOCK\"", "steering_lock.skelly.symbol is given 2 times");
}

fn void a_document_that_is_not_an_object_is_refused() @test
{
	vehicle_tuning::VehicleTuning loaded;
	content::Refusal refusal;
	assert(!vehicle_tuning::load("[]", FIXTURE_COMMIT, &loaded, &refusal));
	assert(refusal.message() == "vehicle_tuning: the document must be an object", "%s", refusal.message());
	assert(!vehicle_tuning::load("{", FIXTURE_COMMIT, &loaded, &refusal));
	assert(refusal.message().contains("vehicle_tuning: json:"), "%s", refusal.message());
}
