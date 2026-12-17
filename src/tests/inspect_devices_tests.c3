// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// Which keys, buttons and sticks make each reading of the free camera (src/input/inspect_devices.c3), and Tab's switch
// between driving the 4x4 and flying the free camera (src/input/view_mode.c3), without a window: the app reads the
// devices into a `State`, and what is made of it is held here. A key is named by what it does and nothing else of it is
// tested, so a key moved to another reading is seen.
module darg::tests::inspect_devices_tests;

import darg::input::bindings;
import darg::input::free_camera_bindings;
import darg::input::inspect_devices;
import darg::input::view_mode;
import darg::sim::command;
import darg::sim::frame;
import darg::sim::tuning;
import darg::tests::fixtures;
import darg::view::free_camera;
import darg::view::look;

alias Key = inspect_devices::Key;
alias Mode = view_mode::Mode;

// The state of a frame in which exactly `keys` are held, and none was pressed in it: they were down already.
fn inspect_devices::State held(Key ...keys)
{
	inspect_devices::State state;
	foreach (key : keys) state.keys.down[key.ordinal] = true;
	return state;
}

// The state of a frame in which exactly `keys` went down and are still down at its poll.
fn inspect_devices::State pressed(Key ...keys)
{
	inspect_devices::State state;
	foreach (key : keys)
	{
		state.keys.down[key.ordinal] = true;
		state.went_down.add(key);
	}
	return state;
}

// The state of a frame in which exactly `keys` went down and were let go again before its poll, so that the keyboard's
// state at the poll holds none of them.
fn inspect_devices::State tapped(Key ...keys)
{
	inspect_devices::State state;
	foreach (key : keys) state.went_down.add(key);
	return state;
}

// Whether a reading asks for nothing.
fn bool is_idle(free_camera_bindings::Readings r)
{
	return !(r.forward || r.back || r.left || r.right || r.up || r.down || r.fast || r.looking || r.home || r.previous_start || r.next_start || r.follow) && r.mouse_motion == (float[<2>]) { }
		&& r.wheel == 0.0f
		&& r.move_stick == (float[<2>]) { }
		&& r.look_stick == (float[<2>]) { }
		&& r.raise == 0.0f
		&& r.lower == 0.0f;
}

// Whether two readings are the same, field by field.
fn bool same(free_camera_bindings::Readings a, free_camera_bindings::Readings b)
{
	return a.forward == b.forward && a.back == b.back && a.left == b.left && a.right == b.right && a.up == b.up && a.down == b.down && a.fast == b.fast && a.looking == b.looking && a.home == b.home
		&& a.previous_start == b.previous_start
		&& a.next_start == b.next_start
		&& a.follow == b.follow
		&& a.mouse_motion == b.mouse_motion
		&& a.wheel == b.wheel
		&& a.move_stick == b.move_stick
		&& a.look_stick == b.look_stick
		&& a.raise == b.raise
		&& a.lower == b.lower;
}

struct Binding
{
	free_camera_bindings::Readings reading; // what the key alone makes
	Key key;
	bool pressed; // the reading is the frame the key goes down and not every frame it is held
}

// Every key and the one reading it makes: a letter and an arrow or another key beside it for the same action.
// c3fmt off
const Binding[*] TABLE = {
	{ { .forward = true }, W, false }, { { .forward = true }, UP, false },
	{ { .back = true }, S, false }, { { .back = true }, DOWN, false },
	{ { .left = true }, A, false }, { { .left = true }, LEFT, false },
	{ { .right = true }, D, false }, { { .right = true }, RIGHT, false },
	{ { .up = true }, E, false }, { { .up = true }, SPACE, false },
	{ { .down = true }, Q, false }, { { .down = true }, LEFT_CTRL, false },
	{ { .fast = true }, LEFT_SHIFT, false },
	{ { .home = true }, HOME, true },
	{ { .previous_start = 1 }, LEFT_BRACKET, true },
	{ { .next_start = 1 }, RIGHT_BRACKET, true },
	{ { .follow = 1 }, T, true },
};
// c3fmt on

fn void each_key_makes_its_own_reading_and_no_other() @test
{
	foreach (binding : TABLE)
	{
		inspect_devices::State state = binding.pressed ? pressed(binding.key) : held(binding.key);
		assert(same(inspect_devices::readings(&state), binding.reading), "%s makes more or less than the reading it is bound to", binding.key);
	}
}

