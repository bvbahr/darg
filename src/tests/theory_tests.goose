// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The road predictions of theory.goose against values worked by hand from the 4x4's figures: mass 1687 kg, wheels
// of 0.375 m, gears 2.9 / 1.9 / 1.4 / 1.0 / 0.8 on a 3.5 final drive, idle 700 and redline 5200 rpm, a torque
// curve of (700, 280), (1800, 360), (3000, 400), (4200, 370), (5200, 290), and skelly's air (density 1.2,
// drag coefficient 0.45, frontal area 3.91 m2). A prediction that is a closed form here is checked against its
// closed form, and one that needs the curve against the hand-worked crossovers DESIGN gives.

namespace theory_tests;

import math;
import mass;
import rig;
import std;
import tests.fixtures;
import tests.harness;
import tests.scenario;
import tests.theory;
import vec;

let GRAVITY:    f32 = 9.81;
let ROAD_SPEED: f32 = 100.0 / 3.6;
// Skelly's stand-in for a manual box's margin (spikeWorld.ts:69–80), the one the gearbox rule uses.
let BENCH_SHIFT_MARGIN: f32 = 0.05;
// skelly's engine braking torque (the golden's brakingNm), which the rig does not carry before PLAN step 5.
let BRAKING_NM: f32 = 70.0;
// skelly's open-clutch shift (the golden's shiftSimSeconds) and the post-upshift hold PLAN step 5 puts in
// content/tuning.json, both read from there once the box exists.
let SHIFT_SECONDS:     f32 = 0.25;
let POST_UPSHIFT_HOLD: f32 = 0.5;
// skelly's air, from the vehicle tuning's stand-ins (content/vehicle_tuning.json) and the fitting boxes' area.
let AIR = rig::Air { density: 1.2, coefficient: 0.45, area: 3.91 };

// The most a stop may lengthen between neighbouring caps and still be the float's noise, m.
let MONOTONE_SLACK: f32 = 0.001;
// A step's force balance holds when its residual is under this, m/s2 (bisection to float precision).
let RESIDUAL: f32 = 0.001;

fn run() {
    let r = fixtures::the_4x4();
    frontal_area_from_boxes(r);
    drag_and_rolling(r);
    engine_braking_by_hand(r);
    gears_by_hand(r);
    launch_integrals(r);
    stops_by_closed_form(r);
    coupled_stops(r);
    coupling_sweep(r);
    engine_braking_sweep(r);
    saturated_by_the_pedal(r);
    checked_and_fallible(r);
    friction_circle(r);
}

fn frontal_area_from_boxes(r: rig::Rig) {
    let boxes = [mass::Box { min: float3 { -1.0, 0.0, -2.0 }, max: float3 { 1.0, 1.5, 2.0 } },
                 mass::Box { min: float3 { -1.2, 0.2, -1.0 }, max: float3 { 1.2, 1.0, 1.0 } }];
    harness::near("theory: the span of two boxes across and up, 2.4 by 1.5, m2", theory::frontal_area(boxes), 3.6, 0.0001);
    let all = fixtures::fitting_boxes();
    harness::near("theory: the 4x4's frontal area from its fittings' boxes, DESIGN's 3.91 m2", theory::frontal_area(all), 3.91, 0.005);
    let chassis = fixtures::chassis_boxes();
    harness::check("theory: the wheels widen the span: the chassis's boxes alone are narrower",
                   theory::frontal_area(chassis) < theory::frontal_area(all));
}

fn drag_and_rolling(r: rig::Rig) {
    // 0.5 * 1.2 * 0.45 * 3.91 * 27.78^2 = 814.6 N, DESIGN's 815 N at 100 km/h.
    harness::near("theory: drag at 100 km/h, N", theory::drag_force(AIR, ROAD_SPEED), 814.6, 0.001);
    harness::check("theory: no air, no drag", theory::drag_force(theory::NO_AIR, ROAD_SPEED) == 0.0);
    // 0.015 * 1687 kg * 9.81 = 248.3 N, DESIGN's 248.
    harness::near("theory: rolling resistance, N", theory::rolling_drag(r, GRAVITY), 248.3, 0.002);
    // Over the 1749 kg a push feels: rolling alone 248.3 / 1749 = 0.142, drag 814.6 / 1749 = 0.466 m/s2.
    // (DESIGN's 0.147 for rolling alone divides by the 1687 kg of the car without its wheels' spin; both fall
    // inside G1's 10 %.)
    harness::near("theory: the effective mass, kg", theory::effective_mass(r), 1749.0, 0.003);
    let rolling = theory::coast_deceleration(r, GRAVITY, theory::NO_AIR, ROAD_SPEED, 0.0);
    harness::near("theory: coast deceleration, rolling alone, m/s2", rolling, 248.3 / 1749.0, 0.005);
    let dragging = theory::coast_deceleration(r, GRAVITY, AIR, ROAD_SPEED, 0.0);
    harness::near("theory: coast deceleration with drag, less rolling's, m/s2", dragging - rolling, 814.6 / 1749.0, 0.005);
    // A coast over 5 s with constant deceleration would lose 5 * 0.608; the loss falls as the speed does.
    let lost = theory::coast_speed_lost(r, GRAVITY, AIR, ROAD_SPEED, 5.0, 0, 0.0);
    harness::within("theory: the speed a 5 s coast from 100 km/h loses, m/s", lost, 2.8, 3.04);
}

