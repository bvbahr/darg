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
    harness::check("the fixture's start is read", t.vehicle.start == "start");
    harness::check("the fixture's keyboard steer time is read", t.input.steer_seconds == 0.5);

    refuses(valid, "step_hz is zero", "\"step_hz\": 60", "\"step_hz\": 0", "step_hz");
    refuses(valid, "step_hz is not a whole number", "\"step_hz\": 60", "\"step_hz\": 60.5", "step_hz");
    refuses(valid, "step_hz is missing", "  \"step_hz\": 60,\n", "", "step_hz is missing");
    refuses(valid, "the blueprint is empty", "\"blueprint\": \"classic_4x4\"", "\"blueprint\": \"\"", "vehicle.blueprint");
    refuses(valid, "the start is a number", "\"start\": \"start\"", "\"start\": 3", "vehicle.start");
    refuses(valid, "the chassis friction is negative", "\"chassis_friction\": 0.5", "\"chassis_friction\": -0.5",
            "vehicle.chassis_friction");
    refuses(valid, "a tyre has two sides", "\"tyre_sides\": 0", "\"tyre_sides\": 2", "vehicle.tyre_sides");
    refuses(valid, "the steering motor has no torque", "\"max_torque\": 1500.0", "\"max_torque\": 0.0",
            "vehicle.steering.max_torque");
    refuses(valid, "the hold is undamped", "\"damping_ratio\": 2.0", "\"damping_ratio\": 0.0",
            "vehicle.hold.damping_ratio");
    refuses(valid, "the brake never reverses", "\"reverse_below\": 1.0", "\"reverse_below\": 0.0",
            "vehicle.reverse_below");
    refuses(valid, "the deadzone covers the whole stick", "\"stick_deadzone\": 0.15",
            "\"stick_deadzone\": 1.0", "input.stick_deadzone");
    refuses(valid, "the trigger deadzone is negative", "\"trigger_deadzone\": 0.05",
            "\"trigger_deadzone\": -0.05", "input.trigger_deadzone");
    refuses(valid, "the keyboard steers in no time", "\"steer_seconds\": 0.5", "\"steer_seconds\": 0.0",
            "input.steer_seconds");
    refuses(valid, "an input key is unknown", "\"stick_deadzone\": 0.15",
            "\"stick_deadzone\": 0.15, \"dead_zone\": 0.2", "dead_zone");
    refuses(valid, "a vehicle key is unknown", "\"reverse_below\": 1.0", "\"reverse_below\": 1.0, \"mass\": 900.0",
            "vehicle.mass");
    refuses(valid, "a top-level key is given twice", "\"step_hz\": 60,", "\"step_hz\": 60, \"step_hz\": 30,",
            "step_hz is given 2 times");
    refuses(valid, "a nested key is given twice, the second bad", "\"reverse_below\": 1.0",
            "\"reverse_below\": 1.0, \"reverse_below\": -1.0", "vehicle.reverse_below is given 2 times");
    refuses(valid, "a number is beyond f32", "\"max_torque\": 1500.0", "\"max_torque\": 1e100",
            "vehicle.steering.max_torque is out of range");
    refuses(valid, "a vector's number is beyond f32", "\"gravity\": [0.0, -9.81, 0.0]", "\"gravity\": [0.0, -1e100, 0.0]",
            "gravity is out of range");
    refuses(valid, "the document is not JSON", "{", "[", "tuning:");

    let _, missing_err = tuning::read("src/tests/fixtures/no_such_tuning.json");
    harness::check("a missing file is refused", missing_err.len > 0);
}

fn refuses(valid: u8[:], name: const u8[:], from: const u8[:], to: const u8[:], mentions: const u8[:]) {
    harness::refuses(valid, str("tuning: ", name), from, to, mentions, tuning::load);
}
