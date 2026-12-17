// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// G2 (the gears) and G3 (0 to 100 km/h): the car's automatic box against skelly's rule worked by hand in `theory`,
// at the game's rate. Every step of a run is recorded from the car's own state (gear, shift time left, the
// anti-hunting hold, the torque the shaft is given), and each bound reads those records. The unit's DESIGN.md
// holds the reasons for every bound.

namespace gear_tests;

import car;
import engine;
import gearbox;
import math;
import physics;
import rig;
import tests.fixtures;
import tests.harness;
import tests.scenario;
import tests.theory;

let GRAVITY:    f32 = 9.81;
let ROAD_SPEED: f32 = 100.0 / 3.6;
// The game's step, seconds, which the limiter's share in the rule depends on.
let STEP: f32 = 1.0 / 240.0;
let FULL = car::Controls { throttle: 1.0, brake: 0.0, handbrake: 0.0, steer: 0.0 };

// G2 (a)'s bound: each upshift within this share of the speed theory's rule gives.
let UPSHIFT_TOLERANCE: f32 = 0.02;
// The tyres' slip under full throttle: how far under theory's no-slip speed the car runs over the ground when the box
// shifts on the wheels' speed.
let SLIP_TOLERANCE: f32 = 0.05;
// G3's bound: 0 to 100 km/h, and each hand-checked point, within this share of theory's integral.
let LAUNCH_TOLERANCE: f32 = 0.03;

// One step of a run: the car's state after it.
struct Tick {
    z:      f32,     // the chassis's place along the road, m
    speed:  f32,     // over the ground, m/s
    output: f32,     // the gearbox output's speed as the box's rule reads it from the grounded driven wheels (every one with none
    // grounded), rad/s
    rolled:    f32,  // the speed the driven wheels' treads turn at, m/s: what the car would do with no slip
    gear:      i64,
    shift:     f32,  // the seconds the clutch has left open
    hold:      f32,  // the seconds before a downshift under throttle may follow an upshift
    shaft:     f32,  // the torque the engine's shaft was given, N m
    revs:      f32,
    throttle:  f32,
    inhibited: bool,
}

// A gear change in a run: the step it was made on, the gears, and the speed the step began at.
struct Change { step: i64, from: i64, to: i64, speed: f32, rolled: f32 }

fn tick(s: scenario::Scenario, throttle: f32) -> Tick {
    let wheels = car::read(s.car, scenario::sub_step(s));
    var tread: f32 = 0.0;
    var driven = 0;
    var ground: f32 = 0.0;
    var grounded = 0;
    var all: f32 = 0.0;
    for c, i in s.car.rig.corners {
        guard c.drive_share > 0.0 else { continue; }
        tread += wheels[i].spin_speed * c.tyre.radius;
        driven++;
        all += c.final_drive * wheels[i].spin_speed;
        if wheels[i].grounded { ground += c.final_drive * wheels[i].spin_speed; grounded++; }
    }
    return Tick { z: physics::transform(s.car.chassis).p.z, speed: scenario::planar_speed(s), rolled: tread / driven, output: if grounded > 0 { ground / grounded } else { all / driven }, gear: car::gear(s.car), shift: car::shift_left(s.car), hold: s.car.box.downshift_hold,
                  shaft: s.car.delivered.shaft, revs: s.car.box.revs, throttle: throttle, inhibited: car::inhibited(s.car) };
}

// Steps `s` for `seconds` under the keys, recording every step, the start first. From `inhibit_at` seconds, on the
// first step with no shift in progress, the inhibit is set and stays.
fn record(s: scenario::Scenario&, keys: scenario::Key[:], seconds: f32, inhibit_at: f32) -> Tick[>..] {
    var ticks: Tick[>..] = [];
    ticks.push(tick(s, 0.0));
    for _ in (seconds / s.config.step + 0.5) as i64 {
        let controls = scenario::controls_at(keys, scenario::time(s));
        if inhibit_at >= 0.0 && scenario::time(s) >= inhibit_at && car::shift_left(s.car) == 0.0 { car::set_inhibit(s.car, true); }
        scenario::step(s, controls);
        ticks.push(tick(s, controls.throttle));
    }
    return ticks;
}

fn changes(ticks: Tick[:]) -> Change[>..] {
    var out: Change[>..] = [];
    for k in 1..ticks.len {
        if ticks[k].gear != ticks[k - 1].gear { out.push(Change { step: k, from: ticks[k - 1].gear, to: ticks[k].gear, speed: ticks[k - 1].speed, rolled: ticks[k - 1].rolled }); }
    }
    return out;
}

fn count_up(changes: Change[:]) -> i64 {
    var n = 0;
    for c in changes { if c.to > c.from { n++; } }
    return n;
}

fn count_down(changes: Change[:]) -> i64 {
    var n = 0;
    for c in changes { if c.to < c.from { n++; } }
    return n;
}

