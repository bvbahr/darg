// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The gearbox (S5a step 5): what the rig takes of the typed vehicle and the tuning for it, the box's own
// state and rule, the engine's braking, and the gates G1, G2 and G3 that hold them. The unit's DESIGN.md
// holds the reasons for every bound.

namespace gearbox_tests;

import assembly;
import car;
import exception;
import engine;
import gearbox;
import glb;
import mass;
import rig;
import sources;
import tests.fixtures;
import tests.gear_tests;
import tests.harness;
import tests.scenario;
import tuning;
import vehicle;
import vehicle_tuning;

fn run() {
    let r = fixtures::the_4x4();
    carries_the_tuning_through_the_rig(r);
    scales_engine_braking_by_the_closed_throttle(r);
    shifts_with_the_clutch_open(r);
    holds_its_gear_under_an_inhibit(r);
    drives_no_way_against_its_gear(r);
    freezes_the_shift_state_under_an_inhibit(r);
    leaves_reverse_in_first(r);
    leaves_reverse_without_a_shift_where_the_rule_has_no_gear(r);
    holds_a_downshift_after_an_upshift(r);
    bounds_the_wheelspin_veto(r);
    refuses_a_downshift_into_an_over_rev(r);
    shifts_an_automatic_box_at_its_own_margin(r);
    rebuilds_the_car_under_a_reloaded_tuning();
}

let DT: f32 = 1.0 / 240.0;
// The output speed, rad/s, at which the wheels roll at 1 m/s: a 0.35 m tyre behind a final drive of 3.5.
let ROLLING: f32 = 10.0;
// The inertia the free driven wheels give the output, kg m²: what the redline limiter shares the drive by.
let FREE_INERTIA: f32 = 10.0;

// What the rule reads where the driven wheels roll at `planar` m/s, or turn at `tread` m/s.
fn road(planar: f32, tread: f32) -> gearbox::Road {
    return gearbox::Road { output: planar * ROLLING, shaft: planar * ROLLING, planar: planar, rolling: ROLLING, tread: tread, free: FREE_INERTIA };
}

// A box in `gear` with nothing pending.
fn box_in(r: rig::Rig, gear: i64) -> gearbox::Gearbox {
    var box = gearbox::start(r.drive);
    box.gear = gear;
    return box;
}

fn steps_until_closed(r: rig::Rig, box: gearbox::Gearbox&, throttle: f32, at: gearbox::Road) -> i64 {
    var n = 0;
    while gearbox::open(box) && n < 1000 {
        gearbox::advance(box, r.drive, r.anti_hunting, throttle, at, DT);
        n += 1;
    }
    return n;
}

// A shift opens the clutch for the rig's shift time, with the engine at its free revs, and ends in the next gear.
fn shifts_with_the_clutch_open(r: rig::Rig) {
    // Above 1st's redline at full throttle: its pull is nothing, 2nd's is not.
    let fast = road(engine::redline_speed(r.drive, r.drive.ratios[0]) / ROLLING * 1.02, 0.0);
    var box = box_in(r, 0);
    gearbox::advance(box, r.drive, r.anti_hunting, 1.0, fast, DT);
    harness::check("G2: the rule asks for 2nd above 1st's redline", box.gear == 1);
    harness::check("G2: and the clutch opens with the shift", gearbox::open(box));
    harness::near("G2: the engine runs free while it is open", box.revs, engine::free_revs(r.drive, 1.0), 0.001);
    let steps = steps_until_closed(r, box, 1.0, fast);
    harness::check(str("G2: the clutch closes after the rig's shift time, in ", steps, " steps"), steps >= 59 && steps <= 61);
    harness::check("G2: in the gear the rule chose", box.gear == 1 && box.shift_left == 0.0);
}

// An inhibit holds the gear whatever the rule asks, and its release lets the shift happen.
fn holds_its_gear_under_an_inhibit(r: rig::Rig) {
    let fast = road(engine::redline_speed(r.drive, r.drive.ratios[0]) / ROLLING * 1.02, 0.0);
    var box = box_in(r, 0);
    box.inhibit = true;
    for _ in 0..100 { gearbox::advance(box, r.drive, r.anti_hunting, 1.0, fast, DT); }
    harness::check("G2: an inhibited box holds its gear and starts no shift", box.gear == 0 && !gearbox::open(box));
    box.inhibit = false;
    gearbox::advance(box, r.drive, r.anti_hunting, 1.0, fast, DT);
    harness::check("G2: the released box shifts", box.gear == 1 && gearbox::open(box));
}