fn engine_braking_by_hand(r: rig::Rig) {
    // 100 km/h in 3rd: the wheels turn 27.78 / 0.375 = 74.07 rad/s, the engine 74.07 * 3.5 * 1.4 * 9.549 = 3466
    // rpm, (3466 - 700) / 4500 = 0.6147 of the way from idle to redline. The throttle shut, the braking is
    // 70 * 0.6147 * 1.4 = 60.24 N m at the box's output, 210.8 N m at the wheels, 562.2 N on a 0.375 m wheel.
    let torque = theory::engine_braking_torque(r, BRAKING_NM, 2, 0.0, ROAD_SPEED);
    harness::near("theory: engine braking at the wheels, 3rd at 100 km/h, N m", torque, 210.8, 0.002);
    harness::near("theory: engine braking force on the road, N", torque / theory::tyre(r).radius, 562.2, 0.002);
    // The throttle's open share is the engine's, not the brakes': at 0.3 only 0.7 of it remains.
    harness::near("theory: engine braking at throttle 0.3 is 0.7 of throttle 0",
                  theory::engine_braking_torque(r, BRAKING_NM, 2, 0.3, ROAD_SPEED), 0.7 * torque, 0.0001);
    harness::check("theory: no engine braking at full throttle", theory::engine_braking_torque(r, BRAKING_NM, 2, 1.0, ROAD_SPEED) == 0.0);
    // Below idle the revs are held at idle, which brakes nothing.
    harness::check("theory: no engine braking at idle revs", theory::engine_braking_torque(r, BRAKING_NM, 2, 0.0, 2.0) == 0.0);
    let with = theory::coast_deceleration(r, GRAVITY, AIR, ROAD_SPEED, torque);
    let without = theory::coast_deceleration(r, GRAVITY, AIR, ROAD_SPEED, 0.0);
    harness::near("theory: engine braking adds 562.2 N over 1749 kg, m/s2", with - without, 562.2 / 1749.0, 0.005);
}

fn gears_by_hand(r: rig::Rig) {
    // DESIGN's speeds at the redline: 72.4, 110.5, 150.0, 210.0 and 262.5 km/h.
    let redlines: f32[5] = [72.43, 110.55, 150.03, 210.04, 262.55];
    for gear in 5 {
        harness::near(str("theory: the redline speed of gear ", gear, ", km/h"), theory::redline_speed(r, gear) * 3.6, redlines[gear], 0.001);
    }
    // At 100 km/h 2nd to 5th are legal, 1st past its redline is not.
    harness::check("theory: 1st is not legal at 100 km/h", !theory::legal_gear(r, 0, ROAD_SPEED));
    for gear in 1..5 { harness::check(str("theory: gear ", gear, " is legal at 100 km/h"), theory::legal_gear(r, gear, ROAD_SPEED)); }
    harness::near("theory: launch revs are the peak torque's, rpm", theory::launch_revs(r.drive), 3000.0, 0.0001);
    // Hand-worked crossovers where pullIn(2nd) first exceeds 1.05 pullIn(1st), the figures DESIGN predicts:
    // 64.0 km/h at throttle 0.3, 54.6 at 0.2 (engine braking counted), and under full throttle only where the
    // redline cuts 1st, 72.4.
    holds_then_upshifts(r, 0.3, 63.5, 64.5);
    holds_then_upshifts(r, 0.2, 54.1, 55.1);
    holds_then_upshifts(r, 1.0, 72.0, 72.8);
    // At 19 m/s under full throttle: pull in 1st = 313 N m * 2.9 * 3.5 = 3177 against 394.5 * 1.9 * 3.5 = 2623.
    let first = theory::pull_in(r, 0.0, 0, 1.0, 19.0);
    let second = theory::pull_in(r, 0.0, 1, 1.0, 19.0);
    harness::near("theory: the pull in 1st at 19 m/s, N m", first, 313.0 * 2.9 * 3.5, 0.01);
    harness::near("theory: the pull in 2nd at 19 m/s, N m", second, 394.5 * 1.9 * 3.5, 0.01);
    // A downshift to a gear whose redline is under the road speed is refused: 1st at 80 km/h.
    harness::check("theory: no downshift past the over-rev guard",
                   theory::next_gear(r, BRAKING_NM, BENCH_SHIFT_MARGIN, 1, 1.0, 80.0 / 3.6) != 0);
}

fn holds_then_upshifts(r: rig::Rig, throttle: f32, below: f32, above: f32) {
    harness::check(str("theory: 1st holds at throttle ", throttle, " at ", below, " km/h"),
                   theory::next_gear(r, BRAKING_NM, BENCH_SHIFT_MARGIN, 0, throttle, below / 3.6) == 0);
    harness::check(str("theory: 2nd is taken at throttle ", throttle, " at ", above, " km/h"),
                   theory::next_gear(r, BRAKING_NM, BENCH_SHIFT_MARGIN, 0, throttle, above / 3.6) == 1);
}

