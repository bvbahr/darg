// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// G4b, the driveline's open differential, mechanical lock and centre coupling (the unit's DESIGN.md holds the
// reasons for every bound). Its bounds are of three kinds, and each check names which: a physical invariant
// (holds for any tyre and at any step rate), a numerical envelope of the coupling (depends on the step, the
// coupling's rate-adapted frequency and Box3D's contact sub-stepping, and is an empirical regression bound),
// and a calibration of the Coulomb tyre at the game's step.

namespace g4b_tests;

import car;
import engine;
import math;
import physics;
import rig;
import tests.fixtures;
import tests.harness;
import tests.motion;
import tests.scenario;
import tests.watch;
import tuning;
import vec;
import wheel;

let FULL_THROTTLE = car::Controls { throttle: 1.0, brake: 0.0, handbrake: 0.0, steer: 0.0 };
let REVERSE_THROTTLE = car::Controls { throttle: -1.0, brake: 0.0, handbrake: 0.0, steer: 0.0 };
let FULL_BRAKE = car::Controls { throttle: 0.0, brake: 1.0, handbrake: 0.0, steer: 0.0 };

// The step rates G4b is held at: the game's, and 60 Hz × 4.
let RATES: i64[2] = [240, 60];

fn at_rate(hz: i64) -> scenario::Config {
    return if hz == 240 { scenario::the_games() } else { scenario::Config {} };
}

fn rate_name(hz: i64) -> u8[] {
    return str(hz, " Hz");
}

fn run() {
    let r = fixtures::the_4x4();
    for hz in RATES {
        floats_free_of_the_ground(r, hz);
        holds_the_redline_in_the_air(r, hz, false);
        holds_the_redline_in_the_air(r, hz, true);
        drives_nothing_with_no_drive(r, hz);
    }
    splits_the_grip_left_and_right(r);
    on_zero_grip_on_one_side(r);
    leaves_a_split_without_latching(r);
    corners_on_a_circle(r);
    for hz in RATES {
        splits_the_grip_front_and_rear(r, hz);
        overhangs(r, hz);
        brakes_on_split_grip(fixtures::the_4x4_with_brakes(1000.0, 600.0), hz);
        crosses_a_pit(r, hz);
        reverses_under_contact(r, hz);
        saturates_and_releases(r, hz);
    }
}

// --- group 0: the angular impulse the driveline delivers and the speeds the limiter holds -----------------

// The car with a single gear `ratio` (and reverse as it was), so a run in the air holds the gear it names.
fn one_gear(r: rig::Rig, ratio: f32) -> rig::Rig {
    var out = r;
    out.drive.ratios.clear();
    out.drive.ratios.push(ratio);
    return out;
}

// The rig with its tyres' rolling resistance taken off.
fn without_rolling_resistance(r: rig::Rig) -> rig::Rig {
    var out = r;
    for i in rig::CORNERS { out.corners[i].tyre.rolling_resistance = 0.0; }
    return out;
}

// A car floating 50 m up in no gravity and no air, at rest.
fn floating(r: rig::Rig, config: scenario::Config) -> scenario::Scenario {
    var c = config;
    c.gravity = 0.0;
    return scenario::create(scenario::without_air(r), c, float3 { 0.0, 50.0, 0.0 }, 0.0);
}

// `inertia` of body `b` (its local tensor about its centre) times the world angular velocity `w`, in the world.
fn momentum_of(b: physics::Body, w: float3) -> float3 {
    let q = physics::rotation(b);
    let local = physics::inv_rotate(q, w);
    let i = physics::rotational_inertia(b);
    return physics::rotate(q, i.cx * local.x + i.cy * local.y + i.cz * local.z);
}

// The car's whole angular momentum about its centre of mass: each body's own, `I ω`, and its centre's orbital,
// `m (x - X) × v`, from the world velocities.
fn angular_momentum(c: car::Car) -> float3 {
    var bodies: physics::Body[>..] = [c.chassis];
    for w in c.wheels { bodies.push(w.body); }
    var mass: f32 = 0.0;
    var centre = float3_0;
    for b in bodies {
        mass += physics::mass(b);
        centre += physics::world_center(b) * physics::mass(b);
    }
    centre = centre * (1.0 / mass);
    var total = float3_0;
    for b in bodies {
        total += momentum_of(b, physics::angular_velocity(b));
        total += cross(physics::world_center(b) - centre, physics::linear_velocity(b)) * physics::mass(b);
    }
    return total;
}

// A wheel's angular momentum about its spin axis, N m s.
fn wheel_momentum(c: car::Car, i: i64) -> f32 {
    let w = c.wheels[i];
    return dot(momentum_of(w.body, physics::angular_velocity(w.body)), wheel::spin_axis(w));
}

// G4b 0(i), a physical invariant at 240 and 60 Hz: a free-floating car in no gravity, open differentials,
// full throttle for a tenth of a second. A drive torque is an equal and opposite pair on a wheel and the chassis,
// so each front wheel's angular momentum is what its torque delivered (`∑ τ dt`), the two front wheels' are
// equal, and the whole car's angular momentum, orbital included, stays what it began, nothing. The probe
// measured 5e-6 and 5.9e-6 N m s of delivery error and 2.0e-4 and 3.7e-5 of the 68.6 N m s the wheels hold. With
// the launch revs of step 5 the wheels reach the redline sooner and hold 117 N m s each; the delivery error then
// grows by about an f32 ulp of that momentum per step once the limiter holds them (1.1e-3 by half a second at 240 Hz,
// 1.0e-4 at the 29th step), which is rounding and not a leak. The run is therefore the tenth of a second the drive
// is still delivering, where the error is under 3e-5, and the bound stays 0.001.
fn floats_free_of_the_ground(r: rig::Rig, hz: i64) {
    let name = rate_name(hz);
    var s = floating(one_gear(without_rolling_resistance(r), 2.9), at_rate(hz));
    defer scenario::destroy(s);
    var delivered = [default<f64>(); rig::CORNERS];
    var w = watch::watch_for(s.config);
    for _ in (0.1 * hz as f32) as i64 {
        watch::watched_step(s, w, FULL_THROTTLE);
        for i in rig::CORNERS { delivered[i] += s.car.delivered.wheels[i] * s.config.step; }
    }
    watch::expect_torques(str("floating car at ", name), w);
    var held: f32 = 0.0;
    for i in rig::CORNERS { held += abs(wheel_momentum(s.car, i)); }
    harness::measure(str("G4b 0i: the four wheels' angular momentum at ", name, ", N m s"), held);
    for i in 2 {
        harness::within(str("G4b 0i: the ", rig::CORNER_NAMES[i], " wheel's momentum less what its torque delivered at ", name, ", N m s"),
                        abs(wheel_momentum(s.car, i) - delivered[i]), 0.0, 0.001);
    }
    harness::within(str("G4b 0i: the two front wheels' momenta differ at ", name, ", N m s"),
                    abs(wheel_momentum(s.car, rig::FRONT_LEFT) - wheel_momentum(s.car, rig::FRONT_RIGHT)), 0.0, 0.001);
    let total = angular_momentum(s.car);
    harness::within(str("G4b 0i: the car's whole angular momentum at ", name, ", share of the wheels'"), length(total) / held, 0.0, 0.001);
    measures_the_rounding_after_the_limiter(r, hz);
}

