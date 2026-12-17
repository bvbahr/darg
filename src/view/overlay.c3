// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// What the overlay says: the simulation and the drive's state worded as lines of text, a pure function
// that reads the simulation and changes nothing, so it is tested with no window and no font. How the lines are drawn is
// src/ui/panel.c3's and src/gl's; this module knows nothing of either. A line is at most `columns` characters, so the panel's
// width, which the look sets, is never a surprise to the text: what the last reload said is wrapped to it, the one line of the
// overlay that is another document's words.
module darg::view::overlay;

import darg::sim::car;
import darg::sim::command;
import darg::sim::drivetrain;
import darg::sim::rig;
import darg::sim::sim;
import darg::sim::wheel;
import darg::view::identity;
import std::collections::list;
import std::math;

// What the overlay is told of the drive that the simulation does not hold: the command the player is giving (what the devices
// became this frame), where the drive's documents came from, and what the last reload said. The strings are borrowed.
struct Facts
{
	command::Command command;
	String content; // the content directory
	String tuning_override; // the override's path, empty for none
	String reload; // what the last reload said, empty before there has been one
	identity::Build build; // what the game was built from, as the build task gave it
	String script; // the script's path while one plays, empty for a drive by hand: it takes the place of the reload line
	long script_frame; // the frame of the script that is being drawn, counted from 0
	usz script_segment; // the segment that holds it, counted from 0, the segment count once the script has run out
	usz script_segments; // how many segments the script has
}

const double KILOMETRES_PER_HOUR = 3.6;
const String NO_RELOAD = "reload: none yet (F5 reads the content again)";

// What the game says of a reload, to stderr and here: one word for each way it ends.
fn String reloaded(String start) => string::tformat("reload: the drive restarts at \"%s\"", start);
fn String refused(String message) => string::tformat("reload refused: %s", message);

// The lines of the overlay, in the temporary allocator, none longer than `columns` characters: speed, gear and revs, the
// command, each wheel's contact and its travel from rest, the tuning in force and the last reload.
fn String[] lines(sim::Sim* sim, Facts* facts, usz columns)
{
	List{String} out;
	out.tinit();
	float speed = sim.speed();
	say(string::tformat("speed  %.1f km/h  (%.1f m/s)", speed * KILOMETRES_PER_HOUR, speed), columns, &out);
	rig::Rig* rig = &sim.car.rig;
	float sub_step = (float)sim.step_seconds() / (float)sim.tuning.sub_steps;
	wheel::State[rig::CORNERS] states = sim.car.read(sub_step);
	say(string::tformat("gear   %s  revs %d rpm", gear_name(sim.car.gear), (int)revs(sim, &states)), columns, &out);
	command::Command held = facts.command.clamped();
	say(string::tformat("throttle %.2f  brake %.2f  handbrake %.2f", held.throttle, held.brake, held.handbrake), columns, &out);
	say(string::tformat("steer    %s  reset %s", lean(held.steer), held.reset ? "yes" : "no"), columns, &out);
	say("wheel         contact  travel from rest", columns, &out);
	foreach (corner, &state : states)
	{
		float from_rest = state.travel - rig.corners[corner].wheel.spring.rest;
		say(string::tformat("%s  %s  %s mm", padded(rig::CORNER_NAMES[corner], 11), state.grounded ? "ground" : "air   ", millimetres(from_rest)), columns, &out);
	}
	say(string::tformat("start   \"%s\"", sim.tuning.vehicle.start.str()), columns, &out);
	say(string::tformat("build   %s  tree %s", identity::short_id(facts.build.commit), facts.build.tree.word()), columns, &out);
	say(string::tformat("content tree %s", identity::short_id(facts.build.content_tree)), columns, &out);
	wrap("content  ", "         ", facts.content, columns, &out);
	wrap("override ", "         ", facts.tuning_override.len == 0 ? "none" : facts.tuning_override, columns, &out);
	int sides = sim.tuning.vehicle.tyre_sides;
	say(string::tformat("step %d Hz x %d sub-steps, tyre %s", sim.tuning.step_hz, sim.tuning.sub_steps, sides == 0 ? "sphere" : string::tformat("%d sides", sides)), columns, &out);
	say(
		string::tformat("steering %.0f Hz, damping %.2f, %.0f N m", sim.tuning.vehicle.steering.hertz, sim.tuning.vehicle.steering.damping_ratio, sim.tuning.vehicle.steering.max_torque),
		columns,
		&out
	);
	say(string::tformat("deadzones stick %.2f, trigger %.2f", sim.tuning.input.stick_deadzone, sim.tuning.input.trigger_deadzone), columns, &out);
	if (facts.script.len > 0)
	{
		// F5 does nothing under a script, so the line that would tell of a reload tells of the script instead.
		wrap("script  ", "        ", facts.script, columns, &out);
		say(
			facts.script_segment < facts.script_segments
				? string::tformat("frame %d  segment %d of %d", facts.script_frame, facts.script_segment + 1, facts.script_segments)
				: string::tformat("frame %d  the script has ended", facts.script_frame),
			columns,
			&out
		);
	}
	else
	{
		say(facts.reload.len == 0 ? NO_RELOAD : facts.reload, columns, &out);
	}
	return out.array_view();
}