fn launch_integrals(r: rig::Rig) {
    // A drive of 490 N m at each wheel in one gear, grip permitting, is a constant force
    // F = 4 * 490 / 0.375 less rolling resistance on the effective mass: t = v m_eff / (F - rolling).
    let constant = scenario::constant_drive(r, 490.0);
    let force = 4.0 * 490.0 / theory::tyre(constant).radius - theory::rolling_drag(constant, GRAVITY);
    let grip = 10.0;
    harness::near("theory: 0 to 20 m/s under a constant drive, s",
                  theory::acceleration_time(constant, GRAVITY, theory::NO_AIR, grip, theory::INSTANT, BENCH_SHIFT_MARGIN, 20.0),
                  20.0 * theory::effective_mass(constant) / force, 0.002);
    // Grip under the drive caps the force: mu m g = 2000 N here.
    let mu = 2000.0 / (rig::total_mass(constant) * GRAVITY);
    harness::near("theory: the same traction limited to 2000 N, s",
                  theory::acceleration_time(constant, GRAVITY, theory::NO_AIR, mu, theory::INSTANT, BENCH_SHIFT_MARGIN, 20.0),
                  20.0 * theory::effective_mass(constant) / (2000.0 - theory::rolling_drag(constant, GRAVITY)), 0.002);
    // The 4x4: the engine's 1st gear gives 10.8 kN, under the grip of 11.5 kN on dry (0.6975).
    let dry = theory::tyre(r).friction * fixtures::material_friction("asphalt_dry");
    let plain = theory::launch(r, GRAVITY, theory::NO_AIR, dry, theory::INSTANT, BENCH_SHIFT_MARGIN, 100.0 / 3.6);
    // Today's car, which spins its wheels at the launch, takes 6.39 s (probe); with none to lose the prediction
    // is the quicker.
    harness::within("theory: 0 to 100 km/h of today's 4x4 with no air or interruption, s (probe: 6.39)", plain.time, 5.0, 6.39);
    // 1st ends at 72.4 km/h and 2nd at 110.5: a single shift lies between rest and 100 km/h.
    harness::check("theory: it shifts 1 to 2 on the way and no more", plain.shifts == 1 && plain.gear == 1);
    let dragged = theory::acceleration_time(r, GRAVITY, AIR, dry, theory::INSTANT, BENCH_SHIFT_MARGIN, 100.0 / 3.6);
    harness::check("theory: drag slows it", dragged > plain.time);
    // The shift opens the clutch for 0.25 s, and the car loses the speed it coasts in it, a little to win back.
    let shifting = theory::Shifting { interruption: SHIFT_SECONDS, hold: POST_UPSHIFT_HOLD };
    let cut = theory::launch(r, GRAVITY, AIR, dry, shifting, BENCH_SHIFT_MARGIN, 100.0 / 3.6);
    harness::within("theory: the shift of 0.25 s costs, s", cut.time - dragged, 0.25, 0.32);
    harness::check("theory: with the post-upshift hold it still shifts once", cut.shifts == 1);
    // Without the hold the open clutch lets the 1st gear's pull win again at the redline: it hunts.
    let hunting = theory::launch(r, GRAVITY, AIR, dry, theory::Shifting { interruption: SHIFT_SECONDS, hold: 0.0 },
                                 BENCH_SHIFT_MARGIN, 100.0 / 3.6);
    harness::check("theory: without the hold the interrupted launch hunts between 1st and 2nd", hunting.shifts > cut.shifts);
    // Hand-checked points: 1st gear at its peak torque pulls 400 * 2.9 * 3.5 / 0.375 = 10.8 kN, about 6.0 m/s2 over
    // the car's 1749 kg less rolling resistance and drag, so 30 km/h (8.33 m/s) takes about 1.4 s, and each later
    // point takes longer, the pull falling with the revs.
    var last: f32 = 0.0;
    let speeds: f32[3] = [30.0, 60.0, 90.0];
    for kmh in speeds {
        let t = theory::acceleration_time(r, GRAVITY, AIR, dry, theory::INSTANT, BENCH_SHIFT_MARGIN, kmh / 3.6);
        harness::measure(str("theory: 0 to ", kmh, " km/h, s"), t);
        harness::check(str("theory: 0 to ", kmh, " km/h takes longer than the one before"), t > last);
        last = t;
    }
    harness::within("theory: 0 to 30 km/h, s (hand: 8.33 m/s over about 6.0 m/s2)", theory::acceleration_time(r, GRAVITY, AIR, dry, theory::INSTANT, BENCH_SHIFT_MARGIN, 30.0 / 3.6), 1.1, 1.5);
    // The top speed is where drag meets the pull, 4th gear's, with 5th pulling less there.
    let top = theory::top_speed(r, GRAVITY, AIR, dry, BENCH_SHIFT_MARGIN);
    harness::near("theory: the drag-limited top speed, km/h (hand: 187.7)", top.speed * 3.6, 187.7, 0.01);
    harness::check("theory: held in 4th", top.gear == 3);
}

