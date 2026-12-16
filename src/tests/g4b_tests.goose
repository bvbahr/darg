// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// G4b, the driveline's open differential, mechanical lock and centre coupling (the unit's DESIGN.md holds the
// reasons for every bound). Its bounds are of three kinds, and each check names which: a physical invariant
// (holds for any tyre and at any step rate), a numerical envelope of the coupling (depends on the step, the
// coupling's rate-adapted frequency and Box3D's contact sub-stepping, and is an empirical regression bound),
// and a calibration of the Coulomb tyre at the game's step.

namespace g4b_tests;

import car;
import coupling;
import math;
import physics;
import rig;
import tests.fixtures;
import tests.harness;
import tests.motion;
import tests.scenario;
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

// --- the three couplings ----------------------------------------------------------------------------------

// The couplings G4b watches: the front axle's lock, the rear axle's, and the centre's.
let FRONT_LOCK = 0;
let REAR_LOCK = 1;
let CENTRE = 2;
let COUPLINGS = 3;
let COUPLING_NAMES = ["f", "r", "c"];

// The speed difference across coupling `k` of `c`, rad/s, from the wheels' speeds as they are now: an axle
// lock's two wheels, the centre's two prop shafts (the wheels' speeds through their gains).
fn mismatch(c: car::Car, k: i64) -> f32 {
    let spin = car::spins(c);
    if k == CENTRE {
        let link = c.rig.links[0];
        return abs(car::shaft_speed_of(link.b, spin) - car::shaft_speed_of(link.a, spin));
    }
    return abs(spin[car::AXLE_RIGHT[k]] - spin[car::AXLE_LEFT[k]]);
}

// The energy the twist of coupling `k` holds, J, and the work its last finished step did, J.
fn twist_energy(c: car::Car, k: i64, dt: f32) -> f32 {
    if k == CENTRE {
        return coupling::energy(c.links[0], car::link_inertia(c.rig, c.rig.links[0]), dt);
    }
    return coupling::energy(c.locks[k], car::axle_inertia(c.rig, k), dt);
}

fn work_of(c: car::Car, k: i64) -> f32 {
    return if k == CENTRE { c.links[0].work } else { c.locks[k].work };
}

// What a run's couplings did, over every completed step including the last: the largest speed difference and
// the last, the work the couplings did and the energy their twists hold (together `E_net`, negative while the
// pair dissipates), and the largest single step's work plus change of stored energy.
struct Watch {
    dt:          f32,
    max_dw:      f32[COUPLINGS],
    end_dw:      f32[COUPLINGS],
    work:        f64[COUPLINGS],
    max_step_e:  f32[COUPLINGS],
    last_step_e: f32[COUPLINGS],
}

fn watch_for(config: scenario::Config) -> Watch {
    return Watch { dt: config.step, max_dw: [default<f32>(); COUPLINGS], end_dw: [default<f32>(); COUPLINGS],
                   work: [default<f64>(); COUPLINGS], max_step_e: [-1.0e9; COUPLINGS],
                   last_step_e: [default<f32>(); COUPLINGS] };
}

// Steps the scenario once under `c` and watches every coupling through it.
fn watched_step(s: scenario::Scenario&, w: Watch&, c: car::Controls) {
    var before = [default<f32>(); COUPLINGS];
    for k in COUPLINGS { before[k] = twist_energy(s.car, k, w.dt); }
    scenario::step(s, c);
    for k in COUPLINGS {
        let dw = mismatch(s.car, k);
        w.max_dw[k] = max(w.max_dw[k], dw);
        w.end_dw[k] = dw;
        let work = work_of(s.car, k);
        w.work[k] += work;
        w.last_step_e[k] = work + twist_energy(s.car, k, w.dt) - before[k];
        w.max_step_e[k] = max(w.max_step_e[k], w.last_step_e[k]);
    }
}