// The share of the steps the clutch was closed on.
fn engaged_share(ticks: Tick[:]) -> f32 {
    var closed = 0;
    for k in 1..ticks.len { if ticks[k].shift == 0.0 { closed++; } }
    return closed as f32 / (ticks.len - 1);
}

fn dry() -> scenario::Config {
    return scenario::uniform(scenario::the_games(), "asphalt_dry");
}

// The rig with its shifts instant, as `vehicle.shift_interruption: false` gives it.
fn instant(r: rig::Rig) -> rig::Rig {
    var out = r;
    out.drive.shift_seconds = 0.0;
    return out;
}

fn run() {
    let r = fixtures::the_4x4();
    harness::check("G2: the rig's shift takes time", r.drive.shift_seconds > 0.0);
    let on = launch(r, -1.0);
    let off = launch(instant(r), -1.0);
    launches_through_the_gears(r, on, "the interruption on");
    launches_through_the_gears(instant(r), off, "the interruption off");
    opens_the_clutch_for_the_typed_time(r, on, off);
    holds_the_gear_when_inhibited(launch(r, INHIBIT_AT), on, "a launch");
    freezes_a_shift_in_progress_when_inhibited(r);
    coasts_in_its_gear(r);
    stops_in_a_legal_gear("asphalt_dry");
    stops_in_a_legal_gear("asphalt_wet");
    shifts_up_in_partial_throttle_with_the_shaft_dead(r);
    shifts_down_off_throttle_with_the_shaft_dead(r);
    survives_the_ice(r, "the interruption on");
    survives_the_ice(instant(r), "the interruption off");
    compares_the_anti_hunting_guards(r);
    kicks_down_on_dry(r);
    kicks_down_after_a_partial_throttle_upshift(r, 0.2);
    kicks_down_after_a_partial_throttle_upshift(r, 0.3);
    returns_to_first_on_dry_after_ice(r, "the interruption on");
    returns_to_first_on_dry_after_ice(instant(r), "the interruption off");
    restarts_in_fifth(r);
    recovers_on_split_grip(r);
    launches_in_theory_time(r, true);
    launches_in_theory_time(instant(r), false);
}

// The seconds into a launch the inhibit is set at (G2 f): in 2nd, with no shift in progress.
let INHIBIT_AT: f32 = 6.0;
// How long a launch runs: past the third upshift.
let LAUNCH_SECONDS: f32 = 30.0;

// Full throttle from rest in 1st on dry asphalt, every step recorded (the inhibit set from `inhibit_at`, if not
// negative).
fn launch(r: rig::Rig, inhibit_at: f32) -> Tick[>..] {
    var s = scenario::at_rest(r, dry());
    defer scenario::destroy(s);
    return record(s, [scenario::Key { at: 0.0, controls: FULL }], LAUNCH_SECONDS, inhibit_at);
}

// The speed at which theory's rule takes `gear` to the next under `throttle`, searched up from the speed under which
// the rule would still ask for a lower gear.
fn upshift_speed(r: rig::Rig, gear: i64, throttle: f32) -> f32 {
    var v: f32 = 1.0;
    while theory::next_gear_stepping(r, r.drive.braking, r.drive.margin, gear, throttle, v, STEP) < gear && v < 100.0 { v += 0.005; }
    while theory::next_gear_stepping(r, r.drive.braking, r.drive.margin, gear, throttle, v, STEP) == gear && v < 100.0 { v += 0.005; }
    return v;
}

// G2 (a) with (e): from rest in 1st at full throttle, the gears run 1 to 4 in order and never back, each upshift at
// the speed theory's rule takes it at, the box in 1st at rest.
fn launches_through_the_gears(r: rig::Rig, ticks: Tick[:], name: const u8[:]) {
    harness::check(str("G2 e: at rest the gear is 1st (", name, ")"), ticks[0].gear == 0);
    let made = changes(ticks);
    harness::check(str("G2 a: it shifts up and never down (", name, ")"), count_down(made) == 0 && count_up(made) >= 3);
    for k in 0..3 {
        guard k < made.len else { break; }
        harness::check(str("G2 a: the shifts go in order (", name, "), the ", k + 1, "th"), made[k].from == k && made[k].to == k + 1);
        let expected = upshift_speed(r, k, 1.0);
        harness::measure(str("G2 a: theory's upshift ", k + 1, " to ", k + 2, ", m/s"), expected);
        harness::near(str("G2 a: the upshift ", k + 1, " to ", k + 2, " is at theory's speed on the wheels' tread (", name, "), m/s"), made[k].rolled, expected, UPSHIFT_TOLERANCE);
        harness::near(str("G2 a: and the car over the ground is within the slip of it (", name, "), m/s"), made[k].speed, expected, SLIP_TOLERANCE);
    }
}