fn stops_by_closed_form(r: rig::Rig) {
    let m = rig::total_mass(r);
    let radius = theory::tyre(r).radius;
    let k = 0.5 * AIR.density * AIR.coefficient * AIR.area;
    // Skelly's 900/850 per wheel and the reference 1000/600, in each axle's two wheels together.
    let dry = theory::tyre(r).friction * fixtures::material_friction("asphalt_dry");
    let wet = theory::tyre(r).friction * fixtures::material_friction("asphalt_wet");
    // Dry, 1000/600, neither axle at its grip: the pedal torques and rolling resistance push, over the mass a
    // push feels. dv/dx = -(A + k v2) / (m_eff v), so x = m_eff / (2 k) ln(1 + k v0^2 / A).
    let reference = theory::Stopping { mu: dry, front_pedal: 2000.0, rear_pedal: 1200.0, braking: 0.0, gear: 2, air: AIR, centre_force: 0.0 };
    let a = 3200.0 / radius + theory::rolling_drag(r, GRAVITY);
    let closed = theory::effective_mass(r) / (2.0 * k) * log(1.0 + k * ROAD_SPEED * ROAD_SPEED / a);
    let stop = accepted(r, reference, ROAD_SPEED);
    harness::near("theory: the dry 1000/600 stop from 100 km/h, m", stop.distance, closed, 0.005);
    harness::check("theory: neither axle locks on dry at 1000/600", !stop.front_locked && !stop.rear_locked);
    harness::within("theory: its time to rest, s", stop.time, 4.5, 5.6);
    // Wet, both axles slide, the tyres hold mu m g and the air adds to it over the mass without a spinning
    // wheel's: dv/dx = -(mu g + k v2 / m) / v, so x = m / (2 k) ln(1 + k v0^2 / (m mu g)).
    var sliding = reference;
    sliding.mu = wet;
    let slide = accepted(r, sliding, ROAD_SPEED);
    let slid = m / (2.0 * k) * log(1.0 + k * ROAD_SPEED * ROAD_SPEED / (m * wet * GRAVITY));
    harness::near("theory: the wet stop from 100 km/h, both axles sliding, m", slide.distance, slid, 0.005);
    harness::check("theory: both axles lock on wet", slide.front_locked && slide.rear_locked);
    // Engine braking in a held gear adds its force to the pedal's: dry, 3rd, it shortens the stop.
    var braked = reference;
    braked.braking = BRAKING_NM;
    harness::check("theory: engine braking shortens the dry stop", accepted(r, braked, ROAD_SPEED).distance < stop.distance);
    // A rear that the pedal alone would lock hands its excess to the front through the centre coupling, up to
    // the cap: skelly's 900/850 coupled is not locked on dry (uncoupled its rear is, below), so shift the balance rearward to saturate one axle.
    var rearward = reference;
    rearward.front_pedal = 1000.0;
    rearward.rear_pedal = 2400.0;
    let uncoupled = accepted(r, rearward, ROAD_SPEED);
    harness::check("theory: a rear-heavy balance locks only the rear", uncoupled.rear_locked && !uncoupled.front_locked);
    var coupled = rearward;
    coupled.centre_force = 5000.0;
    let carried = accepted(r, coupled, ROAD_SPEED);
    harness::check("theory: the centre coupling's transfer stops it shorter", carried.distance < uncoupled.distance);
    // Skelly's 900/850 on dry with no engine braking: the rear wants more than its grip in the dive and the
    // coupling, capped at 5000 N, carries all of the excess to the front, so every wheel still rolls and the
    // stop is the all-rolling closed form's, 67.60 m, with the wheels' inertia in the mass. Uncoupled it is not.
    var skelly = reference;
    skelly.front_pedal = 1800.0;
    skelly.rear_pedal = 1700.0;
    skelly.centre_force = 5000.0;
    let a_skelly = 3500.0 / radius + theory::rolling_drag(r, GRAVITY);
    let rolling = theory::effective_mass(r) / (2.0 * k) * log(1.0 + k * ROAD_SPEED * ROAD_SPEED / a_skelly);
    let transferred = accepted(r, skelly, ROAD_SPEED);
    harness::near("theory: the coupled 900/850 stop, all rolling, m", transferred.distance, rolling, 0.002);
    harness::near("theory: the coupled 900/850 stop against the 67.60 m worked by hand, m", transferred.distance, 67.60, 0.002);
    harness::check("theory: the coupled 900/850 stop locks neither axle", !transferred.front_locked && !transferred.rear_locked);
    skelly.centre_force = 0.0;
    let alone = accepted(r, skelly, ROAD_SPEED);
    harness::check("theory: uncoupled, the 900/850 rear locks", alone.rear_locked);
    harness::measure("theory: the uncoupled 900/850 stop, m", alone.distance);
    // 900/1400 per wheel: the rear's excess (3,988 N) is more than the front's headroom (3,016 N), so the
    // coupling cannot carry it all, both axles lock, and the stop is the both-sliding closed form's, 54.483 m.
    var heavy = skelly;
    heavy.front_pedal = 1800.0;
    heavy.rear_pedal = 2800.0;
    heavy.centre_force = 5000.0;
    let both = accepted(r, heavy, ROAD_SPEED);
    let both_form = m / (2.0 * k) * log(1.0 + k * ROAD_SPEED * ROAD_SPEED / (m * dry * GRAVITY));
    harness::near("theory: the coupled 900/1400 stop, both axles locked, m", both.distance, both_form, 0.002);
    harness::near("theory: the coupled 900/1400 stop against the 54.483 m worked by hand, m", both.distance, 54.483, 0.002);
    harness::check("theory: the coupled 900/1400 stop locks both axles", both.front_locked && both.rear_locked);
}

