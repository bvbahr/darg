// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// Bad tuning content is refused at load, with a message that names the key. The mutations are made
// to the tests' own fixture; the shipped tuning is only checked to load.

namespace tuning_tests;

import tests.fixtures;
import tests.harness;
import tuning;

let SHIPPED_PATH = "content/tuning.json";

fn run() {
    let _, shipped_err = tuning::read(SHIPPED_PATH);
    harness::check("the shipped tuning loads", shipped_err.len == 0);

    let valid = fixtures::text(fixtures::TUNING_PATH);
    let t, err = tuning::load(valid);
    harness::check("the fixture loads", err.len == 0);
    harness::check("the fixture's step rate is read", t.step_hz == 60);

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
    refuses(valid, "a top-level key is given twice", "\"step_hz\": 60,", "\"step_hz\": 60, \"step_hz\": 30,",
            "step_hz is given 2 times");
    refuses(valid, "a nested key is given twice, the second bad", "\"density\": 200.0",
            "\"density\": 200.0, \"density\": -1.0", "box.density is given 2 times");
    refuses(valid, "a number is beyond f32", "\"density\": 200.0", "\"density\": 1e100", "box.density is out of range");
    refuses(valid, "a vector's number is beyond f32", "\"spawn\": [0.0, 0.6, 0.0]", "\"spawn\": [0.0, -1e100, 0.0]",
            "box.spawn is out of range");
    refuses(valid, "the document is not JSON", "{", "[", "tuning:");

    let _, missing_err = tuning::read("src/tests/fixtures/no_such_tuning.json");
    harness::check("a missing file is refused", missing_err.len > 0);
}

fn refuses(valid: u8[:], name: const u8[:], from: const u8[:], to: const u8[:], mentions: const u8[:]) {
    harness::refuses(valid, str("tuning: ", name), from, to, mentions, tuning::load);
}
