// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// A tuning override (D-XNEH4PPE6B2WOPZU) is a partial tuning laid over the base member by member and the whole read by the
// tuning's own loader: it changes what it names and nothing else, and is refused, naming the key's full path, for a key the
// base lacks, a key given twice, a value where the base has an object and an object where it has a value; a bad value is
// refused as the loader refuses it. The shipped scripts' overrides fit the shipped tuning.
module darg::tests::tuning_override_tests;

import darg::sim::content;
import darg::sim::course;
import darg::sim::tuning;
import darg::tests::fixtures;
import darg::tests::sim_scene;

// The overrides the shipped scripts name, as they are shipped.
fn String corner_override() => (String)$embed("../../content/scripts/corner.tuning.json");

fn String jump_override() => (String)$embed("../../content/scripts/jump.tuning.json");

fn tuning::Tuning laid(String over)
{
	tuning::Tuning loaded;
	content::Refusal refusal;
	assert(tuning::load_over(fixtures::tuning_text(), over, &loaded, &refusal), "'%s' was refused: %s", over, refusal.message());
	return loaded;
}

fn void refused(String name, String over, String mentions)
{
	tuning::Tuning loaded;
	content::Refusal refusal;
	assert(!tuning::load_over(fixtures::tuning_text(), over, &loaded, &refusal), "%s: the override was taken", name);
	assert(refusal.message().contains(mentions), "%s: refused with '%s', which does not mention '%s'", name, refusal.message(), mentions);
}

// What the override names changes, and what it does not name is the base's, down to the members of an object it names in
// part.
fn void an_override_changes_what_it_names_and_nothing_else() @test
{
	tuning::Tuning base = fixtures::read_tuning();
	tuning::Tuning over = laid("{ \"vehicle\": { \"steering\": { \"hertz\": 3.5 } }, \"sub_steps\": 8 }");
	assert(over.vehicle.steering.hertz == 3.5f && over.sub_steps == 8, "the named values are %g and %d", over.vehicle.steering.hertz, over.sub_steps);
	assert(over.vehicle.steering.damping_ratio == base.vehicle.steering.damping_ratio && over.vehicle.steering.max_torque == base.vehicle.steering.max_torque, "the steering's other members changed");
	assert(over.vehicle.start.str() == base.vehicle.start.str() && over.vehicle.hold.hertz == base.vehicle.hold.hertz
		&& over.vehicle.reverse_below == base.vehicle.reverse_below, "the vehicle's other members changed");
	assert(over.step_hz == base.step_hz && over.workers == base.workers && over.gravity == base.gravity, "the other top-level values changed");
	assert(over.input.steer_seconds == base.input.steer_seconds && over.input.half_lock_speed == base.input.half_lock_speed, "the input changed");
}

fn void an_array_replaces_the_bases_whole() @test
{
	tuning::Tuning over = laid("{ \"gravity\": [0.0, -1.62, 0.0] }");
	assert(over.gravity.y == -1.62f && over.gravity.x == 0.0f && over.gravity.z == 0.0f, "gravity is %g, %g, %g", over.gravity.x, over.gravity.y, over.gravity.z);
}

fn void an_override_naming_nothing_is_the_base() @test
{
	tuning::Tuning base = fixtures::read_tuning();
	foreach (text : (String[]) { "{}", "{ \"vehicle\": {} }", "{ \"vehicle\": { \"steering\": {} }, \"input\": {} }" })
	{
		tuning::Tuning over = laid(text);
		assert(over.vehicle.steering.hertz == base.vehicle.steering.hertz && over.step_hz == base.step_hz && over.input.steer_seconds == base.input.steer_seconds, "'%s' changed the tuning", text);
	}
}

fn void a_key_the_base_lacks_is_refused_by_its_path() @test
{
	refused("a top-level key", "{ \"bogus\": 1 }", "tuning override: bogus is not a key of the base");
	refused("a vehicle key", "{ \"vehicle\": { \"mass\": 900.0 } }", "tuning override: vehicle.mass is not a key of the base");
	refused("a nested key", "{ \"vehicle\": { \"steering\": { \"spring\": 1.0 } } }", "tuning override: vehicle.steering.spring is not a key of the base");
	refused("an input key beside a good one", "{ \"input\": { \"steer_seconds\": 0.4, \"dead_zone\": 0.2 } }", "tuning override: input.dead_zone is not a key of the base");
}