// A diagnostic, not gated: the delivery error of the front left wheel's momentum after half a second, which holds the
// 0.4 s the limiter has the wheels at the redline. The momentum stays what it was when the limiter took them, and the
// error is what the solver's sub-steps round off the tiny torques that follow, so it moves with the sub-steps and does
// not grow with a leak: the reviewer's run changed the sub-steps after the 29th step from 8 to 4, 2 and 1 and measured
// 1.75e-4, 6.0e-5 and 9.7e-5 against 1.1e-3 at 8 throughout.
fn measures_the_rounding_after_the_limiter(r: rig::Rig, hz: i64) {
    let steps = [(0.1 * hz as f32) as i64, (0.5 * hz as f32) as i64];
    let subs = [at_rate(hz).sub_steps, 2 * at_rate(hz).sub_steps];
    for sub in subs {
        var config = at_rate(hz);
        config.sub_steps = sub;
        var s = floating(one_gear(without_rolling_resistance(r), 2.9), config);
        defer scenario::destroy(s);
        var delivered: f64 = 0.0;
        var done = 0;
        for stop in steps {
            while done < stop {
                scenario::step(s, FULL_THROTTLE);
                delivered += s.car.delivered.wheels[rig::FRONT_LEFT] * s.config.step;
                done++;
            }
            let at = str(done as f32 / hz, " s, ", sub, " sub-steps, ", rate_name(hz));
            harness::measure(str("G4b 0i (diagnostic): the front left wheel's momentum at ", at, ", N m s"), wheel_momentum(s.car, rig::FRONT_LEFT));
            harness::measure(str("G4b 0i (diagnostic): its momentum less what its torque delivered at ", at, ", N m s"),
                             abs(wheel_momentum(s.car, rig::FRONT_LEFT) - delivered));
        }
    }
}

// G4b 0(ii), a physical invariant at 240 and 60 Hz: the gearbox's output and each axle's carrier, as a prop
// shaft's speed, stay within half a radian a second of the redline's in the gear, forward in 1st (187.77 rad/s)
// and in reverse (209.44), on a floating car at full throttle for a second; the limiter is predictive, so the
// drive is cut as the shaft reaches the headroom, and the shaft does reach it (the probe's 187.78 and 209.45).
fn holds_the_redline_in_the_air(r: rig::Rig, hz: i64, reverse: bool) {
    let name = str(if reverse { "reverse" } else { "1st" }, " at ", hz, " Hz");
    var s = floating(one_gear(r, 2.9), at_rate(hz));
    defer scenario::destroy(s);
    let ratio = if reverse { r.drive.reverse } else { 2.9 };
    let limit = r.drive.redline / engine::RPM_PER_RADIAN_PER_SECOND / ratio;
    var shaft:   f32 = 0.0;
    var carrier: f32 = 0.0;
    var w = watch::watch_for(s.config);
    for _ in hz {
        watch::watched_step(s, w, if reverse { REVERSE_THROTTLE } else { FULL_THROTTLE });
        let spin = car::spins(s.car);
        shaft = max(shaft, abs(car::shaft_speed(s.car)));
        for a in car::AXLES {
            let fd = r.corners[car::AXLE_LEFT[a]].final_drive;
            carrier = max(carrier, abs(0.5 * (spin[car::AXLE_LEFT[a]] + spin[car::AXLE_RIGHT[a]])) * fd);
        }
    }
    watch::expect_torques(str("airborne, ", name), w);
    harness::measure(str("G4b 0ii: the redline's speed at the shaft, ", name, ", rad/s"), limit);
    harness::within(str("G4b 0ii: the gearbox's output speed, ", name, ", rad/s"), shaft, 0.98 * limit, limit + 0.5);
    harness::within(str("G4b 0ii: the largest carrier's speed through its final drive, ", name, ", rad/s"), carrier, 0.98 * limit, limit + 0.5);
}

// G4b 0(iii), a physical invariant at 240 and 60 Hz: a rig that drives nothing (no share, no final drive)
// has a gearbox output of nothing under full throttle, and the limiter's division is guarded: no NaN.
fn drives_nothing_with_no_drive(r: rig::Rig, hz: i64) {
    var dead = r;
    for i in rig::CORNERS {
        dead.corners[i].drive_share = 0.0;
        dead.corners[i].final_drive = 0.0;
    }
    var s = scenario::at_rest(dead, at_rate(hz));
    defer scenario::destroy(s);
    var output: f32 = 0.0;
    var finite = true;
    var w = watch::watch_for(s.config);
    for _ in hz / 2 {
        watch::watched_step(s, w, FULL_THROTTLE);
        output = max(output, abs(s.car.delivered.shaft));
        for i in rig::CORNERS { finite = finite && is_finite(s.car.delivered.wheels[i]); }
    }
    watch::expect_torques(str("no drive at ", hz, " Hz"), w);
    harness::check(str("G4b 0iii: no drive gives no output torque at ", hz, " Hz"), output == 0.0);
    harness::check(str("G4b 0iii: and no NaN anywhere at ", hz, " Hz"), finite && motion::finite(scenario::sample(s)));
}

// --- runs, and the ground they run on ---------------------------------------------------------------------

// A run: every step's sample, what each wheel's torque delivered (`∑ τ dt`) and the driveline's watch.
struct Run {
    impulse: f32[rig::CORNERS],
    watch:   watch::Watch,
    trace:   scenario::Sample[>..],
}

fn run_of(s: scenario::Scenario) -> Run {
    return Run { impulse: [default<f32>(); rig::CORNERS], watch: watch::watch_for(s.config), trace: [scenario::sample(s)] };
}

// Steps `s` for `seconds` under `c`, recording a Run.
fn run_for(s: scenario::Scenario&, c: car::Controls, seconds: f32) -> Run {
    var out = run_of(s);
    for _ in (seconds / s.config.step + 0.5) as i64 { step_recorded(s, out, c); }
    return out;
}

// One watched step of `s` under `c`, added to `out`.
fn step_recorded(s: scenario::Scenario&, out: Run&, c: car::Controls) {
    watch::watched_step(s, out.watch, c);
    out.trace.push(scenario::sample(s));
    for i in rig::CORNERS { out.impulse[i] += s.car.delivered.wheels[i] * s.config.step; }
}

// Sets the friction of every shape of `body`.
fn set_friction(body: physics::Body, friction: f32) {
    for shape in physics::shapes(body) { physics::set_friction(shape, friction); }
}

// A split-grip scenario of the rig `r` at the game's step: `left` friction on the left, `right` on the right,
// from rest, the slabs 200 m long either side of the start.
fn split_scenario(r: rig::Rig, left: f32, right: f32) -> scenario::Scenario {
    let s = scenario::at_rest(r, scenario::slabs_only());
    let _ = scenario::add_split(s, left, right, -200.0, 200.0);
    return s;
}

// Whether the tyres are on their own slabs at `sample`: the left wheels at x > 0, the right at x < 0.
fn on_the_slabs(sample: scenario::Sample) -> bool {
    return sample.wheels[rig::FRONT_LEFT].hub.x > 0.0 && sample.wheels[rig::REAR_LEFT].hub.x > 0.0
        && sample.wheels[rig::FRONT_RIGHT].hub.x < 0.0 && sample.wheels[rig::REAR_RIGHT].hub.x < 0.0;
}

fn heading_at(run: Run&, seconds: f32) -> f32 {
    return motion::degrees(motion::heading(motion::at_time(run.trace, seconds).at));
}

// --- (a) left and right split grip -------------------------------------------------------------------------

