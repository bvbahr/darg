// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// Who gives a frame its command and its steps (src/loop/frame_plan.c3, D-ZAA42NSQAI672DDV): a script and nothing else while one
// plays, the devices and the clock otherwise. Each test hands the plan inputs that conflict with the script, the pedals held,
// a reset and a reload pressed, the handbrake held, the view inspecting, and reads what the frame would run.
module darg::tests::frame_plan_tests;

import darg::input::bindings;
import darg::input::script;
import darg::input::view_mode;
import darg::loop::frame_plan;
import darg::loop::stepper;
import darg::sim::command;
import darg::sim::content;
import darg::sim::tuning;
import darg::tests::fixtures;

// 10 Hz frames: two frames of throttle 0.3 steered to -0.5, then three of the brake.
const String SLOW = "{\"frame_hz\": 10, \"segments\": ["
	"{\"seconds\": 0.2, \"throttle\": 0.3, \"brake\": 0.0, \"handbrake\": 0.0, \"steer\": -0.5}, "
	"{\"seconds\": 0.3, \"throttle\": 0.0, \"brake\": 0.8, \"handbrake\": 0.0, \"steer\": 0.0}]}";

// 60 Hz frames, as the shipped scripts run.
const String FAST = "{\"frame_hz\": 60, \"segments\": [{\"seconds\": 1.0, \"throttle\": 0.3, \"brake\": 0.0, \"handbrake\": 0.0, \"steer\": 0.0}]}";

fn script::Script loaded(String text)
{
	script::Script script;
	content::Refusal refusal;
	assert(script::load(text, &script, &refusal), "the script was refused: %s", refusal.message());
	return script;
}

fn tuning::Tuning shipped()
{
	tuning::Tuning loaded;
	content::Refusal refusal;
	assert(tuning::load(fixtures::shipped_tuning_text(), &loaded, &refusal), "the shipped tuning: %s", refusal.message());
	return loaded;
}

// Everything a person can do in one frame, all at once: the drive keys and the pedals, the handbrake, a reset, a reload.
fn frame_plan::Held everything(
	view_mode::Mode mode
) => {
	.readings = { .forward = true, .right = true, .handbrake = true, .accelerate = 1.0f, .brake = 0.5f, .stick_x = 1.0f },
	.handbrake = true,
	.reset = true,
	.reload = true,
	.mode = mode,
};

fn bool same(command::Command a, command::Command b) => a.throttle == b.throttle && a.brake == b.brake && a.steer == b.steer && a.handbrake == b.handbrake && a.reset == b.reset;

fn void a_script_alone_gives_the_command_whatever_the_devices_hold() @test
{
	tuning::Tuning tuning = shipped();
	script::Script slow = loaded(SLOW);
	foreach (view_mode::Mode mode : { view_mode::Mode.DRIVE, view_mode::Mode.INSPECT })
	{
		frame_plan::Source source = frame_plan::source(tuning.step_hz, &slow);
		frame_plan::Held held = everything(mode);
		frame_plan::Plan plan = source.plan(&held, &tuning.input, 10.0f, 0.016);
		command::Command wanted = { .throttle = 0.3f, .steer = -0.5f };
		assert(same(
			plan.command,
			wanted
		), "the frame's command is the script's (throttle %g, brake %g, handbrake %g, steer %g, reset %s)", plan.command.throttle, plan.command.brake, plan.command.handbrake, plan.command.steer, plan.command.reset);
		assert(!plan.command.reset, "a reset held does not reach the simulation under a script");
		assert(plan.command.handbrake == 0.0f, "the handbrake held does not reach it");
		assert(!source.reloads(&held), "F5 pressed reads nothing again under a script");
	}
}

fn void a_script_hands_over_to_none_when_it_has_run_out_not_to_the_devices() @test
{
	tuning::Tuning tuning = shipped();
	script::Script slow = loaded(SLOW);
	frame_plan::Source source = frame_plan::source(tuning.step_hz, &slow);
	frame_plan::Held held = everything(view_mode::Mode.DRIVE);
	for (int frame = 0; frame < 8; frame++)
	{
		frame_plan::Plan plan = source.plan(&held, &tuning.input, 0.0f, 0.016);
		assert(plan.script_frame == frame, "the plan is of the script's frame %d, not %d", frame, plan.script_frame);
		command::Command wanted = frame < 2 ? (command::Command) { .throttle = 0.3f, .steer = -0.5f } : frame < 5 ? (command::Command) { .brake = 0.8f } : command::IDLE;
		assert(same(plan.command, wanted), "frame %d gives throttle %g, brake %g, steer %g, reset %s", frame, plan.command.throttle, plan.command.brake, plan.command.steer, plan.command.reset);
	}
}