// Skelly's pedal torques, 900 and 850 N m a wheel, as the model takes them: each axle's two wheels together.
fn skelly_stopping(mu: f32, cap: f32) -> theory::Stopping {
    return theory::Stopping { mu: mu, front_pedal: 1800.0, rear_pedal: 1700.0, braking: 0.0, gear: 2, air: AIR, centre_force: cap };
}

// The same with the rear at 1400 N m a wheel.
fn heavy_stopping(mu: f32, cap: f32) -> theory::Stopping {
    var s = skelly_stopping(mu, cap);
    s.rear_pedal = 2800.0;
    return s;
}

fn coupled_stops(r: rig::Rig) {
    let dry = theory::tyre(r).friction * fixtures::material_friction("asphalt_dry");
    // A small coupling carries a little of the rear's excess and no more: the rear still locks.
    let small = accepted(r, skelly_stopping(dry, 100.0), ROAD_SPEED);
    harness::near("theory: the 900/850 stop with a 100 N cap, m (measured 69.660)", small.distance, 69.660, 0.002);
    harness::check("theory: a 100 N cap leaves the rear locked and the front rolling", small.rear_locked && !small.front_locked);
    // Engine braking in a held 3rd, 900/850 coupled at 5000 N.
    var braked = skelly_stopping(dry, 5000.0);
    braked.braking = BRAKING_NM;
    let engine = accepted(r, braked, ROAD_SPEED);
    harness::near("theory: the coupled 900/850 stop with engine braking, m (measured 65.501)", engine.distance, 65.501, 0.002);
    harness::check("theory: engine braking leaves neither axle locked", !engine.front_locked && !engine.rear_locked);
    // 900/1400 on dry at 2900 N, the case the earlier lock rules did not settle. The rear wants 3,988 N more
    // than it holds and the cap carries 2,900 N, so the rear locks; the front's headroom is 3,016 N and the
    // wheels' spin gives it 217 N more, so the 2,900 N fits and the front rolls at the end of its tether.
    // Between the 54.48 m of both axles sliding and the 69.66 m of a rear alone.
    let capped = accepted(r, heavy_stopping(dry, 2900.0), ROAD_SPEED);
    harness::near("theory: the 900/1400 stop with a 2900 N cap, m (measured 55.666)", capped.distance, 55.666, 0.002);
    harness::check("theory: the 2900 N cap locks the rear", capped.rear_locked);
    harness::check("theory: the 2900 N cap leaves the front rolling", !capped.front_locked);
    harness::within("theory: the 2900 N cap stops between both axles sliding and a rear alone, m", capped.distance, 54.5, 56.5);
    // The case at which four separately rounded fixed points disagreed: 12.900274 m/s, 3,160 N, where rear alone
    // and both locked come within a rounding of one another. One balance gives the step a state, the stop completes.
    let boundary = accepted(r, heavy_stopping(dry, 3160.0), 12.900274);
    harness::near("theory: the 900/1400 stop from 12.900274 m/s with a 3160 N cap, m (measured 12.0687)", boundary.distance, 12.0687, 0.002);
    harness::check("theory: the boundary stop has locked both axles at some step", boundary.front_locked && boundary.rear_locked);
    harness::check("theory: the boundary stop's balance holds at every step", boundary.residual < RESIDUAL);
    // Engine braking is that of the shaft at road speed, the stops it covers having every axle rolling.
    let road = theory::engine_braking_torque(r, BRAKING_NM, 2, 0.0, ROAD_SPEED);
    harness::check("theory: an accepted engine-braking stop leaves every axle rolling at every step", !engine.front_locked && !engine.rear_locked);
    harness::check("theory: engine braking at the road's speed is the 210.8 N m worked by hand", abs(road - 210.8) < 0.05);
    harness::check("theory: the engine-braking stop's balance holds at every step", engine.residual < RESIDUAL);
    rejections(r, dry);
    // Wet, 900/850 coupled, and 900/1400 with 5000 N: both axles are over their grip.
    let wet = theory::tyre(r).friction * fixtures::material_friction("asphalt_wet");
    let over = accepted(r, heavy_stopping(wet, 5000.0), ROAD_SPEED);
    harness::measure("theory: the wet 900/1400 stop with a 5000 N cap, m", over.distance);
    harness::check("theory: wet, both axles lock", over.front_locked && over.rear_locked);
}

// A stop inside the model's domain, which the test expects it to accept.
fn accepted(r: rig::Rig, s: theory::Stopping, speed: f32) -> theory::Stop {
    let out, err = theory::try_stop(r, GRAVITY, s, speed);
    harness::check(str("theory: the stop is accepted", if err.len == 0 { "" } else { ": " }, err), err.len == 0);
    return out;
}