// G4b (a): ice (0.12) on the left and dry (0.9) on the right at full throttle from rest, forward for 5 s and in
// reverse for 3 s, in each differential, at the game's step.
//  - Physical invariants: the open differential's two torques are equal on every step (`|τ_L − τ_R| = 0`); a locked
//    axle's wheels turn together (differing at most 1.8 rad/s, against 368 with the lock bypassed); at
//    0.5 s, with the tyres still on their slabs, the locked differential's heading is above the open's going
//    forward (the dry wheel's drive turns the car towards the ice) and below it in reverse.
//  - Calibrations of the Coulomb tyre: open |heading| ≤ 1.5° at 0.5 s (probe +0.57°, reverse −0.21°) and ≤ 2°,
//    ≤ 0.5 m sideways at 5 s (+0.24°, 0.14 m); locked ≥ +3.0° forward (+6.5°) and ≤ −1.0° reverse (−1.71°).
fn splits_the_grip_left_and_right(r: rig::Rig) {
    for reverse in [false, true] {
        let c = if reverse { REVERSE_THROTTLE } else { FULL_THROTTLE };
        let seconds: f32 = if reverse { 3.0 } else { 5.0 };
        let direction = if reverse { "reverse" } else { "forward" };
        var open = split_scenario(r, 0.12, 0.9);
        defer scenario::destroy(open);
        let open_run = run_for(open, c, seconds);
        var locked = split_scenario(scenario::with_differential(r, tuning::Differential.Locked), 0.12, 0.9);
        defer scenario::destroy(locked);
        let locked_run = run_for(locked, c, seconds);
        harness::check(str("G4b a: finite, open, ", direction), motion::all_finite(open_run.trace));
        watch::expect_torques(str("a, open, ", direction), open_run.watch);
        watch::expect_torques(str("a, locked, ", direction), locked_run.watch);
        harness::check(str("G4b a: the tyres are on their slabs at 0.5 s, open, ", direction), on_the_slabs(motion::at_time(open_run.trace, 0.5)));
        harness::check(str("G4b a: the tyres are on their slabs at 0.5 s, locked, ", direction), on_the_slabs(motion::at_time(locked_run.trace, 0.5)));
        let h_open = heading_at(open_run, 0.5);
        let h_locked = heading_at(locked_run, 0.5);
        harness::within(str("G4b a: the locked front axle's wheels differ at most, ", direction, ", rad/s"), locked_run.watch.max_dw[watch::FRONT_LOCK], 0.0, 10.0);
        harness::within(str("G4b a: the locked rear axle's wheels differ at most, ", direction, ", rad/s"), locked_run.watch.max_dw[watch::REAR_LOCK], 0.0, 10.0);
        harness::measure(str("G4b a: heading at 0.5 s, open, ", direction, ", degrees"), h_open);
        harness::measure(str("G4b a: heading at 0.5 s, locked, ", direction, ", degrees"), h_locked);
        harness::within(str("G4b a: open heading at 0.5 s, ", direction, ", degrees"), h_open, -1.5, 1.5);
        if reverse {
            harness::check("G4b a: the locked heading is below the open's in reverse", h_locked < h_open);
            harness::within("G4b a: locked heading at 0.5 s, reverse, degrees", h_locked, -100.0, -1.0);
        } else {
            harness::check("G4b a: the locked heading is above the open's going forward", h_locked > h_open);
            harness::within("G4b a: locked heading at 0.5 s, forward, degrees", h_locked, 3.0, 100.0);
            let last = open_run.trace[open_run.trace.len - 1];
            harness::within("G4b a: open heading at 5 s, degrees", motion::degrees(motion::heading(last.at)), -2.0, 2.0);
            harness::within("G4b a: open sideways at 5 s, m", last.at.p.x, -0.5, 0.5);
            harness::measure("G4b a: open distance at 5 s, m", last.at.p.z);
            harness::measure("G4b a: open speed at 5 s, km/h", motion::speed(last) * 3.6);
            let there = locked_run.trace[locked_run.trace.len - 1];
            harness::measure("G4b a: locked heading at 5 s, degrees (the car has crossed the seam)", motion::degrees(motion::heading(there.at)));
        }
    }
}

// --- (b) zero grip on one side -------------------------------------------------------------------------------

// A wheel's angular momentum about its spin axis at the end of `s`: its inertia times its absolute spin.
fn spin_momentum(s: scenario::Scenario, i: i64) -> f32 {
    return wheel_momentum(s.car, i);
}

// The open car's acceleration on zero grip under which it counts as no longer driving off its one wheel, m/s².
let ZERO_GRIP_BOUND: f64 = 0.05;

// Whether the box is in the rig's top gear on every sample from `from` to `to` seconds, and there is one.
fn box_in_top_gear(trace: scenario::Sample[:], r: rig::Rig, from: f32, to: f32) -> bool {
    var held = true;
    var samples = 0;
    for sample in trace {
        guard sample.time >= from - 1.0e-4 && sample.time <= to + 1.0e-4 else { continue; }
        samples++;
        held = held && sample.gear == r.drive.ratios.len - 1;
    }
    return held && samples > 0;
}

// Whether the wheel with nothing under it has finished spinning up on every sample from `from` to `to` seconds: its spin
// is within half a percent of what it is at the end of the trace, the engine being on its limiter, and there is one.
fn has_spun_up(trace: scenario::Sample[:], from: f32, to: f32) -> bool {
    let end = trace[trace.len - 1].wheels[rig::FRONT_LEFT].spin_speed;
    var settled = true;
    var samples = 0;
    for sample in trace {
        guard sample.time >= from - 1.0e-4 && sample.time <= to + 1.0e-4 else { continue; }
        samples++;
        settled = settled && abs(sample.wheels[rig::FRONT_LEFT].spin_speed - end) <= 0.005 * abs(end);
    }
    return settled && samples > 0;
}

// G4b (b): nothing under the left wheels (friction 0.0), dry on the right, full throttle from rest for 5 s.
//  - Physical invariant, open, no rolling resistance: the front left wheel has nothing to push against, so its
//    angular momentum is what its torque delivered, `∫ τ dt`, within 0.5 N m s of 836.5 (measured 0.005); with
//    the tyre's rolling resistance it is dissipative and the delivery exceeds it.
//  - Physical invariants, at 0.5 s with the tyres still on their slabs: the open differential's heading is within
//    1.5° of straight (probe +0.70°), the locked one's above the open's, and at least +3.0° (probe +8.75°): the dry
//    wheel's drive turns the car towards the zero grip.
//  - Calibration (the owner's answer of 2026-12-17, sheet question zero-grip-window, approve-window): with the rolling
//    resistance, open, the car's acceleration over 4 to 5 s is under 0.05 m/s² once the box is in its top gear and the
//    free wheel has finished spinning up (both checked, and the spin-up not true at 3 s). The box selects 5th by 2.3 s
//    and its clutch closes about 2.53 s; the shift interruption delays the free wheel's spin-up until the limiter takes
//    it at 3.4 s, so a 3 to 5 s window holds the end of the wind-up (0.0999 m/s² with the interruption on, −0.0075 with
//    it off, launch revs or idle alike). From 4 s the figure is −0.0075: the engine is on its limiter and the wheel that
//    grips has its half of the torque and the axle's limit.
fn on_zero_grip_on_one_side(r: rig::Rig) {
    let bare = without_rolling_resistance(r);
    var free = split_scenario(bare, 0.0, 0.9);
    defer scenario::destroy(free);
    let run_free = run_for(free, FULL_THROTTLE, 5.0);
    let delivered = run_free.impulse[rig::FRONT_LEFT];
    let held = spin_momentum(free, rig::FRONT_LEFT);
    harness::measure("G4b b: the front left wheel's momentum, no rolling resistance, N m s", held);
    harness::within("G4b b: its momentum less what its torque delivered, N m s", abs(held - delivered), 0.0, 0.5);
    watch::expect_torques("b, open, no rolling resistance", run_free.watch);

    var rolling = split_scenario(r, 0.0, 0.9);
    defer scenario::destroy(rolling);
    let run_rolling = run_for(rolling, FULL_THROTTLE, 5.0);
    let delivered_rolling = run_rolling.impulse[rig::FRONT_LEFT];
    let held_rolling = spin_momentum(rolling, rig::FRONT_LEFT);
    harness::measure("G4b b: the front left wheel's momentum, with rolling resistance, N m s", held_rolling);
    harness::check("G4b b: with rolling resistance the torque delivered exceeds the momentum held", delivered_rolling > held_rolling);
    harness::measure("G4b b: acceleration over the 3 to 5 s the window was before the owner's answer, open, m/s²",
                     (motion::speed(motion::at_time(run_rolling.trace, 5.0)) - motion::speed(motion::at_time(run_rolling.trace, 3.0))) / 2.0);
    harness::check("G4b b: the box is in its top gear by 4 s and holds it", box_in_top_gear(run_rolling.trace, r, 4.0, 5.0));
    harness::check("G4b b: the free wheel has finished spinning up by 4 s: its speed is within 0.5 % of its last on every sample to 5 s",
                   has_spun_up(run_rolling.trace, 4.0, 5.0));
    harness::check("G4b b: and had not by 3 s, so the check tells the two windows apart", !has_spun_up(run_rolling.trace, 3.0, 5.0));
    let a = motion::speed(motion::at_time(run_rolling.trace, 5.0)) - motion::speed(motion::at_time(run_rolling.trace, 4.0));
    harness::within("G4b b: acceleration over 4 to 5 s, open, m/s²", a, -100.0, ZERO_GRIP_BOUND);
    harness::measure("G4b b: open distance at 5 s, m", motion::at_time(run_rolling.trace, 5.0).at.p.z);
    watch::expect_torques("b, open, with rolling resistance", run_rolling.watch);

    var locked = split_scenario(scenario::with_differential(r, tuning::Differential.Locked), 0.0, 0.9);
    defer scenario::destroy(locked);
    let run_locked = run_for(locked, FULL_THROTTLE, 5.0);
    let there = motion::at_time(run_locked.trace, 5.0);
    harness::measure("G4b b: locked distance at 5 s, m", there.at.p.z);
    harness::measure("G4b b: locked speed at 5 s, km/h", motion::speed(there) * 3.6);
    harness::measure("G4b b: locked acceleration over 3 to 5 s, m/s²",
                     (motion::speed(there) - motion::speed(motion::at_time(run_locked.trace, 3.0))) / 2.0);
    harness::check("G4b b: finite, locked", motion::all_finite(run_locked.trace));
    watch::expect_torques("b, locked", run_locked.watch);

    harness::check("G4b b: the tyres are on their slabs at 0.5 s, open", on_the_slabs(motion::at_time(run_rolling.trace, 0.5)));
    harness::check("G4b b: the tyres are on their slabs at 0.5 s, locked", on_the_slabs(motion::at_time(run_locked.trace, 0.5)));
    let h_open = heading_at(run_rolling, 0.5);
    let h_locked = heading_at(run_locked, 0.5);
    harness::measure("G4b b: heading at 0.5 s, open, degrees", h_open);
    harness::measure("G4b b: heading at 0.5 s, locked, degrees", h_locked);
    harness::within("G4b b: open heading at 0.5 s, degrees", h_open, -1.5, 1.5);
    harness::check("G4b b: the locked heading is above the open's", h_locked > h_open);
    harness::within("G4b b: locked heading at 0.5 s, degrees", h_locked, 3.0, 100.0);
}