// G2 (b): with the interruption on, the clutch opens for the typed shift time, a step either way, with the engine
// at its free revs and nothing on the shaft; with it off, never.
fn opens_the_clutch_for_the_typed_time(r: rig::Rig, on: Tick[:], off: Tick[:]) {
    let steps = r.drive.shift_seconds / STEP;
    let made = changes(on);
    var worst_open: f32 = 0.0;
    var worst_dead: f32 = 0.0;
    for c in made {
        var open = 0;
        while c.step + open < on.len && on[c.step + open].shift > 0.0 { open++; }
        worst_open = max(worst_open, abs(open - steps));
    }
    for t in on {
        guard t.shift > 0.0 else { continue; }
        worst_dead = max(worst_dead, max(abs(t.shaft), abs(t.revs - engine::free_revs(r.drive, t.throttle))));
    }
    harness::measure("G2 b: the most the open steps of a shift are off the typed time, steps", worst_open);
    harness::check("G2 b: every shift is open for the typed time, a step either way", made.len >= 3 && worst_open <= 1.001);
    harness::check("G2 b: and on every step of it the shaft has no torque and the engine runs free", worst_dead < 0.001);
    var open_off = 0;
    for t in off { if t.shift > 0.0 { open_off++; } }
    harness::check("G2 b: with the interruption off no step has the clutch open", open_off == 0 && changes(off).len >= 3);
}

// G2 (f): with the inhibit set in a run, the gear stays and no shift starts for the rest of it, where the same run
// without it (`free`) shifts after that step.
fn holds_the_gear_when_inhibited(ticks: Tick[:], free: Tick[:], name: const u8[:]) {
    var first = -1;
    for k in ticks.len { if first < 0 && ticks[k].inhibited { first = k; } }
    guard first >= 0 else { harness::check(str("G2 f: the inhibit was set in ", name), false); return; }
    var held = true;
    for k in first..ticks.len { held = held && ticks[k].gear == ticks[first].gear && ticks[k].shift == 0.0; }
    var due = 0;
    for c in changes(free) { if c.step > first { due++; } }
    harness::check(str("G2 f: the run without the inhibit shifts after the step it was set on (", name, ")"), due > 0);
    harness::check(str("G2 f: with the inhibit set, the gear and the clutch hold for the rest of ", name), held);
}

// G2 (f): the inhibit set on the step after a shift opened the clutch freezes that shift as it was, the gear, the
// time left and the hold, with the clutch open and no torque on the shaft, for as long as it is set.
fn freezes_a_shift_in_progress_when_inhibited(r: rig::Rig) {
    var s = scenario::at_rest(r, dry());
    defer scenario::destroy(s);
    var ticks: Tick[>..] = [tick(s, 0.0)];
    var set_at = -1;
    for _ in (INHIBITED_SHIFT_SECONDS / s.config.step + 0.5) as i64 {
        if set_at < 0 && car::shift_left(s.car) > 0.0 {
            car::set_inhibit(s.car, true);
            set_at = ticks.len - 1;
        }
        scenario::step(s, FULL);
        ticks.push(tick(s, FULL.throttle));
    }
    guard set_at >= 0 else { harness::check("G2 f: the launch shifts, so a shift is open to inhibit", false); return; }
    var frozen = true;
    var dead = true;
    for k in set_at..ticks.len {
        frozen = frozen && ticks[k].gear == ticks[set_at].gear && ticks[k].shift == ticks[set_at].shift && ticks[k].hold == ticks[set_at].hold;
        dead = dead && (k == set_at || abs(ticks[k].shaft) < 0.001);
    }
    harness::measure("G2 f: the seconds the open shift had left when the inhibit was set", ticks[set_at].shift);
    harness::check("G2 f: an inhibit set in an open shift freezes the gear, the time the clutch has left and the hold", ticks[set_at].shift > 0.0 && frozen);
    harness::check("G2 f: and the clutch stays open with no torque on the shaft", dead);
}

// How long a launch runs for its first shift to be held open: the 1st to 2nd upshift is at about 3.5 s.
let INHIBITED_SHIFT_SECONDS: f32 = 6.0;