// Engine braking turns with the shaft, and the engine-lock transition is hysteretic, so with it on the
// reference covers all-rolling stops and rejects the rest, naming the domain, and never integrates them. Each
// case is one the reviewers found a non-root or two roots in, or a returned state the engine's torque
// contradicted, when the shaft was made to follow the lock.
fn rejections(r: rig::Rig, dry: f32) {
    // The uncoupled 900/850 in 3rd: the rear is over its grip (it locked, at 69.983 m, with the shaft at half speed).
    var uncoupled = skelly_stopping(dry, 0.0);
    uncoupled.braking = BRAKING_NM;
    rejects(r, "the uncoupled 900/850 with engine braking", uncoupled);
    // 840 N: the balance had no root (residual +0.1096 m/s2 at the bisection's end).
    var no_root = skelly_stopping(dry, 840.0);
    no_root.braking = BRAKING_NM;
    rejects(r, "900/850 with an 840 N cap and engine braking", no_root);
    // 700 N: answered all rolling, with half the shaft's speed's torque, which the all rolling state contradicts.
    var contradicted = skelly_stopping(dry, 700.0);
    contradicted.braking = BRAKING_NM;
    rejects(r, "900/850 with a 700 N cap and engine braking", contradicted);
    // 2785/715 N m over the axles, uncoupled: with the shaft following the lock it had two roots, near 6.063
    // and 6.265 m/s2. The shaft at road speed has one, the rolling one, with the front within its grip at
    // every step, so the stop is inside the domain: the locked root is the other side of the hysteresis,
    // which the reference does not model.
    var two_roots = skelly_stopping(dry, 0.0);
    two_roots.front_pedal = 2785.0;
    two_roots.rear_pedal = 715.0;
    two_roots.braking = BRAKING_NM;
    let rolling = accepted(r, two_roots, ROAD_SPEED);
    harness::measure("theory: 2785/715 uncoupled with engine braking, the rolling root's stop, m", rolling.distance);
    // The same 3,500 N m in all, as the coupled 900/850 at 5,000 N, which rolls throughout: one root, one stop.
    var all_rolling = skelly_stopping(dry, 5000.0);
    all_rolling.braking = BRAKING_NM;
    harness::near("theory: ... is the equivalent all-rolling 3,500 N m stop's", rolling.distance, accepted(r, all_rolling, ROAD_SPEED).distance, 0.0005);
    harness::check("theory: ... is all rolling with its balance held", !rolling.front_locked && !rolling.rear_locked && rolling.residual < RESIDUAL);
    // Ice, 90/85 N m a wheel, a 0.01 N cap.
    let ice = theory::tyre(r).friction * fixtures::material_friction("ice");
    var slippery = skelly_stopping(ice, 0.01);
    slippery.front_pedal = 180.0;
    slippery.rear_pedal = 170.0;
    slippery.braking = BRAKING_NM;
    rejects(r, "ice 90/85 with a 0.01 N cap and engine braking", slippery);
    // The same cases with engine braking off are in the domain: nothing is rejected without it.
    uncoupled.braking = 0.0;
    no_root.braking = 0.0;
    two_roots.braking = 0.0;
    slippery.braking = 0.0;
    harness::check("theory: with engine braking off the uncoupled 900/850 is accepted", accepted(r, uncoupled, ROAD_SPEED).rear_locked);
    harness::check("theory: ... the 840 N cap too", accepted(r, no_root, ROAD_SPEED).distance > 0.0);
    harness::check("theory: ... 2785/715", accepted(r, two_roots, ROAD_SPEED).distance > 0.0);
    harness::check("theory: ... and ice", accepted(r, slippery, ROAD_SPEED).distance > 0.0);
}

fn rejects(r: rig::Rig, name: const u8[:], s: theory::Stopping) {
    let _, err = theory::try_stop(r, GRAVITY, s, ROAD_SPEED);
    harness::check(str("theory: ", name, " is rejected"), err.len > 0);
    harness::check(str("theory: ", name, ": the rejection names the domain"), find(err, "all-rolling stops only") >= 0);
}

// The coupling's cap from 0 to 6000 N in steps of 100 N, for several grips and brake splits: every step is
// solved by one balance (its residual is nothing), and a stronger coupling never stops the car later. The
// dry and the wet 900/1400 saturate at once; the lighter splits do not, so the cap has something to carry.
fn coupling_sweep(r: rig::Rig) {
    let dry = theory::tyre(r).friction * fixtures::material_friction("asphalt_dry");
    let wet = theory::tyre(r).friction * fixtures::material_friction("asphalt_wet");
    let ice = theory::tyre(r).friction * fixtures::material_friction("ice");
    sweep_cap(r, "dry 900/1400", dry, 1800.0, 2800.0);
    sweep_cap(r, "wet 900/1400", wet, 1800.0, 2800.0);
    sweep_cap(r, "wet 450/750", wet, 900.0, 1500.0);
    sweep_cap(r, "ice 200/350", ice, 400.0, 700.0);
}

