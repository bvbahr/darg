// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The designer-facing numbers of the simulation (content/tuning.json), checked as content.goose
// checks every document. What skelly says of the vehicle is read from skelly (vehicle.goose,
// vehicle_tuning.goose); these are darg's own: how its joints hold, how its input feels, and where it
// starts.

namespace tuning;

import content;
import exception;
import json;
import os;
import wheel;

type Name = u8[..64];

// The steering joint's spring: how quickly and how hard it turns a wheel to the angle asked.
struct Steering { hertz: f32, damping_ratio: f32, max_torque: f32 }

// What each axle's pedal brake torque is multiplied by, over the vehicle's own: the balance a designer tunes
// without editing the vehicle content. 1 and 1 is skelly's (parity); the handbrake is not scaled.
struct BrakeScale { front: f32, rear: f32 }

// How each driven axle's wheels turn against one another: free, as an open differential lets them (the
// axle's torque shared equally, whatever the grip), or held to one speed by a locked differential.
enum Differential { Open, Locked }

// What keeps an automatic gearbox from hunting where the wheels have lost their grip. A downshift the gear
// rule asks for while the driven wheels' tread runs faster than `wheelspin_ratio` times the road's plus
// `wheelspin_margin_ms` is held off, for at most `wheelspin_inhibit_max_s` of it in a row (0 holds none off);
// and no downshift under throttle follows an upshift for `post_upshift_hold_s` of engaged drive.
struct AntiHunting { wheelspin_ratio: f32, wheelspin_margin_ms: f32, post_upshift_hold_s: f32, wheelspin_inhibit_max_s: f32 }

// What the steering aid (bindings.goose) steers for: nothing, the keys' steer alone (the stick stays the driver's
// own), or the keys' and the stick's together.
enum SteeringAid { Off, Keys, Both }

struct Vehicle {
    blueprint:        Name,  // a blueprint of skelly's registry
    start:            Name,  // a start of the course
    chassis_friction: f32,
    tyre_sides:       i64,   // 0 for a sphere, else the sides of a cylinder hull (wheel::Tyre)
    steering:         Steering,
    hold:             wheel::Hold,
    reverse_below:    f32,   // m/s: below this speed over the ground the brake pedal starts to drive backwards
    brake_scale:      BrakeScale,
    differential:     Differential,
    // Whether a shift of the automatic box opens the clutch for the vehicle's shift time, as a manual box's
    // does, or is instant, as skelly's automatic box is.
    shift_interruption: bool,
    anti_hunting:       AntiHunting,
}

// How the devices become commands (bindings.goose). A keyboard key is all or nothing, so its steer
// rises and returns at a rate, and less of the lock is reached the faster the car goes.
struct Input {
    stick_deadzone:   f32,
    trigger_deadzone: f32,
    steer_seconds:    f32,    // a held key turns from centre to full lock in this time
    centre_seconds:   f32,    // a released key returns from full lock to centre in this time
    half_lock_speed:  f32,    // m/s at which a held key reaches half the lock
    steering_aid:     SteeringAid,
    aid_window:       f32,    // degrees either side of the front axle's course that the aid lets the wheels be steered to
    aid_speed:        f32,    // m/s of forward speed above which the aid is live
}

struct Tuning { step_hz: i64, gravity: float3, vehicle: Vehicle, input: Input }

// The fastest fixed step the simulation accepts: past it a frame could not hold a single step.
let MAX_STEP_HZ = 1000;

let KEYS = ["step_hz", "gravity", "vehicle", "input"];
let VEHICLE_KEYS = ["blueprint", "start", "chassis_friction", "tyre_sides", "steering", "hold", "reverse_below", "brake_scale", "differential",
                    "shift_interruption", "anti_hunting"];
let BRAKE_SCALE_KEYS = ["front", "rear"];
let STEERING_KEYS = ["hertz", "damping_ratio", "max_torque"];
let ANTI_HUNTING_KEYS = ["wheelspin_ratio", "wheelspin_margin_ms", "post_upshift_hold_s", "wheelspin_inhibit_max_s"];
let HOLD_KEYS = ["hertz", "damping_ratio"];
let INPUT_KEYS = ["stick_deadzone", "trigger_deadzone", "steer_seconds", "centre_seconds", "half_lock_speed",
                   "steering_aid", "aid_window", "aid_speed"];

