// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// Bad tuning content is refused at load, with a message that names the key. The mutations are made
// to the tests' own fixture; the shipped tuning is only checked to load.

namespace tuning_tests;

import tests.fixtures;
import tests.harness;
import tuning;

fn run() {
    let _, shipped_err = tuning::read(fixtures::SHIPPED_TUNING_PATH);
    harness::check("the shipped tuning loads", shipped_err.len == 0);

    let valid = fixtures::text(fixtures::TUNING_PATH);
    let t, err = tuning::load(valid);
    harness::check("the fixture loads", err.len == 0);
    harness::check("the fixture's step rate is read", t.step_hz == 60);
    harness::check("the fixture's start is read", t.vehicle.start == "start");
    harness::check("the fixture's keyboard steer time is read", t.input.steer_seconds == 0.5);
    harness::check("the fixture's brake scale is read", t.vehicle.brake_scale.front == 1.0 && t.vehicle.brake_scale.rear == 1.0);
    let shipped, _ = tuning::read(fixtures::SHIPPED_TUNING_PATH);
    harness::check("the shipped brake scale is skelly's, 1 and 1", shipped.vehicle.brake_scale.front == 1.0 && shipped.vehicle.brake_scale.rear == 1.0);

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
    refuses(valid, "the front brakes are scaled to nothing", "\"front\": 1.0", "\"front\": 0.0", "vehicle.brake_scale.front");
    refuses(valid, "the rear brakes are scaled below nothing", "\"rear\": 1.0", "\"rear\": -0.5", "vehicle.brake_scale.rear");
    refuses(valid, "the rear brake scale is not a number", "\"rear\": 1.0", "\"rear\": \"all\"", "vehicle.brake_scale.rear");
    refuses(valid, "the rear brake scale is missing", ", \"rear\": 1.0", "", "vehicle.brake_scale.rear is missing");
    refuses(valid, "the brake scale is not an object", "\"brake_scale\": { \"front\": 1.0, \"rear\": 1.0 }", "\"brake_scale\": 1.0",
            "vehicle.brake_scale must be an object");
    refuses(valid, "the brake scale is missing", ",\n    \"brake_scale\": { \"front\": 1.0, \"rear\": 1.0 }", "", "vehicle.brake_scale is missing");
    refuses(valid, "a brake scale key is unknown", "\"rear\": 1.0", "\"rear\": 1.0, \"centre\": 1.0", "vehicle.brake_scale.centre");
    harness::check("the fixture's differential is open", t.vehicle.differential == tuning::Differential.Open);
    harness::check("the shipped differential is open", shipped.vehicle.differential == tuning::Differential.Open);
    refuses(valid, "the differential is not a known one", "\"differential\": \"open\"", "\"differential\": \"limited\"", "vehicle.differential must be \"open\" or \"locked\", got \"limited\"");
    refuses(valid, "the differential is not text", "\"differential\": \"open\"", "\"differential\": 1", "vehicle.differential must be \"open\" or \"locked\"");
    refuses(valid, "the differential is missing", ",\n    \"differential\": \"open\"", "", "vehicle.differential is missing");
    harness::check("the fixture's shifts interrupt the drive", t.vehicle.shift_interruption);
    harness::check("the shipped shifts interrupt the drive", shipped.vehicle.shift_interruption);
    let hunting = shipped.vehicle.anti_hunting;
    harness::check("the shipped anti-hunting is the design's: 1.15, 1 m/s, 0.5 s, 2 s",
                   hunting.wheelspin_ratio == 1.15 && hunting.wheelspin_margin_ms == 1.0 && hunting.post_upshift_hold_s == 0.5
                   && hunting.wheelspin_inhibit_max_s == 2.0);
    refuses(valid, "the shift interruption is a number", "\"shift_interruption\": true", "\"shift_interruption\": 1", "vehicle.shift_interruption must be true or false");
    refuses(valid, "the shift interruption is missing", ",\n    \"shift_interruption\": true", "", "vehicle.shift_interruption is missing");
    refuses(valid, "the wheelspin ratio is under 1", "\"wheelspin_ratio\": 1.15", "\"wheelspin_ratio\": 0.9", "vehicle.anti_hunting.wheelspin_ratio must be at least 1");
    refuses(valid, "the wheelspin margin is negative", "\"wheelspin_margin_ms\": 1.0", "\"wheelspin_margin_ms\": -1.0", "vehicle.anti_hunting.wheelspin_margin_ms must not be negative");
    refuses(valid, "the post-upshift hold is negative", "\"post_upshift_hold_s\": 0.5", "\"post_upshift_hold_s\": -0.5", "vehicle.anti_hunting.post_upshift_hold_s must not be negative");
    refuses(valid, "the wheelspin inhibit bound is negative", "\"wheelspin_inhibit_max_s\": 2.0", "\"wheelspin_inhibit_max_s\": -2.0", "vehicle.anti_hunting.wheelspin_inhibit_max_s must not be negative");
    refuses(valid, "the inhibit bound is not a number", "\"wheelspin_inhibit_max_s\": 2.0", "\"wheelspin_inhibit_max_s\": \"long\"", "vehicle.anti_hunting.wheelspin_inhibit_max_s must be a number");
    refuses(valid, "an anti-hunting key is unknown", "\"wheelspin_ratio\": 1.15", "\"wheelspin_ratio\": 1.15, \"gain\": 1.0", "vehicle.anti_hunting.gain");
    refuses(valid, "the anti-hunting is missing", ",\n    \"anti_hunting\": {\n      \"wheelspin_ratio\": 1.15,\n      \"wheelspin_margin_ms\": 1.0,\n      \"post_upshift_hold_s\": 0.5,\n      \"wheelspin_inhibit_max_s\": 2.0\n    }", "", "vehicle.anti_hunting is missing");
    refuses(valid, "the deadzone covers the whole stick", "\"stick_deadzone\": 0.15",
            "\"stick_deadzone\": 1.0", "input.stick_deadzone");
    refuses(valid, "the trigger deadzone is negative", "\"trigger_deadzone\": 0.05",
            "\"trigger_deadzone\": -0.05", "input.trigger_deadzone");
    refuses(valid, "the keyboard steers in no time", "\"steer_seconds\": 0.5", "\"steer_seconds\": 0.0",
            "input.steer_seconds");
    harness::check("the fixture's steering aid is off, its window 3 degrees and its speed 3 m/s",
                   t.input.steering_aid == tuning::SteeringAid.Off && t.input.aid_window == 3.0 && t.input.aid_speed == 3.0);
    harness::check("the shipped steering aid is off until the decided default is shipped, its window 3 degrees and its speed 3 m/s",
                   shipped.input.steering_aid == tuning::SteeringAid.Off && shipped.input.aid_window == 3.0 && shipped.input.aid_speed == 3.0);
    refuses(valid, "the steering aid is not a known one", "\"steering_aid\": \"off\"", "\"steering_aid\": \"stick\"",
            "input.steering_aid must be \"off\", \"keys\" or \"both\", got \"stick\"");
    refuses(valid, "the steering aid is not text", "\"steering_aid\": \"off\"", "\"steering_aid\": true", "input.steering_aid must be \"off\", \"keys\" or \"both\"");
    refuses(valid, "the steering aid is missing", ",\n    \"steering_aid\": \"off\"", "", "input.steering_aid is missing");
    refuses(valid, "the aid window is nothing", "\"aid_window\": 3.0", "\"aid_window\": 0.0", "input.aid_window must be between 0.0 and 90.0");
    refuses(valid, "the aid window is a quarter turn", "\"aid_window\": 3.0", "\"aid_window\": 90.0", "input.aid_window must be between 0.0 and 90.0");
    refuses(valid, "the aid window is negative", "\"aid_window\": 3.0", "\"aid_window\": -3.0", "input.aid_window must be between 0.0 and 90.0");
    refuses(valid, "the aid window is not a number", "\"aid_window\": 3.0", "\"aid_window\": \"wide\"", "input.aid_window must be a number");
    refuses(valid, "the aid window is missing", ",\n    \"aid_window\": 3.0", "", "input.aid_window is missing");
    refuses(valid, "the aid speed is negative", "\"aid_speed\": 3.0", "\"aid_speed\": -1.0", "input.aid_speed must not be negative");
    refuses(valid, "the aid speed is not a number", "\"aid_speed\": 3.0", "\"aid_speed\": null", "input.aid_speed must be a number");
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

    overrides(valid);
}