fn sweep_cap(r: rig::Rig, name: const u8[:], mu: f32, front_pedal: f32, rear_pedal: f32) {
    var s = heavy_stopping(mu, 0.0);
    s.front_pedal = front_pedal;
    s.rear_pedal = rear_pedal;
    var last:     f32 = INF;
    var first:    f32 = 0.0;
    var residual: f32 = 0.0;
    var worse = 0;
    for i in 61 {
        s.centre_force = 100.0 * i;
        let stop = accepted(r, s, ROAD_SPEED);
        residual = max(residual, stop.residual);
        if i == 0 { first = stop.distance; }
        if stop.distance > last + MONOTONE_SLACK {
            worse++;
            harness::measure(str("theory: sweep ", name, ": the stop lengthens at cap ", 100 * i, " N, m"), stop.distance - last);
        }
        last = stop.distance;
    }
    harness::measure(str("theory: sweep ", name, ": the stop uncoupled, m"), first);
    harness::measure(str("theory: sweep ", name, ": the stop at 6000 N, m"), last);
    harness::check(str("theory: sweep ", name, ": every step balances"), residual < RESIDUAL);
    harness::check(str("theory: sweep ", name, ": a stronger coupling never stops later"), worse == 0);
}

// The cap from 0 to 6000 N in steps of 100 N with engine braking on (900/850, dry, 100 km/h, 3rd, 70 N m):
// each cap's stop is either accepted, with every axle rolling and the balance held at every step, or rejected,
// never a silent non-root. The caps from which it is accepted are a run: a stronger coupling relieves the rear.
fn engine_braking_sweep(r: rig::Rig) {
    let dry = theory::tyre(r).friction * fixtures::material_friction("asphalt_dry");
    var s = skelly_stopping(dry, 0.0);
    s.braking = BRAKING_NM;
    var taken = 0;
    var refused = 0;
    var unsound = 0;
    var first = -1;
    var returned = 0;
    for i in 61 {
        s.centre_force = 100.0 * i;
        let stop, err = theory::try_stop(r, GRAVITY, s, ROAD_SPEED);
        if err.len > 0 {
            refused++;
            if first >= 0 { returned++; }
        } else {
            taken++;
            if first < 0 { first = i; }
            if stop.front_locked || stop.rear_locked || stop.residual >= RESIDUAL { unsound++; }
        }
    }
    harness::measure("theory: engine-braking sweep: caps accepted of 61", taken);
    harness::measure("theory: engine-braking sweep: caps rejected of 61", refused);
    harness::measure("theory: engine-braking sweep: the least cap accepted, N", 100.0 * first);
    harness::check("theory: engine-braking sweep: every accepted stop is all rolling with its balance held", unsound == 0);
    harness::check("theory: engine-braking sweep: both outcomes occur", taken > 0 && refused > 0);
    harness::check("theory: engine-braking sweep: once accepted, a stronger coupling stays accepted", returned == 0);
}

// G6's engine-braking scenarios: reference brakes (1000/600, 2000/1200 an axle), the centre coupling's 5000 N,
// engine braking in 3rd, uniform wet, loose gravel and ice. The pedal alone saturates both axles at every
// step (the engine-off balance has both locked), so the tyres give `mu m g` and the engine adds nothing: the
// engine-on stop is accepted as the engine-off integral. The precondition is measured, not assumed: the
// engine-off stop locks both axles, the engine-on balance agrees with it step by step, and the two stops are
// the same course.
fn saturated_by_the_pedal(r: rig::Rig) {
    saturated(r, "wet, 100 km/h", "asphalt_wet", ROAD_SPEED);
    saturated(r, "loose, 100 km/h", "loose_gravel", ROAD_SPEED);
    saturated(r, "ice, 50 km/h", "ice", 50.0 / 3.6);
    // Saturated on one axle only, with the engine on: rejected (the rear alone locks, the pedal on the
    // front does not saturate it), the engine-off stop is accepted.
    let dry = theory::tyre(r).friction * fixtures::material_friction("asphalt_dry");
    var rearward = skelly_stopping(dry, 0.0);
    rearward.front_pedal = 1000.0;
    rearward.rear_pedal = 2400.0;
    rearward.braking = BRAKING_NM;
    rejects(r, "a rear-only saturation with engine braking", rearward);
    rearward.braking = 0.0;
    harness::check("theory: ... and with the engine off it is accepted, the rear alone locked",
                   accepted(r, rearward, ROAD_SPEED).rear_locked && !accepted(r, rearward, ROAD_SPEED).front_locked);
    // A dry 900/850 stop is all rolling with the coupling: no step is taken by the pedal.
    var rolling = skelly_stopping(dry, 5000.0);
    rolling.braking = BRAKING_NM;
    harness::check("theory: an all-rolling engine-braking stop is not taken as the engine-off integral", !accepted(r, rolling, ROAD_SPEED).by_pedal);
}

