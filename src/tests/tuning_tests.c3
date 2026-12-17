// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// Bad tuning content is refused at load, with a message that names the key. The mutations are made to the tests' own
// fixture; the shipped tuning is only checked to load.
module darg::tests::tuning_tests;

import darg::sim::content;
import darg::sim::tuning;
import darg::tests::fixtures;

fn void refuses(String name, String from, String to, String mentions)
{
	@pool()
	{
		String text = fixtures::replaced(fixtures::tuning_text(), from, to);
		tuning::Tuning loaded;
		content::Refusal refusal;
		assert(!tuning::load(text, &loaded, &refusal), "%s: the tuning loaded", name);
		assert(refusal.message().contains(mentions), "%s: refused with '%s', which does not mention '%s'", name, refusal.message(), mentions);
	};
}

fn void the_shipped_tuning_loads() @test
{
	tuning::Tuning loaded;
	content::Refusal refusal;
	assert(tuning::load(fixtures::shipped_tuning_text(), &loaded, &refusal), "%s", refusal.message());
}

fn void the_fixture_is_read() @test
{
	tuning::Tuning loaded = fixtures::read_tuning();
	assert(loaded.step_hz == 60);
	assert(loaded.gravity.y == -9.81f);
	assert(loaded.sub_steps == 4 && loaded.workers == 2);
	assert(loaded.vehicle.blueprint.str() == "classic_4x4");
	assert(loaded.vehicle.start.str() == "start");
	assert(loaded.vehicle.steering.max_torque == 1500.0f);
	assert(loaded.vehicle.hold.damping_ratio == 2.0f);
	assert(loaded.input.steer_seconds == 0.5f);
}

fn void the_solver_limits_are_accepted_at_the_bound_and_refused_above_it() @test
{
	@pool()
	{
		String text = fixtures::replaced(fixtures::replaced(fixtures::tuning_text(), "\"sub_steps\": 4", "\"sub_steps\": 1000"), "\"workers\": 2", "\"workers\": 32");
		tuning::Tuning loaded;
		content::Refusal refusal;
		assert(tuning::load(text, &loaded, &refusal), "%s", refusal.message());
		assert(loaded.sub_steps == tuning::MAX_SUB_STEPS && loaded.workers == tuning::MAX_WORKERS);
	};
	refuses("one sub-step beyond the solver's limit", "\"sub_steps\": 4", "\"sub_steps\": 1001", "sub_steps must be from 1 to 1000");
}

fn void a_value_out_of_range_is_refused() @test
{
	refuses("step_hz is zero", "\"step_hz\": 60", "\"step_hz\": 0", "step_hz");
	refuses("step_hz is not a whole number", "\"step_hz\": 60", "\"step_hz\": 60.5", "step_hz must be an integer");
	refuses("step_hz is beyond the fastest step", "\"step_hz\": 60", "\"step_hz\": 1001", "step_hz must be from 1 to");
	refuses("no solver sub-steps", "\"sub_steps\": 4", "\"sub_steps\": 0", "sub_steps must be from 1 to");
	refuses("a negative count of solver sub-steps", "\"sub_steps\": 4", "\"sub_steps\": -1", "sub_steps must be from 1 to");
	refuses("a fractional count of solver sub-steps", "\"sub_steps\": 4", "\"sub_steps\": 4.5", "sub_steps must be an integer");
	refuses("no workers", "\"workers\": 2", "\"workers\": 0", "workers must be from 1 to 32");
	refuses("a negative worker count", "\"workers\": 2", "\"workers\": -1", "workers must be from 1 to 32");
	refuses("more workers than Box3D runs", "\"workers\": 2", "\"workers\": 33", "workers must be from 1 to 32");
	refuses("the blueprint is empty", "\"blueprint\": \"classic_4x4\"", "\"blueprint\": \"\"", "vehicle.blueprint");
	refuses("the start is a number", "\"start\": \"start\"", "\"start\": 3", "vehicle.start");
	refuses("the chassis friction is negative", "\"chassis_friction\": 0.5", "\"chassis_friction\": -0.5", "vehicle.chassis_friction");
	refuses("a tyre has two sides", "\"tyre_sides\": 0", "\"tyre_sides\": 2", "vehicle.tyre_sides");
	refuses("the steering motor has no torque", "\"max_torque\": 1500.0", "\"max_torque\": 0.0", "vehicle.steering.max_torque");
	refuses("the hold is undamped", "\"damping_ratio\": 2.0", "\"damping_ratio\": 0.0", "vehicle.hold.damping_ratio");
	refuses("the brake never reverses", "\"reverse_below\": 1.0", "\"reverse_below\": 0.0", "vehicle.reverse_below");
	refuses("the deadzone covers the whole stick", "\"stick_deadzone\": 0.15", "\"stick_deadzone\": 1.0", "input.stick_deadzone");
	refuses("the trigger deadzone is negative", "\"trigger_deadzone\": 0.05", "\"trigger_deadzone\": -0.05", "input.trigger_deadzone");
	refuses("the keyboard steers in no time", "\"steer_seconds\": 0.5", "\"steer_seconds\": 0.0", "input.steer_seconds");
	refuses("the keys never return", "\"centre_seconds\": 0.25", "\"centre_seconds\": 0.0", "input.centre_seconds");
	refuses("the lock never shrinks", "\"half_lock_speed\": 20.0", "\"half_lock_speed\": 0.0", "input.half_lock_speed");
	refuses("the keys return no faster than they turn", "\"centre_seconds\": 0.25", "\"centre_seconds\": 0.5", "input.centre_seconds must be under input.steer_seconds");
	refuses("gravity has two numbers", "[0.0, -9.81, 0.0]", "[0.0, -9.81]", "gravity must have 3 numbers");
}