// A script's frame runs every step it owes, whatever the wall clock says and past the stall cap the clock's frames keep.
fn void a_scripted_frame_runs_its_steps_past_the_stall_cap_and_whatever_the_wall_clock_says() @test
{
	tuning::Tuning tuning = shipped();
	script::Script slow = loaded(SLOW);
	frame_plan::Source source = frame_plan::source(tuning.step_hz, &slow);
	frame_plan::Held held = everything(view_mode::Mode.DRIVE);
	int budget = stepper::max_steps(tuning.step_hz);
	int steps = 0;
	// A 10 Hz frame at the shipped step rate is a tenth of the rate in steps: 24 at 240 Hz.
	for (int frame = 0; frame < 10; frame++)
	{
		// A frame that took 5 s, then one that took none: neither changes the steps a script's frame runs.
		frame_plan::Plan plan = source.plan(&held, &tuning.input, 0.0f, frame % 2 == 0 ? 5.0 : 0.0);
		assert(plan.steps == tuning.step_hz / 10, "frame %d runs %d steps, not %d", frame, plan.steps, tuning.step_hz / 10);
		assert(plan.frame_seconds == 0.1, "a scripted frame is 0.1 s for the view's easing, not %g", plan.frame_seconds);
		steps += plan.steps;
	}
	assert(steps == tuning.step_hz, "ten 10 Hz frames run a second's %d steps, not %d", tuning.step_hz, steps);
	// At 6 Hz a frame is 40 steps, past the clock's budget of 32.
	script::Script sluggish = loaded("{\"frame_hz\": 6, \"segments\": [{\"seconds\": 10.0, \"throttle\": 1.0, \"brake\": 0.0, \"handbrake\": 0.0, \"steer\": 0.0}]}");
	frame_plan::Source slower = frame_plan::source(tuning.step_hz, &sluggish);
	frame_plan::Plan plan = slower.plan(&held, &tuning.input, 0.0f, 0.001);
	assert(budget == 32 && plan.steps == 40, "a 6 Hz frame runs %d steps with the budget %d, not 40 with 32", plan.steps, budget);
}

fn void without_a_script_the_devices_and_the_clock_drive() @test
{
	tuning::Tuning tuning = shipped();
	frame_plan::Source source = frame_plan::source(tuning.step_hz, null);
	frame_plan::Held held = everything(view_mode::Mode.DRIVE);
	assert(source.reloads(&held), "F5 pressed reads the documents again");
	held.reload = false;
	assert(!source.reloads(&held), "no F5, no reload");
	held.reload = true;
	frame_plan::Plan plan = source.plan(&held, &tuning.input, 10.0f, 1.0 / 60.0);
	assert(plan.command.reset, "R held reaches the simulation by hand");
	assert(plan.command.handbrake > 0.0f && plan.command.throttle > 0.0f, "the handbrake and the pedal held reach it: handbrake %g, throttle %g", plan.command.handbrake, plan.command.throttle);
	assert(plan.steps == tuning.step_hz / 60, "a 60 Hz frame at %d Hz is %d steps, not %d", tuning.step_hz, tuning.step_hz / 60, plan.steps);
	assert(plan.frame_seconds == 1.0 / 60.0, "the frame is as long as the wall clock says");
	// Inspecting gives the simulation nothing, as it does without a script.
	frame_plan::Source inspecting = frame_plan::source(tuning.step_hz, null);
	held = everything(view_mode::Mode.INSPECT);
	plan = inspecting.plan(&held, &tuning.input, 10.0f, 1.0 / 60.0);
	assert(same(plan.command, command::IDLE), "inspecting gives the simulation no command by hand");
}

// By hand a stall is capped (a frame of 5 s runs the budget's steps and no more), which a script's frame never is.
fn void by_hand_a_stall_is_capped() @test
{
	tuning::Tuning tuning = shipped();
	frame_plan::Source source = frame_plan::source(tuning.step_hz, null);
	frame_plan::Held held = everything(view_mode::Mode.DRIVE);
	frame_plan::Plan plan = source.plan(&held, &tuning.input, 0.0f, 5.0);
	assert(plan.steps == stepper::max_steps(tuning.step_hz), "a 5 s frame runs %d steps, not the budget's %d", plan.steps, stepper::max_steps(tuning.step_hz));
}

fn void a_restart_begins_the_clock_and_the_steer_anew() @test
{
	tuning::Tuning tuning = shipped();
	frame_plan::Source source = frame_plan::source(tuning.step_hz, null);
	frame_plan::Held held = everything(view_mode::Mode.DRIVE);
	held.reset = false;
	for (int i = 0; i < 20; i++) source.plan(&held, &tuning.input, 0.0f, 1.0 / 60.0);
	assert(source.key_steer.value != 0.0f, "twenty frames of a key held have steered");
	source.restart(tuning.step_hz);
	assert(source.key_steer.value == 0.0f && source.stepper.pending == 0.0, "a restart leaves no steer and no pending time: %g, %g", source.key_steer.value, source.stepper.pending);
}