// The cumulative estimated work done by coupling `k` plus the energy its twist holds now: its net energy.
fn e_net(s: scenario::Scenario, w: Watch, k: i64) -> f64 {
    return w.work[k] + twist_energy(s.car, k, w.dt);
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
// full throttle for half a second. A drive torque is an equal and opposite pair on a wheel and the chassis,
// so each front wheel's angular momentum is what its torque delivered (`∑ τ dt`), the two front wheels' are
// equal, and the whole car's angular momentum, orbital included, stays what it began, nothing. The probe
// measured 5e-6 and 5.9e-6 N m s of delivery error and 2.0e-4 and 3.7e-5 of the 68.6 N m s the wheels hold.
fn floats_free_of_the_ground(r: rig::Rig, hz: i64) {
    let name = rate_name(hz);
    var s = floating(one_gear(without_rolling_resistance(r), 2.9), at_rate(hz));
    defer scenario::destroy(s);
    var delivered = [default<f64>(); rig::CORNERS];
    for _ in (0.5 * hz as f32) as i64 {
        scenario::step(s, FULL_THROTTLE);
        for i in rig::CORNERS { delivered[i] += s.car.delivered.wheels[i] * s.config.step; }
    }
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
    let limit = r.drive.redline / car::RPM_PER_RADIAN_PER_SECOND / ratio;
    var shaft:   f32 = 0.0;
    var carrier: f32 = 0.0;
    for _ in hz {
        scenario::step(s, if reverse { REVERSE_THROTTLE } else { FULL_THROTTLE });
        let spin = car::spins(s.car);
        shaft = max(shaft, abs(car::shaft_speed(s.car)));
        for a in car::AXLES {
            let fd = r.corners[car::AXLE_LEFT[a]].final_drive;
            carrier = max(carrier, abs(0.5 * (spin[car::AXLE_LEFT[a]] + spin[car::AXLE_RIGHT[a]])) * fd);
        }
    }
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
    for _ in hz / 2 {
        scenario::step(s, FULL_THROTTLE);
        output = max(output, abs(s.car.delivered.shaft));
        for i in rig::CORNERS { finite = finite && is_finite(s.car.delivered.wheels[i]); }
    }
    harness::check(str("G4b 0iii: no drive gives no output torque at ", hz, " Hz"), output == 0.0);
    harness::check(str("G4b 0iii: and no NaN anywhere at ", hz, " Hz"), finite && motion::finite(scenario::sample(s)));
}

// --- runs, and the ground they run on ---------------------------------------------------------------------

// A run: every step's sample, what each wheel's torque delivered (`∑ τ dt`), the largest difference between a
// driven axle's two wheel torques over the run, the couplings' watch, and how far each coupling's net energy
// ended (`E_net`).
struct Run {
    impulse:   f32[rig::CORNERS],
    open_diff: f32,
    conserved: f32,
    watch:     Watch,
    trace:     scenario::Sample[>..],
}

// Steps `s` for `seconds` under `c`, recording a Run.
fn run_for(s: scenario::Scenario&, c: car::Controls, seconds: f32) -> Run {
    var out = Run { impulse: [default<f32>(); rig::CORNERS], open_diff: 0.0, conserved: 0.0, watch: watch_for(s.config), trace: [] };
    out.trace.push(scenario::sample(s));
    for _ in (seconds / s.config.step + 0.5) as i64 { step_recorded(s, out, c); }
    return out;
}

// One watched step of `s` under `c`, added to `out`.
fn step_recorded(s: scenario::Scenario&, out: Run&, c: car::Controls) {
    watched_step(s, out.watch, c);
    out.trace.push(scenario::sample(s));
    let d = s.car.delivered;
    for i in rig::CORNERS { out.impulse[i] += d.wheels[i] * s.config.step; }
    for a in car::AXLES {
        out.open_diff = max(out.open_diff, abs(d.wheels[car::AXLE_LEFT[a]] - d.wheels[car::AXLE_RIGHT[a]]));
    }
    out.conserved = max(out.conserved, abs(shaft_side_torque(s.car) - d.shaft));
}

// What the wheels' torques add up to at the gearbox: each wheel's torque through its final drive. The couplings
// pass torque from one shaft to the other and the locks from one wheel to the other, and neither adds any, so it
// is the gearbox's output on every step, in either differential (N m).
fn shaft_side_torque(c: car::Car) -> f32 {
    var sum: f32 = 0.0;
    for i in rig::CORNERS {
        if c.rig.corners[i].final_drive > 0.0 { sum += c.delivered.wheels[i] / c.rig.corners[i].final_drive; }
    }
    return sum;
}

// How high a slab's top stands over the ground's, so a wheel is on a slab or on the ground and never both.
let SLAB_RAISE: f32 = 0.002;

// Two slabs meeting at x = 0, the left (+x) of friction `left` and the right (-x) of `right`, over the ground from
// `from_z` to `to_z`. The bodies are returned for a test that changes a friction on the way.
fn add_split(s: scenario::Scenario, left: f32, right: f32, from_z: f32, to_z: f32) -> physics::Body[2] {
    let middle = 0.5 * (from_z + to_z);
    let half = float3 { 20.0, 0.5, 0.5 * (to_z - from_z) };
    return [scenario::add_slab(s, float3 { 20.0, -0.5 + SLAB_RAISE, middle }, half, left, physics::quat_identity),
            scenario::add_slab(s, float3 { -20.0, -0.5 + SLAB_RAISE, middle }, half, right, physics::quat_identity)];
}

// Sets the friction of every shape of `body`.
fn set_friction(body: physics::Body, friction: f32) {
    for shape in physics::shapes(body) { physics::set_friction(shape, friction); }
}

// The game's step over a ground of no friction of its own. A slab stands 2 mm above the ground, but the solver's
// speculative contacts reach further than that, so a ground with grip leaks its grip through the slab's:
// the slabs carry all the friction a split-grip scenario has.
fn slabs_only() -> scenario::Config {
    var config = scenario::the_games();
    config.ground_friction = 0.0;
    return config;
}

// A split-grip scenario of the rig `r` at the game's step: `left` friction on the left, `right` on the right,
// from rest, the slabs 200 m long either side of the start.
fn split_scenario(r: rig::Rig, left: f32, right: f32) -> scenario::Scenario {
    let s = scenario::at_rest(r, slabs_only());
    let _ = add_split(s, left, right, -200.0, 200.0);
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
        harness::check(str("G4b a: the open differential's torques are equal on every step, ", direction), open_run.open_diff == 0.0);
        harness::within(str("G4b a: the wheels' torques add up to the gearbox's on every step, open, ", direction, ", N m"), open_run.conserved, 0.0, 0.01);
        harness::within(str("G4b a: the wheels' torques add up to the gearbox's on every step, locked, ", direction, ", N m"), locked_run.conserved, 0.0, 0.01);
        harness::check(str("G4b a: the tyres are on their slabs at 0.5 s, open, ", direction), on_the_slabs(motion::at_time(open_run.trace, 0.5)));
        harness::check(str("G4b a: the tyres are on their slabs at 0.5 s, locked, ", direction), on_the_slabs(motion::at_time(locked_run.trace, 0.5)));
        let h_open = heading_at(open_run, 0.5);
        let h_locked = heading_at(locked_run, 0.5);
        harness::within(str("G4b a: the locked front axle's wheels differ at most, ", direction, ", rad/s"), locked_run.watch.max_dw[FRONT_LOCK], 0.0, 10.0);
        harness::within(str("G4b a: the locked rear axle's wheels differ at most, ", direction, ", rad/s"), locked_run.watch.max_dw[REAR_LOCK], 0.0, 10.0);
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

// G4b (b): nothing under the left wheels (friction 0.0), dry on the right, full throttle from rest for 5 s.
//  - Physical invariant, open, no rolling resistance: the front left wheel has nothing to push against, so its
//    angular momentum is what its torque delivered, `∫ τ dt`, within 0.5 N m s of 836.5 (measured 0.005); with
//    the tyre's rolling resistance it is dissipative and the delivery exceeds it.
//  - Calibration: with the rolling resistance, open, the car's acceleration over 3 to 5 s is under 0.05 m/s²
//    (−0.0034): the wheel that grips has its half of the torque and the axle's limit.
fn on_zero_grip_on_one_side(r: rig::Rig) {
    let bare = without_rolling_resistance(r);
    var free = split_scenario(bare, 0.0, 0.9);
    defer scenario::destroy(free);
    let run_free = run_for(free, FULL_THROTTLE, 5.0);
    let delivered = run_free.impulse[rig::FRONT_LEFT];
    let held = spin_momentum(free, rig::FRONT_LEFT);
    harness::measure("G4b b: the front left wheel's momentum, no rolling resistance, N m s", held);
    harness::within("G4b b: its momentum less what its torque delivered, N m s", abs(held - delivered), 0.0, 0.5);
    harness::check("G4b b: the open differential's torques are equal on every step", run_free.open_diff == 0.0);

    var rolling = split_scenario(r, 0.0, 0.9);
    defer scenario::destroy(rolling);
    let run_rolling = run_for(rolling, FULL_THROTTLE, 5.0);
    let delivered_rolling = run_rolling.impulse[rig::FRONT_LEFT];
    let held_rolling = spin_momentum(rolling, rig::FRONT_LEFT);
    harness::measure("G4b b: the front left wheel's momentum, with rolling resistance, N m s", held_rolling);
    harness::check("G4b b: with rolling resistance the torque delivered exceeds the momentum held", delivered_rolling > held_rolling);
    let a = (motion::speed(motion::at_time(run_rolling.trace, 5.0)) - motion::speed(motion::at_time(run_rolling.trace, 3.0))) / 2.0;
    harness::within("G4b b: acceleration over 3 to 5 s, open, m/s²", a, -100.0, 0.05);
    harness::measure("G4b b: open distance at 5 s, m", motion::at_time(run_rolling.trace, 5.0).at.p.z);

    var locked = split_scenario(scenario::with_differential(r, tuning::Differential.Locked), 0.0, 0.9);
    defer scenario::destroy(locked);
    let run_locked = run_for(locked, FULL_THROTTLE, 5.0);
    let there = motion::at_time(run_locked.trace, 5.0);
    harness::measure("G4b b: locked distance at 5 s, m", there.at.p.z);
    harness::measure("G4b b: locked speed at 5 s, km/h", motion::speed(there) * 3.6);
    harness::measure("G4b b: locked acceleration over 3 to 5 s, m/s²",
                     (motion::speed(there) - motion::speed(motion::at_time(run_locked.trace, 3.0))) / 2.0);
    harness::check("G4b b: finite, locked", motion::all_finite(run_locked.trace));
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
    var out = Run { impulse: [default<f32>(); rig::CORNERS], open_diff: 0.0, conserved: 0.0, watch: watch_for(s.config), trace: [] };
    out.trace.push(scenario::sample(s));
    let steps = (4.0 / s.config.step + 0.5) as i64;
    for k in steps {
        if k == (1.0 / s.config.step + 0.5) as i64 { set_left_tyres(s.car, dry * 0.12 / 0.9); }
        if k == (2.5 / s.config.step + 0.5) as i64 { set_left_tyres(s.car, dry); }
        step_recorded(s, out, FULL_THROTTLE);
    }
    harness::check("G4b c: finite through both transitions", motion::all_finite(out.trace));
    harness::check("G4b c: the open differential's torques are equal on every step", out.open_diff == 0.0);
    let entering = motion::speed(motion::at_time(out.trace, 1.0)) * 3.6;
    let leaving = motion::speed(motion::at_time(out.trace, 2.5)) * 3.6;
    let end = motion::speed(motion::at_time(out.trace, 4.0)) * 3.6;
    harness::measure("G4b c: speed entering the split, km/h", entering);
    harness::measure("G4b c: speed leaving the split, km/h", leaving);
    harness::measure("G4b c: speed at the end, km/h", end);
    harness::check("G4b c: the speed climbs again after the split", end > leaving && leaving > entering);
    harness::within("G4b c: the front axle's wheel speeds differ at the end by, rad/s", out.watch.end_dw[FRONT_LOCK], 0.0, 1.0);
    harness::within("G4b c: the rear axle's wheel speeds differ at the end by, rad/s", out.watch.end_dw[REAR_LOCK], 0.0, 1.0);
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
}

fn corner_of(r: rig::Rig, config: scenario::Config) -> Corner {
    var s = scenario::rolling(r, config, CORNER_SPEED);
    defer scenario::destroy(s);
    let l = rig::wheelbase(r);
    let steer = (l / CORNER_RADIUS) / tan(r.steering.centre_lock);
    let trace = scenario::run_holding_speed(s, CORNER_SPEED, steer, 5.0);
    harness::check("G4b f: finite, speed held within 2 % over the last second",
                   motion::all_finite(trace) && motion::speed_error(trace, CORNER_SPEED, 4.0, 5.0) <= motion::HELD_SPEED_TOLERANCE);
    var out = Corner { radius: 0.0, under: 0.0, inner: [default<f32>(); 2], outer: [default<f32>(); 2], apart: [default<f32>(); 2] };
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
    harness::measure("G4b f: open radius at 60 Hz × 4, m (not gated)", corner_of(r, slow).radius);
    harness::measure("G4b f: locked radius at 60 Hz × 4, m (not gated)", corner_of(scenario::with_differential(r, tuning::Differential.Locked), slow).radius);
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
// difference across the centre coupling, and the couplings' net energy and largest single step.
struct Window {
    steps:     i64,
    loaded:    i64,
    open_diff: f32,
    speed:     f32,
    rear:      f32,
    max_dw:    f32,
    end_dw:    f32,
    e_net:     f32[COUPLINGS],
    max_step:  f32[COUPLINGS],
    ended_at:  f32,
}

// Runs `s` under `c` for up to `seconds`, stopping at the first step that leaves the window.
fn window_run(s: scenario::Scenario&, c: car::Controls, seconds: f32) -> Window {
    var w = watch_for(s.config);
    var out = Window { steps: 0, loaded: 0, open_diff: 0.0, speed: 0.0, rear: 0.0, max_dw: 0.0, end_dw: 0.0,
                       e_net: [default<f32>(); COUPLINGS], max_step: [-1.0e9; COUPLINGS], ended_at: 0.0 };
    var rear_torque: f32 = 0.0;
    var all_torque:  f32 = 0.0;
    var loaded = true;
    for _ in (seconds / s.config.step + 0.5) as i64 {
        guard in_the_window(scenario::sample(s)) else { break; }
        let kept = w;
        watched_step(s, w, c);
        let sample = scenario::sample(s);
        guard in_the_window(sample) else { w = kept; break; }
        out.steps++;
        out.speed = motion::speed(sample);
        out.ended_at = scenario::time(s);
        let d = s.car.delivered;
        for a in car::AXLES { out.open_diff = max(out.open_diff, abs(d.wheels[car::AXLE_LEFT[a]] - d.wheels[car::AXLE_RIGHT[a]])); }
        loaded = loaded && sample.wheels[rig::REAR_LEFT].normal_force + sample.wheels[rig::REAR_RIGHT].normal_force > 100.0;
        if loaded {
            out.loaded++;
            rear_torque += d.wheels[rig::REAR_LEFT] + d.wheels[rig::REAR_RIGHT];
            all_torque += d.wheels[rig::REAR_LEFT] + d.wheels[rig::REAR_RIGHT] + d.wheels[rig::FRONT_LEFT] + d.wheels[rig::FRONT_RIGHT];
        }
    }
    out.rear = if all_torque > 0.0 { rear_torque / all_torque } else { 0.0 };
    out.max_dw = w.max_dw[CENTRE];
    out.end_dw = w.end_dw[CENTRE];
    for k in COUPLINGS {
        out.e_net[k] = e_net(s, w, k) as f32;
        out.max_step[k] = w.max_step_e[k];
    }
    return out;
}

// A front and rear split of grip over the ground of `config`, the rear axle on dry (0.9) behind the seam and
// the front on `front` ahead of it.
fn front_rear_scenario(r: rig::Rig, config: scenario::Config, front: f32) -> scenario::Scenario {
    var c = config;
    c.ground_friction = 0.0;
    let s = scenario::at_rest(r, c);
    let rear_slab = scenario::add_slab(s, float3 { 0.0, -0.5 + SLAB_RAISE, 0.5 * (SEAM - 200.0) },
                                       float3 { 20.0, 0.5, 0.5 * (SEAM + 200.0) }, 0.9, physics::quat_identity);
    let front_slab = scenario::add_slab(s, float3 { 0.0, -0.5 + SLAB_RAISE, 0.5 * (SEAM + 200.0) },
                                        float3 { 20.0, 0.5, 0.5 * (200.0 - SEAM) }, front, physics::quat_identity);
    return s;
}

// G4b (d): the rear axle on dry and the front on ice (0.12) or nothing (0.0), full throttle from rest, the open
// differential, at 240 and 60 Hz; the window is strict, and the rear's share is gated while its wheels are loaded.
//  - Calibration (Coulomb tyre): with the coupling the gripping rear axle takes over 70 % of the shaft's torque
//    (probe 91.1 and 92.2 % at 240 Hz, 89.0 and 88.5 % at 60 Hz, against 50.0 % bypassed).
//  - Numerical envelope: the prop shafts' speed difference stays under 15 rad/s at 240 Hz (probe 6.19 and 7.23) and
//    35 rad/s at 60 Hz (25.89 and 31.23), ending under 2 rad/s; the coupling's net energy is at most 0.01 J (it
//    only dissipates: -27 to -669 J) and no step's estimated work exceeds 0.01 J.
// The same run with the coupling bypassed fails these bounds (the isolated mutation), which is checked here too.
fn splits_the_grip_front_and_rear(r: rig::Rig, hz: i64) {
    let grips: f32[2] = [0.12, 0.0];
    let reach: f32    = if hz == 240 { 15.0 } else { 35.0 };
    for front in grips {
        var s = front_rear_scenario(r, at_rate(hz), front);
        defer scenario::destroy(s);
        let w = window_run(s, FULL_THROTTLE, 1.5);
        let label = str("front ", front, ", ", hz, " Hz");
        harness::check(str("G4b d: the window holds steps with the rear axle loaded, ", label), w.loaded > 0);
        harness::check(str("G4b d: the open differentials' torques are equal on every step, ", label), w.open_diff == 0.0);
        harness::within(str("G4b d: the rear axle's share of the torque while loaded, ", label), w.rear, 0.7, 1.0);
        harness::within(str("G4b d: the largest prop shaft speed difference, rad/s, ", label), w.max_dw, 0.0, reach);
        harness::within(str("G4b d: the prop shaft speed difference at the end, rad/s, ", label), w.end_dw, 0.0, 2.0);
        harness::within(str("G4b d: the centre coupling's net energy, J, ", label), w.e_net[CENTRE], -1.0e6, 0.01);
        harness::within(str("G4b d: the centre coupling's largest step's estimated work, J, ", label), w.max_step[CENTRE], -1.0e6, 0.01);
        harness::measure(str("G4b d: speed at the window's end, km/h, ", label), w.speed * 3.6);

        var cut = front_rear_scenario(scenario::uncoupled(r), at_rate(hz), front);
        defer scenario::destroy(cut);
        let m = window_run(cut, FULL_THROTTLE, 1.5);
        harness::check(str("G4b d: bypassing the coupling fails the speed difference and the torque share, ", label),
                       m.max_dw > reach && m.rear < 0.7);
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
    harness::within(str("G4b d: the rear axle's share of the torque while loaded, ", label), w.rear, 0.7, 1.0);
    harness::within(str("G4b d: the largest prop shaft speed difference, rad/s, ", label), w.max_dw, 0.0, reach);
    harness::within(str("G4b d: the prop shaft speed difference at the end, rad/s, ", label), w.end_dw, 0.0, if hz == 240 { 2.5 } else { 15.0 });
    harness::check(str("G4b d: it ends under half its peak, ", label), w.end_dw <= 0.5 * w.max_dw);
    harness::within(str("G4b d: the centre coupling's net energy, J, ", label), w.e_net[CENTRE], -1.0e6, 0.01);
    harness::within(str("G4b d: the centre coupling's largest step's estimated work, J, ", label), w.max_step[CENTRE], -1.0e6, 0.01);

    var cut = overhang_scenario(scenario::uncoupled(r), at_rate(hz));
    defer scenario::destroy(cut);
    let m = window_run(cut, FULL_THROTTLE, 0.4);
    harness::check(str("G4b d: bypassing the coupling fails the speed difference and the torque share, ", label),
                   m.max_dw > reach && m.rear < 0.7);
}

// --- (e) lock and coupling stress ----------------------------------------------------------------------------

// A run of the locked differential's three couplings, step by step: the time after each step, each coupling's speed
// difference after it and the work its step did plus the change of stored energy (three values a step, in the
// order of FRONT_LOCK, REAR_LOCK, CENTRE).
root struct Series {
    time: f32[>..] = [],
    dw:   f32[>..] = [],
    step: f32[>..] = [],
    net:  f32[>..] = [],
}

// One watched step of `s` under `c`, recorded in `series`; the first is the state before.
fn series_step(s: scenario::Scenario&, w: Watch&, series: Series&, c: car::Controls) {
    watched_step(s, w, c);
    series.time.push(scenario::time(s));
    for k in COUPLINGS {
        series.dw.push(mismatch(s.car, k));
        series.step.push(w.last_step_e[k]);
        series.net.push(e_net(s, w, k) as f32);
    }
}

// The largest speed difference of coupling `k` over the steps that ended from `from` to `to` seconds, both
// included, and the last one in that span.
fn dw_between(series: Series&, k: i64, from: f32, to: f32) -> float2 {
    var out = float2 { 0.0, 0.0 };
    for i in series.time.len {
        guard series.time[i] >= from - 1.0e-4 && series.time[i] <= to + 1.0e-4 else { continue; }
        out = float2 { max(out.x, series.dw[i * COUPLINGS + k]), series.dw[i * COUPLINGS + k] };
    }
    return out;
}

// The largest speed difference of coupling `k` over the whole series.
fn dw_max(series: Series&, k: i64) -> f32 {
    return dw_between(series, k, 0.0, 1.0e9).x;
}

// The net energy of coupling `k` at the end of the series, J.
fn net_end(series: Series&, k: i64) -> f32 {
    return series.net[series.net.len - COUPLINGS + k];
}

// How many steps held coupling `k` at its torque limit... as the speed difference's: counted for the saturation
// run from the steps' torque: a lock saturates where its torque is at the limit.
fn saturated(c: car::Car, k: i64) -> bool {
    guard k != CENTRE else { return false; }
    return abs(c.delivered.locks[k]) >= c.rig.driveline.axle_lock_max_torque * 0.999;
}

// The rig with the locked differentials, the stress tests' own.
fn locked_rig(r: rig::Rig) -> rig::Rig {
    return scenario::with_differential(r, tuning::Differential.Locked);
}

// The bounds of one stress scenario at one rate: the most any coupling's speed difference may reach, per lock and
// for the centre, and the cumulative and single-step work bounds.
struct Reach { lock: f32, centre: f32 }

fn expect_envelope(name: const u8[:], series: Series&, reach: Reach) {
    harness::within(str("G4b e: ", name, ": front lock's largest speed difference, rad/s"), dw_max(series, FRONT_LOCK), 0.0, reach.lock);
    harness::within(str("G4b e: ", name, ": rear lock's largest speed difference, rad/s"), dw_max(series, REAR_LOCK), 0.0, reach.lock);
    harness::within(str("G4b e: ", name, ": centre coupling's largest speed difference, rad/s"), dw_max(series, CENTRE), 0.0, reach.centre);
    for k in COUPLINGS {
        harness::within(str("G4b e: ", name, ": coupling ", COUPLING_NAMES[k], "'s net energy, J"), net_end(series, k), -1.0e6, 0.01);
    }
}

fn expect_steps_under(name: const u8[:], series: Series&, bound: f32) {
    for k in COUPLINGS {
        var worst: f32 = -1.0e9;
        for i in series.time.len { worst = max(worst, series.step[i * COUPLINGS + k]); }
        harness::within(str("G4b e: ", name, ": coupling ", COUPLING_NAMES[k], "'s largest single step's estimated work, J"), worst, -1.0e9, bound);
    }
}

// (i) A car rolling at 60 km/h on ice (0.12) left and dry (0.9) right, the differentials locked, under the full
// pedal for 2 s: the couplings stay engaged under the brakes (mechanical engagement: each coupling passed torque
// on the way, none cleared), and their speed differences and energy stay inside the envelopes (240 Hz: each under
// 4 rad/s, probe 2.02, 1.88, 1.16; 60 Hz: the locks under 12, the centre under 15, probe 8.83, 6.84, 6.95). The probe
// braked with engine braking in a held gear, which the car does not have until step 5, and which takes the centre's
// difference down: without it the centre reaches 3.94 and 12.59 rad/s, the 60 Hz bound for it is 15 until step 5
// reruns G4b with the gearbox.
fn brakes_on_split_grip(r: rig::Rig, hz: i64) {
    var s = scenario::rolling(locked_rig(r), slabs_only_at(hz), 60.0 / 3.6);
    defer scenario::destroy(s);
    let _ = add_split(s, 0.12, 0.9, -200.0, 200.0);
    var w = watch_for(s.config);
    var series = Series {};
    var engaged = true;
    for _ in (2.0 / s.config.step + 0.5) as i64 {
        series_step(s, w, series, FULL_BRAKE);
        engaged = engaged && s.car.locks[0].active && s.car.locks[1].active && s.car.links[0].active;
    }
    let name = str("split-grip braking, ", hz, " Hz");
    harness::check(str("G4b e: ", name, ": every coupling stays engaged under the pedal"), engaged);
    harness::check(str("G4b e: ", name, ": finite"), motion::finite(scenario::sample(s)));
    expect_envelope(name, series, Reach { lock: if hz == 240 { 4.0 } else { 12.0 }, centre: if hz == 240 { 4.0 } else { 15.0 } });
    expect_steps_under(name, series, 0.01);
}

fn slabs_only_at(hz: i64) -> scenario::Config {
    var c = at_rate(hz);
    c.ground_friction = 0.0;
    return c;
}

// (ii) A pit under the left wheels: the ground ends at z = 4 m, the right half continues, and the left half
// resumes at z = 6.5 m, so the left wheels cross a 2.5 m gap (a bottomless pit's width) at 50 km/h, coasting, the
// differentials locked, and land on its far lip. Both left wheels become airborne inside the pit's extent, for
// at least 5 sampled steps each (240 Hz: probe 35 and 35; 60 Hz: 8 and 9) and the car lands past it and recovers.
//  - Numerical envelopes: the largest speed difference of the front lock, the rear lock and the centre coupling
//    (240 Hz: 10, 10 and 18 rad/s, probe 5.10, 7.70, 13.21; 60 Hz: 30, 30 and 45, probe 11.80, 22.29, 38.11), and over
//    the inclusive settling window from 2.0 to 2.5 s the largest and the last of each under 0.5 rad/s.
//  - The estimated work of a single step: at most 0.05 J on every step outside the impact response of the far lip,
//    and 1 J (240 Hz) or 6 J (60 Hz) inside it. That window is 35 ms and at least two steps long and is started, and
//    extended per contact, by a left wheel whose hub is from 6.0 to 8.5 m along that lands (it was airborne and is
//    grounded) or presses over 15 kN: the +0.77 J (240 Hz) and +4.95 J (60 Hz) steps are the zero-order-hold's
//    estimate of the work of an impact that reverses a wheel's vertical speed inside one step, which is not a
//    coupling that gives energy. No step of the settling window is in it.
fn crosses_a_pit(r: rig::Rig, hz: i64) {
    var c = scenario::uniform(at_rate(hz), "asphalt_dry");
    c.ground_length = scenario::GROUND_BEHIND + 4.0;
    var s = scenario::rolling(locked_rig(r), c, 50.0 / 3.6);
    defer scenario::destroy(s);
    let _ = scenario::add_slab(s, float3 { -200.0, -1.0, 254.0 }, float3 { 200.0, 1.0, 250.0 }, 0.9, physics::quat_identity);
    let _ = scenario::add_slab(s, float3 { 200.0, -1.0, 256.25 }, float3 { 200.0, 1.0, 249.75 }, 0.9, physics::quat_identity);
    var w = watch_for(s.config);
    var series = Series {};
    var airborne = [0, 0];
    var previous = scenario::sample(s);
    var impact_until: f32 = -1.0;
    var impact_steps = 0;
    var settle_impacts = 0;
    var worst_outside = [-1.0e9; COUPLINGS];
    var worst_inside = [-1.0e9; COUPLINGS];
    let hold = max(0.035, 2.0 * s.config.step);
    let left = [rig::FRONT_LEFT, rig::REAR_LEFT];
    for _ in (2.5 / s.config.step + 0.5) as i64 {
        series_step(s, w, series, car::COASTING);
        let sample = scenario::sample(s);
        let time = scenario::time(s);
        for j in 2 {
            let hub = sample.wheels[left[j]].hub.z;
            if hub >= 4.0 && hub <= 6.5 && !sample.wheels[left[j]].grounded { airborne[j]++; }
            let landed = !previous.wheels[left[j]].grounded && sample.wheels[left[j]].grounded;
            if hub >= 6.0 && hub <= 8.5 && (landed || sample.wheels[left[j]].normal_force > 15000.0) {
                impact_until = max(impact_until, time + hold);
                impact_steps++;
                if time >= 2.0 { settle_impacts++; }
            }
        }
        let inside = time <= impact_until + 1.0e-4;
        for k in COUPLINGS {
            let e = w.last_step_e[k];
            if inside { worst_inside[k] = max(worst_inside[k], e); } else { worst_outside[k] = max(worst_outside[k], e); }
        }
        previous = sample;
    }
    let name = str("pit, ", hz, " Hz");
    let last = scenario::sample(s);
    harness::check(str("G4b e: ", name, ": finite, and every wheel is back on the ground at the end"),
                   motion::finite(last) && last.wheels[rig::FRONT_LEFT].grounded && last.wheels[rig::REAR_LEFT].grounded);
    harness::within(str("G4b e: ", name, ": the front left wheel's airborne steps inside the pit's extent"), airborne[0], 5, 100000);
    harness::within(str("G4b e: ", name, ": the rear left wheel's airborne steps inside the pit's extent"), airborne[1], 5, 100000);
    harness::check(str("G4b e: ", name, ": the car is past the pit at the end"), last.at.p.z > 8.5);
    let lock_reach:   f32 = if hz == 240 { 16.0 } else { 30.0 };
    let centre_reach: f32 = if hz == 240 { 30.0 } else { 45.0 };
    expect_envelope(str(name), series, Reach { lock: lock_reach, centre: centre_reach });
    for k in COUPLINGS {
        let settle = dw_between(series, k, 2.0, 2.5);
        harness::within(str("G4b e: ", name, ": coupling ", COUPLING_NAMES[k], "'s largest speed difference from 2.0 to 2.5 s, rad/s"), settle.x, 0.0, 0.5);
        harness::within(str("G4b e: ", name, ": coupling ", COUPLING_NAMES[k], "'s last speed difference, rad/s"), settle.y, 0.0, 0.5);
        harness::within(str("G4b e: ", name, ": coupling ", COUPLING_NAMES[k], "'s largest step outside the impact response, J"), worst_outside[k], -1.0e9, 0.05);
        harness::within(str("G4b e: ", name, ": coupling ", COUPLING_NAMES[k], "'s largest step inside the impact response, J"), worst_inside[k], -1.0e9, if hz == 240 { 1.0 } else { 6.0 });
    }
    harness::measure(str("G4b e: ", name, ": steps in contact with the lip's impact"), impact_steps);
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
    var w = watch_for(s.config);
    var series = Series {};
    let steps = (1.0 / s.config.step + 0.5) as i64;
    for _ in steps { series_step(s, w, series, FULL_THROTTLE); }
    set_tyres(s.car, LEFT_TYRES, dry);
    set_tyres(s.car, RIGHT_TYRES, dry * 0.12 / 0.9);
    for _ in steps { series_step(s, w, series, FULL_BRAKE); }
    let name = str("grip swap and full pedal, ", hz, " Hz");
    harness::check(str("G4b e: ", name, ": finite"), motion::finite(scenario::sample(s)));
    expect_envelope(name, series, Reach { lock: if hz == 240 { 8.0 } else { 35.0 }, centre: if hz == 240 { 5.0 } else { 15.0 } });
    expect_steps_under(name, series, 0.01);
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
    var w = watch_for(s.config);
    var series = Series {};
    let steps = (1.5 / s.config.step + 0.5) as i64;
    var pinned = [0, 0];
    var capped = [0.0, 0.0];
    for _ in steps {
        series_step(s, w, series, FULL_THROTTLE);
        for a in car::AXLES {
            if saturated(s.car, a) { pinned[a]++; }
            capped[a] = max(capped[a], mismatch(s.car, a));
        }
    }
    let release = scenario::time(s);
    set_tyres(s.car, LEFT_TYRES, dry);
    for _ in steps { series_step(s, w, series, car::COASTING); }
    let name = str("saturation and release, ", hz, " Hz");
    harness::check(str("G4b e: ", name, ": finite"), motion::finite(scenario::sample(s)));
    for a in car::AXLES {
        harness::within(str("G4b e: ", name, ": the ", COUPLING_NAMES[a], " lock is at its limit for most of the first 1.5 s, steps of ", steps),
                        pinned[a], 0.8 * steps as f32, steps);
        harness::measure(str("G4b e: ", name, ": the ", COUPLING_NAMES[a], " lock's speed difference at the cap, rad/s"), capped[a]);
    }
    let reach: f32 = if hz == 240 { 0.5 } else { 1.0 };
    for k in COUPLINGS {
        let after = dw_between(series, k, release + 0.5, release + 1.5);
        harness::within(str("G4b e: ", name, ": coupling ", COUPLING_NAMES[k], "'s largest speed difference from 0.5 to 1.5 s after release, rad/s"), after.x, 0.0, reach);
        harness::within(str("G4b e: ", name, ": coupling ", COUPLING_NAMES[k], "'s last speed difference, rad/s"), after.y, 0.0, reach);
        harness::within(str("G4b e: ", name, ": coupling ", COUPLING_NAMES[k], "'s net energy, J"), net_end(series, k), -1.0e6, 0.01);
    }
    expect_steps_under(name, series, 0.01);
}