// A partial override changes what it names and nothing else, and is refused naming what it gets wrong.
fn overrides(valid: u8[:]) {
    let base, _ = tuning::load(valid);
    let t, err = tuning::load_overridden(valid, "{\"step_hz\": 240, \"vehicle\": {\"steering\": {\"hertz\": 4.0}}, \"gravity\": [0, -5, 0]}");
    harness::check(str("tuning override: a partial override loads: ", err), err.len == 0);
    harness::check("tuning override: what it names changes", t.step_hz == 240 && t.vehicle.steering.hertz == 4.0 && t.gravity.y == -5.0);
    harness::check("tuning override: the rest of its objects stays",
                   t.vehicle.steering.max_torque == base.vehicle.steering.max_torque && t.vehicle.start == base.vehicle.start
                   && t.input.steer_seconds == base.input.steer_seconds);
    let braked, braked_err = tuning::load_overridden(valid, "{\"vehicle\": {\"brake_scale\": {\"rear\": 0.7}}}");
    harness::check(str("tuning override: a brake scale override loads: ", braked_err), braked_err.len == 0);
    harness::check("tuning override: the rear scale alone changes, the front stays",
                   braked.vehicle.brake_scale.rear == 0.7 && braked.vehicle.brake_scale.front == base.vehicle.brake_scale.front);
    let locked, locked_err = tuning::load_overridden(valid, "{\"vehicle\": {\"differential\": \"locked\"}}");
    harness::check(str("tuning override: a differential override loads: ", locked_err), locked_err.len == 0);
    harness::check("tuning override: the differential alone changes",
                   locked.vehicle.differential == tuning::Differential.Locked && locked.vehicle.brake_scale.front == base.vehicle.brake_scale.front
                   && locked.vehicle.reverse_below == base.vehicle.reverse_below);
    let plain, plain_err = tuning::load_overridden(valid, "{\"vehicle\": {\"shift_interruption\": false, \"anti_hunting\": {\"post_upshift_hold_s\": 0.0}}}");
    harness::check(str("tuning override: the shift and anti-hunting overrides load: ", plain_err), plain_err.len == 0);
    harness::check("tuning override: the shift interruption and the one anti-hunting key change, the other three stay",
                   !plain.vehicle.shift_interruption && plain.vehicle.anti_hunting.post_upshift_hold_s == 0.0
                   && plain.vehicle.anti_hunting.wheelspin_ratio == base.vehicle.anti_hunting.wheelspin_ratio
                   && plain.vehicle.anti_hunting.wheelspin_margin_ms == base.vehicle.anti_hunting.wheelspin_margin_ms
                   && plain.vehicle.anti_hunting.wheelspin_inhibit_max_s == base.vehicle.anti_hunting.wheelspin_inhibit_max_s);
    overrides_each_anti_hunting_key_alone(valid, base);
    let still, still_err = tuning::load_overridden(valid, "{\"vehicle\": {\"shift_interruption\": false}}");
    harness::check(str("tuning override: the shift interruption alone loads: ", still_err), still_err.len == 0);
    harness::check("tuning override: the shift interruption alone changes, the anti-hunting and the differential stay",
                   !still.vehicle.shift_interruption && same_hunting(still.vehicle.anti_hunting, base.vehicle.anti_hunting)
                   && still.vehicle.differential == base.vehicle.differential);
    refuses_override(valid, "a negative wheelspin inhibit bound", "{\"vehicle\": {\"anti_hunting\": {\"wheelspin_inhibit_max_s\": -1.0}}}", "vehicle.anti_hunting.wheelspin_inhibit_max_s must not be negative");
    refuses_override(valid, "an unknown anti-hunting key", "{\"vehicle\": {\"anti_hunting\": {\"gain\": 1.0}}}", "vehicle.anti_hunting.gain is not a known key");
    refuses_override(valid, "a wheelspin ratio under 1", "{\"vehicle\": {\"anti_hunting\": {\"wheelspin_ratio\": 0.5}}}", "vehicle.anti_hunting.wheelspin_ratio must be at least 1");
    refuses_override(valid, "a shift interruption of a word", "{\"vehicle\": {\"shift_interruption\": \"yes\"}}", "vehicle.shift_interruption must be true or false");
    overrides_the_steering_aid(valid, base);
    let _, empty_err = tuning::load_overridden(valid, "{}");
    harness::check("tuning override: an empty override loads", empty_err.len == 0);

    refuses_override(valid, "an unknown key", "{\"vehicle\": {\"steering\": {\"hertzz\": 4.0}}}", "vehicle.steering.hertzz is not a known key");
    refuses_override(valid, "a brake scale of nothing", "{\"vehicle\": {\"brake_scale\": {\"rear\": 0}}}", "vehicle.brake_scale.rear must be greater than 0");
    refuses_override(valid, "an unknown brake scale key", "{\"vehicle\": {\"brake_scale\": {\"middle\": 1.0}}}", "vehicle.brake_scale.middle is not a known key");
    refuses_override(valid, "a differential that is not known", "{\"vehicle\": {\"differential\": \"viscous\"}}", "vehicle.differential must be \"open\" or \"locked\", got \"viscous\"");
    refuses_override(valid, "an unknown top-level key", "{\"step\": 240}", "step is not a known key");
    refuses_override(valid, "a key given twice", "{\"step_hz\": 240, \"step_hz\": 120}", "step_hz is given 2 times");
    refuses_override(valid, "a nested key given twice", "{\"vehicle\": {\"steering\": {\"hertz\": 4.0, \"hertz\": 5.0}}}",
                     "vehicle.steering.hertz is given 2 times");
    refuses_override(valid, "a key given twice inside an array", "{\"vehicle\": {\"probe\": [{\"a\": 1, \"a\": 2}]}}",
                     "vehicle.probe[0].a is given 2 times");
    refuses_override(valid, "an object replaced by a number", "{\"vehicle\": 3}", "vehicle must be an object");
    refuses_override(valid, "a bad value", "{\"vehicle\": {\"hold\": {\"hertz\": -1}}}", "vehicle.hold.hertz must be greater than 0");
    refuses_override(valid, "a wrong type", "{\"input\": {\"steer_seconds\": \"fast\"}}", "input.steer_seconds must be a number");
    refuses_override(valid, "not an object", "[1]", "tuning override: must be an object");
    refuses_override(valid, "not JSON", "{", "tuning override: json:");
    let _, missing_err = tuning::read_overridden(fixtures::TUNING_PATH, "src/tests/fixtures/no_such_override.json");
    harness::check("tuning override: a missing override is refused naming it", missing_err == "tuning: cannot read src/tests/fixtures/no_such_override.json");
}