// G2 (b'): at throttle 0.3 across 1st to 2nd (around 64 km/h, where engine braking is nonzero in gear), the shaft has
// no torque on any step the clutch is open.
fn shifts_up_in_partial_throttle_with_the_shaft_dead(r: rig::Rig) {
    let throttle: f32 = 0.3;
    let start:    f32 = 60.0 / 3.6;
    var s = scenario::rolling_in_gear(r, dry(), start, 0);
    defer scenario::destroy(s);
    let controls = car::Controls { throttle: throttle, brake: 0.0, handbrake: 0.0, steer: 0.0 };
    let ticks = record(s, [scenario::Key { at: 0.0, controls: controls }], 8.0, -1.0);
    let made = changes(ticks);
    harness::check("G2 b': the car shifts 1 to 2 in partial throttle", made.len >= 1 && made[0].from == 0 && made[0].to == 1);
    guard made.len >= 1 else { return; }
    let expected = upshift_speed(r, 0, throttle);
    harness::near("G2 b': the upshift at throttle 0.3 is at theory's speed on the wheels' tread, m/s", made[0].rolled, expected, UPSHIFT_TOLERANCE);
    harness::check("G2 b': engine braking is nonzero in gear at it",
                   theory::engine_braking_torque(r, r.drive.braking, 0, throttle, expected) > 1.0);
    var open = 0;
    var worst: f32 = 0.0;
    for t in ticks {
        guard t.shift > 0.0 else { continue; }
        open++;
        worst = max(worst, max(abs(t.shaft), abs(t.revs - engine::free_revs(r.drive, throttle))));
    }
    harness::check("G2 b': the clutch was open", open > 0);
    harness::measure("G2 b': the largest shaft torque or revs error on an open step", worst);
    harness::check("G2 b': the shaft has no torque and the engine runs free on every open step", worst < 0.001);
}

// G2 (b'): off the throttle a car whose revs fall under idle downshifts, with the clutch open and the shaft dead.
fn shifts_down_off_throttle_with_the_shaft_dead(r: rig::Rig) {
    let start = 1.08 * r.drive.idle / theory::gear_revs(r, 2, 1.0);
    var s = scenario::rolling_in_gear(r, dry(), start, 2);
    defer scenario::destroy(s);
    let ticks = record(s, [scenario::Key { at: 0.0, controls: car::COASTING }], 20.0, -1.0);
    let made = changes(ticks);
    harness::check("G2 b': the coast under idle downshifts 3 to 2", made.len >= 1 && made[0].from == 2 && made[0].to == 1);
    var open = 0;
    var worst: f32 = 0.0;
    for t in ticks {
        guard t.shift > 0.0 else { continue; }
        open++;
        worst = max(worst, max(abs(t.shaft), abs(t.revs - engine::free_revs(r.drive, 0.0))));
    }
    harness::check("G2 b': the clutch was open for the downshift", open > 0);
    harness::check("G2 b': the shaft has no torque and the engine runs free on every open step of it", worst < 0.001);
}

// G2 (c): a coast from 100 km/h holds each of 2nd to 5th while the revs stay between idle and redline.
fn coasts_in_its_gear(r: rig::Rig) {
    for gear in 1..5 {
        var s = scenario::rolling_in_gear(r, dry(), ROAD_SPEED, gear);
        defer scenario::destroy(s);
        let ticks = record(s, [scenario::Key { at: 0.0, controls: car::COASTING }], COAST_SECONDS, -1.0);
        var held = true;
        var inside = true;
        var low:  f32 = INF;
        var high: f32 = 0.0;
        // The first record is the car before any step has read its wheels.
        for t in ticks[1..] {
            low = min(low, engine::turning(r.drive.ratios[gear], t.output));
            high = max(high, engine::turning(r.drive.ratios[gear], t.output));
            held = held && t.gear == gear;
            let revs = engine::turning(r.drive.ratios[gear], t.output);
            inside = inside && revs >= r.drive.idle && revs <= r.drive.redline;
        }
        harness::check(str("G2 c: the coast from 100 km/h holds ", gear + 1, "th gear"), held);
        harness::measure(str("G2 c: the lowest revs of the coast in gear ", gear + 1), low);
        harness::measure(str("G2 c: the highest revs of the coast in gear ", gear + 1), high);
        harness::check(str("G2 c: its revs stay between idle and redline in gear ", gear + 1), inside);
    }
}

let COAST_SECONDS: f32 = 5.0;
// A stop from 100 km/h is run this long: the slowest rests well before it.
let STOP_SECONDS: f32 = 14.0;
// The pedal's and handbrake's stops.
let PEDAL = car::Controls { throttle: 0.0, brake: 1.0, handbrake: 0.0, steer: 0.0 };
let HANDBRAKE = car::Controls { throttle: 0.0, brake: 0.0, handbrake: 1.0, steer: 0.0 };
// The share of a limit the revs, or the road speed against a redline, must be clear of to count as certainly past it.
let CLEAR: f32 = 0.01;
// The seconds into a stop the inhibit is set at (G2 f): before the wheels lock and the box asks for a downshift.
let STOP_INHIBIT_AT: f32 = 0.5;

// A stop from 100 km/h in forward gear `gear` on `surface` with `controls` held, every step recorded.
fn stop(r: rig::Rig, surface: const u8[:], gear: i64, controls: car::Controls, inhibit_at: f32) -> Tick[>..] {
    var s = scenario::rolling_in_gear(r, scenario::uniform(scenario::the_games(), surface), ROAD_SPEED, gear);
    defer scenario::destroy(s);
    return record(s, [scenario::Key { at: 0.0, controls: controls }], STOP_SECONDS, inhibit_at);
}

