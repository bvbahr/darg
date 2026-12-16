// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// A driving script: commands held for set times, played in place of the devices so a run of the
// simulation is the same every time, for screenshots and for looking at one manoeuvre again. It is on the
// input side of the command boundary: the simulation sees only the commands it gives. A scripted run is
// counted in whole frames of `1 / frame_hz` seconds whatever the wall clock says, so a slow device draws
// the same frames late rather than different ones; each segment ends on the frame nearest its time from
// the start, so no sum of frame lengths drifts it a frame early or late.

namespace script;

import command;
import content;
import exception;
import json;
import math;

let MAX_SEGMENTS = 64;

// `cmd` held until frame `end_frame`, which is the next segment's first.
struct Segment { end_frame: i64, cmd: command::Command }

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
    let segments .= array(root, "", "segments");
    var i = 0;
    var elapsed: f64 = 0.0;
    var start:   i64 = 0;
    json::each(segments) { node =>
        let scope = str("segments[", i, "].");
        guard s.segments.len < MAX_SEGMENTS else { exception::throw(str("segments: no more than ", MAX_SEGMENTS)); }
        content::only_keys(node, scope, SEGMENT_KEYS);
        elapsed += seconds(node, scope);
        let end = round(elapsed * frame_hz) as i64;
        guard end > start else { exception::throw(str(scope, "seconds must last a frame at ", frame_hz, " Hz")); }
        s.segments.push(Segment {
            end_frame: end,
            cmd: command::Command {
                throttle:  within(node, scope, "throttle", 0.0, 1.0),
                brake:     within(node, scope, "brake", 0.0, 1.0),
                handbrake: within(node, scope, "handbrake", 0.0, 1.0),
                steer:     within(node, scope, "steer", -1.0, 1.0),
                reset:     false,
            },
        });
        start = end;
        i++;
    };
    return s;
}

// json::each walks an object's members as it does an array's, and nothing of a scalar, so the kind is
// checked. A content check, kept here beside its only caller as `within` is.
fn array(parent: json::Node&, scope: const u8[:], key: const u8[:]) -> json::Node& {
    let node .= content::member(parent, scope, key);
    match node.val {
        Arr a => node,
        _ => exception::throw(str(scope, key, " must be an array")),
    }
}

// A segment's length, kept at the document's precision as the segments' times are summed.
fn seconds(node: json::Node&, scope: const u8[:]) -> f64 {
    let value, ok = json::as_f64(content::member(node, scope, "seconds"));
    guard ok else { exception::throw(str(scope, "seconds must be a number")); }
    guard value > 0.0 && is_finite(value) else { exception::throw(str(scope, "seconds must be greater than 0, got ", value)); }
    return value;
}

// A command's value from `low` to `high`, both included, as command.goose's ranges are.
fn within(parent: json::Node&, scope: const u8[:], key: const u8[:], low: f32, high: f32) -> f32 {
    let value = content::number(parent, scope, key);
    guard value >= low && value <= high else {
        exception::throw(str(scope, key, " must be from ", low, " to ", high, ", got ", value));
    }
    return value;
}

// The command the script gives in frame `frame`, counted from 0: its segment's, and none once it has run out.
fn command_at(s: Script, frame: i64) -> command::Command {
    for segment in s.segments {
        if frame < segment.end_frame { return segment.cmd; }
    }
    return command::IDLE;
}