// The widest window the aid takes: past it the wheels could be steered across the whole of the road ahead.
let MAX_AID_WINDOW_DEGREES: f32 = 90.0;

// Reads and validates the file at `path`. The error is empty on success.
fn read(path: const u8[:]) -> Tuning, u8[] {
    return content::read<Tuning>("tuning", path, parse);
}

// Reads the file at `path` with the partial tuning at `override_path` laid over it (content::overridden),
// and validates the result. No override is read where `override_path` is empty. The error is empty on
// success.
fn read_overridden(path: const u8[:], override_path: const u8[:]) -> Tuning, u8[] {
    guard override_path.len > 0 else { return read(path); }
    var base: u8[>..] = [];
    guard read_file(path, base) else { return default<Tuning>(), str("tuning: cannot read ", path); }
    var over: u8[>..] = [];
    guard read_file(override_path, over) else { return default<Tuning>(), str("tuning: cannot read ", override_path); }
    return load_overridden(base, over);
}

// Validates `text` as a tuning document. The error is empty on success.
fn load(text: u8[:]) -> Tuning, u8[] {
    return content::load<Tuning>("tuning", text, parse);
}

// Validates `base` with the partial tuning `over` laid over it. The error is empty on success.
fn load_overridden(base: u8[:], over: u8[:]) -> Tuning, u8[] {
    let merged, err = content::overridden("tuning", base, over);
    guard err.len == 0 else { return default<Tuning>(), err; }
    return load(merged);
}

fn parse(root: json::Node&) -> Tuning {
    content::only_keys(root, "", KEYS);
    let step_hz = content::integer(root, "", "step_hz");
    if step_hz < 1 || step_hz > MAX_STEP_HZ {
        exception::throw(str("step_hz must be from 1 to ", MAX_STEP_HZ, ", got ", step_hz));
    }
    return Tuning {
        step_hz: step_hz,
        gravity: content::vector(root, "", "gravity"),
        vehicle: parse_vehicle(content::object(root, "", "vehicle"), "vehicle."),
        input:   parse_input(content::object(root, "", "input"), "input."),
    };
}

fn parse_vehicle(v: json::Node&, scope: const u8[:]) -> Vehicle {
    content::only_keys(v, scope, VEHICLE_KEYS);
    let sides = content::integer(v, scope, "tyre_sides");
    guard sides == 0 || (sides >= 3 && sides <= wheel::MAX_SIDES) else {
        exception::throw(str(scope, "tyre_sides must be 0 for a sphere or from 3 to ", wheel::MAX_SIDES, ", got ", sides));
    }
    let steering .= content::object(v, scope, "steering");
    let steering_scope = str(scope, "steering.");
    content::only_keys(steering, steering_scope, STEERING_KEYS);
    let hold .= content::object(v, scope, "hold");
    let hold_scope = str(scope, "hold.");
    content::only_keys(hold, hold_scope, HOLD_KEYS);
    let brake_scale .= content::object(v, scope, "brake_scale");
    let brake_scale_scope = str(scope, "brake_scale.");
    content::only_keys(brake_scale, brake_scale_scope, BRAKE_SCALE_KEYS);
    let anti_hunting .= content::object(v, scope, "anti_hunting");
    let anti_hunting_scope = str(scope, "anti_hunting.");
    content::only_keys(anti_hunting, anti_hunting_scope, ANTI_HUNTING_KEYS);
    return Vehicle {
        blueprint:        name(v, scope, "blueprint"),
        start:            name(v, scope, "start"),
        chassis_friction: content::non_negative(v, scope, "chassis_friction"),
        tyre_sides:       sides,
        steering: Steering {
            hertz:         content::positive(steering, steering_scope, "hertz"),
            damping_ratio: content::positive(steering, steering_scope, "damping_ratio"),
            max_torque:    content::positive(steering, steering_scope, "max_torque"),
        },
        hold: wheel::Hold {
            hertz:         content::positive(hold, hold_scope, "hertz"),
            damping_ratio: content::positive(hold, hold_scope, "damping_ratio"),
        },
        reverse_below: content::positive(v, scope, "reverse_below"),
        brake_scale: BrakeScale {
            front: content::positive(brake_scale, brake_scale_scope, "front"),
            rear:  content::positive(brake_scale, brake_scale_scope, "rear"),
        },
        differential:       differential(v, scope),
        shift_interruption: flag(v, scope, "shift_interruption"),
        anti_hunting: AntiHunting {
            wheelspin_ratio:         at_least(anti_hunting, anti_hunting_scope, "wheelspin_ratio", 1.0),
            wheelspin_margin_ms:     content::non_negative(anti_hunting, anti_hunting_scope, "wheelspin_margin_ms"),
            post_upshift_hold_s:     content::non_negative(anti_hunting, anti_hunting_scope, "post_upshift_hold_s"),
            wheelspin_inhibit_max_s: content::non_negative(anti_hunting, anti_hunting_scope, "wheelspin_inhibit_max_s"),
        },
    };
}