// A key is named in full however long it is, as far as the message holds (a 200 byte key, not cut at 64).
fn void a_long_key_is_named_in_full() @test
{
	@pool()
	{
		DString key;
		key.tinit();
		for (int i = 0; i < 200; i++) key.append_char((char)('a' + i % 26));
		String path = string::tformat("vehicle.%s", key.str_view());
		refused("a long key", string::tformat("{ \"vehicle\": { \"%s\": 1 } }", key.str_view()), string::tformat("tuning override: %s is not a key of the base", path));
	};
}

fn String letters(usz count)
{
	DString key;
	key.tinit();
	for (usz i = 0; i < count; i++) key.append_char((char)('a' + i % 26));
	return key.str_view();
}

// A message is cut to the refusal's buffer and ends in "...": a key longer than the buffer is refused, and does not abort.
fn void assert_cut(String name, String over, String begins)
{
	tuning::Tuning loaded;
	content::Refusal refusal;
	assert(!tuning::load_over(fixtures::tuning_text(), over, &loaded, &refusal), "%s: the override was taken", name);
	String message = refusal.message();
	assert(message.len == content::MESSAGE_CAPACITY, "%s: the message is %d bytes", name, message.len);
	assert(message.starts_with(begins), "%s: refused with '%s', which does not begin '%s'", name, message, begins);
	assert(message.ends_with("..."), "%s: the cut message does not end in '...'", name);
}

fn void a_key_longer_than_the_refusal_is_refused_and_not_an_abort() @test
{
	@pool()
	{
		String key = letters(600);
		String begins = string::tformat("tuning override: vehicle.%s", key[:100]);
		assert_cut("an unknown key", string::tformat("{ \"vehicle\": { \"%s\": 1 } }", key), begins);
		assert_cut("a key twice", string::tformat("{ \"vehicle\": { \"%s\": 1, \"%s\": 2 } }", key, key), begins);
		// What fits is named whole.
		String fits = letters(450);
		refused("a long key that fits", string::tformat("{ \"vehicle\": { \"%s\": 1 } }", fits), string::tformat("vehicle.%s is not a key of the base", fits));
		refused("a long key twice that fits", string::tformat("{ \"vehicle\": { \"%s\": 1, \"%s\": 2 } }", fits, fits), string::tformat("vehicle.%s is given 2 times", fits));
	};
}

// The cut falls where a two byte character starts at byte 508 and ends at 509: the character is dropped whole, not halved.
fn void a_cut_does_not_halve_a_character() @test
{
	@pool()
	{
		// "tuning override: vehicle." is 25 bytes, so the character's first byte is the 509th.
		String key = string::tformat("%sé%s", letters(483), letters(100));
		tuning::Tuning loaded;
		content::Refusal refusal;
		assert(!tuning::load_over(fixtures::tuning_text(), string::tformat("{ \"vehicle\": { \"%s\": 1 } }", key), &loaded, &refusal));
		String message = refusal.message();
		assert(message.len == content::MESSAGE_CAPACITY - 1 && message[message.len - 4] == key[482] && message.ends_with(
			"..."
		), "the message is %d bytes and ends '%s'", message.len, message[message.len - 4..]);
		foreach (b : message) assert(b != 0xc3, "the character was kept in part");
	};
}

fn void a_key_given_twice_is_refused_by_its_path() @test
{
	refused("a top-level key", "{ \"step_hz\": 30, \"step_hz\": 120 }", "tuning override: step_hz is given 2 times");
	refused("a nested key", "{ \"vehicle\": { \"start\": \"a\", \"start\": \"b\" } }", "tuning override: vehicle.start is given 2 times");
	refused("an object given twice", "{ \"vehicle\": { \"steering\": { \"hertz\": 3.0 } }, \"vehicle\": { \"start\": \"a\" } }", "tuning override: vehicle is given 2 times");
	refused("a key twice at depth", "{ \"vehicle\": { \"steering\": { \"hertz\": 3.0, \"hertz\": 4.0 } } }", "tuning override: vehicle.steering.hertz is given 2 times");
}

fn void a_value_where_the_base_has_an_object_and_the_reverse_is_refused() @test
{
	refused("an object for a value", "{ \"step_hz\": { \"hertz\": 30 } }", "tuning override: step_hz is an object, where the base holds a value");
	refused("an object for a nested value", "{ \"vehicle\": { \"start\": { \"id\": \"a\" } } }", "tuning override: vehicle.start is an object, where the base holds a value");
	refused("an object for an array", "{ \"gravity\": { \"y\": -1.0 } }", "tuning override: gravity is an object, where the base holds a value");
	refused("a value for an object", "{ \"vehicle\": 3 }", "tuning override: vehicle is a value, where the base holds an object");
	refused("an array for a nested object", "{ \"vehicle\": { \"steering\": [1.0] } }", "tuning override: vehicle.steering is a value, where the base holds an object");
}

