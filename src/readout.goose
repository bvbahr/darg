// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// What the driving overlay says of the car in words: the lines that read the simulation, kept apart from the
// panel that draws them so that a headless test can read them.

namespace readout;

import car;
import gearbox;
import math;
import sim;

let KMH_PER_MS: f32 = 3.6;

// `value` to `decimals` places.
fn fixed(value: f32, decimals: i64) -> u8[] {
    var out: u8[>..] = [];
    format_flt(out, value, decimals);
    return out;
}

fn speed_line(s: sim::Sim&) -> u8[] {
    let speed = car::speed(s.car);
    return str("speed ", fixed(speed * KMH_PER_MS, 1), " km/h (", fixed(speed, 2), " m/s)");
}

// The fixed-step forward acceleration, smoothed (`sim::acceleration`), in m/s² and in g.
fn accel_line(s: sim::Sim&) -> u8[] {
    let accel = sim::acceleration(s);
    return str("accel ", fixed(accel, 2), " m/s2 (", fixed(accel / length(s.tuning.gravity), 2), " g)");
}

// The gear held, the revs the gearbox has the engine at (free ones while the clutch is open), and the shift's time left.
fn gear_line(car: car::Car) -> u8[] {
    let gear:     u8[>..] = if car::gear(car) == gearbox::REVERSE { "R" } else { str(car::gear(car) + 1) };
    let shifting: u8[>..] = if car::shift_left(car) > 0.0 { str("   shifting ", fixed(car::shift_left(car) * 1000.0, 0), " ms") } else { "" };
    return str("gear ", gear, "   ", fixed(car.box.revs, 0), " rpm", shifting);
}