// --- (c) onto and off split grip ----------------------------------------------------------------------------

// G4b (c), open, at the game's step: dry for 1 s, then ice (0.12) under the left wheels and dry under the right
// for 1.5 s, then dry again for 1.5 s, at full throttle. Physical invariants: the open differential's torques stay
// equal through both transitions, and the car recovers without latching up: the speed climbs again after the
// ice, the wheels' speed difference on each axle ends under 1 rad/s (a numerical endpoint tolerance, measured
// 0.09), and every state is finite. The probe measured the speed 25.7 km/h leaving the dry, 55.3 at the end.
fn leaves_a_split_without_latching(r: rig::Rig) {
    var s = scenario::at_rest(r, scenario::uniform(scenario::the_games(), "asphalt_dry"));
    defer scenario::destroy(s);
    let dry = r.corners[rig::FRONT_LEFT].tyre.friction;
    var out = run_of(s);
    let steps = (4.0 / s.config.step + 0.5) as i64;
    for k in steps {
        if k == (1.0 / s.config.step + 0.5) as i64 { set_left_tyres(s.car, dry * 0.12 / 0.9); }
        if k == (2.5 / s.config.step + 0.5) as i64 { set_left_tyres(s.car, dry); }
        step_recorded(s, out, FULL_THROTTLE);
    }
    harness::check("G4b c: finite through both transitions", motion::all_finite(out.trace));
    watch::expect_torques("c, open", out.watch);
    let entering = motion::speed(motion::at_time(out.trace, 1.0)) * 3.6;
    let leaving = motion::speed(motion::at_time(out.trace, 2.5)) * 3.6;
    let end = motion::speed(motion::at_time(out.trace, 4.0)) * 3.6;
    harness::measure("G4b c: speed entering the split, km/h", entering);
    harness::measure("G4b c: speed leaving the split, km/h", leaving);
    harness::measure("G4b c: speed at the end, km/h", end);
    harness::check("G4b c: the speed climbs again after the split", end > leaving && leaving > entering);
    harness::within("G4b c: the front axle's wheel speeds differ at the end by, rad/s", out.watch.end_dw[watch::FRONT_LOCK], 0.0, 1.0);
    harness::within("G4b c: the rear axle's wheel speeds differ at the end by, rad/s", out.watch.end_dw[watch::REAR_LOCK], 0.0, 1.0);
}

// Gives the left wheels' tyres `friction`: a split of grip under a car on a uniform ground, which the ground's
// friction (multiplied with the tyre's) makes 0.12 against 0.9 where the tyre's is 0.12/0.9 of its own.
fn set_left_tyres(c: car::Car, friction: f32) {
    for i in [rig::FRONT_LEFT, rig::REAR_LEFT] { set_friction(c.wheels[i].body, friction); }
}

// --- (f) steady cornering -----------------------------------------------------------------------------------

let CORNER_SPEED:  f32 = 10.0; // 36 km/h, 0.34 g on 30 m
let CORNER_RADIUS: f32 = 30.0;

// What a steady corner measured over its last second: the radius the car goes round (speed over yaw rate), the
// understeer angle (the front wheels' geometric angle less the angle the radius it went round asks for) in
// degrees, and each axle's inner and outer wheel speed, left turning.
struct Corner {
    radius: f32,
    under:  f32,
    inner:  f32[2],
    outer:  f32[2],
    apart:  f32[2],
    // The largest share by which the speed strays from the target over the last second.
    speed_error: f32,
    watch:       watch::Watch,
}

fn corner_of(r: rig::Rig, config: scenario::Config) -> Corner {
    var s = scenario::rolling(r, config, CORNER_SPEED);
    defer scenario::destroy(s);
    let l = rig::wheelbase(r);
    let steer = (l / CORNER_RADIUS) / tan(r.steering.centre_lock);
    // `scenario::run_holding_speed`, watched.
    var w = watch::watch_for(config);
    var trace: scenario::Sample[>..] = [scenario::sample(s)];
    for _ in (5.0 / s.config.step + 0.5) as i64 {
        watch::watched_step(s, w, car::Controls { throttle: scenario::held_throttle(CORNER_SPEED, scenario::planar_speed(s)),
                                                  brake: 0.0, handbrake: 0.0, steer: steer });
        trace.push(scenario::sample(s));
    }
    harness::check("G4b f: finite", motion::all_finite(trace));
    var out = Corner { radius: 0.0, under: 0.0, inner: [default<f32>(); 2], outer: [default<f32>(); 2], apart: [default<f32>(); 2], speed_error: motion::speed_error(trace, CORNER_SPEED, 4.0, 5.0), watch: w };
    var n: f32 = 0.0;
    for sample in trace {
        guard sample.time >= 4.0 else { continue; }
        n += 1.0;
        out.radius += motion::ground_speed(sample) / abs(motion::yaw_rate(sample));
        for a in car::AXLES {
            out.inner[a] += sample.wheels[car::AXLE_LEFT[a]].spin_speed;
            out.outer[a] += sample.wheels[car::AXLE_RIGHT[a]].spin_speed;
            out.apart[a] = max(out.apart[a], abs(sample.wheels[car::AXLE_LEFT[a]].spin_speed - sample.wheels[car::AXLE_RIGHT[a]].spin_speed));
        }
    }
    out.radius /= n;
    for a in car::AXLES { out.inner[a] /= n; out.outer[a] /= n; }
    out.under = motion::degrees(atan(l / CORNER_RADIUS) - atan(l / out.radius));
    return out;
}

