// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The driving scripts (src/input/script.c3, D-ZAA42NSQAI672DDV), ported from the Goose line's input tests: a script holds each
// segment's command for its frames and gives none once it has run out; each segment ends on the frame nearest its time from the
// start, counted in doubles, so ten tenths of a second end on the second's frame; a bad script is refused naming the key. The
// shipped scripts load, play with their overrides and run as their documents say. Every expected frame is worked by hand.
module darg::tests::script_tests;

import darg::input::script;
import darg::loop::stepper;
import darg::sim::command;
import darg::sim::content;
import darg::sim::course;
import darg::sim::sim;
import darg::sim::tuning;
import darg::tests::fixtures;
import darg::tests::sim_scene;

const String SCRIPT = "{\"frame_hz\": 60, \"segments\": [{\"seconds\": 1.0, \"throttle\": 1.0, \"brake\": 0.0, \"handbrake\": 0.0, \"steer\": 0.0}, "
	"{\"seconds\": 0.5, \"throttle\": 0.0, \"brake\": 0.5, \"handbrake\": 1.0, \"steer\": -1.0}]}";

// The shipped scripts and the overrides beside them, as they are shipped.
fn String corner_text() => (String)$embed("../../content/scripts/corner.json");

fn String jump_text() => (String)$embed("../../content/scripts/jump.json");

fn String corner_override() => (String)$embed("../../content/scripts/corner.tuning.json");

fn String jump_override() => (String)$embed("../../content/scripts/jump.tuning.json");

fn script::Script loaded(String text)
{
	script::Script script;
	content::Refusal refusal;
	assert(script::load(text, &script, &refusal), "the script was refused: %s", refusal.message());
	return script;
}

// `SCRIPT` with the first `from` found in it replaced by `to`.
fn String mutated(String from, String to) => fixtures::replaced(SCRIPT, from, to);

fn void refused(String name, String text, String mentions)
{
	script::Script script;
	content::Refusal refusal;
	assert(!script::load(text, &script, &refusal), "%s: the script was taken", name);
	assert(refusal.message().contains(mentions), "%s: refused with '%s', which does not mention '%s'", name, refusal.message(), mentions);
	assert(script.count == 0, "%s: a refused script holds %d segments", name, script.count);
}

fn void a_script_holds_each_segments_command_for_its_frames_then_gives_none() @test
{
	script::Script script = loaded(SCRIPT);
	assert(script.frame_hz == 60 && script.count == 2, "the script is %d Hz of %d segments", script.frame_hz, script.count);
	// One second at 60 Hz is frames 0 to 59, half a second more is frames 60 to 89.
	assert(script.command_at(0).throttle == 1.0f, "the first segment starts in frame 0");
	assert(script.command_at(59).throttle == 1.0f, "the first segment holds for its frames: to frame 59");
	command::Command second = script.command_at(60);
	assert(second.throttle == 0.0f && second.brake == 0.5f && second.handbrake == 1.0f && second.steer == -1.0f, "the second follows it from its first frame, 60");
	assert(script.command_at(89).brake == 0.5f, "the second holds to its last frame, 89");
	command::Command after = script.command_at(90);
	assert(after.throttle == 0.0f && after.brake == 0.0f && after.handbrake == 0.0f && after.steer == 0.0f && !after.reset, "once run out it gives none");
	assert(!script.command_at(60).reset, "a script never asks for a reset");
}

// Ten segments of a tenth of a second, whose sum in floating point falls short of a second (0.9999999999999999), then one
// more: each segment ends on the frame nearest its time, so the tenths end on frame 60 and the next segment starts there.
fn void ten_tenths_of_a_second_end_on_the_seconds_frame() @test
{
	DString text = dstring::temp();
	text.append("{\"frame_hz\": 60, \"segments\": [");
	for (int i = 0; i < 10; i++) text.append("{\"seconds\": 0.1, \"throttle\": 1.0, \"brake\": 0.0, \"handbrake\": 0.0, \"steer\": 0.0}, ");
	text.append("{\"seconds\": 1.0, \"throttle\": 0.0, \"brake\": 1.0, \"handbrake\": 0.0, \"steer\": 0.0}]}");
	script::Script script = loaded(text.str_view());
	assert(script.count == 11, "eleven segments, not %d", script.count);
	assert(script.segments[9].end_frame == 60, "the tenth tenth ends on frame 60, not %d", script.segments[9].end_frame);
	assert(script.command_at(59).throttle == 1.0f && script.command_at(59).brake == 0.0f, "frame 59 is the tenths'");
	assert(script.command_at(60).brake == 1.0f && script.command_at(60).throttle == 0.0f, "frame 60 is the brake's");
	assert(script.segments[10].end_frame == 120, "and the last ends on frame 120");
}