// A key that makes no reading is a binding the table lost: every key is in the table, but Tab, which switches the view,
// R, which resets the car, F5, which reloads the drive, C, which recentres the chase camera, and F1, which shows the overlay;
// none is a reading of the free camera.
fn void every_key_but_tab_r_f5_c_and_f1_is_bound() @test
{
	for (usz i = 0; i < inspect_devices::KEY_COUNT; i++)
	{
		Key key = Key::from_ordinal(i);
		bool unbound = key == Key.TAB || key == Key.R || key == Key.F5 || key == Key.C || key == Key.F1;
		bool listed = false;
		foreach (binding : TABLE) listed = listed || binding.key == key;
		assert(listed != unbound, "%s is %s in the table", key, listed ? "listed" : "missing");
		inspect_devices::State state = pressed(key);
		assert(is_idle(inspect_devices::readings(&state)) == unbound, "%s makes %s", key, is_idle(inspect_devices::readings(&state)) ? "no reading" : "a reading");
	}
}

// R and the pad's top face button reset, once a press; neither reset is a thing held, and nothing else resets.
fn void a_reset_is_the_press_of_r_or_the_pads_top_button() @test
{
	inspect_devices::State none = held(Key.W, Key.SPACE, Key.TAB);
	assert(!none.reset_pressed(), "keys that are not R reset");
	inspect_devices::State down = pressed(Key.R);
	assert(down.reset_pressed(), "R going down resets");
	inspect_devices::State quick = tapped(Key.R);
	assert(quick.reset_pressed(), "R pressed and let go within the frame still resets");
	inspect_devices::State kept = held(Key.R);
	assert(!kept.reset_pressed(), "R held on from before resets again");
	inspect_devices::State pad = { .pad_reset = true };
	assert(pad.reset_pressed(), "the pad's top face button resets");
}

// A reload is the press of F5 alone, once a press: not held on from before, and no other key asks for it.
fn void a_reload_is_the_press_of_f5() @test
{
	inspect_devices::State others = pressed(Key.R, Key.TAB, Key.W);
	assert(!others.reload_pressed(), "keys that are not F5 reload");
	inspect_devices::State down = pressed(Key.F5);
	assert(down.reload_pressed(), "F5 going down reloads");
	inspect_devices::State quick = tapped(Key.F5);
	assert(quick.reload_pressed(), "F5 pressed and let go within the frame still reloads");
	inspect_devices::State kept = held(Key.F5);
	assert(!kept.reload_pressed(), "F5 held on from before reloads again");
	assert(!down.reset_pressed(), "F5 resets");
}

// The overlay is shown or hidden by the press of F1 alone, once a press: not held on from before, and no other key asks for it.
fn void the_overlay_is_toggled_by_the_press_of_f1() @test
{
	inspect_devices::State others = pressed(Key.F5, Key.R, Key.TAB, Key.C);
	assert(!others.overlay_pressed(), "keys that are not F1 toggle the overlay");
	inspect_devices::State down = pressed(Key.F1);
	assert(down.overlay_pressed(), "F1 going down toggles the overlay");
	inspect_devices::State quick = tapped(Key.F1);
	assert(quick.overlay_pressed(), "F1 pressed and let go within the frame still toggles it");
	inspect_devices::State kept = held(Key.F1);
	assert(!kept.overlay_pressed(), "F1 held on from before toggles it again");
	assert(!down.reload_pressed() && !down.reset_pressed(), "F1 reloads or resets");
	assert(!pressed(Key.F5).overlay_pressed(), "F5 toggles the overlay");
}

// The top face button of a second pad is not the reset: the game reads one pad, and only that one's button is the press.
fn void only_the_selected_pads_top_button_is_the_reset() @test
{
	assert(inspect_devices::counts_as_pad_press(true, 7, 7), "the selected pad's top button resets");
	assert(!inspect_devices::counts_as_pad_press(true, 9, 7), "another pad's top button does not");
	assert(!inspect_devices::counts_as_pad_press(false, 7, 7), "the selected pad's other buttons do not");
	assert(!inspect_devices::counts_as_pad_press(true, 0, 0), "with no pad selected nothing does");
}