// G2 (d), (d') and (e), with (f) in the stops: full-pedal and handbrake stops from 100 km/h from 2nd and 3rd with
// skelly's 900/850 brakes and the reference 1000/600. At every step the gear's redline speed is at least the speed
// over the ground; a downshift the revs ask for and the guard allows is made on the step it is first allowed; the
// car at rest is in 1st; the inhibit set at 0.5 s holds the gear.
fn stops_in_a_legal_gear(surface: const u8[:]) {
    let rigs: rig::Rig[2]      = [fixtures::the_4x4(), fixtures::the_4x4_with_brakes(1000.0, 600.0)];
    let held: car::Controls[2] = [PEDAL, HANDBRAKE];
    for r, ri in rigs {
        for gear in 1..3 {
            for controls, ci in held {
                let name = str(surface, ", ", if ri == 0 { "skelly's 900/850" } else { "the reference 1000/600" }, ", from ", gear + 1, "th, ", if ci == 0 { "full pedal" } else { "handbrake" });
                let ticks = stop(r, surface, gear, controls, -1.0);
                keeps_under_its_redline(r, ticks, name);
                downshifts_when_first_allowed(r, ticks, name);
                harness::check(str("G2 e: the car at rest after the stop is in 1st (", name, ")"), ticks[ticks.len - 1].speed < 0.05 && ticks[ticks.len - 1].gear == 0);
                if ri == 0 && gear == 2 && ci == 1 {
                    holds_the_gear_when_inhibited(stop(r, surface, gear, controls, STOP_INHIBIT_AT), ticks, str("the stop ", name));
                }
            }
        }
    }
}

// G2 (d): at every step the gear's redline speed is at least the speed over the ground.
fn keeps_under_its_redline(r: rig::Rig, ticks: Tick[:], name: const u8[:]) {
    var worst: f32 = INF;
    for t in ticks { worst = min(worst, theory::redline_speed(r, t.gear) - t.speed); }
    harness::measure(str("G2 d: the least the gear's redline speed is over the road speed, m/s (", name, ")"), worst);
    harness::check(str("G2 d: the gear's redline speed is at least the road speed at every step (", name, ")"), worst >= 0.0);
}

// G2 (d'): on every step where the revs are surely under idle in a gear above 1st, the clutch is closed and the
// gear below could take the road speed under its redline, the box downshifts on that step. The revs and the road
// speed are those the step before left (the first record, before any step has read the wheels, is not one).
fn downshifts_when_first_allowed(r: rig::Rig, ticks: Tick[:], name: const u8[:]) {
    let d = r.drive;
    let rolling = theory::final_drive(r) / theory::tyre(r).radius;
    var blocked = 0;
    var late = 0;
    for k in 2..ticks.len {
        let before = ticks[k - 1];
        guard before.gear > 0 && before.shift <= STEP * 1.01 && !before.inhibited else { continue; }
        guard engine::turning(d.ratios[before.gear], before.output) < d.idle * (1.0 - CLEAR) else { continue; }
        let below = engine::redline_speed(d, d.ratios[before.gear - 1]);
        if below < before.speed * rolling * (1.0 + CLEAR) { blocked++; }
        else if below > before.speed * rolling * (1.0 + 4.0 * CLEAR) && ticks[k].gear >= before.gear { late++; }
    }
    harness::measure(str("G2 d': steps the guard held a downshift off the revs asked for (", name, ")"), blocked as f32);
    harness::check(str("G2 d': no step the guard allowed was left without the downshift (", name, ")"), late == 0);
}

let ICE_SECONDS:         f32 = 15.0;
let ICE_ROLLING_SECONDS: f32 = 10.0;
let ICE_ENTRY:           f32 = 55.0 / 3.6;
let HALF = car::Controls { throttle: 0.5, brake: 0.0, handbrake: 0.0, steer: 0.0 };
// G2 (g)'s bounds on ice: no downshift, this share of the steps with the clutch closed, and the gears reached.
let ICE_ENGAGED: f32 = 0.85;
let ICE_FULL_UPSHIFTS = 3;
let ICE_FULL_GEAR = 3;
let ICE_HALF_UPSHIFTS = 2;
let ICE_HALF_GEAR = 2;