// What the merge lets through is the loader's to judge, as it judges a document of its own.
fn void a_bad_value_is_refused_as_the_loader_refuses_it() @test
{
	refused("a steering rate below zero", "{ \"vehicle\": { \"steering\": { \"hertz\": -1.0 } } }", "tuning: vehicle.steering.hertz must be greater than 0, got -1");
	refused("a step rate that is not whole", "{ \"step_hz\": 60.5 }", "tuning: step_hz must be an integer");
	refused("a start that is a number", "{ \"vehicle\": { \"start\": 3 } }", "tuning: vehicle.start must be a text");
	refused("keys that return no faster than they turn", "{ \"input\": { \"centre_seconds\": 1.0 } }", "tuning: input.centre_seconds must be under input.steer_seconds");
	refused("a gravity of two numbers", "{ \"gravity\": [0.0, -9.81] }", "tuning: gravity must have 3 numbers");
	refused("a number beyond double", "{ \"vehicle\": { \"steering\": { \"hertz\": 1e1000 } } }", "tuning: vehicle.steering.hertz is out of range");
}

fn void an_override_that_is_not_a_document_is_refused() @test
{
	refused("text", "nothing", "tuning override: json:");
	refused("an unfinished object", "{ \"vehicle\": ", "tuning override: json:");
	refused("an array", "[ 1 ]", "tuning override: the document must be an object");
	refused("a value", "3", "tuning override: the document must be an object");
	refused("nothing", "", "tuning override: json:");
	refused("text after it", "{} {}", "tuning override: json:");
	tuning::Tuning loaded;
	content::Refusal refusal;
	assert(!tuning::load_over("{", "{}", &loaded, &refusal) && refusal.message().contains("tuning: json:"), "a base that is not JSON: '%s'", refusal.message());
	assert(!tuning::load_over("[]", "{}", &loaded, &refusal) && refusal.message() == "tuning: the document must be an object", "a base that is not an object: '%s'", refusal.message());
}

// The base is judged whole as well: a base's own mistake is refused as it is without an override, whatever the override
// names.
fn void a_base_that_is_refused_is_refused_with_an_override() @test
{
	tuning::Tuning loaded;
	content::Refusal refusal;
	String bad = fixtures::replaced(fixtures::tuning_text(), "\"step_hz\": 60", "\"step_hz\": 0");
	assert(!tuning::load_over(bad, "{ \"sub_steps\": 8 }", &loaded, &refusal) && refusal.message().contains("tuning: step_hz must be from 1 to"), "'%s'", refusal.message());
	// An override that mends the value is a tuning that is read whole and found good.
	assert(tuning::load_over(bad, "{ \"step_hz\": 120 }", &loaded, &refusal) && loaded.step_hz == 120, "'%s'", refusal.message());
	// A key the base gives twice is not a document, however it is overridden.
	String twice = fixtures::replaced(fixtures::tuning_text(), "\"step_hz\": 60,", "\"step_hz\": 60, \"step_hz\": 30,");
	assert(!tuning::load_over(twice, "{ \"sub_steps\": 8 }", &loaded, &refusal) && refusal.message().contains("tuning: step_hz is given 2 times"), "'%s'", refusal.message());
}