// G4b (f): a steady corner of geometric radius 30 m at 36 km/h (about 0.34 g) on dry, the speed held, over the
// last second, at the game's step; each is a calibration of the Coulomb tyre there (the probe's R30 at 60 Hz × 4
// is 31.66 m open and 52.23 m locked, so it is not rate-equivalent and not gated).
//  - open: the outer wheel turns faster than the inner on both axles by 3 % or more (+5.2 % measured), the radius
//    is 28.5 to 31.5 m (30.57) and the understeer angle under 0.2° (0.08°);
//  - locked: the radius is at least 1.2 times the open's (41.11 m, +34.5 %), the understeer angle at least 0.8°
//    (1.30°), and the wheels of each axle turn together within 0.5 rad/s (under 0.001).
fn corners_on_a_circle(r: rig::Rig) {
    let open = corner_of(r, scenario::uniform(scenario::the_games(), "asphalt_dry"));
    let locked = corner_of(scenario::with_differential(r, tuning::Differential.Locked), scenario::uniform(scenario::the_games(), "asphalt_dry"));
    harness::measure("G4b f: open, the largest speed error over the last second, share", open.speed_error);
    harness::measure("G4b f: locked, the largest speed error over the last second, share", locked.speed_error);
    harness::check("G4b f: open and locked, the speed is held within 2 % over the last second",
                   open.speed_error <= motion::HELD_SPEED_TOLERANCE && locked.speed_error <= motion::HELD_SPEED_TOLERANCE);
    watch::expect_torques("f, open", open.watch);
    watch::expect_torques("f, locked", locked.watch);
    harness::within("G4b f: open radius, m", open.radius, 28.5, 31.5);
    harness::within("G4b f: open understeer angle, degrees", open.under, -100.0, 0.2);
    for a in car::AXLES {
        harness::within(str("G4b f: open, the ", if a == 0 { "front" } else { "rear" }, " axle's outer wheel's speed over the inner's"),
                        open.outer[a] / open.inner[a], 1.03, 100.0);
        harness::within(str("G4b f: locked, the ", if a == 0 { "front" } else { "rear" }, " axle's wheels differ by at most, rad/s"), locked.apart[a], 0.0, 0.5);
    }
    harness::within("G4b f: locked radius as a share of open's", locked.radius / open.radius, 1.2, 100.0);
    harness::measure("G4b f: locked radius, m", locked.radius);
    harness::within("G4b f: locked understeer angle, degrees", locked.under, 0.8, 100.0);
    let slow = scenario::uniform(scenario::Config {}, "asphalt_dry");
    let slow_open = corner_of(r, slow);
    let slow_locked = corner_of(scenario::with_differential(r, tuning::Differential.Locked), slow);
    harness::measure("G4b f: open radius at 60 Hz × 4, m (not gated)", slow_open.radius);
    harness::measure("G4b f: locked radius at 60 Hz × 4, m (not gated)", slow_locked.radius);
    harness::measure("G4b f: open speed error at 60 Hz × 4, share", slow_open.speed_error);
    harness::measure("G4b f: locked speed error at 60 Hz × 4, share", slow_locked.speed_error);
    harness::check("G4b f: at 60 Hz × 4 too, open and locked, the speed is held within 2 % over the last second",
                   slow_open.speed_error <= motion::HELD_SPEED_TOLERANCE && slow_locked.speed_error <= motion::HELD_SPEED_TOLERANCE);
}

// --- (d) front and rear split grip ---------------------------------------------------------------------------

// The seam of the slabs, m, and how far inside its own slab a wheel must stay, m, for a step to count.
let SEAM:   f32 = 0.8;
let MARGIN: f32 = 0.4;

// Whether every wheel of `sample` is inside its slab by the margin: the front wheels over the seam, the rear
// wheels under it.
fn in_the_window(sample: scenario::Sample) -> bool {
    return sample.wheels[rig::FRONT_LEFT].hub.z > SEAM + MARGIN && sample.wheels[rig::FRONT_RIGHT].hub.z > SEAM + MARGIN
        && sample.wheels[rig::REAR_LEFT].hub.z < SEAM - MARGIN && sample.wheels[rig::REAR_RIGHT].hub.z < SEAM - MARGIN;
}

// What a front and rear split run measured over the steps inside the window, all four wheels kept there before
// and after each step: the speed at its end, the rear axle's share of the whole drive over the first
// contiguous steps its wheels were loaded (measured normal force of both over 100 N), the largest and last speed
// difference across the centre coupling, and the couplings' net energy and largest single step. A step that
// leaves the window is not counted in anything: the watch is what it was before that step, and the net energies
// are taken after each accepted step (the car's own twists have moved on by the rejected one, and are not read).
// `unloaded` is whether the rear wheels' load fell away within the window.
struct Window {
    steps:    i64,
    loaded:   i64,
    unloaded: bool,
    speed:    f32,
    rear:     f32,
    e_net:    f32[watch::COUPLINGS],
    watch:    watch::Watch,
}

// Runs `s` under `c` for up to `seconds`, stopping at the first step that leaves the window.
fn window_run(s: scenario::Scenario&, c: car::Controls, seconds: f32) -> Window {
    var w = watch::watch_for(s.config);
    var out = Window { steps: 0, loaded: 0, unloaded: false, speed: 0.0, rear: 0.0,
                       e_net: [default<f32>(); watch::COUPLINGS], watch: w };
    var rear_torque: f32 = 0.0;
    var all_torque:  f32 = 0.0;
    var loaded = true;
    for _ in (seconds / s.config.step + 0.5) as i64 {
        guard in_the_window(scenario::sample(s)) else { break; }
        let kept = w;
        watch::watched_step(s, w, c);
        let sample = scenario::sample(s);
        guard in_the_window(sample) else { w = kept; break; }
        out.steps++;
        out.speed = motion::speed(sample);
        for k in watch::COUPLINGS { out.e_net[k] = watch::e_net(s, w, k) as f32; }
        let d = s.car.delivered;
        loaded = loaded && sample.wheels[rig::REAR_LEFT].normal_force + sample.wheels[rig::REAR_RIGHT].normal_force > 100.0;
        if loaded {
            out.loaded++;
            rear_torque += d.wheels[rig::REAR_LEFT] + d.wheels[rig::REAR_RIGHT];
            all_torque += d.wheels[rig::REAR_LEFT] + d.wheels[rig::REAR_RIGHT] + d.wheels[rig::FRONT_LEFT] + d.wheels[rig::FRONT_RIGHT];
        }
    }
    out.unloaded = !loaded;
    out.rear = if all_torque > 0.0 { rear_torque / all_torque } else { 0.0 };
    out.watch = w;
    return out;
}

// A front and rear split of grip over the ground of `config`, the rear axle on dry (0.9) behind the seam and
// the front on `front` ahead of it.
fn front_rear_scenario(r: rig::Rig, config: scenario::Config, front: f32) -> scenario::Scenario {
    var c = config;
    c.ground_friction = 0.0;
    let s = scenario::at_rest(r, c);
    let rear_slab = scenario::add_slab(s, float3 { 0.0, -0.5 + scenario::SLAB_RAISE, 0.5 * (SEAM - 200.0) },
                                       float3 { 20.0, 0.5, 0.5 * (SEAM + 200.0) }, 0.9, physics::quat_identity);
    let front_slab = scenario::add_slab(s, float3 { 0.0, -0.5 + scenario::SLAB_RAISE, 0.5 * (SEAM + 200.0) },
                                        float3 { 20.0, 0.5, 0.5 * (200.0 - SEAM) }, front, physics::quat_identity);
    return s;
}

// G4b (d): the rear axle on dry and the front on ice (0.12) or nothing (0.0), full throttle from rest, the open
// differential, at 240 and 60 Hz; the window is strict, and the rear's share is gated while its wheels are loaded.
// It runs twice: with the box held in first gear, which isolates the coupling's settling from the gearbox, and with the
// shifting drivetrain, whose first shift's clutch closes inside the 60 Hz window and so adds its own transient.
//  - Calibration (Coulomb tyre): with the coupling the gripping rear axle takes over 70 % of the shaft's torque
//    (probe 91.1 and 92.2 % at 240 Hz, 89.0 and 88.5 % at 60 Hz, against 50.0 % bypassed).
//  - Numerical envelope, the prop shafts' speed difference:
//    - peak: under 15 rad/s at 240 Hz (probe 6.19 and 7.23); at 60 Hz under 35 rad/s (25.89 and 31.23 before step 5's
//      launch revs, 32.93 with them on ice), and under 36 with no front grip, 35.685 held in first and shifting alike
//      (the owner's answer of 2026-12-17, sheet question fr-peak-36, approve-36: the launch revs' 1015 N m at the
//      wheels in first gear exceeds the 35);
//    - end: under 2 rad/s (0.75 and 1.10 before the launch revs; at 240 Hz 0.01 and 0.01 held in first and 0.08 and
//      0.03 shifting; at 60 Hz 0.17 and 0.42 held in first), except the 60 Hz shifting run, below;
//    - the coupling's net energy is at most 0.01 J (it only dissipates: -27 to -669 J) and no step's estimated work
//      exceeds 0.01 J.
//  - Quarantine, waiting on the owner (sheet question fr-shifting-end, /opt/coding/share/darg/s5a-shift-end): the 60 Hz
//    end difference of the shifting drivetrain is 3.69 and 2.54 rad/s against 2, the first shift's clutch reapplying
//    inside the strict window's last steps. It is expected over 2 and at most its pin (`harness::quarantined`), so it
//    fails the day it passes the bound or grows.
// The same run with the coupling bypassed fails these bounds (the isolated mutation), which is checked here too.
fn splits_the_grip_front_and_rear(r: rig::Rig, hz: i64) {
    splits_the_grip(one_gear(r, r.drive.ratios[0]), "held in 1st", false, hz);
    splits_the_grip(r, "shifting", true, hz);
}