// Each steering aid key, named alone in an override, takes its value and leaves the other two and the rest of the
// input as they were; a setting is refused naming what it gets wrong.
fn overrides_the_steering_aid(valid: u8[:], base: tuning::Tuning) {
    for setting in [tuning::SteeringAid.Keys, tuning::SteeringAid.Both] {
        let name: u8[>..] = if setting == tuning::SteeringAid.Keys { "keys" } else { "both" };
        let t, err = tuning::load_overridden(valid, str("{\"input\": {\"steering_aid\": \"", name, "\"}}"));
        harness::check(str("tuning override: the steering aid \"", name, "\" alone loads: ", err), err.len == 0);
        harness::check(str("tuning override: the steering aid \"", name, "\" alone changes, the window, the speed and the key feel stay"),
                       t.input.steering_aid == setting && t.input.aid_window == base.input.aid_window && t.input.aid_speed == base.input.aid_speed
                       && t.input.steer_seconds == base.input.steer_seconds && t.input.half_lock_speed == base.input.half_lock_speed);
    }
    let wide, wide_err = tuning::load_overridden(valid, "{\"input\": {\"aid_window\": 5.5}}");
    harness::check(str("tuning override: the aid window alone loads: ", wide_err), wide_err.len == 0);
    harness::check("tuning override: the aid window alone changes, the setting and the speed stay",
                   wide.input.aid_window == 5.5 && wide.input.steering_aid == base.input.steering_aid && wide.input.aid_speed == base.input.aid_speed);
    let slow, slow_err = tuning::load_overridden(valid, "{\"input\": {\"aid_speed\": 0}}");
    harness::check(str("tuning override: the aid speed alone loads, at 0: ", slow_err), slow_err.len == 0);
    harness::check("tuning override: the aid speed alone changes, the setting and the window stay",
                   slow.input.aid_speed == 0.0 && slow.input.steering_aid == base.input.steering_aid && slow.input.aid_window == base.input.aid_window);
    // A reload reads the files afresh: an override taken for one reload is gone the next, back to the file's own value,
    // and a later override changes its own key and not the earlier one's.
    let first, first_err = tuning::load_overridden(valid, "{\"input\": {\"aid_window\": 7.0, \"aid_speed\": 9.0, \"steering_aid\": \"both\"}}");
    let second, second_err = tuning::load_overridden(valid, "{\"input\": {\"aid_window\": 4.0}}");
    let again, again_err = tuning::load_overridden(valid, "{}");
    harness::check(str("tuning reload: the three loads succeed: ", first_err, second_err, again_err), first_err.len == 0 && second_err.len == 0 && again_err.len == 0);
    harness::check("tuning reload: the first override took all three keys",
                   first.input.aid_window == 7.0 && first.input.aid_speed == 9.0 && first.input.steering_aid == tuning::SteeringAid.Both);
    harness::check("tuning reload: the second changes the window and not the keys the first set",
                   second.input.aid_window == 4.0 && second.input.aid_speed == base.input.aid_speed && second.input.steering_aid == base.input.steering_aid);
    harness::check("tuning reload: with no override the file's window, speed and setting are back",
                   again.input.aid_window == base.input.aid_window && again.input.aid_speed == base.input.aid_speed
                   && again.input.steering_aid == base.input.steering_aid);
    refuses_override(valid, "a steering aid that is not known", "{\"input\": {\"steering_aid\": \"sticks\"}}", "input.steering_aid must be \"off\", \"keys\" or \"both\", got \"sticks\"");
    refuses_override(valid, "an aid window of nothing", "{\"input\": {\"aid_window\": 0}}", "input.aid_window must be between 0.0 and 90.0");
    refuses_override(valid, "an aid window past a quarter turn", "{\"input\": {\"aid_window\": 91}}", "input.aid_window must be between 0.0 and 90.0");
    refuses_override(valid, "a negative aid speed", "{\"input\": {\"aid_speed\": -2}}", "input.aid_speed must not be negative");
}