fn void a_key_the_file_lacks_or_does_not_know_is_refused() @test
{
	refuses("step_hz is missing", "  \"step_hz\": 60,\n", "", "step_hz is missing");
	refuses("an input key is missing", "    \"steer_seconds\": 0.5,\n", "", "input.steer_seconds is missing");
	refuses("an input key is unknown", "\"stick_deadzone\": 0.15", "\"stick_deadzone\": 0.15, \"dead_zone\": 0.2", "input.dead_zone is not a known key");
	refuses("a vehicle key is unknown", "\"reverse_below\": 1.0", "\"reverse_below\": 1.0, \"mass\": 900.0", "vehicle.mass is not a known key");
	refuses("a top-level key is unknown", "\"step_hz\": 60,", "\"step_hz\": 60, \"step\": 30,", "step is not a known key");
	refuses("a steering key is unknown", "\"hertz\": 10.0", "\"hertz\": 10.0, \"spring\": 1.0", "vehicle.steering.spring is not a known key");
	refuses("the retired stand-in section is no longer known", "  }\n}", "  },\n  \"stand_in\": { \"half_extent\": 0.4 }\n}", "stand_in is not a known key");
	refuses("a hold key is unknown", "\"hertz\": 60.0", "\"hertz\": 60.0, \"spring\": 1.0", "vehicle.hold.spring is not a known key");
}

fn void a_key_given_twice_is_refused() @test
{
	refuses("a top-level key is given twice", "\"step_hz\": 60,", "\"step_hz\": 60, \"step_hz\": 30,", "step_hz is given 2 times");
	refuses("a nested key is given twice, the second bad", "\"reverse_below\": 1.0", "\"reverse_below\": 1.0, \"reverse_below\": -1.0", "vehicle.reverse_below is given 2 times");
}

// A number JSON allows that a double cannot hold is refused at its key, not as a bare offset into the text.
fn void a_number_beyond_double_is_refused_naming_its_key() @test
{
	refuses("a scalar is beyond double", "\"max_torque\": 1500.0", "\"max_torque\": 1e1000", "vehicle.steering.max_torque is out of range, got 1e1000");
	refuses("an integer is beyond double", "\"step_hz\": 60", "\"step_hz\": 1e1000", "step_hz is out of range");
	refuses("a vector's number is beyond double", "[0.0, -9.81, 0.0]", "[0.0, -1e1000, 0.0]", "gravity is out of range");
	refuses("a negative one is too", "\"max_torque\": 1500.0", "\"max_torque\": -1e1000", "vehicle.steering.max_torque is out of range");
}

fn void a_number_beyond_float_is_refused() @test
{
	refuses("a number is beyond float", "\"max_torque\": 1500.0", "\"max_torque\": 1e100", "vehicle.steering.max_torque is out of range");
	refuses("a vector's number is beyond float", "[0.0, -9.81, 0.0]", "[0.0, -1e100, 0.0]", "gravity is out of range");
}

fn void a_document_that_is_not_json_is_refused() @test
{
	refuses("the document is not an object", "{\n  \"step_hz\"", "[\n  \"step_hz\"", "tuning:");
	refuses("a comma is missing", "\"step_hz\": 60,", "\"step_hz\": 60", "tuning: json:");
	refuses("a string holds an escape", "\"classic_4x4\"", "\"classic\\n4x4\"", "tuning: json: escape");

	tuning::Tuning loaded;
	content::Refusal refusal;
	assert(!tuning::load("{", &loaded, &refusal));
	assert(refusal.message().contains("tuning: json:"), "%s", refusal.message());
	assert(!tuning::load("[]", &loaded, &refusal));
	assert(refusal.message() == "tuning: the document must be an object", "%s", refusal.message());
	assert(!tuning::load("", &loaded, &refusal));
	assert(!tuning::load("{} {}", &loaded, &refusal));
}

// A key longer than the message's buffer is named as far as the buffer holds, and ends in "...".
fn void a_long_unknown_key_is_refused_and_the_message_is_cut() @test
{
	@pool()
	{
		DString long_key;
		long_key.tinit();
		for (int i = 0; i < 1000; i++) long_key.append_char('k');
		String extra = string::tformat("\"step_hz\": 60, \"%s\": 1,", long_key.str_view());
		String text = fixtures::replaced(fixtures::tuning_text(), "\"step_hz\": 60,", extra);
		tuning::Tuning loaded;
		content::Refusal refusal;
		assert(!tuning::load(text, &loaded, &refusal));
		String message = refusal.message();
		assert(message.len == content::MESSAGE_CAPACITY && message.starts_with("tuning: kkkkkkkk") && message.ends_with("..."), "%s", message);
	};
}