// Each segment's end is the frame nearest the running sum of its times, and not the sum of the nearest frames: at 10 Hz three
// segments of 0.14 s end on frames 1, 3 and 4 (1.4 -> 1, 2.8 -> 3, 4.2 -> 4) where rounding each alone gives 1, 2 and 3.
fn void a_segment_ends_on_the_frame_nearest_its_time_from_the_start() @test
{
	String text = "{\"frame_hz\": 10, \"segments\": ["
		"{\"seconds\": 0.14, \"throttle\": 0.1, \"brake\": 0.0, \"handbrake\": 0.0, \"steer\": 0.0}, "
		"{\"seconds\": 0.14, \"throttle\": 0.2, \"brake\": 0.0, \"handbrake\": 0.0, \"steer\": 0.0}, "
		"{\"seconds\": 0.14, \"throttle\": 0.3, \"brake\": 0.0, \"handbrake\": 0.0, \"steer\": 0.0}]}";
	script::Script script = loaded(text);
	assert(script.segments[0].end_frame == 1 && script.segments[1].end_frame == 3
		&& script.segments[2].end_frame == 4, "the segments end on frames %d, %d and %d, not 1, 3 and 4", script.segments[0].end_frame, script.segments[1].end_frame, script.segments[2].end_frame);
	assert(script.command_at(0).throttle == 0.1f && script.command_at(1).throttle == 0.2f && script.command_at(2).throttle == 0.2f, "frames 0, 1 and 2 hold the first two segments");
	assert(script.command_at(3).throttle == 0.3f && script.command_at(4).throttle == 0.0f, "frame 3 holds the third and frame 4 is past it");
}

fn void a_script_refuses_a_bad_value_naming_its_key() @test
{
	refused("a steer beyond full lock", mutated("\"steer\": -1.0", "\"steer\": -1.5"), "script: segments[1].steer must be from -1 to 1, got -1.5");
	refused("a pedal beyond its range", mutated("\"throttle\": 1.0", "\"throttle\": 1.01"), "segments[0].throttle must be from 0 to 1");
	refused("a negative brake", mutated("\"brake\": 0.5", "\"brake\": -0.1"), "segments[1].brake must be from 0 to 1");
	refused("a handbrake past full", mutated("\"handbrake\": 1.0", "\"handbrake\": 2"), "segments[1].handbrake must be from 0 to 1");
	refused("a segment of no time", mutated("\"seconds\": 0.5", "\"seconds\": 0.0"), "segments[1].seconds must be greater than 0");
	refused("a segment of negative time", mutated("\"seconds\": 0.5", "\"seconds\": -1.0"), "segments[1].seconds must be greater than 0");
	refused("a segment shorter than a frame", mutated("\"seconds\": 0.5", "\"seconds\": 0.001"), "segments[1].seconds must last a frame at 60 Hz");
	refused("a segment that is not a number", mutated("\"seconds\": 0.5", "\"seconds\": \"half\""), "segments[1].seconds must be a number");
	refused("a pedal left out", mutated("\"brake\": 0.0, ", ""), "segments[0].brake is missing");
	refused("a time too long to count in frames", mutated("\"seconds\": 0.5", "\"seconds\": 1e300"), "segments[1].seconds: the script is longer");
}

fn void a_script_refuses_an_unknown_or_repeated_key_and_a_segment_that_is_no_object() @test
{
	refused("a segment's unknown key", mutated("\"seconds\": 1.0,", "\"seconds\": 1.0, \"reset\": true,"), "segments[0].reset is not a known key");
	refused("a key of the script's own", mutated("\"frame_hz\": 60", "\"frame_hz\": 60, \"loop\": true"), "loop is not a known key");
	refused("a key given twice", mutated("\"frame_hz\": 60", "\"frame_hz\": 60, \"frame_hz\": 30"), "frame_hz is given 2 times");
	refused("a segment that is no object", mutated("{\"seconds\": 1.0, \"throttle\": 1.0, \"brake\": 0.0, \"handbrake\": 0.0, \"steer\": 0.0}, ", "3, "), "segments[0] must be an object");
	refused("a script that is no object", "[]", "the document must be an object");
	refused("a script that is not JSON", "{\"frame_hz\": 60,", "script: json:");
}