// A number of at least `low`.
fn at_least(parent: json::Node&, scope: const u8[:], key: const u8[:], low: f32) -> f32 {
    let value = content::number(parent, scope, key);
    guard value >= low else { exception::throw(str(scope, key, " must be at least ", low, ", got ", value)); }
    return value;
}

// The axle differential `vehicle.differential` names, "open" or "locked".
fn differential(v: json::Node&, scope: const u8[:]) -> Differential {
    let text, ok = json::as_string(content::member(v, scope, "differential"));
    guard ok else { exception::throw(str(scope, "differential must be \"open\" or \"locked\"")); }
    if text == "open" { return Differential.Open; }
    if text == "locked" { return Differential.Locked; }
    exception::throw(str(scope, "differential must be \"open\" or \"locked\", got \"", text, "\""));
}

fn parse_input(i: json::Node&, scope: const u8[:]) -> Input {
    content::only_keys(i, scope, INPUT_KEYS);
    return Input {
        stick_deadzone:   content::fraction(i, scope, "stick_deadzone"),
        trigger_deadzone: content::fraction(i, scope, "trigger_deadzone"),
        steer_seconds:    content::positive(i, scope, "steer_seconds"),
        centre_seconds:   content::positive(i, scope, "centre_seconds"),
        half_lock_speed:  content::positive(i, scope, "half_lock_speed"),
        steering_aid:     steering_aid(i, scope),
        aid_window:       content::between(i, scope, "aid_window", 0.0, MAX_AID_WINDOW_DEGREES),
        aid_speed:        content::non_negative(i, scope, "aid_speed"),
    };
}

// The steering aid `input.steering_aid` names, "off", "keys" or "both".
fn steering_aid(i: json::Node&, scope: const u8[:]) -> SteeringAid {
    let text, ok = json::as_string(content::member(i, scope, "steering_aid"));
    guard ok else { exception::throw(str(scope, "steering_aid must be \"off\", \"keys\" or \"both\"")); }
    if text == "off" { return SteeringAid.Off; }
    if text == "keys" { return SteeringAid.Keys; }
    if text == "both" { return SteeringAid.Both; }
    exception::throw(str(scope, "steering_aid must be \"off\", \"keys\" or \"both\", got \"", text, "\""));
}

// A true or false.
fn flag(parent: json::Node&, scope: const u8[:], key: const u8[:]) -> bool {
    let value, ok = json::as_bool(content::member(parent, scope, key));
    guard ok else { exception::throw(str(scope, key, " must be true or false")); }
    return value;
}

// A text of 1 to 64 characters.
fn name(parent: json::Node&, scope: const u8[:], key: const u8[:]) -> Name {
    let text, ok = json::as_string(content::member(parent, scope, key));
    guard ok && text.len > 0 && text.len <= 64 else { exception::throw(str(scope, key, " must be a text of 1 to 64 characters")); }
    var kept: Name = "";
    kept.append(text);
    return kept;
}