// The throttle the drive acts on is the one along the held gear's way: a free box has chosen its gear for the throttle's
// sign, an inhibited one has not, and the throttle against it is none.
fn drives_no_way_against_its_gear(r: rig::Rig) {
    var forward = box_in(r, 2);
    var reverse = box_in(r, gearbox::REVERSE);
    harness::check("G2 f: a forward gear acts on a throttle forward", gearbox::directed(forward, 0.7) == 0.7);
    harness::check("G2 f: a forward gear acts on none of a throttle backward", gearbox::directed(forward, -0.7) == 0.0);
    harness::check("G2 f: reverse acts on a throttle backward", gearbox::directed(reverse, -0.7) == -0.7);
    harness::check("G2 f: reverse acts on none of a throttle forward", gearbox::directed(reverse, 0.7) == 0.0);
    harness::check("G2 f: a closed throttle stays closed", gearbox::directed(reverse, 0.0) == 0.0);
    forward.inhibit = true;
    reverse.inhibit = true;
    gearbox::advance(forward, r.drive, r.anti_hunting, -0.7, road(0.0, 0.0), DT);
    gearbox::advance(reverse, r.drive, r.anti_hunting, 0.7, road(0.0, 0.0), DT);
    harness::check("G2 f: an inhibit keeps each gear against the opposite throttle", forward.gear == 2 && reverse.gear == gearbox::REVERSE);
    harness::near("G2 f: and its coupled revs idle where the throttle drives nothing", forward.revs, r.drive.idle, 0.001);
}

// An inhibit holds everything (G2 f): set during an open shift it freezes the gear, the time the clutch has left,
// the hold and the veto timer, and a negative throttle selects no reverse; only the revs move on: the pedal's while the clutch is open.
fn freezes_the_shift_state_under_an_inhibit(r: rig::Rig) {
    let at = road(5.0, 5.0);
    var box = box_in(r, 2);
    box.shift_left = 0.1;
    box.downshift_hold = 0.4;
    box.wheelspin_veto = 0.3;
    box.inhibit = true;
    let throttles: f32[3] = [1.0, 0.0, -0.5];
    for throttle in throttles {
        for _ in 0..100 { gearbox::advance(box, r.drive, r.anti_hunting, throttle, at, DT); }
        harness::check(str("G2 f: an inhibit set in an open shift freezes the gear, the clutch and the timers (throttle ", throttle, ")"),
                       box.gear == 2 && box.shift_left == 0.1 && box.downshift_hold == 0.4 && box.wheelspin_veto == 0.3);
        harness::near(str("G2 f: and the revs still follow the free engine (throttle ", throttle, ")"), box.revs, engine::free_revs(r.drive, throttle), 0.001);
    }
    box.inhibit = false;
    let steps = steps_until_closed(r, box, 1.0, at);
    harness::check(str("G2 f: the released box finishes the shift it held, in ", steps, " steps"), steps >= 23 && steps <= 25 && !gearbox::open(box));
}

// Reverse is taken at once under a negative throttle, and left for 1st with the guards forgotten.
fn leaves_reverse_in_first(r: rig::Rig) {
    var box = box_in(r, 2);
    box.shift_left = 0.1;
    box.downshift_hold = 0.4;
    gearbox::advance(box, r.drive, r.anti_hunting, -0.5, road(0.0, 0.0), DT);
    harness::check("G2: a negative throttle selects reverse and ends a shift", box.gear == gearbox::REVERSE && !gearbox::open(box));
    gearbox::advance(box, r.drive, r.anti_hunting, 0.5, road(0.0, 0.0), DT);
    harness::check("G2: a positive one leaves it for 1st, with no shift pending", box.gear == 0 && !gearbox::open(box) && box.downshift_hold == 0.0);

    var fast = box_in(r, gearbox::REVERSE);
    var backwards = road(20.0, 20.0);
    backwards.output = -backwards.output;
    backwards.shaft = -backwards.shaft;
    backwards.tread = -backwards.tread;
    gearbox::advance(fast, r.drive, r.anti_hunting, 0.0, backwards, DT);
    harness::check("reverse: leaving it at speed takes the gear the rule gives there, past 1st",
                   fast.gear > 0 && engine::turning(r.drive.ratios[fast.gear], backwards.output) <= r.drive.redline);
    harness::check("reverse: and it is no shift, the clutch staying closed and no hold set", !gearbox::open(fast) && fast.downshift_hold == 0.0);
}