// Space and the pad's bottom face button hold the handbrake while they are held, and a press that is let go is not held.
fn void the_handbrake_is_held_by_space_or_the_pads_bottom_button() @test
{
	inspect_devices::State space = held(Key.SPACE);
	assert(space.handbrake_held(), "Space held brakes");
	inspect_devices::State pad = { .pad_handbrake = true };
	assert(pad.handbrake_held(), "the pad's bottom face button held brakes");
	inspect_devices::State tapped_space = tapped(Key.SPACE);
	assert(!tapped_space.handbrake_held(), "Space let go brakes no more");
	inspect_devices::State others = held(Key.W, Key.S, Key.R);
	assert(!others.handbrake_held(), "other keys brake");
}

// A press is the key going down since the last frame, held or not by the time of the poll: a key held on from before
// is nothing, and one pressed and let go again inside a long frame still counts, as the keyboard's state at the poll does
// not hold it.
fn void a_press_is_the_key_going_down_however_briefly() @test
{
	foreach (binding : TABLE)
	{
		if (!binding.pressed) continue;
		inspect_devices::State down = pressed(binding.key);
		assert(same(inspect_devices::readings(&down), binding.reading), "%s down this frame makes no reading", binding.key);
		inspect_devices::State quick = tapped(binding.key);
		assert(same(inspect_devices::readings(&quick), binding.reading), "%s pressed and let go within the frame makes no reading", binding.key);
		inspect_devices::State kept = held(binding.key);
		assert(is_idle(inspect_devices::readings(&kept)), "%s held on makes its reading again", binding.key);
	}
}

// Keys that are held are held every frame, and a key that only went down and up between two polls is not held at the one.
fn void a_held_key_flies_while_it_is_down_and_no_longer() @test
{
	inspect_devices::State just_down = pressed(Key.W);
	assert(inspect_devices::readings(&just_down).forward, "a key that went down this frame is held");
	inspect_devices::State kept = held(Key.W);
	assert(inspect_devices::readings(&kept).forward, "and one that stays down");
	inspect_devices::State quick = tapped(Key.W);
	assert(!inspect_devices::readings(&quick).forward, "and not one let go before the poll");
}

fn void the_mouse_the_wheel_and_the_pad_pass_through() @test
{
	inspect_devices::State state = {
		.look_button = true,
		.mouse_motion = { 3.0f, -4.0f },
		.wheel = 2.0f,
		.pad_move = { 0.25f, -0.5f },
		.pad_look = { -0.75f, 0.125f },
		.pad_raise = 0.5f,
		.pad_lower = 0.25f,
	};
	free_camera_bindings::Readings r = inspect_devices::readings(&state);
	assert(r.looking, "the mouse button held turns the view");
	assert(r.mouse_motion == (float[<2>]) { 3.0f, -4.0f } && r.wheel == 2.0f, "its motion and the wheel's notches are the readings'");
	assert(r.move_stick == (float[<2>]) { 0.25f, -0.5f } && r.look_stick == (float[<2>]) { -0.75f, 0.125f }, "the left stick flies and the right stick looks");
	assert(r.raise == 0.5f && r.lower == 0.25f, "the right trigger raises and the left lowers");
	assert(!r.fast, "and nothing is fast");
	inspect_devices::State shoulder = { .pad_fast = true };
	assert(inspect_devices::readings(&shoulder).fast, "the pad's right shoulder is fast, as Left Shift is");
	assert(!inspect_devices::readings(&shoulder).looking, "and the mouse button not held does not turn the view");
}

// What the readings make of a command: the keys, through the bindings, as the game's loop sends them.
fn void the_table_flies_the_camera_through_the_bindings() @test
{
	look::Look look = fixtures::read_look();
	tuning::Tuning tuning = fixtures::read_tuning();
	inspect_devices::State state = held(Key.W, Key.D, Key.E, Key.LEFT_SHIFT);
	free_camera::Command command = free_camera_bindings::to_command(inspect_devices::readings(&state), &look.free_camera, &tuning.input, 0.5f);
	assert(command.move == (frame::Vec3) { 1.0f, 1.0f, 1.0f } && command.fast, "W, D and E fly forward, right and up, fast under Shift");
	inspect_devices::State next = pressed(Key.RIGHT_BRACKET);
	assert(free_camera_bindings::to_command(inspect_devices::readings(&next), &look.free_camera, &tuning.input, 0.5f).next_start == 1, "] asks for the next start");
	inspect_devices::State previous = pressed(Key.LEFT_BRACKET);
	assert(free_camera_bindings::to_command(inspect_devices::readings(&previous), &look.free_camera, &tuning.input, 0.5f).next_start == -1, "[ asks for the previous one");
}