fn saturated(r: rig::Rig, name: const u8[:], material: const u8[:], speed: f32) {
    let mu = theory::tyre(r).friction * fixtures::material_friction(material);
    var s = theory::Stopping { mu: mu, front_pedal: 2000.0, rear_pedal: 1200.0, braking: BRAKING_NM, gear: 2, air: AIR, centre_force: 5000.0 };
    let on = accepted(r, s, speed);
    s.braking = 0.0;
    let off = accepted(r, s, speed);
    harness::measure(str("G6 theory: ", name, " with engine braking, taken as the engine-off integral, m"), on.distance);
    harness::measure(str("G6 theory: ", name, " engine off, m"), off.distance);
    harness::check(str("G6 theory: ", name, ": the engine-off stop locks both axles"), off.front_locked && off.rear_locked);
    harness::check(str("G6 theory: ", name, ": the engine-on stop is taken by the pedal alone"), on.by_pedal && !off.by_pedal);
    harness::near(str("G6 theory: ", name, ": engine on and off agree, m"), on.distance, off.distance, 0.0001);
    // The engine-on balance with the shaft at road speed gives the same deceleration at both ends of the stop.
    s.braking = BRAKING_NM;
    for v in [speed, 0.5 * speed, 0.1 * speed] {
        let with = theory::settle(r, GRAVITY, s, v);
        var alone = s;
        alone.braking = 0.0;
        let without = theory::settle(r, GRAVITY, alone, v);
        harness::near(str("G6 theory: ", name, ": the deceleration at ", v, " m/s with and without the engine, m/s2"), with.a, without.a, 0.0001);
        harness::check(str("G6 theory: ", name, ": both axles locked at ", v, " m/s with the engine on"), with.front_locked && with.rear_locked);
    }
    // Both sliding: dv/dx = -(mu g + k v2 / m) / v, so x = m / (2 k) ln(1 + k v0^2 / (m mu g)).
    let k = 0.5 * AIR.density * AIR.coefficient * AIR.area;
    let m = rig::total_mass(r);
    harness::near(str("G6 theory: ", name, " against the both-sliding closed form's, m"), on.distance,
                  m / (2.0 * k) * log(1.0 + k * speed * speed / (m * mu * GRAVITY)), 0.002);
}

// `stop` is the checked form and `try_stop` the fallible one: a stop that does not rest within MAX_STEPS is an
// error in `try_stop`, never a success (here a car coasting at 100 m/s in no air: 700 s at 0.14 m/s2, over the
// 200 s the steps cover), and one it covers returns the same stop through `stop`.
fn checked_and_fallible(r: rig::Rig) {
    let coasting = theory::Stopping { mu: 0.9, front_pedal: 0.0, rear_pedal: 0.0, braking: 0.0, gear: 0, air: theory::NO_AIR, centre_force: 0.0 };
    let _, err = theory::try_stop(r, GRAVITY, coasting, 100.0);
    harness::check("theory: a stop that does not rest within MAX_STEPS is an error", err.len > 0);
    harness::check("theory: ... which says so", find(err, "no rest within") >= 0);
    // A stop that rests on the last step it is given is a stop, and one step fewer is not: 20 m/s in no air, from
    // a budget no stop needs, takes some steps; a budget of exactly that many accepts it, one fewer refuses it.
    let whole, whole_err = theory::try_stop_within(r, GRAVITY, coasting, 5.0, 100000);
    harness::check("theory: a stop's steps are counted", whole_err.len == 0 && whole.steps > 1);
    let exact, exact_err = theory::try_stop_within(r, GRAVITY, coasting, 5.0, whole.steps);
    harness::check(str("theory: a stop that rests on the last permitted step is accepted: ", exact_err), exact_err.len == 0 && exact.steps == whole.steps);
    let _, short_err = theory::try_stop_within(r, GRAVITY, coasting, 5.0, whole.steps - 1);
    harness::check("theory: one step fewer is exhaustion", find(short_err, "no rest within") >= 0);
    let dry = theory::tyre(r).friction * fixtures::material_friction("asphalt_dry");
    let s = skelly_stopping(dry, 5000.0);
    harness::check("theory: stop returns try_stop's course", theory::stop(r, GRAVITY, s, ROAD_SPEED).distance == accepted(r, s, ROAD_SPEED).distance);
}

fn friction_circle(r: rig::Rig) {
    let dry = theory::tyre(r).friction * fixtures::material_friction("asphalt_dry");
    let ice = theory::tyre(r).friction * fixtures::material_friction("ice");
    // At 100 km/h the car holds its speed against 814.6 N of drag and 248.3 N of rolling, 1062.9 N, which
    // against mu m g is 1062.9 / 11543 = 0.0921 on dry (circle 0.9958) and 1062.9 / 1539 = 0.6905 on ice (0.7233).
    harness::near("theory: the friction circle's share on dry at 100 km/h", theory::circle_share(r, GRAVITY, AIR, dry, ROAD_SPEED), 0.9958, 0.0005);
    harness::near("theory: the friction circle's share on ice at 100 km/h", theory::circle_share(r, GRAVITY, AIR, ice, ROAD_SPEED), 0.7233, 0.001);
    harness::near("theory: the dry floor is the circle less 0.10 of mu g", theory::cornering_floor(r, GRAVITY, AIR, dry, ROAD_SPEED), 0.8958, 0.001);
    harness::near("theory: the ice floor at 100 km/h, DESIGN's about 0.62", theory::cornering_floor(r, GRAVITY, AIR, ice, ROAD_SPEED), 0.6233, 0.002);
    harness::check("theory: no force left over, the whole grip corners",
                   theory::circle_share(r, GRAVITY, theory::NO_AIR, dry, 0.0) > 0.999);
}
