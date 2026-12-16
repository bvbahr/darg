// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// A driving script: commands held for set times, played in place of the devices so a run of the game
// is the same every time, for screenshots and for looking at one manoeuvre again. It is on the input
// side of the command boundary: the simulation sees only the commands it gives. Each frame of a
// scripted run is `1 / frame_hz` seconds long whatever the wall clock says, so a slow device draws the
// same frames late rather than different ones.

namespace script;

import command;
import content;
import exception;
import json;

let MAX_SEGMENTS = 64;

// `cmd` held for `seconds`.
struct Segment { seconds: f64, cmd: command::Command }

struct Script { frame_hz: i64, segments: Segment[..MAX_SEGMENTS] }

let KEYS = ["frame_hz", "segments"];
let SEGMENT_KEYS = ["seconds", "throttle", "brake", "handbrake", "steer"];

// Reads and validates the script at `path`. The error is empty on success.
fn read(path: const u8[:]) -> Script, u8[] {
    return content::read<Script>("script", path, parse);
}

fn load(text: u8[:]) -> Script, u8[] {
    return content::load<Script>("script", text, parse);
}

fn parse(root: json::Node&) -> Script {
    content::only_keys(root, "", KEYS);
    let frame_hz = content::integer(root, "", "frame_hz");
    guard frame_hz >= 1 else { exception::throw(str("frame_hz must be 1 or more, got ", frame_hz)); }
    var s = Script { frame_hz: frame_hz, segments: [] };
    let segments .= content::member(root, "", "segments");
    var i = 0;
    json::each(segments) { node =>
        let scope = str("segments[", i, "].");
        guard s.segments.len < MAX_SEGMENTS else { exception::throw(str("segments: no more than ", MAX_SEGMENTS)); }
        content::only_keys(node, scope, SEGMENT_KEYS);
        s.segments.push(Segment {
            seconds: content::positive(node, scope, "seconds") as f64,
            cmd: command::Command {
                throttle:  within(node, scope, "throttle", 0.0, 1.0),
                brake:     within(node, scope, "brake", 0.0, 1.0),
                handbrake: within(node, scope, "handbrake", 0.0, 1.0),
                steer:     within(node, scope, "steer", -1.0, 1.0),
                reset:     false,
            },
        });
        i++;
    };
    return s;
}

// A command's value from `low` to `high`, both included, as command.goose's ranges are.
fn within(parent: json::Node&, scope: const u8[:], key: const u8[:], low: f32, high: f32) -> f32 {
    let value = content::number(parent, scope, key);
    guard value >= low && value <= high else {
        exception::throw(str(scope, key, " must be from ", low, " to ", high, ", got ", value));
    }
    return value;
}

// The command the script gives `seconds` into its run: its segment's, and none once it has run out.
fn command_at(s: Script, seconds: f64) -> command::Command {
    var end: f64 = 0.0;
    for segment in s.segments {
        end += segment.seconds;
        if seconds < end { return segment.cmd; }
    }
    return command::IDLE;
}
