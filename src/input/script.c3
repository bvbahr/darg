// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// A driving script (content/scripts, D-ZAA42NSQAI672DDV): commands held for set times, played in place of the devices so a run of
// the simulation is the same every time, for screenshots and for looking at one manoeuvre again. It is on the input side of the
// command boundary: the simulation sees only the commands it gives. A scripted run is counted in whole frames of
// `1 / frame_hz` seconds whatever the wall clock says (`stepper::Paced`), so a slow device draws the same frames late rather than
// different ones; each segment ends on the frame nearest its time from the start, counted in doubles, so no sum of frame lengths
// drifts it a frame early or late.
module darg::input::script;

import darg::sim::command;
import darg::sim::content;
import std::math;

// The most segments a script holds: enough to script any of the course's runs by hand.
const usz MAX_SEGMENTS = 64;
// The fastest frame rate a script runs at, the fastest step rate the simulation accepts (tuning::MAX_STEP_HZ), past which a
// frame of the script could not hold a step.
const long MAX_FRAME_HZ = 1000;

const String DOCUMENT = "script";
const String[] KEYS = { "frame_hz", "segments" };
const String[] SEGMENT_KEYS = { "seconds", "throttle", "brake", "handbrake", "steer" };

// `command` held until frame `end_frame`, which is the next segment's first.
struct Segment
{
	long end_frame;
	command::Command command;
}

struct Script
{
	int frame_hz;
	usz count;
	Segment[MAX_SEGMENTS] segments;
}

// Validates `text` as a script into `script`. False, with the reason in `refusal`, if a key is unknown, missing or given twice,
// a value is out of its range, or a segment is shorter than a frame; `script` is then not to be used.
fn bool load(String text, Script* script, content::Refusal* refusal)
{
	content::Reader reader = { .document = DOCUMENT, .refusal = refusal };
	refusal.len = 0;
	*script = { };
	@pool()
	{
		if (catch parse(&reader, text, script))
		{
			*script = { };
			return false;
		}
	};
	return true;
}

fn void? parse(content::Reader* reader, String text, Script* script)
{
	content::Node* root = reader.parse(text)!;
	reader.require_object(root)!;
	reader.only_keys(root, "", KEYS)!;
	long frame_hz = reader.whole(root, "", "frame_hz", 1, MAX_FRAME_HZ)!;
	script.frame_hz = (int)frame_hz;
	content::Node* segments = reader.array(root, "", "segments", 1, MAX_SEGMENTS)!;
	double elapsed = 0.0;
	long start = 0;
	foreach (i, node : segments.items)
	{
		String scope = string::tformat("segments[%d].", i);
		if (node.kind != content::Kind.OBJECT) return reader.refuse("segments[%d] must be an object", i)~;
		reader.only_keys(node, scope, SEGMENT_KEYS)!;
		double seconds = reader.wide(node, scope, "seconds")!;
		if (!(seconds > 0.0 && math::is_finite(seconds))) return reader.refuse("%sseconds must be greater than 0, got %g", scope, seconds)~;
		elapsed += seconds;
		double frames = elapsed * frame_hz;
		if (frames > content::MAX_EXACT_INTEGER) return reader.refuse("%sseconds: the script is longer than its frames can be counted", scope)~;
		long end = (long)math::round(frames);
		if (end <= start) return reader.refuse("%sseconds must last a frame at %d Hz", scope, frame_hz)~;
		script.segments[script.count++] = {
			.end_frame = end,
			.command = {
				.throttle = reader.within(node, scope, "throttle", 0.0, 1.0)!,
				.brake = reader.within(node, scope, "brake", 0.0, 1.0)!,
				.handbrake = reader.within(node, scope, "handbrake", 0.0, 1.0)!,
				.steer = reader.within(node, scope, "steer", -1.0, 1.0)!,
			},
		};
		start = end;
	}
}

// The command the script gives in frame `frame`, counted from 0: its segment's, and none once it has run out.
fn command::Command Script.command_at(&self, long frame)
{
	foreach (&segment : self.segments[:self.count])
	{
		if (frame < segment.end_frame) return segment.command;
	}
	return command::IDLE;
}
