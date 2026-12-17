// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// How the devices' readings become the chase camera's command: a drag and the stick turn it opposite ways, the wheel and
// the stick's vertical push zoom it, and a press recentres it. The tests' own look and tuning give the figures.
module darg::tests::chase_bindings_tests;

import darg::input::chase_bindings;
import darg::input::inspect_devices;
import darg::input::view_mode;
import darg::sim::tuning;
import darg::tests::fixtures;
import darg::view::camera;
import darg::view::look;
import std::math;

const float TOLERANCE = 0.0001f;
const float FRAME = 1.0f / 60.0f;

fn camera::Command made(chase_bindings::Readings readings, float seconds = FRAME)
{
	look::Look look = fixtures::read_look();
	tuning::Tuning tuning = fixtures::read_tuning();
	return chase_bindings::to_command(readings, &look.camera, tuning.input.stick_deadzone, seconds);
}

fn void a_drag_turns_by_the_degrees_a_pixel_is() @test
{
	look::Look look = fixtures::read_look();
	camera::Command command = made({ .drag = { 100.0f, 7.0f } });
	assert(math::abs(command.turn_degrees + 100.0f * look.camera.degrees_per_pixel) < TOLERANCE, "a drag of 100 pixels turns %g degrees", command.turn_degrees);
	assert(command.zoom_steps == 0.0f && !command.recentre, "and does nothing else, its vertical motion included");
}

fn void a_drag_and_the_stick_to_the_right_turn_it_opposite_ways() @test
{
	camera::Command dragged = made({ .drag = { 50.0f, 0.0f } });
	camera::Command pushed = made({ .stick = { 1.0f, 0.0f } });
	assert(dragged.turn_degrees < 0.0f, "a drag to the right takes the camera round to the subject's left, as the showroom's orbit turns the vehicle right");
	assert(pushed.turn_degrees > 0.0f, "a stick to the right takes the camera round to the subject's right");
}

fn void the_stick_turns_by_its_rate_over_the_frame_and_not_inside_its_deadzone() @test
{
	look::Look look = fixtures::read_look();
	camera::Command full = made({ .stick = { 1.0f, 0.0f } }, 0.5f);
	assert(math::abs(full.turn_degrees - 0.5f * look.camera.stick_degrees_per_second) < TOLERANCE, "a full stick turns its rate over half a second, got %g", full.turn_degrees);
	camera::Command drift = made({ .stick = { 0.05f, -0.05f } });
	assert(drift.turn_degrees == 0.0f && drift.zoom_steps == 0.0f, "a stick at rest's drift does nothing");
}

fn void the_wheel_and_a_stick_pushed_up_zoom_in() @test
{
	look::Look look = fixtures::read_look();
	assert(made({ .wheel = 3.0f }).zoom_steps == 3.0f, "each notch of the wheel is a step in");
	camera::Command up = made({ .stick = { 0.0f, -1.0f } }, 0.5f);
	assert(math::abs(up.zoom_steps - 0.5f * look.camera.stick_steps_per_second) < TOLERANCE, "a stick pushed up zooms in at its rate, got %g", up.zoom_steps);
	assert(made({ .stick = { 0.0f, 1.0f } }).zoom_steps < 0.0f, "a stick pushed down zooms out");
	assert(made({ .wheel = -2.0f }).zoom_steps == -2.0f, "a wheel turned the other way zooms out");
}

fn void a_recentre_is_passed_on() @test
{
	assert(made({ .recentre = true }).recentre, "a press recentres");
	assert(!made({ .drag = { 1.0f, 1.0f }, .wheel = 1.0f, .stick = { 1.0f, 1.0f } }).recentre, "nothing else does");
}

fn void inspecting_sends_the_chase_camera_nothing() @test
{
	camera::Command asked = { .turn_degrees = 10.0f, .zoom_steps = 2.0f, .recentre = true };
	camera::Command driving = view_mode::Mode.DRIVE.chase_command(asked);
	assert(driving.turn_degrees == 10.0f && driving.zoom_steps == 2.0f && driving.recentre, "driving sends the camera the command as made");
	camera::Command inspecting = view_mode::Mode.INSPECT.chase_command(asked);
	assert(inspecting.turn_degrees == 0.0f && inspecting.zoom_steps == 0.0f && !inspecting.recentre, "inspecting leaves the wheel, the stick and the button to the free camera");
}

// --- What the devices make of the readings ---------------------------------------------------------------------------

fn void the_drag_is_the_motion_made_with_the_left_button_down() @test
{
	// A frame's events: a move before the press, then the press's own move and two more with the button down.
	inspect_devices::Drag drag;
	drag.note({ 40.0f, 9.0f }, false);
	drag.note({ 5.0f, 1.0f }, true);
	drag.note({ 7.0f, -4.0f }, true);
	assert(drag.pixels == (float[<2>]) { 12.0f, -3.0f }, "only the motion made with the button down is the drag, got %g, %g", drag.pixels.x, drag.pixels.y);
	inspect_devices::State moved = { .mouse_motion = { 52.0f, 6.0f }, .drag = drag.pixels, .wheel = 2.0f };
	chase_bindings::Readings readings = inspect_devices::chase_readings(&moved);
	assert(readings.drag == (float[<2>]) { 12.0f, -3.0f } && readings.wheel == 2.0f, "the drag is not the mouse's whole motion, and the wheel still zooms");
}

fn void a_drag_pressed_and_let_go_within_a_frame_still_counts() @test
{
	// Both events are made with the button down; it is up again at the poll, which is where the state would be read.
	inspect_devices::Drag drag;
	drag.note({ 10.0f, 0.0f }, true);
	drag.note({ 6.0f, 2.0f }, true);
	inspect_devices::State moved = { .drag = drag.pixels };
	assert(inspect_devices::chase_readings(&moved).drag == (float[<2>]) { 16.0f, 2.0f }, "a quick drag turns the camera");
	inspect_devices::Drag none;
	none.note({ 30.0f, 30.0f }, false);
	assert(none.pixels == (float[<2>]) { }, "a mouse moved with no button down drags nothing");
}

fn void the_right_stick_is_the_cameras() @test
{
	inspect_devices::State state = { .pad_look = { -0.75f, 0.125f }, .pad_move = { 1.0f, 1.0f } };
	assert(inspect_devices::chase_readings(&state).stick == (float[<2>]) { -0.75f, 0.125f }, "the right stick, and not the left, turns and zooms it");
}

fn void c_or_the_sticks_click_recentres() @test
{
	inspect_devices::State none = { };
	assert(!inspect_devices::chase_readings(&none).recentre, "nothing pressed does not");
	inspect_devices::State key = { };
	key.went_down.add(inspect_devices::Key.C);
	key.keys.down[inspect_devices::Key.C.ordinal] = true;
	assert(inspect_devices::chase_readings(&key).recentre, "C going down does");
	inspect_devices::State quick = { };
	quick.went_down.add(inspect_devices::Key.C);
	assert(inspect_devices::chase_readings(&quick).recentre, "C let go inside the frame does too");
	inspect_devices::State held = { };
	held.keys.down[inspect_devices::Key.C.ordinal] = true;
	assert(!inspect_devices::chase_readings(&held).recentre, "C held on from before does not recentre again");
	inspect_devices::State click = { .pad_recentre = true };
	assert(inspect_devices::chase_readings(&click).recentre, "the right stick's click does");
}