let HUNTING_KEYS = ["wheelspin_ratio", "wheelspin_margin_ms", "post_upshift_hold_s", "wheelspin_inhibit_max_s"];

fn hunting_keys(h: tuning::AntiHunting) -> f32[4] {
    return [h.wheelspin_ratio, h.wheelspin_margin_ms, h.post_upshift_hold_s, h.wheelspin_inhibit_max_s];
}

fn same_hunting(a: tuning::AntiHunting, b: tuning::AntiHunting) -> bool {
    let x = hunting_keys(a);
    let y = hunting_keys(b);
    for k in x.len { guard x[k] == y[k] else { return false; } }
    return true;
}

// Each anti-hunting key, named alone in an override, takes its value and leaves the other three and the shift
// interruption as they were.
fn overrides_each_anti_hunting_key_alone(valid: u8[:], base: tuning::Tuning) {
    let before = hunting_keys(base.vehicle.anti_hunting);
    for k in HUNTING_KEYS.len {
        let t, err = tuning::load_overridden(valid, str("{\"vehicle\": {\"anti_hunting\": {\"", HUNTING_KEYS[k], "\": 3.0}}}"));
        harness::check(str("tuning override: ", HUNTING_KEYS[k], " alone loads: ", err), err.len == 0);
        let after = hunting_keys(t.vehicle.anti_hunting);
        var others = t.vehicle.shift_interruption == base.vehicle.shift_interruption;
        for j in HUNTING_KEYS.len { if j != k { others = others && after[j] == before[j]; } }
        harness::check(str("tuning override: ", HUNTING_KEYS[k], " alone changes, the other three keys and the interruption stay"), after[k] == 3.0 && others);
    }
}

fn refuses_override(valid: u8[:], name: const u8[:], over: const u8[:], mentions: const u8[:]) {
    let _, err = tuning::load_overridden(valid, over);
    harness::check(str("tuning override: ", name, " is refused naming ", mentions, " (", err, ")"), find(err, mentions) >= 0);
}

fn refuses(valid: u8[:], name: const u8[:], from: const u8[:], to: const u8[:], mentions: const u8[:]) {
    harness::refuses(valid, str("tuning: ", name), from, to, mentions, tuning::load);
}