// --- Tab's switch ---------------------------------------------------------------------------------------------------

// Tab pressed, held, let go, pressed and let go inside one frame, and pressed again, a state a frame: the mode changes on
// each press, however short, and on no other frame.
fn void tab_switches_on_its_press_and_not_while_it_is_held() @test
{
	inspect_devices::State[6] frames = { held(), pressed(Key.TAB), held(Key.TAB), held(), tapped(Key.TAB), pressed(Key.TAB) };
	Mode[6] after = { Mode.INSPECT, Mode.DRIVE, Mode.DRIVE, Mode.DRIVE, Mode.INSPECT, Mode.DRIVE };
	Mode mode = Mode.INSPECT;
	foreach (i, &state : frames)
	{
		mode = mode.after(state.presses(Key.TAB));
		assert(mode == after[i], "frame %d: the mode is %s, not %s", i, mode, after[i]);
	}
}

fn void it_switches_back_and_forth() @test
{
	assert(Mode.DRIVE.after(1) == Mode.INSPECT && Mode.INSPECT.after(1) == Mode.DRIVE, "a press switches, each way");
	assert(Mode.DRIVE.after(0) == Mode.DRIVE && Mode.INSPECT.after(0) == Mode.INSPECT, "no press leaves the mode");
	assert(Mode.DRIVE.after(2) == Mode.DRIVE && Mode.INSPECT.after(3) == Mode.DRIVE, "each press switches: two return, three switch");
}

// The device's code of each key, as the app has SDL's scancodes: here any codes that differ.
fn uint[inspect_devices::KEY_COUNT] all_codes()
{
	uint[inspect_devices::KEY_COUNT] codes;
	for (usz i = 0; i < inspect_devices::KEY_COUNT; i++) codes[i] = 100 + (uint)i;
	return codes;
}

fn uint code(Key key) => 100 + (uint)key.ordinal;

// Several presses of a key between two polls are several: the app notes each key-down event as SDL delivers it
// (`Devices.pressed` calls `note_event`, which this does with the events of a long frame) and the poll hands over the
// count. Two Tabs switch twice and so return, two `]` ask for two starts, and a repeat of a held key is no press.
fn void presses_between_two_polls_are_counted_not_merged() @test
{
	inspect_devices::State state;
	uint[inspect_devices::KEY_COUNT] codes = all_codes();
	state.went_down.note_event(code(Key.TAB), false, codes);
	state.went_down.note_event(code(Key.RIGHT_BRACKET), false, codes);
	state.went_down.note_event(code(Key.RIGHT_BRACKET), true, codes);
	state.went_down.note_event(code(Key.TAB), false, codes);
	state.went_down.note_event(code(Key.RIGHT_BRACKET), false, codes);
	state.went_down.note_event(code(Key.T), false, codes);
	state.went_down.note_event(code(Key.T), false, codes);
	state.went_down.note_event(code(Key.T), false, codes);
	state.went_down.note_event(code(Key.T), true, codes);
	state.went_down.note_event(7, false, codes);
	assert(state.presses(Key.RIGHT_BRACKET) == 2, "two presses and a repeat of ] are %d presses", state.presses(Key.RIGHT_BRACKET));
	assert(state.presses(Key.W) == 0 && state.presses(Key.HOME) == 0, "a code no key has is nobody's");
	assert(state.presses(
		Key.TAB
	) == 2 && state.presses(
		Key.RIGHT_BRACKET
	) == 2 && state.presses(Key.T) == 3 && state.presses(Key.HOME) == 0, "the presses are %d Tab, %d ], %d T", state.presses(Key.TAB), state.presses(Key.RIGHT_BRACKET), state.presses(Key.T));
	assert(Mode.DRIVE.after(state.presses(Key.TAB)) == Mode.DRIVE, "two Tabs in one frame switch twice");
	look::Look look = fixtures::read_look();
	tuning::Tuning tuning = fixtures::read_tuning();
	free_camera::Command command = free_camera_bindings::to_command(inspect_devices::readings(&state), &look.free_camera, &tuning.input, 0.5f);
	assert(command.next_start == 2, "two presses of ] ask for %d starts along", command.next_start);
	assert(command.follow == 3, "three presses of T ask for %d targets along", command.follow);
}