// G2 (g), the ice matrix: 15 s from rest and 10 s rolling at 55 km/h at full and at half throttle on ice, with no
// reversal of the gears, the clutch closed on most steps and the gears climbed as the grip allows.
fn survives_the_ice(r: rig::Rig, name: const u8[:]) {
    let ice = scenario::uniform(scenario::the_games(), "ice");
    for case in 0..4 {
        let from_rest = case < 2;
        let full = case % 2 == 0;
        let controls = if full { FULL } else { HALF };
        var s = if from_rest { scenario::at_rest(r, ice) } else { scenario::rolling(r, ice, ICE_ENTRY) };
        defer scenario::destroy(s);
        let ticks = record(s, [scenario::Key { at: 0.0, controls: controls }], if from_rest { ICE_SECONDS } else { ICE_ROLLING_SECONDS }, -1.0);
        let made = changes(ticks);
        let label = str(if from_rest { "from rest" } else { "rolling at 55 km/h" }, ", ", if full { "full" } else { "half" }, " throttle (", name, ")");
        let end_gear = ticks[ticks.len - 1].gear;
        harness::measure(str("G2 g: ice, upshifts, ", label), count_up(made) as f32);
        harness::measure(str("G2 g: ice, downshifts, ", label), count_down(made) as f32);
        harness::measure(str("G2 g: ice, the share of the steps the clutch is closed, ", label), engaged_share(ticks));
        harness::measure(str("G2 g: ice, the gear it ends in, 0 is 1st, ", label), end_gear as f32);
        harness::check(str("G2 g: ice, no gear reversal, ", label), count_down(made) == 0);
        harness::check(str("G2 g: ice, the clutch is closed on at least 85 % of the steps, ", label), engaged_share(ticks) >= ICE_ENGAGED);
        harness::check(str("G2 g: ice, the gears are climbed, ", label),
                       if full { count_up(made) >= ICE_FULL_UPSHIFTS && end_gear >= ICE_FULL_GEAR } else { count_up(made) >= ICE_HALF_UPSHIFTS && end_gear >= ICE_HALF_GEAR });
    }
}

// With neither guard the box on ice reverses at least this often (25 measured).
let HUNTING_DOWNSHIFTS = 10;

// G2 (g), the guards one at a time on the ice from rest at full throttle with the interruption on: the post-upshift
// hold alone, the wheelspin veto alone, both (the shipped rule) and neither: each guard alone keeps the gears from
// reversing, and without both they hunt.
fn compares_the_anti_hunting_guards(r: rig::Rig) {
    let ice = scenario::uniform(scenario::the_games(), "ice");
    for case in 0..4 {
        var guarded = r;
        let hold = case == 0 || case == 2;
        let veto = case == 1 || case == 2;
        if !hold { guarded.anti_hunting.post_upshift_hold_s = 0.0; }
        if !veto { guarded.anti_hunting.wheelspin_inhibit_max_s = 0.0; }
        var s = scenario::at_rest(guarded, ice);
        defer scenario::destroy(s);
        let ticks = record(s, [scenario::Key { at: 0.0, controls: FULL }], ICE_SECONDS, -1.0);
        let label = if case == 0 { "the hold only" } else if case == 1 { "the veto only" } else if case == 2 { "the hold and the veto" } else { "neither" };
        harness::measure(str("G2 g: ice, downshifts with ", label), count_down(changes(ticks)) as f32);
        harness::measure(str("G2 g: ice, the share of the steps the clutch is closed with ", label), engaged_share(ticks));
        let downshifts = count_down(changes(ticks));
        harness::check(str("G2 g: ice, ", label, if case < 3 { " keep the gears from reversing" } else { " hunt between the gears, which the guards are for" }),
                       if case < 3 { downshifts == 0 } else { downshifts >= HUNTING_DOWNSHIFTS });
    }
}

// G2 (g), steady dry kickdown: 50 km/h in 3rd at full throttle with no hold, the box kicks down 3 to 2 on the first
// step and 2 to 1 as soon as the clutch has closed.
fn kicks_down_on_dry(r: rig::Rig) {
    var s = scenario::rolling_in_gear(r, dry(), 50.0 / 3.6, 2);
    defer scenario::destroy(s);
    let ticks = record(s, [scenario::Key { at: 0.0, controls: FULL }], 3.0, -1.0);
    let made = changes(ticks);
    harness::check("G2 g: the steady kickdown starts on the first step, 3 to 2", made.len >= 1 && made[0].step == 1 && made[0].from == 2 && made[0].to == 1);
    harness::check("G2 g: and goes on to 1st", made.len >= 2 && made[1].from == 1 && made[1].to == 0);
}
// Steps `s` under `partial` until the box upshifts, then under full throttle, up to `seconds`, recording every step.
fn record_kickdown(s: scenario::Scenario&, partial: car::Controls, seconds: f32) -> Tick[>..] {
    var ticks: Tick[>..] = [tick(s, partial.throttle)];
    let start = car::gear(s.car);
    for _ in (seconds / s.config.step + 0.5) as i64 {
        let controls = if car::gear(s.car) > start { FULL } else { partial };
        scenario::step(s, controls);
        ticks.push(tick(s, controls.throttle));
    }
    return ticks;
}