// The most the shifting drivetrain's 60 Hz end difference may measure while it waits on the owner, rad/s, with front
// grip 0.12 and 0.0: 3.69 and 2.54 with a small margin.
let FR_SHIFTING_END_PIN: f64[2] = [3.75, 2.6];

// The owner's bound of 2026-12-17 (sheet question fr-peak-36, approve-36) on the 60 Hz peak with no front grip, rad/s.
let NO_FRONT_GRIP_REACH_60: f32 = 36.0;

fn splits_the_grip(first: rig::Rig, drivetrain: const u8[:], shifting: bool, hz: i64) {
    let grips: f32[2] = [0.12, 0.0];
    let reach: f32    = if hz == 240 { 15.0 } else { 35.0 };
    for front, k in grips {
        var s = front_rear_scenario(first, at_rate(hz), front);
        defer scenario::destroy(s);
        let w = window_run(s, FULL_THROTTLE, 1.5);
        let label = str("front ", front, ", ", hz, " Hz, ", drivetrain);
        harness::check(str("G4b d: the window holds steps with the rear axle loaded, ", label), w.loaded > 0);
        watch::expect_torques(str("d, ", label), w.watch);
        harness::check(str("G4b d: the rear axle's share of the torque while loaded is over 70 %, ", label), w.rear > 0.7);
        let no_front_grip_at_60 = hz == 60 && front == 0.0;
        harness::within(str("G4b d: the largest prop shaft speed difference, rad/s, ", label), w.watch.max_dw[watch::CENTRE], 0.0,
                        if no_front_grip_at_60 { NO_FRONT_GRIP_REACH_60 } else { reach });
        let end = w.watch.end_dw[watch::CENTRE];
        let end_name = str("G4b d: the prop shaft speed difference at the end, rad/s, ", label);
        if hz == 60 && shifting {
            harness::quarantined(end_name, "fr-shifting-end", end, 2.0, FR_SHIFTING_END_PIN[k]);
        } else {
            harness::within(end_name, end, 0.0, 2.0);
        }
        harness::within(str("G4b d: the centre coupling's net energy, J, ", label), w.e_net[watch::CENTRE], -1.0e6, 0.01);
        harness::within(str("G4b d: the centre coupling's largest step's estimated work, J, ", label), w.watch.max_step_e[watch::CENTRE], -1.0e6, 0.01);
        harness::measure(str("G4b d: speed at the window's end, km/h, ", label), w.speed * 3.6);

        var cut = front_rear_scenario(scenario::uncoupled(first), at_rate(hz), front);
        defer scenario::destroy(cut);
        let m = window_run(cut, FULL_THROTTLE, 1.5);
        harness::check(str("G4b d: bypassing the coupling fails the speed difference and the torque share, ", label),
                       m.watch.max_dw[watch::CENTRE] > reach && m.rear < 0.7);
    }
}

// A car at rest with its front axle overhanging the end of the ground: the ground ends at the seam, the rear axle
// standing on it and the front wheels over nothing.
fn overhang_scenario(r: rig::Rig, config: scenario::Config) -> scenario::Scenario {
    var c = scenario::uniform(config, "asphalt_dry");
    c.ground_length = scenario::GROUND_BEHIND + SEAM;
    return scenario::at_rest(r, c);
}

// G4b (d), the overhang: full throttle for 0.4 s with the front axle off the ground's end. The front wheels have
// nothing to push and the car noses down, unloading the rear (the rear's normal force falls to nothing a third
// of the way into the run), so the coupling carries a second transient as it unwinds. These are scenario
// envelopes, measured: the prop shafts' speed difference peaks under 15 rad/s at 240 Hz (probe 7.43) and 40 rad/s at
// 60 Hz (32.36) and ends under 2.5 (1.04) and under 15 and half the peak (11.07, 0.34 of it); the rear takes over
// 70 % of the torque while loaded (91.1 %, 95.0 %).
fn overhangs(r: rig::Rig, hz: i64) {
    let reach: f32 = if hz == 240 { 15.0 } else { 40.0 };
    var s = overhang_scenario(r, at_rate(hz));
    defer scenario::destroy(s);
    let w = window_run(s, FULL_THROTTLE, 0.4);
    let label = str("overhang, ", hz, " Hz");
    harness::check(str("G4b d: the window holds steps with the rear axle loaded, ", label), w.loaded > 0);
    harness::check(str("G4b d: the run lasts the whole 0.4 s, ", label), w.steps == (0.4 / s.config.step + 0.5) as i64);
    harness::check(str("G4b d: the rear axle's load falls away in it, ", label), w.unloaded);
    watch::expect_torques(str("d, ", label), w.watch);
    harness::check(str("G4b d: the rear axle's share of the torque while loaded is over 70 %, ", label), w.rear > 0.7);
    harness::within(str("G4b d: the largest prop shaft speed difference, rad/s, ", label), w.watch.max_dw[watch::CENTRE], 0.0, reach);
    harness::within(str("G4b d: the prop shaft speed difference at the end, rad/s, ", label), w.watch.end_dw[watch::CENTRE], 0.0, if hz == 240 { 2.5 } else { 15.0 });
    harness::check(str("G4b d: it ends under half its peak, ", label), w.watch.end_dw[watch::CENTRE] <= 0.5 * w.watch.max_dw[watch::CENTRE]);
    harness::within(str("G4b d: the centre coupling's net energy, J, ", label), w.e_net[watch::CENTRE], -1.0e6, 0.01);
    harness::within(str("G4b d: the centre coupling's largest step's estimated work, J, ", label), w.watch.max_step_e[watch::CENTRE], -1.0e6, 0.01);

    var cut = overhang_scenario(scenario::uncoupled(r), at_rate(hz));
    defer scenario::destroy(cut);
    let m = window_run(cut, FULL_THROTTLE, 0.4);
    harness::check(str("G4b d: bypassing the coupling fails the speed difference and the torque share, ", label),
                   m.watch.max_dw[watch::CENTRE] > reach && m.rear < 0.7);
}

// --- (e) lock and coupling stress ----------------------------------------------------------------------------

// A run of the locked differential's three couplings, step by step: the time after each step, each coupling's speed
// difference after it and the coupling's net energy after it (three values a step, in the order of FRONT_LOCK,
// REAR_LOCK, CENTRE).
root struct Series {
    time: f32[>..] = [],
    dw:   f32[>..] = [],
    net:  f32[>..] = [],
}

// One watched step of `s` under `c`, recorded in `series`; the first is the state before.
fn series_step(s: scenario::Scenario&, w: watch::Watch&, series: Series&, c: car::Controls) {
    watch::watched_step(s, w, c);
    series.time.push(scenario::time(s));
    for k in watch::COUPLINGS {
        series.dw.push(watch::mismatch(s.car, k));
        series.net.push(watch::e_net(s, w, k) as f32);
    }
}

// The largest speed difference of coupling `k` over the steps that ended from `from` to `to` seconds, both
// included, and the last one in that span.
fn dw_between(series: Series&, k: i64, from: f32, to: f32) -> float2 {
    var out = float2 { 0.0, 0.0 };
    for i in series.time.len {
        guard series.time[i] >= from - 1.0e-4 && series.time[i] <= to + 1.0e-4 else { continue; }
        out = float2 { max(out.x, series.dw[i * watch::COUPLINGS + k]), series.dw[i * watch::COUPLINGS + k] };
    }
    return out;
}

