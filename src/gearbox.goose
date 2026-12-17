// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The automatic gearbox as a state of its own in the car: the gear held, whether a shift has the clutch open
// and for how long, and an inhibit that holds the gear whatever the rule asks. The rule is skelly's automatic
// box (vehicleDriveline.ts:668-697), with two additions of darg's: a downshift to a gear whose redline is
// under the road speed is refused, and a downshift under throttle is held off by the anti-hunting guards
// (tuning::AntiHunting) where an open-clutch shift would otherwise send the box up and down on slipping
// tyres. A car reads the state and sets the inhibit (car::gear, car::shift_left, car::inhibited,
// car::set_inhibit); nothing here reads a device or a clock.

namespace gearbox;

import engine;
import math;
import rig;
import tuning;

// The gear the drive is in: an index into the rig's forward ratios, or REVERSE.
let REVERSE = -1;

struct Gearbox {
    gear: i64,
    // The seconds the clutch stays open for a shift in progress, 0 with it closed.
    shift_left: f32,
    // While set the gear, a shift in progress, the timers and the direction are held as they were and no shift
    // starts, the over-rev guard's included (`advance`).
    inhibit: bool,
    // The seconds of engaged drive left before a downshift under throttle may follow an upshift.
    downshift_hold: f32,
    // The seconds in a row the wheelspin guard has held a downshift off.
    wheelspin_veto: f32,
    // The engine's revs as the step's drive found them, for the display.
    revs: f32,
}

// A box in 1st with the clutch closed, the engine idling and the inhibit clear: as a reset leaves it.
fn start(d: rig::Drive) -> Gearbox {
    return Gearbox { gear: 0, shift_left: 0.0, inhibit: false, downshift_hold: 0.0, wheelspin_veto: 0.0, revs: d.idle };
}

// What the rule reads of the road and the wheels at a step.
struct Road {
    output:  f32,  // the gearbox output's speed as the wheels on the ground turn it, rad/s
    shaft:   f32,  // the same as every driven wheel turns it, rad/s
    planar:  f32,  // the car's speed over the ground, m/s
    rolling: f32,  // the output's speed at which the driven wheels roll at 1 m/s, rad/s
    tread:   f32,  // the driven wheels' tread speed, their mean, along the road, m/s
    free:    f32,  // the inertia the free driven wheels give the output, kg m²
}

fn ratio_of(d: rig::Drive, gear: i64) -> f32 {
    return if gear == REVERSE { d.reverse } else { d.ratios[gear] };
}

// Whether the clutch is open: a shift is in progress.
fn open(box: Gearbox) -> bool {
    return box.shift_left > 0.0;
}

// The throttle the drive can act on: `throttle` where it points the way the held gear drives (negative for
// reverse), none where it points the other. A box that is free selects the gear for the sign (`advance`), so it
// gives `throttle` back; an inhibited one cannot, and a throttle against its frozen gear must not drive the
// wheels backwards through it.
fn directed(box: Gearbox, throttle: f32) -> f32 {
    return if (box.gear == REVERSE) == (throttle <= 0.0) { throttle } else { 0.0 };
}

// Takes the box through one step of `dt` seconds under `throttle` (negative for reverse): `advance_toward` with
// the reverse the throttle's sign asks for.
fn advance(box: Gearbox&, d: rig::Drive, hunting: tuning::AntiHunting, throttle: f32, road: Road, dt: f32) {
    advance_toward(box, d, hunting, throttle < 0.0, throttle, road, dt);
}

// Takes the box through one step of `dt` seconds, in reverse where `reversing` and forward else, under the
// `throttle` the drive works under (0 under a brake, whichever way the pedal is held, which the direction does not
// follow): the timers move on, the rule runs where the clutch is closed, and the revs of the step are kept. The
// precedence when they disagree: an inhibit holds everything, the gear, a shift in progress, the timers and the
// direction as they were, so only the revs move on (the pedal's while the clutch is open, the wheels' else); a shift
// in progress finishes first; then the guards veto any downshift they forbid; then the rule moves one gear.
fn advance_toward(box: Gearbox&, d: rig::Drive, hunting: tuning::AntiHunting, reversing: bool, throttle: f32, road: Road, dt: f32) {
    guard !box.inhibit else {
        keep_revs(box, d, throttle, road);
        return;
    }
    if reversing {
        box.gear = REVERSE;
        clear(box);
    } else if box.gear == REVERSE {
        box.gear = forward_gear(d, throttle, road, dt);
        clear(box);
        keep_revs(box, d, throttle, road);
        return;
    }
    if box.shift_left > 0.0 {
        box.shift_left = max(0.0, box.shift_left - dt);
    } else {
        box.downshift_hold = max(0.0, box.downshift_hold - dt);
    }
    if box.shift_left <= 0.0 && box.gear != REVERSE { shift(box, d, hunting, throttle, road, dt); }
    keep_revs(box, d, throttle, road);
}