// Valid ratios can leave the off-throttle rule with no gear to rest in: at 60 rad/s the output turns [10, 1] at
// 5730 rpm (over a 5200 redline, so it asks for the 2nd) and 573 (under a 1000 idle, so it asks for the 1st). Leaving
// reverse there still opens no clutch.
fn leaves_reverse_without_a_shift_where_the_rule_has_no_gear(r: rig::Rig) {
    var d = r.drive;
    d.idle = 1000.0;
    d.redline = 5200.0;
    d.ratios = [];
    d.ratios.push(10.0);
    d.ratios.push(1.0);
    var box = gearbox::start(d);
    box.gear = gearbox::REVERSE;
    var at = road(0.0, 0.0);
    at.output = -60.0;
    at.shaft = -60.0;
    gearbox::advance(box, d, r.anti_hunting, 0.0, at, DT);
    harness::check("reverse: leaving it where the rule has no gear to rest in picks a forward gear", box.gear >= 0);
    harness::check("reverse: and starts no shift, the clutch closed", !gearbox::open(box) && box.downshift_hold == 0.0);
}

// Full throttle at a speed where 2nd pulls harder than 3rd: the downshift waits out the hold after an upshift.
fn holds_a_downshift_after_an_upshift(r: rig::Rig) {
    let slow = road(5.0, 5.0);
    var box = box_in(r, 2);
    box.downshift_hold = r.anti_hunting.post_upshift_hold_s;
    var held = true;
    var steps = 0;
    while box.downshift_hold > 0.0 {
        gearbox::advance(box, r.drive, r.anti_hunting, 1.0, slow, DT);
        held = held && (box.gear == 2 || box.downshift_hold <= 0.0);
        steps += 1;
    }
    harness::check("G2: no downshift while the hold runs", held && steps >= 119 && steps <= 121);
    gearbox::advance(box, r.drive, r.anti_hunting, 1.0, slow, DT);
    harness::check("G2: and the first step after it downshifts", box.gear == 1);
}

// Tyres that spin hold a downshift off, for at most the tuning's seconds in a row.
fn bounds_the_wheelspin_veto(r: rig::Rig) {
    let spinning = road(5.0, 5.0 * r.anti_hunting.wheelspin_ratio + r.anti_hunting.wheelspin_margin_ms + 1.0);
    var box = box_in(r, 2);
    var seconds: f32 = 0.0;
    while box.gear == 2 && seconds < 10.0 {
        gearbox::advance(box, r.drive, r.anti_hunting, 1.0, spinning, DT);
        seconds += DT;
    }
    harness::near("G2: spinning wheels hold the downshift for the tuning's longest", seconds, r.anti_hunting.wheelspin_inhibit_max_s, 0.02);
}

// Off the throttle a downshift whose gear redlines under the road speed is refused, even when the revs ask for it:
// the output reads as slow (a wheel that has locked) where the car still travels at 1st's redline and over.
fn refuses_a_downshift_into_an_over_rev(r: rig::Rig) {
    var at = road(engine::redline_speed(r.drive, r.drive.ratios[0]) / ROLLING * 1.01, 0.0);
    at.output = 1.0;
    harness::check("the premise: the rule asks for 1st", gearbox::wanted(1, r.drive, 0.0, at, DT) == 0);
    var box = box_in(r, 1);
    gearbox::advance(box, r.drive, r.anti_hunting, 0.0, at, DT);
    harness::check("G2: the guard keeps 2nd", box.gear == 1 && !gearbox::open(box));
}

// G1's throttle scaling, a unit test of the command and not a run, as a run at throttle 0.3 also drives: the
// engine's braking at throttle 0.3 is 0.7 of that at 0 at the same revs and gear, against the output's rotation,
// and none with the throttle fully open.
fn scales_engine_braking_by_the_closed_throttle(r: rig::Rig) {
    let ratio = r.drive.ratios[2];
    let shaft: f32 = 100.0;
    let closed = engine::braking_torque(r.drive, 0.0, ratio, shaft);
    harness::check("G1: engine braking works against the output's rotation", closed < 0.0);
    harness::near("G1: engine braking at throttle 0.3 is 0.7 of that at 0", engine::braking_torque(r.drive, 0.3, ratio, shaft) / closed, 0.7, 0.0001);
    harness::check("G1: engine braking at full throttle is none", engine::braking_torque(r.drive, 1.0, ratio, shaft) == 0.0);
    harness::near("G1: and the other way when the output turns backwards", engine::braking_torque(r.drive, 0.0, ratio, -shaft), -closed, 0.0001);
}

