// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// Bad tuning content is refused at load, with a message that names the key.

namespace tuning_tests;

import std;
import os;
import tests.harness;
import tuning;

let TUNING_PATH = "content/tuning.json";

fn run() {
    var valid: u8[>..] = [];
    guard read_file(TUNING_PATH, valid) else { abort(str("cannot read ", TUNING_PATH)); }

    let t, err = tuning::read(TUNING_PATH);
    harness::check("the shipped tuning loads", err.len == 0);
    harness::check("the shipped step rate is read", t.step_hz == 60);

    refuses(valid, "step_hz is zero", "\"step_hz\": 60", "\"step_hz\": 0", "step_hz");
    refuses(valid, "step_hz is not a whole number", "\"step_hz\": 60", "\"step_hz\": 60.5", "step_hz");
    refuses(valid, "step_hz is missing", "  \"step_hz\": 60,\n", "", "step_hz is missing");
    refuses(valid, "density is negative", "\"density\": 200.0", "\"density\": -1.0", "box.density");
    refuses(valid, "density is a string", "\"density\": 200.0", "\"density\": \"heavy\"", "box.density");
    refuses(valid, "the box is too thin", "\"half_extents\": [0.5, 0.5, 0.5]",
            "\"half_extents\": [0.5, 0.0, 0.5]", "box.half_extents");
    refuses(valid, "spawn has two numbers", "\"spawn\": [0.0, 0.6, 0.0]", "\"spawn\": [0.0, 0.6]",
            "box.spawn");
    refuses(valid, "the deadzone covers the whole stick", "\"stick_deadzone\": 0.15",
            "\"stick_deadzone\": 1.0", "input.stick_deadzone");
    refuses(valid, "a key is unknown", "\"stick_deadzone\": 0.15",
            "\"stick_deadzone\": 0.15, \"dead_zone\": 0.2", "dead_zone");
    refuses(valid, "the document is not JSON", "{", "[", "tuning:");

    let missing, missing_err = tuning::read("content/no_such_tuning.json");
    harness::check("a missing file is refused", missing_err.len > 0);
}

// Replaces `from` with `to` in a copy of `valid` and expects the load to fail naming `mentions`.
fn refuses(valid: u8[:], name: const u8[:], from: const u8[:], to: const u8[:], mentions: const u8[:]) {
    harness::check(str(name, ": the mutation applies"), find(valid, from) >= 0);
    var text: u8[>..] = [];
    format_replaced(text, valid, from, to);
    let t, err = tuning::load(text);
    harness::check(str(name, ": refused naming ", mentions), find(err, mentions) >= 0);
}