// A steering key held while inspecting flies the camera and does not steer the car: D is held for a second at 60
// frames a second in inspect mode, let go, and Tab pressed; the first driving frame, with no key held, steers nothing.
// The driving bindings carry a steer from frame to frame, so it is not enough that the command is thrown away: they must
// not be run at all.
fn void a_key_held_while_inspecting_does_not_steer_the_first_driving_frame() @test
{
	tuning::Tuning tuning = fixtures::read_tuning();
	bindings::KeySteer steer;
	Mode mode = Mode.INSPECT;
	for (int i = 0; i < 60; i++)
	{
		command::Command thrown = mode.drive({ .right = true }, &tuning.input, &steer, 0.0f, 1.0f / 60.0f);
		assert(thrown.steer == 0.0f, "inspecting steered the car");
	}
	mode = mode.after(1);
	assert(mode == Mode.DRIVE);
	command::Command first = mode.drive({ }, &tuning.input, &steer, 0.0f, 1.0f / 60.0f);
	assert(first.steer == 0.0f && first.throttle == 0.0f && first.brake == 0.0f, "the first driving frame steers %g with no key held", first.steer);
	// Held while driving, the same key does steer, so the gate has not silenced the bindings.
	command::Command driving = mode.drive({ .right = true }, &tuning.input, &steer, 0.0f, 1.0f / 60.0f);
	assert(driving.steer > 0.0f, "driving with D held does not steer");
}

// The whole round: full right lock driving, Tab to inspect, D let go and five seconds of looking round, Tab back: the
// steer the bindings had reached before the switch is not frozen and sent again on the first frame back with no key held.
fn void steering_does_not_survive_an_inspection() @test
{
	tuning::Tuning tuning = fixtures::read_tuning();
	bindings::KeySteer steer;
	Mode mode = Mode.DRIVE;
	command::Command locked;
	for (int i = 0; i < 120; i++) locked = mode.drive({ .right = true }, &tuning.input, &steer, 0.0f, 1.0f / 60.0f);
	assert(locked.steer > 0.9f, "driving with D held reaches %g, not nearly full lock", locked.steer);
	mode = mode.after(1);
	assert(mode == Mode.INSPECT);
	for (int i = 0; i < 300; i++) assert(mode.drive({ }, &tuning.input, &steer, 0.0f, 1.0f / 60.0f).steer == 0.0f, "inspecting steered the car");
	mode = mode.after(1);
	command::Command back = mode.drive({ }, &tuning.input, &steer, 0.0f, 1.0f / 60.0f);
	assert(back.steer == 0.0f, "the first driving frame after an inspection steers %g with no key held", back.steer);
}

// The same keys fly the camera and drive the 4x4, so a key is only one of the two: inspecting leaves the simulation
// idle, and driving leaves the camera idle.
fn void a_key_drives_or_flies_and_never_both() @test
{
	tuning::Tuning tuning = fixtures::read_tuning();
	bindings::KeySteer steer;
	command::Command sent = Mode.DRIVE.drive({ .forward = true, .back = true, .right = true }, &tuning.input, &steer, 0.0f, 1.0f);
	assert(sent.throttle == 1.0f && sent.brake == 1.0f && sent.steer > 0.0f, "driving sends the command the bindings make");
	command::Command idle = Mode.INSPECT.drive({ .forward = true, .back = true, .right = true }, &tuning.input, &steer, 0.0f, 1.0f);
	assert(idle.throttle == 0.0f && idle.brake == 0.0f && idle.steer == 0.0f && idle.handbrake == 0.0f, "inspecting sends the simulation nothing");

	free_camera::Command flying = { .move = { 1.0f, 0.0f, -1.0f }, .look = { 0.1f, 0.2f }, .fast = true, .speed_steps = 1.0f, .home = true, .next_start = 1, .follow = 1 };
	free_camera::Command moved = Mode.INSPECT.camera_command(flying);
	assert(moved.move == flying.move && moved.look == flying.look && moved.fast && moved.speed_steps == 1.0f && moved.home && moved.next_start == 1
		&& moved.follow == 1, "inspecting sends the camera the command as made");
	free_camera::Command still = Mode.DRIVE.camera_command(flying);
	assert(still.move == (frame::Vec3) { } && still.look == (float[<2>]) { } && !still.fast && still.speed_steps == 0.0f && !still.home && still.next_start == 0
		&& still.follow == 0, "driving sends the camera nothing");
}