// The typed engine's braking, the shipped margin of the bench (the 4x4's box is manual and has none of its own), the
// manual box's shift time and the tuning's anti-hunting reach the rig through `rig::read`, the path an F5
// reload takes; a tuning that has shifts instant gives the rig a shift time of nothing.
fn carries_the_tuning_through_the_rig(r: rig::Rig) {
    harness::near("G2: the rig's engine braking is skelly's 70 N m", r.drive.braking, 70.0, 0.0001);
    harness::near("G2: the rig's shift margin is the bench's 0.05", r.drive.margin, 0.05, 0.0001);
    harness::near("G2: the rig's shift time is the manual box's 0.25 s", r.drive.shift_seconds, 0.25, 0.0001);
    harness::check("G2: the rig's anti-hunting is the fixture tuning's", r.anti_hunting.wheelspin_ratio == 1.15
                   && r.anti_hunting.wheelspin_margin_ms == 1.0 && r.anti_hunting.post_upshift_hold_s == 0.5
                   && r.anti_hunting.wheelspin_inhibit_max_s == 2.0);
    let valid = fixtures::text(fixtures::TUNING_PATH);
    let t, err = tuning::load_overridden(valid, "{\"vehicle\": {\"shift_interruption\": false, \"anti_hunting\": {\"wheelspin_ratio\": 1.3}}}");
    harness::check(str("G2: the override loads: ", err), err.len == 0);
    var v = vehicle::Vehicle { .. };
    var a = assembly::Assembly { .. };
    var meshes = glb::Meshes { .. };
    var boxes: mass::Box[>..] = [];
    let instant, refusal = rig::read(v, a, meshes, boxes, t.vehicle);
    harness::check(str("G2: the rig is read from it: ", refusal), refusal.len == 0);
    harness::check("G2: a tuning without shift interruption gives the rig an instant shift", instant.drive.shift_seconds == 0.0);
    harness::near("G2: the override's wheelspin ratio is the rig's", instant.anti_hunting.wheelspin_ratio, 1.3, 0.0001);
    harness::near("G2: the rest of the anti-hunting stays", instant.anti_hunting.post_upshift_hold_s, 0.5, 0.0001);
    harness::near("G2: the engine's braking is the same", instant.drive.braking, 70.0, 0.0001);
}

// A typed automatic box keeps its own margin and shifts at once, with or without the tuning's interruption; a
// manual box takes the bench's margin and its shift time only with the interruption on.
fn shifts_an_automatic_box_at_its_own_margin(r: rig::Rig) {
    var s = sources::Sources { .. };
    fn locate() { sources::locate(s); }
    exception::try<u8[]>(locate) { message => abort(message); };
    let vt, err = vehicle_tuning::read(vehicle_tuning::PATH, s.skelly_commit);
    harness::check(str("G2: the vehicle tuning loads: ", err), err.len == 0);
    var v = vehicle::Vehicle { .. };
    v.gearbox.shift = vehicle::Shift.Automatic { margin: 0.2 };
    let automatic = drive_of(v, vt, true);
    harness::near("G2: a typed automatic box keeps its own margin", automatic.margin, 0.2, 0.0001);
    harness::check("G2: and shifts at once", automatic.shift_seconds == 0.0);
    v.gearbox.shift = vehicle::Shift.Manual { shift_seconds: 0.3, slip_seconds: 1.0 };
    let manual = drive_of(v, vt, true);
    harness::near("G2: a manual box takes the bench's margin", manual.margin, vt.bench_shift_margin, 0.0001);
    harness::near("G2: and its own shift time with the interruption on", manual.shift_seconds, 0.3, 0.0001);
    harness::check("G2: and none with it off", drive_of(v, vt, false).shift_seconds == 0.0);
    runs_an_automatic_box(r, automatic);
}