fn void a_script_refuses_a_frame_rate_it_cannot_run_at() @test
{
	refused("no frame rate", mutated("\"frame_hz\": 60", "\"frame_hz\": 0"), "frame_hz must be from 1 to 2147483647");
	refused("a negative frame rate", mutated("\"frame_hz\": 60", "\"frame_hz\": -60"), "frame_hz must be from 1 to 2147483647");
	refused("a frame rate the script's field cannot hold", mutated("\"frame_hz\": 60", "\"frame_hz\": 2147483648"), "frame_hz must be from 1 to 2147483647");
	refused("a fractional frame rate", mutated("\"frame_hz\": 60", "\"frame_hz\": 59.5"), "frame_hz must be an integer");
	// 60.0 and 6e1 hold the number 60, and Goose's reader (json::as_i64) refuses both: so does this one.
	refused("a frame rate written with a point", mutated("\"frame_hz\": 60", "\"frame_hz\": 60.0"), "frame_hz must be an integer written without a fraction or an exponent, got 60.0");
	refused("a frame rate written with an exponent", mutated("\"frame_hz\": 60", "\"frame_hz\": 6e1"), "frame_hz must be an integer written without a fraction or an exponent, got 6e1");
	refused("a frame rate that is no number", mutated("\"frame_hz\": 60", "\"frame_hz\": \"60\""), "frame_hz must be an integer");
	refused("no frame rate given", mutated("\"frame_hz\": 60, ", ""), "frame_hz is missing");
	// Goose has no ceiling on the rate, and none is made here: a rate past the step's gives frames that run no step.
	script::Script fastest = loaded(mutated("\"frame_hz\": 60", "\"frame_hz\": 1000000"));
	assert(fastest.frame_hz == 1000000, "a frame rate of a million is taken");
	assert(fastest.segments[0].end_frame == 1000000
		&& fastest.segments[1].end_frame
			== 1500000, "at a million frames a second the segments end on 1000000 and 1500000, not %d and %d", fastest.segments[0].end_frame, fastest.segments[1].end_frame);
	assert(loaded(mutated("\"frame_hz\": 60", "\"frame_hz\": 2147483647")).frame_hz == 2147483647, "the most the field holds is taken");
}

// A segment that ends exactly between two frames ends on the later one: the nearest frame, and a tie goes up, as Goose's `round`
// (half away from zero) takes it. At 10 Hz three segments of a quarter second end at 2.5, 5 and 7.5 frames, so on 3, 5 and 8.
fn void a_segment_ending_halfway_between_two_frames_ends_on_the_later() @test
{
	String text = "{\"frame_hz\": 10, \"segments\": ["
		"{\"seconds\": 0.25, \"throttle\": 0.1, \"brake\": 0.0, \"handbrake\": 0.0, \"steer\": 0.0}, "
		"{\"seconds\": 0.25, \"throttle\": 0.2, \"brake\": 0.0, \"handbrake\": 0.0, \"steer\": 0.0}, "
		"{\"seconds\": 0.25, \"throttle\": 0.3, \"brake\": 0.0, \"handbrake\": 0.0, \"steer\": 0.0}]}";
	script::Script script = loaded(text);
	assert(script.segments[0].end_frame == 3 && script.segments[1].end_frame == 5
		&& script.segments[2].end_frame == 8, "the segments end on frames %d, %d and %d, not 3, 5 and 8", script.segments[0].end_frame, script.segments[1].end_frame, script.segments[2].end_frame);
	assert(script.command_at(2).throttle == 0.1f && script.command_at(3).throttle == 0.2f, "frame 2 is the first segment's and the tie's frame 3 is the second's");
	assert(script.segment_at(0) == 0 && script.segment_at(3) == 1 && script.segment_at(5) == 2 && script.segment_at(8) == 3, "the segment of frames 0, 3, 5 and 8 is 0, 1, 2 and 3 (run out)");
}

fn void segments_that_are_not_an_array_or_are_too_few_or_too_many_are_refused() @test
{
	foreach (segments : (String[]) { "false", "{}", "3", "\"x\"" })
	{
		refused(segments, string::tformat("{\"frame_hz\": 60, \"segments\": %s}", segments), "segments must be an array");
	}
	refused("no segment", "{\"frame_hz\": 60, \"segments\": []}", "segments must have 1 to 64 elements, got 0");
	DString many = dstring::temp();
	many.append("{\"frame_hz\": 60, \"segments\": [");
	for (int i = 0; i < 65; i++) many.append("{\"seconds\": 1.0, \"throttle\": 0.0, \"brake\": 0.0, \"handbrake\": 0.0, \"steer\": 0.0}, ");
	many.append("{\"seconds\": 1.0, \"throttle\": 0.0, \"brake\": 0.0, \"handbrake\": 0.0, \"steer\": 0.0}]}");
	refused("sixty-six segments", many.str_view(), "segments must have 1 to 64 elements, got 66");
}

// The shipped scripts load (their overrides are held by tuning_override_tests, and both play below).
fn void the_shipped_scripts_load() @test
{
	foreach (name, text : (String[2]) { corner_text(), jump_text() })
	{
		script::Script script;
		content::Refusal refusal;
		assert(script::load(text, &script, &refusal), "script %d: %s", name, refusal.message());
		assert(script.count >= 1, "script %d holds no segment", name);
	}
}