// The largest speed difference of coupling `k` over the whole series.
fn dw_max(series: Series&, k: i64) -> f32 {
    return dw_between(series, k, 0.0, 1.0e9).x;
}

// The net energy of coupling `k` at the end of the series, J.
fn net_end(series: Series&, k: i64) -> f32 {
    return series.net[series.net.len - watch::COUPLINGS + k];
}

// Whether lock `k` is at its torque limit on the last step.
fn saturated(c: car::Car, k: i64) -> bool {
    guard k != watch::CENTRE else { return false; }
    return abs(c.delivered.locks[k]) >= c.rig.driveline.axle_lock_max_torque * 0.999;
}

// The rig with the locked differentials, the stress tests' own.
fn locked_rig(r: rig::Rig) -> rig::Rig {
    return scenario::with_differential(r, tuning::Differential.Locked);
}

// The bounds of one stress scenario at one rate: the most each coupling's speed difference may reach, in the order
// of the watch's couplings (front lock, rear lock, centre).
struct Reach { front: f32, rear: f32, centre: f32 }

fn expect_envelope(name: const u8[:], series: Series&, reach: Reach) {
    let bounds = [reach.front, reach.rear, reach.centre];
    for k in watch::COUPLINGS {
        harness::within(str("G4b e: ", name, ": coupling ", watch::COUPLING_NAMES[k], "'s largest speed difference, rad/s"), dw_max(series, k), 0.0, bounds[k]);
        harness::within(str("G4b e: ", name, ": coupling ", watch::COUPLING_NAMES[k], "'s net energy, J"), net_end(series, k), -1.0e6, watch::NET_ENERGY_BOUND);
    }
}

// (i) A car rolling at 60 km/h on ice (0.12) left and dry (0.9) right, the differentials locked, under the full
// pedal for 2 s: the couplings stay engaged under the brakes (mechanical engagement: each coupling passed torque
// on the way, none cleared), and their speed differences and energy stay inside the envelopes (240 Hz: each under
// 4 rad/s; 60 Hz: the locks under 12, the centre under 15). Probe: 240 Hz 2.02, 1.88, 1.16; 60 Hz 8.83, 6.84, 6.95,
// braked with engine braking in a held gear. The 60 Hz centre bound of 15 is provisional, for the owner: the
// centre reaches 12.59 rad/s without engine braking and 12.92 with it, at step 62, the step the front left wheel
// crosses the slab seam, so the cause is the yaw-induced grip transition there and not the engine braking or the
// shifting; the 12 the other couplings keep was hoped for the centre too.
fn brakes_on_split_grip(r: rig::Rig, hz: i64) {
    var s = scenario::rolling(locked_rig(r), slabs_only_at(hz), 60.0 / 3.6);
    defer scenario::destroy(s);
    let _ = scenario::add_split(s, 0.12, 0.9, -200.0, 200.0);
    var w = watch::watch_for(s.config);
    var series = Series {};
    var engaged = true;
    for _ in (2.0 / s.config.step + 0.5) as i64 {
        series_step(s, w, series, FULL_BRAKE);
        engaged = engaged && s.car.locks[0].active && s.car.locks[1].active && s.car.links[0].active;
    }
    let name = str("split-grip braking, ", hz, " Hz");
    harness::check(str("G4b e: ", name, ": every coupling stays engaged under the pedal"), engaged);
    harness::check(str("G4b e: ", name, ": finite"), motion::finite(scenario::sample(s)));
    watch::expect_torques(name, w);
    if hz == 240 { expect_envelope(name, series, Reach { front: 4.0, rear: 4.0, centre: 4.0 }); }
    else { expect_envelope(name, series, Reach { front: 12.0, rear: 12.0, centre: 15.0 }); }
    watch::expect_steps_under(name, w, 0.01);
}

fn slabs_only_at(hz: i64) -> scenario::Config {
    var c = at_rate(hz);
    c.ground_friction = 0.0;
    return c;
}

fn all_grounded(sample: scenario::Sample) -> bool {
    for i in rig::CORNERS { guard sample.wheels[i].grounded else { return false; } }
    return true;
}

// (ii) A pit under the left wheels: the ground ends at z = 4 m, the right half continues, and the left half
// resumes at z = 6.5 m, so the left wheels cross a 2.5 m gap (a bottomless pit's width) at 50 km/h, coasting, the
// differentials locked, and land on its far lip. Both left wheels become airborne inside the pit's extent, for
// at least 5 sampled steps each (240 Hz: probe 35 and 35; 60 Hz: 8 and 9) and the car lands past it and recovers.
//  - Numerical envelopes: the largest speed difference of the front lock, the rear lock and the centre coupling
//    (240 Hz: 16, 10 and 30 rad/s, probe 5.10, 7.70, 13.21; 60 Hz: 30, 30 and 45, probe 11.80, 22.29, 38.11), and over
//    the inclusive settling window from 2.0 to 2.5 s the largest and the last of each under 0.5 rad/s, both left
//    wheels grounded on every step of it.
//  - The estimated work of a single step, in two classes. Inside the impact response of the far lip: at most 1 J
//    (240 Hz) or 6 J (60 Hz). That window is 35 ms and at least two steps long and is started, and extended per
//    step, by a left wheel whose hub is from 6.0 to 8.5 m along that lands (it was airborne and is grounded) or
//    presses over 15 kN; the +0.77 J and +4.95 J steps the probe had are the zero-order-hold's estimate of the
//    work of an impact that reverses a wheel's vertical speed inside one step, which is not a coupling that gives
//    energy. No step of the settling window is in it. Everywhere else: at most 0.01 J, as in every other scenario;
//    the one 60 Hz step of the centre coupling at the near edge that needed 0.05 J (0.043 J) is gone with engine
//    braking, that coupling's steps there all giving up energy.
//  - The owner's answer of 2026-12-17 (sheet question front-lock-3j, approve-3j): at 240 Hz the front lock's bound is 3 J
//    inside the impact window, for the front lock alone. With the car's engine braking (coasting is full engine
//    braking) its largest step there is 2.49 J, 0.45 J without it; the rear lock's is 1.00 J (0.28 without it) and
//    the centre's 0.17 J (none), both under the 1 J they keep.
fn crosses_a_pit(r: rig::Rig, hz: i64) {
    var c = scenario::uniform(at_rate(hz), "asphalt_dry");
    c.ground_length = scenario::GROUND_BEHIND + 4.0;
    var s = scenario::rolling(locked_rig(r), c, 50.0 / 3.6);
    defer scenario::destroy(s);
    let _ = scenario::add_slab(s, float3 { -200.0, -1.0, 254.0 }, float3 { 200.0, 1.0, 250.0 }, 0.9, physics::quat_identity);
    let _ = scenario::add_slab(s, float3 { 200.0, -1.0, 256.25 }, float3 { 200.0, 1.0, 249.75 }, 0.9, physics::quat_identity);
    var w = watch::watch_for(s.config);
    var series = Series {};
    var airborne = [0, 0];
    var previous = scenario::sample(s);
    var impact_until: f32 = -1.0;
    var impact_steps = 0;
    var settle_impacts = 0;
    var settle_airborne = 0;
    var worst_ordinary = [-1.0e9; watch::COUPLINGS];
    var worst_inside = [-1.0e9; watch::COUPLINGS];
    let hold = max(0.035, 2.0 * s.config.step);
    let left = [rig::FRONT_LEFT, rig::REAR_LEFT];
    for _ in (2.5 / s.config.step + 0.5) as i64 {
        series_step(s, w, series, car::COASTING);
        let sample = scenario::sample(s);
        let time = scenario::time(s);
        let settling = time >= 2.0 - 1.0e-4 && time <= 2.5 + 1.0e-4;
        for j in 2 {
            let hub = sample.wheels[left[j]].hub.z;
            if hub >= 4.0 && hub <= 6.5 && !sample.wheels[left[j]].grounded { airborne[j]++; }
            if settling && !sample.wheels[left[j]].grounded { settle_airborne++; }
            let landed = !previous.wheels[left[j]].grounded && sample.wheels[left[j]].grounded;
            if hub >= 6.0 && hub <= 8.5 && (landed || sample.wheels[left[j]].normal_force > 15000.0) {
                impact_until = max(impact_until, time + hold);
            }
        }
        let inside = time <= impact_until + 1.0e-4;
        if inside { impact_steps++; }
        if inside && settling { settle_impacts++; }
        for k in watch::COUPLINGS {
            let e = w.last_step_e[k];
            if inside { worst_inside[k] = max(worst_inside[k], e); }
            else { worst_ordinary[k] = max(worst_ordinary[k], e); }
        }
        previous = sample;
    }
    let name = str("pit, ", hz, " Hz");
    let last = scenario::sample(s);
    harness::check(str("G4b e: ", name, ": finite, and every wheel is back on the ground at the end"),
                   motion::finite(last) && all_grounded(last));
    harness::within(str("G4b e: ", name, ": the front left wheel's airborne steps inside the pit's extent"), airborne[0], 5, 100000);
    harness::within(str("G4b e: ", name, ": the rear left wheel's airborne steps inside the pit's extent"), airborne[1], 5, 100000);
    harness::check(str("G4b e: ", name, ": the car is past the pit at the end"), last.at.p.z > 8.5);
    harness::check(str("G4b e: ", name, ": both left wheels are grounded on every step from 2.0 to 2.5 s"), settle_airborne == 0);
    watch::expect_torques(name, w);
    if hz == 240 { expect_envelope(name, series, Reach { front: 16.0, rear: 10.0, centre: 30.0 }); }
    else { expect_envelope(name, series, Reach { front: 30.0, rear: 30.0, centre: 45.0 }); }
    for k in watch::COUPLINGS {
        let label = str("G4b e: ", name, ": coupling ", watch::COUPLING_NAMES[k], "'s ");
        let settle = dw_between(series, k, 2.0, 2.5);
        harness::within(str(label, "largest speed difference from 2.0 to 2.5 s, rad/s"), settle.x, 0.0, 0.5);
        harness::within(str(label, "last speed difference, rad/s"), settle.y, 0.0, 0.5);
        harness::within(str(label, "largest ordinary step, J"), worst_ordinary[k], -1.0e9, watch::STEP_ENERGY_BOUND);
        let impact_bound: f32 = if hz == 240 { if k == watch::FRONT_LOCK { 3.0 } else { 1.0 } } else { 6.0 };
        harness::within(str(label, "largest step inside the impact response, J"), worst_inside[k], -1.0e9, impact_bound);
    }
    harness::measure(str("G4b e: ", name, ": steps in the impact window"), impact_steps);
    harness::check(str("G4b e: ", name, ": the impact window admits no step from 2.0 to 2.5 s"), settle_impacts == 0);
}