// The seconds of full throttle a kickdown after a partial-throttle upshift is watched for, after the upshift.
let KICKDOWN_SECONDS: f32 = 3.0;

// G2 (g), a partial-throttle upshift (0.2 at about 54.5 km/h, 0.3 at about 64) and full throttle from then on: no
// downshift while the hold runs; where 1st is still asked for when it ends (0.2), the kickdown is made on the first
// step the hold is over; where it is not (0.3), there is none.
fn kicks_down_after_a_partial_throttle_upshift(r: rig::Rig, throttle: f32) {
    let crossing = upshift_speed(r, 0, throttle);
    harness::measure(str("G2 g: theory's upshift at throttle ", throttle, ", km/h"), crossing * 3.6);
    var s = scenario::rolling_in_gear(r, dry(), crossing - 0.3, 0);
    defer scenario::destroy(s);
    let ticks = record_kickdown(s, car::Controls { throttle: throttle, brake: 0.0, handbrake: 0.0, steer: 0.0 }, KICKDOWN_SECONDS + 3.0);
    let made = changes(ticks);
    let name = str("throttle ", throttle);
    guard made.len >= 1 && made[0].from == 0 && made[0].to == 1 else { harness::check(str("G2 g: the partial throttle upshifts 1 to 2 (", name, ")"), false); return; }
    harness::near(str("G2 g: the partial-throttle upshift is at theory's speed on the wheels' tread (", name, "), m/s"), made[0].rolled, crossing, UPSHIFT_TOLERANCE);
    var early = 0;
    var first_down = -1;
    for c in made[1..] {
        guard c.to < c.from else { continue; }
        if ticks[c.step].hold > 0.0 { early++; }
        if first_down < 0 { first_down = c.step; }
    }
    harness::check(str("G2 g: no downshift while the hold runs (", name, ")"), early == 0);
    if throttle < 0.25 {
        guard first_down >= 0 else { harness::check(str("G2 g: the kickdown is made (", name, ")"), false); return; }
        harness::measure(str("G2 g: the kickdown comes after the upshift, s (", name, ")"), (first_down - made[0].step) * STEP);
        harness::check(str("G2 g: the kickdown 2 to 1 is made on the first step the hold is over (", name, ")"),
                       ticks[first_down - 1].hold > 0.0 && ticks[first_down].hold == 0.0 && ticks[first_down].gear == 0);
    } else {
        harness::check(str("G2 g: no kickdown is asked for (", name, ")"), first_down < 0);
    }
}

// G2 (g), ice launch onto dry: the gears climb on ice, and with all four wheels on dry the box is back in 1st within
// this many seconds.
let DRY_RETURN_SECONDS: f32 = 1.5;
// The dry slab begins this far along the ice, and stands this high over it, so a wheel is on one or the other.
let ICE_END:    f32 = 100.0;
let SLAB_RAISE: f32 = 0.002;

fn returns_to_first_on_dry_after_ice(r: rig::Rig, name: const u8[:]) {
    var s = scenario::at_rest(r, scenario::uniform(scenario::the_games(), "ice"));
    defer scenario::destroy(s);
    let _ = scenario::add_slab(s, float3 { 0.0, -0.5 + SLAB_RAISE, ICE_END + 200.0 }, float3 { 20.0, 0.5, 200.0 },
                               fixtures::material_friction("asphalt_dry"), physics::quat_identity);
    let ticks = record(s, [scenario::Key { at: 0.0, controls: FULL }], 20.0, -1.0);
    var dry_at = -1;
    for k in ticks.len { if dry_at < 0 && ticks[k].z + rig::rear_z(r) > ICE_END { dry_at = k; } }
    guard dry_at >= 0 else { harness::check("G2 g: the car reaches the dry", false); return; }
    var climbed = 0;
    for k in 0..dry_at { climbed = max(climbed, ticks[k].gear); }
    var back = -1;
    for k in dry_at..ticks.len { if back < 0 && ticks[k].gear == 0 { back = k; } }
    harness::measure("G2 g: the highest gear reached on the ice, 0 is 1st", climbed as f32);
    harness::measure("G2 g: the seconds the car is on the ice", dry_at * STEP);
    harness::measure(str("G2 g: the seconds from all wheels on dry to 1st (", name, ")"), if back >= 0 { (back - dry_at) * STEP } else { INF });
    harness::check(str("G2 g: the box climbs to 4th at least on the ice (", name, ")"), climbed >= ICE_FULL_GEAR);
    // With the clutch open for each downshift after the first, the others take the shift time each more.
    let allowed = DRY_RETURN_SECONDS + (climbed - 1) * r.drive.shift_seconds;
    harness::check(str("G2 g: and is in 1st within 1.5 s of the wheels all on dry, and the shifts' own time (", name, ")"), back >= 0 && (back - dry_at) * STEP <= allowed);
    harness::check(str("G2 g: and accelerates on the dry (", name, ")"), ticks[ticks.len - 1].speed > ticks[dry_at].speed + 3.0);
}