// A line of the overlay's own words, wrapped to `columns` at its spaces, where it must be, so that a figure past the edge of
// the panel moves to the next row and is never cut off. (The look refuses fewer columns than the longest of these lines takes
// with the shipped figures, so a wrap is rare: it is for the numbers that grow past what is shown.)
fn void say(String line, usz columns, List{String}* out) => wrap("", "  ", line, columns, out);

// "R" for reverse, else the forward gears counted from 1.
fn String gear_name(int gear) => gear == drivetrain::REVERSE ? "R" : string::tformat("%d", gear + 1);

// The engine's revs as the drivetrain reads them off the wheels in the gear the car is in.
fn float revs(sim::Sim* sim, wheel::State[rig::CORNERS]* states)
{
	rig::Rig* rig = &sim.car.rig;
	float[rig::CORNERS] spins;
	foreach (i, &state : *states) spins[i] = state.spin_speed;
	float ratio = drivetrain::ratio_of(&rig.drive, sim.car.gear);
	return drivetrain::revs(&rig.drive, ratio, drivetrain::shaft_speed(rig, spins));
}

// A distance in metres as signed millimetres to a tenth, a stick's lean as signed hundredths: the sign is always there.
fn String millimetres(float metres) => string::tformat("%s%.1f", metres < 0.0f ? "-" : "+", math::abs(metres) * 1000.0f);

fn String lean(float steer) => string::tformat("%s%.2f", steer < 0.0f ? "-" : "+", math::abs(steer));

// `text` padded with spaces to `width` characters.
fn String padded(String text, usz width)
{
	DString out = dstring::temp();
	out.append(text);
	while ((usz)out.len() < width) out.append_char(' ');
	return out.str_view();
}

// `text` into lines of at most `columns` characters, the first led by `lead` and the rest by `indent`, broken at a space where
// one is in reach, else cut at a character: a word longer than a line is cut and never dropped, and a cut never splits the
// bytes of one character. A lead or an indent of `columns` or more leaves no room, and the text is then left out.
fn void wrap(String lead, String indent, String text, usz columns, List{String}* out)
{
	String start = lead;
	bool led;
	usz at = 0;
	while (at < text.len)
	{
		while (at < text.len && text[at] == ' ') at++;
		if (at >= text.len) break;
		if (start.len >= columns) break;
		usz end = at + (columns - start.len);
		if (end >= text.len)
		{
			end = text.len;
		}
		else
		{
			// Back to the last space within reach, if there is one past the start; else to the last whole character.
			usz space = end;
			while (space > at && text[space] != ' ') space--;
			if (space > at)
			{
				end = space;
			}
			else
			{
				while (end > at + 1 && (text[end] & 0xC0) == 0x80) end--;
			}
		}
		out.push(string::tformat("%s%s", start, text[at:end - at]));
		start = indent;
		led = true;
		at = end;
	}
	if (!led) out.push(lead);
}