// Each shipped script plays on the simulation its override makes, on the shipped course: the car stands on the start the override
// names, and two seconds of the script (120 frames, each the paced stepper's steps) take the simulation 480 steps at the game's
// 240 Hz and a speed above 2 m/s from rest, from the script's throttle alone.
fn void the_shipped_scripts_play_on_the_simulation_their_overrides_make() @test
{
	String[2] texts = { corner_text(), jump_text() };
	String[2] overrides = { corner_override(), jump_override() };
	String[2] starts = { "s5a_skidpad_r15", "s5b_jump_j1_standing" };
	foreach (i, text : texts)
	{
		script::Script script = loaded(text);
		tuning::Tuning laid;
		content::Refusal refusal;
		assert(tuning::load_over(fixtures::shipped_tuning_text(), overrides[i], &laid, &refusal), "override %d: %s", i, refusal.message());
		assert(laid.vehicle.start.str() == starts[i], "script %d starts at '%s', not '%s'", i, laid.vehicle.start.str(), starts[i]);
		course::Course proving_ground;
		sim_scene::load_shipped(&proving_ground);
		defer proving_ground.free();
		sim::Sim played = sim_scene::make(&laid, &proving_ground);
		defer played.destroy();
		assert(played.speed() == 0.0f, "script %d starts from rest, not at %g m/s", i, played.speed());
		stepper::Paced paced = stepper::paced(laid.step_hz, script.frame_hz);
		for (int frame = 0; frame < 2 * script.frame_hz; frame++)
		{
			command::Command command = script.command_at(paced.frame);
			int steps = paced.advance();
			for (int step = 0; step < steps; step++) played.step(command);
		}
		assert(played.tick == (long)(2 * laid.step_hz), "script %d took %d steps, not %d", i, played.tick, 2 * laid.step_hz);
		assert(played.speed() > 2.0f, "script %d reached only %g m/s in two seconds", i, played.speed());
	}
}

// The shipped corner runs up straight for 3 s at 60 Hz, which is 180 frames 0 to 179, and turns in on frame 180, as its
// document says: 0.6 throttle, then 0.35 throttle with a steer of -0.6 for 6 s more, to frame 539.
fn void the_shipped_corner_turns_in_on_the_frame_its_run_up_ends() @test
{
	script::Script corner = loaded(corner_text());
	assert(corner.frame_hz == 60 && corner.count == 2, "the corner is %d Hz of %d segments", corner.frame_hz, corner.count);
	assert(corner.command_at(179).steer == 0.0f && corner.command_at(179).throttle == 0.6f, "the run-up is straight and at 0.6 throttle to frame 179");
	assert(corner.command_at(180).steer == -0.6f && corner.command_at(180).throttle == 0.35f, "the corner turns in on frame 180");
	assert(corner.command_at(539).steer == -0.6f, "the turn holds to frame 539");
	assert(corner.command_at(540).steer == 0.0f && corner.command_at(540).throttle == 0.0f, "and the script has run out at frame 540");
}

fn void the_shipped_jump_holds_full_throttle_for_its_thirty_seconds() @test
{
	script::Script jump = loaded(jump_text());
	assert(jump.count == 1 && jump.frame_hz == 60, "the jump is %d Hz of %d segments", jump.frame_hz, jump.count);
	assert(jump.command_at(0).throttle == 1.0f && jump.command_at(1799).throttle == 1.0f, "full throttle to frame 1799");
	assert(jump.command_at(1800).throttle == 0.0f, "and none from frame 1800");
}

// A scripted run plays the way the game does it: the script gives the command of each frame, the paced stepper the steps of
// it, with no stall cap. At the game's step the corner's first frame has 4 steps (240 / 60), and over its 540 frames the
// simulation takes 2160, the step rate times the script's length, whatever the frames' own durations.
fn void a_scripted_run_steps_its_whole_length_in_frames_of_the_scripts_rate() @test
{
	script::Script corner = loaded(corner_text());
	tuning::Tuning shipped = fixtures::read_game_tuning();
	stepper::Paced paced = stepper::paced(shipped.step_hz, corner.frame_hz);
	long steps;
	long last_frame = corner.segments[corner.count - 1].end_frame;
	for (long frame = 0; frame < last_frame; frame++)
	{
		assert(paced.frame == frame, "the paced frame is %d, not %d", paced.frame, frame);
		int now = paced.advance();
		assert(now == shipped.step_hz / corner.frame_hz, "frame %d runs %d steps, not %d", frame, now, shipped.step_hz / corner.frame_hz);
		steps += now;
	}
	assert(steps == (long)shipped.step_hz * 9, "the 9 s of the corner run %d steps, not %d", steps, (long)shipped.step_hz * 9);
}