// Gives the tyres of the wheels `corners` the friction `friction`.
fn set_tyres(c: car::Car, corners: i64[:], friction: f32) {
    for i in corners { set_friction(c.wheels[i].body, friction); }
}

let LEFT_TYRES:  i64[2] = [rig::FRONT_LEFT, rig::REAR_LEFT];
let RIGHT_TYRES: i64[2] = [rig::FRONT_RIGHT, rig::REAR_RIGHT];

// (iii) A reversal under contact, the locked differentials: from rest at full throttle for 1 s with the left tyres
// on ice (0.12) against the right's dry (0.9), then the grip swaps sides in one step and the full pedal comes down,
// for another second. The couplings' speed differences stay inside the envelopes (240 Hz: the locks under 8 and
// the centre under 5 rad/s, probe 3.72, 5.18, 2.34; 60 Hz: 35 and 15, probe 21.25, 29.38, 9.56).
fn reverses_under_contact(r: rig::Rig, hz: i64) {
    var s = scenario::at_rest(locked_rig(r), scenario::uniform(at_rate(hz), "asphalt_dry"));
    defer scenario::destroy(s);
    let dry = r.corners[rig::FRONT_LEFT].tyre.friction;
    set_tyres(s.car, LEFT_TYRES, dry * 0.12 / 0.9);
    var w = watch::watch_for(s.config);
    var series = Series {};
    let steps = (1.0 / s.config.step + 0.5) as i64;
    for _ in steps { series_step(s, w, series, FULL_THROTTLE); }
    set_tyres(s.car, LEFT_TYRES, dry);
    set_tyres(s.car, RIGHT_TYRES, dry * 0.12 / 0.9);
    for _ in steps { series_step(s, w, series, FULL_BRAKE); }
    let name = str("grip swap and full pedal, ", hz, " Hz");
    harness::check(str("G4b e: ", name, ": finite"), motion::finite(scenario::sample(s)));
    watch::expect_torques(name, w);
    if hz == 240 { expect_envelope(name, series, Reach { front: 8.0, rear: 8.0, centre: 5.0 }); }
    else { expect_envelope(name, series, Reach { front: 35.0, rear: 35.0, centre: 15.0 }); }
    watch::expect_steps_under(name, w, 0.01);
}

// (iv) Torque saturation and its release, at both rates: the locks may hold only 300 N m (the centre coupling's
// limit is its own), the left tyres on nothing (0.0) and the right dry from rest at full throttle for 1.5 s, so the
// locks sit at their limit while the left wheels race (probe: 358 of 360 steps at 240 Hz and 88 of 90 at 60 Hz,
// the speed difference 175 rad/s); then the grip is restored and the car coasts for 1.5 s. From 0.5 to 1.5 s after
// the release (the inclusive window) every coupling's speed difference stays under 0.5 rad/s at 240 Hz (probe
// 0.0038, 0.0035, 0.0049) and 1.0 at 60 Hz (0.71, 0.70, 0.64), and nothing rebounds.
fn saturates_and_releases(r: rig::Rig, hz: i64) {
    var limited = locked_rig(r);
    limited.driveline.axle_lock_max_torque = 300.0;
    var s = scenario::at_rest(limited, scenario::uniform(at_rate(hz), "asphalt_dry"));
    defer scenario::destroy(s);
    let dry = r.corners[rig::FRONT_LEFT].tyre.friction;
    set_tyres(s.car, LEFT_TYRES, 0.0);
    var w = watch::watch_for(s.config);
    var series = Series {};
    let steps = (1.5 / s.config.step + 0.5) as i64;
    var pinned = [0, 0];
    var capped = [0.0, 0.0];
    for _ in steps {
        series_step(s, w, series, FULL_THROTTLE);
        for a in car::AXLES {
            if saturated(s.car, a) { pinned[a]++; }
            capped[a] = max(capped[a], watch::mismatch(s.car, a));
        }
    }
    let release = scenario::time(s);
    set_tyres(s.car, LEFT_TYRES, dry);
    for _ in steps { series_step(s, w, series, car::COASTING); }
    let name = str("saturation and release, ", hz, " Hz");
    harness::check(str("G4b e: ", name, ": finite"), motion::finite(scenario::sample(s)));
    for a in car::AXLES {
        harness::within(str("G4b e: ", name, ": the ", watch::COUPLING_NAMES[a], " lock is at its limit for most of the first 1.5 s, steps of ", steps),
                        pinned[a], 0.8 * steps as f32, steps);
        harness::measure(str("G4b e: ", name, ": the ", watch::COUPLING_NAMES[a], " lock's speed difference at the cap, rad/s"), capped[a]);
    }
    let reach: f32 = if hz == 240 { 0.5 } else { 1.0 };
    for k in watch::COUPLINGS {
        let after = dw_between(series, k, release + 0.5, release + 1.5);
        harness::within(str("G4b e: ", name, ": coupling ", watch::COUPLING_NAMES[k], "'s largest speed difference from 0.5 to 1.5 s after release, rad/s"), after.x, 0.0, reach);
        harness::within(str("G4b e: ", name, ": coupling ", watch::COUPLING_NAMES[k], "'s last speed difference, rad/s"), after.y, 0.0, reach);
        harness::within(str("G4b e: ", name, ": coupling ", watch::COUPLING_NAMES[k], "'s net energy, J"), net_end(series, k), -1.0e6, watch::NET_ENERGY_BOUND);
    }
    watch::expect_torques(name, w);
    watch::expect_steps_under(name, w, 0.01);
}
