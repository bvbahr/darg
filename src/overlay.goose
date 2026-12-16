// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The driving overlay: a panel over the game that shows what the 4x4 is doing and under which tuning:
// its speed, gear and revs, the command it was given, each wheel's contact and travel, and the tuning
// files in force with what the last reload said. It reads the simulation and never changes it.

namespace overlay;

import car;
import command;
import math;
import rig;
import sim;
import std;
import ui;

// Nuklear's own font is drawn sharpest at its native size.
let FONT_HEIGHT: f32 = 13.0;
let ROW_HEIGHT:  f32 = 16.0;
let FILES_ROWS:  f32 = 2.0;
let RELOAD_ROWS: f32 = 4.0;
let WIDTH = 360;
let HEIGHT = 500;
let MARGIN = 10;
let KMH_PER_MS: f32 = 3.6;
let CORNER_NAMES = ["front left", "front right", "rear left", "rear right"];

struct Overlay { ui: ui::Context, shown: bool }

fn create(shown: bool) -> Overlay {
    return Overlay { ui: ui::create(FONT_HEIGHT), shown: shown };
}

fn release(o: Overlay) {
    ui::destroy(o.ui);
}

// Draws the panel over the frame already drawn, if it is shown: the simulation `s` as its last step left
// it, under `cmd`; `files` names the tuning in force and `reload` what the last reload said.
fn draw(o: Overlay, s: sim::Sim&, cmd: command::Command, files: const u8[:], reload: const u8[:]) {
    ui::input_from_gfx(o.ui);
    guard o.shown else {
        ui::render(o.ui);
        return;
    }
    let c = o.ui;
    if ui::begin(c, "darg", ui::rect(MARGIN, MARGIN, WIDTH, HEIGHT), ui::WINDOW_BORDER | ui::WINDOW_TITLE | ui::WINDOW_NO_INPUT) {
        let car = s.car;
        let drive = car.rig.drive;
        let speed = car::speed(car);
        let rpm = car::revs(drive, car::ratio_of(drive, car.gear), car::shaft_speed(car));
        line(c, str("speed ", fixed(speed * KMH_PER_MS, 1), " km/h (", fixed(speed, 2), " m/s)"));
        let gear: u8[>..] = if car.gear == car::REVERSE { "R" } else { str(car.gear + 1) };
        line(c, str("gear ", gear, "   ", fixed(rpm, 0), " rpm"));
        line(c, str("throttle ", fixed(cmd.throttle, 2), "  brake ", fixed(cmd.brake, 2), "  handbrake ", fixed(cmd.handbrake, 2)));
        line(c, str("steer ", fixed(cmd.steer, 2), " (right positive)"));
        line(c, "");
        line(c, "wheel        contact   travel from rest");
        let states = car::read(car, 1.0 / (s.tuning.step_hz * sim::SUB_STEPS));
        for i in rig::CORNERS {
            let rest = car.corners[i].spring.rest_travel;
            // Travel up from the spring-free hub, less the travel at rest: bump positive, droop negative.
            let travel = states[i].travel - rest;
            line(c, str(CORNER_NAMES[i], pad_to(CORNER_NAMES[i], 13), if states[i].grounded { "ground " } else { "air    " },
                        "   ", fixed(travel * 1000.0, 0), " mm"));
        }
        line(c, "");
        let t = s.tuning;
        wrapped(c, str("tuning ", files), FILES_ROWS);
        let tyre: u8[>..] = if t.vehicle.tyre_sides == 0 { "sphere" } else { str(t.vehicle.tyre_sides, "-gon") };
        line(c, str("step ", t.step_hz, " Hz x ", sim::SUB_STEPS, " sub-steps, tyre ", tyre));
        line(c, str("steering ", fixed(t.vehicle.steering.hertz, 1), " Hz, ", fixed(t.vehicle.steering.max_torque, 0), " N m"));
        line(c, str("key steer ", fixed(t.input.steer_seconds, 2), " s to lock, ", fixed(t.input.centre_seconds, 2), " s back"));
        line(c, str("key half lock at ", fixed(t.input.half_lock_speed, 1), " m/s"));
        line(c, str("deadzones: stick ", fixed(t.input.stick_deadzone, 2), ", trigger ", fixed(t.input.trigger_deadzone, 2)));
        line(c, "F1 overlay  F5 reload  R reset  C camera");
        // A refusal names the file and the key, so it may run to several lines.
        wrapped(c, str("reload: ", reload), RELOAD_ROWS);
    }
    ui::end(c);
    ui::render(c);
}

fn line(c: ui::Context, text: const u8[:]) {
    ui::layout_row_dynamic(c, ROW_HEIGHT, 1);
    ui::label(c, text, ui::TEXT_LEFT);
}

// `text` wrapped over up to `rows` lines.
fn wrapped(c: ui::Context, text: const u8[:], rows: f32) {
    ui::layout_row_dynamic(c, ROW_HEIGHT * rows, 1);
    ui::label_wrap(c, text);
}

fn fixed(value: f32, decimals: i64) -> u8[] {
    var out: u8[>..] = [];
    format_flt(out, value, decimals);
    return out;
}

// Spaces that bring `text` out to `width` characters.
fn pad_to(text: const u8[:], width: i64) -> u8[] {
    var out: u8[>..] = [];
    for _ in max(width - text.len, 1) { out.push(' '); }
    return out;
}