// A car whose box is the typed automatic one (its margin, no shift time) changes gear at the speed theory's rule gives
// for that margin, and the clutch is never open. It runs at throttle 0.3 from 60 km/h in 1st, where the margin moves the
// shift by 5 %, more than the 2 % bound: the bench's margin would shift at 17.8 m/s and the automatic one's at 18.8, so
// the observed speed tells the two apart, which a launch at full throttle (19.68 against 19.73) cannot.
fn runs_an_automatic_box(r: rig::Rig, automatic: rig::Drive) {
    let throttle: f32 = 0.3;
    var typed = r;
    typed.drive.margin = automatic.margin;
    typed.drive.shift_seconds = automatic.shift_seconds;
    var s = scenario::rolling_in_gear(typed, gear_tests::dry(), 60.0 / 3.6, 0);
    defer scenario::destroy(s);
    let controls = car::Controls { throttle: throttle, brake: 0.0, handbrake: 0.0, steer: 0.0 };
    let ticks = gear_tests::record(s, [scenario::Key { at: 0.0, controls: controls }], 8.0, -1.0);
    let made = gear_tests::changes(ticks);
    guard made.len >= 1 else { harness::check("G2: the automatic box shifts in partial throttle", false); return; }
    let own = gear_tests::upshift_speed(typed, 0, throttle);
    let bench = gear_tests::upshift_speed(r, 0, throttle);
    harness::check("G2: the automatic box upshifts 1 to 2", made[0].from == 0 && made[0].to == 1);
    harness::measure("G2: the bench margin's 1 to 2 speed at throttle 0.3, m/s", bench);
    harness::measure("G2: the automatic margin's 1 to 2 speed at throttle 0.3, m/s", own);
    harness::near("G2: the automatic box shifts at theory's speed for its own margin, m/s", made[0].rolled, own, gear_tests::UPSHIFT_TOLERANCE);
    harness::check("G2: and not within the bound of the bench margin's", abs(made[0].rolled - bench) > bench * gear_tests::UPSHIFT_TOLERANCE);
    var open = 0;
    for t in ticks { if t.shift > 0.0 { open++; } }
    harness::check("G2: and the clutch is never open", open == 0);
}

fn drive_of(v: vehicle::Vehicle&, vt: vehicle_tuning::VehicleTuning, interrupts: bool) -> rig::Drive {
    var d = default<rig::Drive>();
    fn derive() { d = rig::drive(v, vt, interrupts); }
    exception::try<u8[]>(derive) { message => abort(message); };
    return d;
}

// The rig an F5 reload builds from the fixture tuning with `over` on it: read the tuning, then the rig from it.
fn reloaded_rig(over: const u8[:]) -> rig::Rig {
    let valid = fixtures::text(fixtures::TUNING_PATH);
    let t, err = tuning::load_overridden(valid, over);
    harness::check(str("the reload's override loads: ", err), err.len == 0);
    var v = vehicle::Vehicle { .. };
    var a = assembly::Assembly { .. };
    var meshes = glb::Meshes { .. };
    var boxes: mass::Box[>..] = [];
    let r, refusal = rig::read(v, a, meshes, boxes, t.vehicle);
    harness::check(str("the reload's rig is read: ", refusal), refusal.len == 0);
    return r;
}

// A car rebuilt from a reloaded tuning shifts as the tuning says: one step of full throttle at 20 m/s in 1st, past
// its shift point, upshifts, and the clutch opens for the typed time or not at all with the interruption off, and the
// hold the shift starts is the tuning's.
fn rebuilds_the_car_under_a_reloaded_tuning() {
    let overs: const u8[:][3] = ["{}", "{\"vehicle\": {\"shift_interruption\": false}}", "{\"vehicle\": {\"anti_hunting\": {\"post_upshift_hold_s\": 0.3}}}"];
    for over, i in overs {
        let r = reloaded_rig(over);
        var s = scenario::rolling_in_gear(r, scenario::uniform(scenario::the_games(), "asphalt_dry"), 20.0, 0);
        defer scenario::destroy(s);
        scenario::step(s, car::Controls { throttle: 1.0, brake: 0.0, handbrake: 0.0, steer: 0.0 });
        let label = str("the car rebuilt under ", over);
        harness::check(str("G2: ", label, " upshifts at once"), car::gear(s.car) == 1);
        harness::near(str("G2: ", label, " opens the clutch for the tuning's shift time, s"), car::shift_left(s.car), if i == 1 { 0.0 } else { 0.25 }, 0.0001);
        harness::near(str("G2: ", label, " holds the downshift for the tuning's time, s"), s.car.box.downshift_hold, if i == 2 { 0.3 } else { 0.5 }, 0.0001);
    }
}