// The forward gear the rule gives at the road's speed for a box coming out of reverse: 1st near rest, a higher
// one for a car rolling backwards fast. It is the box's choice and no shift: the rule may have no fixed point (gear
// ranges that do not overlap), so the caller starts no shift on the step and this stops after at most one pass
// up the gears.
fn forward_gear(d: rig::Drive, throttle: f32, road: Road, dt: f32) -> i64 {
    var gear = 0;
    for _ in d.ratios.len {
        let next = wanted(gear, d, throttle, road, dt);
        guard next != gear else { return gear; }
        gear = next;
    }
    return gear;
}

// Keeps the engine's revs for the display: free while the clutch is open, whichever way the throttle points, the wheels'
// through the gear otherwise, where a throttle against the held gear's way opens nothing (`directed`).
fn keep_revs(box: Gearbox&, d: rig::Drive, throttle: f32, road: Road) {
    box.revs = if open(box) { engine::free_revs(d, throttle) } else { engine::coupled_revs(d, ratio_of(d, box.gear), road.shaft, directed(box, throttle)) };
}

// Ends a shift and forgets what the guards held: the drive's direction has changed, not its gear.
fn clear(box: Gearbox&) {
    box.shift_left = 0.0;
    box.downshift_hold = 0.0;
    box.wheelspin_veto = 0.0;
}

// The shift the rule and the guards come to for this step, started where there is one.
fn shift(box: Gearbox&, d: rig::Drive, hunting: tuning::AntiHunting, throttle: f32, road: Road, dt: f32) {
    let was = box.gear;
    var next = wanted(box.gear, d, throttle, road, dt);
    var vetoed = false;
    if next < was {
        if engine::redline_speed(d, ratio_of(d, next)) < road.planar * road.rolling {
            next = was;
        } else if throttle > 0.0 {
            if box.downshift_hold > 0.0 {
                next = was;
            } else if spinning(hunting, road) && box.wheelspin_veto < hunting.wheelspin_inhibit_max_s {
                box.wheelspin_veto += dt;
                vetoed = true;
                next = was;
            }
        }
    }
    if !vetoed { box.wheelspin_veto = 0.0; }
    guard next != was else { return; }
    box.gear = next;
    box.shift_left = d.shift_seconds;
    if next > was { box.downshift_hold = hunting.post_upshift_hold_s; }
}

// Whether the driven wheels' tread runs faster than the road under the car by more than the guard allows.
fn spinning(hunting: tuning::AntiHunting, road: Road) -> bool {
    return road.tread > hunting.wheelspin_ratio * road.planar + hunting.wheelspin_margin_ms;
}

// The gear skelly's automatic rule asks for from `gear`: under throttle the one a margin more than the held
// gear's pull, one gear at a time, up first; off it, the held gear until the revs pass the redline or fall
// under idle.
fn wanted(gear: i64, d: rig::Drive, throttle: f32, road: Road, dt: f32) -> i64 {
    let top = d.ratios.len - 1;
    if throttle > 0.0 {
        let held = engine::pull(d, d.ratios[gear], throttle, road.output, road.free, dt) * (1.0 + d.margin);
        if gear < top && engine::pull(d, d.ratios[gear + 1], throttle, road.output, road.free, dt) > held { return gear + 1; }
        if gear > 0 && engine::pull(d, d.ratios[gear - 1], throttle, road.output, road.free, dt) > held { return gear - 1; }
        return gear;
    }
    if gear < top && engine::turning(d.ratios[gear], road.output) > d.redline { return gear + 1; }
    if gear > 0 && engine::turning(d.ratios[gear], road.output) < d.idle { return gear - 1; }
    return gear;
}