// The tuning in force is given as compact JSON, the base's members in order and each figure as its document wrote it, the
// override's where it names one: reading that JSON again gives the tuning it came from, whatever the override named.
fn void the_tuning_in_force_is_given_as_json_that_reads_back_as_it() @test
{
	String base = fixtures::shipped_tuning_text();
	String json;
	tuning::Tuning plain;
	content::Refusal refusal;
	assert(tuning::load_effective(base, null, &json, mem, &plain, &refusal), "the shipped tuning: %s", refusal.message());
	defer free(json.ptr);
	String begins = "{\"step_hz\":240,\"gravity\":[0.0,-9.81,0.0],\"sub_steps\":8,\"workers\":1,\"vehicle\":{\"blueprint\":\"classic_4x4\",\"start\":\"s5a_standing_runup\",\"chassis_friction\":0.5,";
	assert(json.starts_with(begins), "the JSON begins '%s'", json[:begins.len]);
	assert(json.ends_with("\"half_lock_speed\":20.0}}"), "the JSON ends '%s'", json[json.len - 30..]);
	assert(!json.contains(" ") && !json.contains("\n"), "the JSON is not compact: '%s'", json);
	tuning::Tuning again;
	assert(tuning::load(json, &again, &refusal), "the JSON is not a tuning: %s", refusal.message());
	assert(again.step_hz == plain.step_hz && again.vehicle.steering.max_torque == plain.vehicle.steering.max_torque
		&& again.vehicle.start.str() == plain.vehicle.start.str(), "the JSON reads back as another tuning");
	// Laid over, the override's figures are in it where it names them and the base's where it does not.
	String over = "{ \"vehicle\": { \"start\": \"s5b_jump_j1_standing\", \"steering\": { \"hertz\": 3.5 } }, \"sub_steps\": 12 }";
	String laid_json;
	tuning::Tuning laid;
	assert(tuning::load_effective(base, &over, &laid_json, mem, &laid, &refusal), "the override: %s", refusal.message());
	defer free(laid_json.ptr);
	assert(laid_json.contains(
		"\"sub_steps\":12,"
	) && laid_json.contains("\"start\":\"s5b_jump_j1_standing\"") && laid_json.contains("\"steering\":{\"hertz\":3.5,\"damping_ratio\":1.0,"), "the override is not in '%s'", laid_json);
	assert(!laid_json.contains("s5a_standing_runup") && !laid_json.contains("\"sub_steps\":8"), "the base's figures stayed where the override named them: '%s'", laid_json);
	assert(laid_json.contains("\"workers\":1,") && laid_json.contains("\"half_lock_speed\":20.0}}"), "what the override did not name is the base's: '%s'", laid_json);
	tuning::Tuning laid_again;
	assert(tuning::load(laid_json, &laid_again, &refusal), "the laid JSON is not a tuning: %s", refusal.message());
	assert(laid_again.sub_steps == 12 && laid_again.vehicle.steering.hertz == 3.5f && laid_again.vehicle.start.str() == "s5b_jump_j1_standing", "the laid JSON reads back as another tuning");
}

// A tuning that is refused gives no JSON, whichever stage refused it.
fn void a_refused_tuning_gives_no_json() @test
{
	String json = "left";
	tuning::Tuning loaded;
	content::Refusal refusal;
	String bad = "{ \"step_hz\": 0 }";
	assert(!tuning::load_effective(fixtures::shipped_tuning_text(), &bad, &json, mem, &loaded, &refusal), "a bad override was taken");
	assert(json.len == 0, "a refused tuning gave '%s'", json);
	assert(tuning::load_effective(fixtures::shipped_tuning_text(), null, &json, mem, &loaded, &refusal) && json.len > 0, "the shipped tuning gave none");
	free(json.ptr);
	assert(!tuning::load_effective("{", null, &json, mem, &loaded, &refusal) && json.len == 0, "a document that is not JSON gave one");
}

// The JSON writer keeps every kind of value as the document wrote it.
fn void a_document_is_written_back_as_compact_json() @test
{
	@pool()
	{
		content::Refusal refusal;
		content::Reader reader = { .document = "test", .refusal = &refusal };
		String text = "{ \"a\": 1.50, \"b\": [ 1e3, -0.0, \"x y\" ], \"c\": { \"d\": true, \"e\": null, \"f\": [], \"g\": {} } }";
		content::Node* root = reader.parse(text)!!;
		DString out = dstring::temp();
		root.write_json(&out);
		assert(out.str_view() == "{\"a\":1.50,\"b\":[1e3,-0.0,\"x y\"],\"c\":{\"d\":true,\"e\":null,\"f\":[],\"g\":{}}}", "written as '%s'", out.str_view());
	};
}

// The overrides the shipped scripts name are partial tunings of the shipped tuning, and each starts the drive on a start of
// the shipped course.
fn void the_shipped_scripts_overrides_fit_the_shipped_tuning() @test
{
	course::Course proving_ground;
	sim_scene::load_shipped(&proving_ground);
	defer proving_ground.free();
	tuning::Tuning shipped = fixtures::read_game_tuning();
	String[2] texts = { corner_override(), jump_override() };
	String[2] starts = { "s5a_skidpad_r15", "s5b_jump_j1_standing" };
	foreach (i, text : texts)
	{
		tuning::Tuning loaded;
		content::Refusal refusal;
		assert(tuning::load_over(fixtures::shipped_tuning_text(), text, &loaded, &refusal), "script %d's override: %s", i, refusal.message());
		assert(loaded.vehicle.start.str() == starts[i], "script %d starts at %s", i, loaded.vehicle.start.str());
		assert(!@catch(proving_ground.start_named(starts[i])), "the course has no start %s", starts[i]);
		assert(loaded.step_hz == shipped.step_hz && loaded.vehicle.steering.hertz == shipped.vehicle.steering.hertz
			&& loaded.input.half_lock_speed == shipped.input.half_lock_speed, "script %d's override changed more than the start", i);
	}
}