// G2 (g), a restart at rest in 5th with the hold at 0.5 s: no downshift while it runs, 5th to 4th on the first step it
// is over, and on down.
fn restarts_in_fifth(r: rig::Rig) {
    var s = scenario::at_rest(r, dry());
    defer scenario::destroy(s);
    s.car.box.gear = 4;
    s.car.box.downshift_hold = r.anti_hunting.post_upshift_hold_s;
    let ticks = record(s, [scenario::Key { at: 0.0, controls: FULL }], 8.0, -1.0);
    let made = changes(ticks);
    guard made.len >= 1 else { harness::check("G2 g: the restart in 5th downshifts", false); return; }
    harness::measure("G2 g: the first downshift of the restart in 5th, s", made[0].step * STEP);
    harness::check("G2 g: the restart holds 5th until the hold is over, then takes 4th on the first step it is",
                   made[0].from == 4 && made[0].to == 3 && ticks[made[0].step - 1].hold > 0.0 && ticks[made[0].step].hold == 0.0);
    var down = made.len >= 4;
    for k in 0..4 { down = down && k < made.len && made[k].from == 4 - k && made[k].to == 3 - k; }
    harness::check("G2 g: and goes on down through each gear to 1st", down);
}

// G2 (g), stationary on split grip (0.0 left, 0.9 right) in 5th at throttle 0.5 with the hold at 0.5 s: the wheel that
// spins holds the downshift off, and not for ever: 5th to 4th on the first step after the hold and the longest veto.
fn recovers_on_split_grip(r: rig::Rig) {
    var s = scenario::at_rest(r, dry());
    defer scenario::destroy(s);
    let _ = scenario::add_slab(s, float3 { 20.0, -0.5 + SLAB_RAISE, 0.0 }, float3 { 20.0, 0.5, 200.0 }, 0.0, physics::quat_identity);
    let _ = scenario::add_slab(s, float3 { -20.0, -0.5 + SLAB_RAISE, 0.0 }, float3 { 20.0, 0.5, 200.0 }, fixtures::material_friction("asphalt_dry"), physics::quat_identity);
    s.car.box.gear = 4;
    s.car.box.downshift_hold = r.anti_hunting.post_upshift_hold_s;
    let ticks = record(s, [scenario::Key { at: 0.0, controls: car::Controls { throttle: 0.5, brake: 0.0, handbrake: 0.0, steer: 0.0 } }], 5.0, -1.0);
    let made = changes(ticks);
    guard made.len >= 1 else { harness::check("G2 g: the split-grip restart in 5th downshifts", false); return; }
    let expected = r.anti_hunting.post_upshift_hold_s + r.anti_hunting.wheelspin_inhibit_max_s;
    harness::measure("G2 g: split grip, the first downshift, s", made[0].step * STEP);
    harness::check("G2 g: split grip, 5th to 4th on the first step after the hold and the longest wheelspin veto",
                   made[0].from == 4 && made[0].to == 3 && abs(made[0].step * STEP - expected) <= 2.0 * STEP);
}

// The time the run takes to first reach `speed`, from its records.
fn time_to(ticks: Tick[:], speed: f32) -> f32 {
    for k in ticks.len { if ticks[k].speed >= speed { return k * STEP; } }
    return INF;
}

// G3: from rest at full throttle on dry asphalt to 100 km/h, and the hand-checked points on the way, each within
// LAUNCH_TOLERANCE of theory's integral for the same shifting.
fn launches_in_theory_time(r: rig::Rig, interrupted: bool) {
    let name = if interrupted { "the interruption on" } else { "the interruption off" };
    let mu = theory::tyre(r).friction * fixtures::material_friction("asphalt_dry");
    let shifting = if interrupted { theory::Shifting { interruption: r.drive.shift_seconds, hold: r.anti_hunting.post_upshift_hold_s } } else { theory::INSTANT };
    var s = scenario::at_rest(r, dry());
    defer scenario::destroy(s);
    let ticks = record(s, [scenario::Key { at: 0.0, controls: FULL }], 12.0, -1.0);
    let speeds: f32[4] = [30.0, 60.0, 90.0, 100.0];
    for kmh in speeds {
        let expected = theory::acceleration_time(r, GRAVITY, r.air, mu, shifting, r.drive.margin, kmh / 3.6);
        let measured = time_to(ticks, kmh / 3.6);
        harness::measure(str("G3: theory's 0 to ", kmh, " km/h (", name, "), s"), expected);
        harness::near(str("G3: 0 to ", kmh, " km/h (", name, "), s"), measured, expected, LAUNCH_TOLERANCE);
    }
}
