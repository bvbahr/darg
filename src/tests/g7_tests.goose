// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// G7, cornering: what a steady corner on each material holds against Coulomb's ceiling and the friction circle
// (DESIGN G7), and what the car does when the course changes the ground under it mid-corner. The steady runs are
// the ramp of `sweep` and a replay of it held on its plateau; the transitions are the course's own R30 wet stripe
// and R45 ice patch, driven at a steer a dry run of the same approach found.

namespace g7_tests;

import car;
import course;
import course_load;
import course_world;
import frame;
import math;
import physics;
import rig;
import sim;
import tests.fixtures;
import tests.harness;
import tests.motion;
import tests.scenario;
import tests.sweep;
import tests.theory;

let REFERENCE_FRONT: f32 = 1000.0;
let REFERENCE_REAR:  f32 = 600.0;
let GRAVITY:         f32 = 9.81;

// The steady runs' bounds (DESIGN G7): the plateau is held this many seconds, and its mean |lateral acceleration|
// is at most this many mu g; the speed holds within motion::HELD_SPEED_TOLERANCE.
let HOLD_SECONDS: f32 = 2.0;
let CEILING:      f32 = 1.0;

let MATERIALS = ["asphalt_dry", "asphalt_wet", "loose_gravel", "ice"];
let SPEEDS_KMH = [36.0, 72.0, 100.0];

fn run() {
    let r = fixtures::the_4x4_with_brakes(REFERENCE_FRONT, REFERENCE_REAR);
    for material in MATERIALS {
        for kmh in SPEEDS_KMH {
            steady(r, material, kmh as f32);
        }
    }
    var c = course::Course {};
    let failure = course_load::read(fixtures::SHIPPED_COURSE_PATH, c);
    harness::check(str("G7: the shipped course loads: ", failure), failure.len == 0);
    guard failure.len == 0 else { return; }
    transition(c, r, Crossing { start: "s5a_skidpad_r30", radius: 30.0, patch: "asphalt_wet", wet: true });
    transition(c, r, Crossing { start: "s5a_skidpad_r45", radius: 45.0, patch: "ice", wet: false });
}

// The grip a material gives the tyre, in m/s^2: mu g.
fn grip(r: rig::Rig, material: const u8[:]) -> f32 {
    return theory::tyre(r).friction * fixtures::material_friction(material) * GRAVITY;
}

// A steady corner: the ramp's plateau steer, held 2 s from the same start.
fn steady(r: rig::Rig, material: const u8[:], kmh: f32) {
    let name = str("uniform ", material, " at ", kmh, " km/h");
    let speed = kmh / 3.6;
    var ramp = sweep::Ramp {};
    sweep::ramp(r, material, speed, ramp);
    harness::check(str("G7: the ramp on ", name, " peaks, confirmed 2 s on"), ramp.peak.counts);
    guard ramp.peak.counts else { return; }
    let trace = sweep::held(r, material, speed, ramp, HOLD_SECONDS);
    let from = sweep::time_of(ramp, ramp.plateau);
    let mu_g = grip(r, material);
    let series = sweep::lateral_series(trace[..], sweep::FILTER);
    let mean = sweep::mean_abs(series[..], trace[..], from, from + HOLD_SECONDS) / mu_g;
    let floor = theory::cornering_floor(r, GRAVITY, r.air, theory::tyre(r).friction * fixtures::material_friction(material), speed);
    harness::measure(str("G7: the plateau's steer command on ", name), ramp.steer[ramp.plateau]);
    harness::measure(str("G7: the friction circle's floor on ", name, ", mu g"), floor);
    harness::within(str("G7: the plateau's mean lateral acceleration on ", name, ", mu g"), mean, floor, CEILING);
    harness::within(str("G7: the speed held on the ramp on ", name, ", share off"), ramp.speed_error, 0.0, motion::HELD_SPEED_TOLERANCE);
    harness::within(str("G7: the speed held on the replay on ", name, ", share off"), motion::speed_error(trace[..], speed, 0.0, from + HOLD_SECONDS), 0.0, motion::HELD_SPEED_TOLERANCE);
}

// A transition scenario: the circle's start and radius, the material of the patch that crosses it, and whether
// the car is held to return from it (the wet stripe; the ice is judged on figures alone).
struct Crossing { start: const u8[:], radius: f32, patch: const u8[:], wet: bool }

// The share of the dry limit the approach corners at.
let APPROACH_SHARE: f32 = 0.8;

// The bounds of the transitions (DESIGN G7): the front entry within this many times the circle's, the lateral
// acceleration under this many times the patch's mu g within DROP_WITHIN seconds of it, and on the wet stripe
// back to this share of its value before the patch within RETURN_WITHIN seconds of the rear axle's exit.
let ENTRY_TIMES:   f32 = 1.5;
let DROP_TO:       f32 = 1.1;
let DROP_WITHIN:   f32 = 0.3;
let RETURN_TO:     f32 = 0.9;
let RETURN_WITHIN: f32 = 1.0;
let BEFORE_ENTRY:  f32 = 1.0;
let AFTER_EXIT:    f32 = 2.0;
let CIRCLE_STEP:   f32 = 0.001;

// The moving mean the transitions' lateral acceleration is read through, in seconds: the sim's own acceleration
// readout's. DESIGN leaves it open; the 0.25 s mean of the ramps still holds 0.1 s of the
// dry rear axle's grip when the 0.3 s bound falls due (2.1 of the ice's mu g at R45, against 0.97 at 0.1 s), and is
// no figure of the car's.
let TRANSITION_FILTER: f32 = sim::ACCELERATION_SECONDS;

// The course's material index of `id`, -1 where it has none.
fn material_index(c: const course::Course&, id: const u8[:]) -> i64 {
    for m, i in c.materials {
        if m.id == id { return i; }
    }
    return -1;
}

// The index of the material under `at`'s point at `z` along the car, -1 over no ground.
fn under(world: physics::World, at: physics::Transform, z: f32) -> i64 {
    let hit = course_world::surface_below(world, physics::transform_point(at, float3 { 0.0, 0.0, z }));
    return if hit.hit { hit.material_id as i64 } else { -1 };
}

// The ideal circle of `radius` from a start, turning left: the seconds at `speed` to its first point on `patch`
// and to the first after that off it, -1 where it never reaches it.
struct Arc { enters: f32, leaves: f32 }

fn circle_arc(world: physics::World, start: const course::Start&, radius: f32, speed: f32, patch: i64) -> Arc {
    let q = course::rotation(start);
    let forward = physics::rotate(q, frame::FORWARD);
    let left = physics::rotate(q, frame::LEFT);
    var out = Arc { enters: -1.0, leaves: -1.0 };
    var phi: f32 = 0.0;
    for _ in (2.0 * PI / CIRCLE_STEP) as i64 {
        phi += CIRCLE_STEP;
        let p = start.position + left * (radius * (1.0 - cos(phi))) + forward * (radius * sin(phi));
        let hit = course_world::surface_below(world, p);
        let on = hit.hit && hit.material_id as i64 == patch;
        if out.enters < 0.0 && on { out.enters = radius * phi / speed; }
        if out.enters >= 0.0 && !on { out.leaves = radius * phi / speed; break; }
    }
    return out;
}

// The dry approach held at `steer` from the start: after SETTLE_SECONDS its mean |lateral acceleration| over the next
// 2 s is within CIRCLE_SHARE of `wanted` and the path it travels has the circle's radius within the same share.
let SETTLE_SECONDS: f32 = 4.0;
let SETTLED_FOR:    f32 = 2.0;
let CIRCLE_SHARE:   f32 = 0.05;

fn settles(r: rig::Rig, speed: f32, steer: f32, radius: f32, wanted: f32, label: const u8[:]) -> bool {
    var s = scenario::rolling(r, scenario::uniform(scenario::the_games(), "asphalt_dry"), speed);
    defer scenario::destroy(s);
    var trace = scenario::run_holding_speed(s, speed, steer, SETTLE_SECONDS + SETTLED_FOR);
    let series = sweep::lateral_series(trace[..], sweep::FILTER);
    let mean = sweep::mean_abs(series[..], trace[..], SETTLE_SECONDS, SETTLE_SECONDS + SETTLED_FOR);
    let travelled = 1.0 / abs(motion::path_curvature(trace[..], SETTLE_SECONDS, SETTLE_SECONDS + SETTLED_FOR));
    harness::measure(str("G7: the dry approach's mean |lateral acceleration| at the fixed steer, ", label, ", m/s^2"), mean);
    harness::measure(str("G7: the dry approach's radius at the fixed steer, ", label, ", m"), travelled);
    harness::within(str("G7: the speed held on the dry replay for ", label, ", share off"), motion::speed_error(trace[..], speed, 0.0, SETTLE_SECONDS + SETTLED_FOR), 0.0, motion::HELD_SPEED_TOLERANCE);
    return abs(mean - wanted) <= CIRCLE_SHARE * wanted && abs(travelled - radius) <= CIRCLE_SHARE * radius;
}

// A circle approached on dry at 0.8 of the limit with the steer a dry ramp at the same speed found for that
// lateral acceleration, fixed; the course's patch crossing it entered by the front axle and left by the rear, both
// found from the material under each axle.
fn transition(c: const course::Course&, r: rig::Rig, crossing: Crossing) {
    let label = str("the ", crossing.start, " crossing of the ", crossing.patch, " patch");
    let wanted = APPROACH_SHARE * grip(r, "asphalt_dry");
    let speed = sqrt(wanted * crossing.radius);
    var ramp = sweep::Ramp {};
    sweep::ramp(r, "asphalt_dry", speed, ramp);
    let found = sweep::reaching(ramp, wanted);
    harness::measure(str("G7: the approach speed of ", label, ", km/h"), speed * 3.6);
    harness::check(str("G7: the dry ramp at ", speed * 3.6, " km/h reaches ", wanted, " m/s^2 for ", label), found >= 0);
    guard found >= 0 else { return; }
    let steer = ramp.steer[found];
    harness::measure(str("G7: the steer that held the circle on dry for ", label), steer);
    harness::check(str("G7: the dry approach at that steer settles on the circle, ", label), settles(r, speed, steer, crossing.radius, wanted, label));
    harness::within(str("G7: the speed held on the dry ramp for ", label, ", share off"), ramp.speed_error, 0.0, motion::HELD_SPEED_TOLERANCE);

    let t = fixtures::shipped_tuning();
    var s = scenario::on_course_at(t, c, r, crossing.start, speed);
    defer sim::destroy(s);
    let start = c.starts[course::start_named(c, crossing.start)];
    let patch = material_index(c, crossing.patch);
    let arc = circle_arc(s.world, start, crossing.radius, speed, patch);
    harness::check(str("G7: the circle meets the patch, ", label), arc.enters >= 0.0 && arc.leaves >= 0.0);
    guard arc.enters >= 0.0 && arc.leaves >= 0.0 else { return; }
    harness::measure(str("G7: the circle's seconds to the patch, ", label), arc.enters);
    harness::measure(str("G7: the circle's seconds to leave the patch, ", label), arc.leaves);

    let dt = 1.0 / t.step_hz;
    var trace: scenario::Sample[>..] = [scenario::course_sample(s)];
    var raw:   f32[>..]              = [];
    var front_in = -1;
    var rear_in = -1;
    var rear_out = -1;
    var finished = -1;
    let limit = ((ENTRY_TIMES * arc.leaves + AFTER_EXIT + 2.0) / dt) as i64;
    for _ in limit {
        let before = trace[trace.len - 1];
        scenario::course_step(s, car::Controls { throttle: scenario::held_throttle(speed, motion::ground_speed(before)),
                                                 brake: 0.0, handbrake: 0.0, steer: steer });
        let now = scenario::course_sample(s);
        trace.push(now);
        raw.push(motion::across_step(before, now));
        let index = trace.len - 1;
        if front_in < 0 && under(s.world, now.at, rig::front_z(r)) == patch { front_in = index; }
        if rear_in < 0 && under(s.world, now.at, rig::rear_z(r)) == patch { rear_in = index; }
        if rear_in >= 0 && rear_out < 0 && under(s.world, now.at, rig::rear_z(r)) != patch { rear_out = index; }
        if rear_out >= 0 && (index - rear_out) * dt >= AFTER_EXIT { finished = index; break; }
    }
    harness::check(str("G7: the front axle enters the patch, ", label), front_in >= 0);
    harness::check(str("G7: the rear axle leaves the patch, ", label), rear_out >= 0);
    harness::check(str("G7: nothing blows up, ", label), motion::all_finite(trace[..]));
    harness::check(str("G7: the run lasts ", AFTER_EXIT, " s past the rear axle's exit, ", label), finished >= 0);
    guard front_in >= 0 && rear_out >= 0 && finished >= 0 else { return; }
    // DESIGN holds the speed on the approach; on the ice the throttle cannot hold a car that slides, so the crossing's own
    // figure is recorded there, and the wet stripe's recovery is held below.
    harness::within(str("G7: the speed held on the approach, ", label, ", share off"), motion::speed_error(trace[..], speed, 0.0, trace[front_in].time), 0.0, motion::HELD_SPEED_TOLERANCE);
    harness::measure(str("G7: the speed's share off over the whole crossing, ", label), motion::speed_error(trace[..], speed, 0.0, trace[finished].time));
    let enters = trace[front_in].time;
    harness::within(str("G7: the front axle's entry, seconds against the circle's, ", label), enters, 0.0, ENTRY_TIMES * arc.enters);

    let filtered = motion::moving_mean(raw, TRANSITION_FILTER, dt);
    let patch_grip = theory::tyre(r).friction * fixtures::material_friction(crossing.patch) * GRAVITY;
    // The windows the bounds read, each inside the run: the second before the entry, 0.3 s after it, and the second
    // from the rear axle's exit.
    let after_at = front_in - 1 + (DROP_WITHIN / dt + 0.5) as i64;
    let return_to = rear_out - 1 + (RETURN_WITHIN / dt + 0.5) as i64;
    let windows = enters >= BEFORE_ENTRY && after_at < filtered.len && return_to < filtered.len;
    harness::check(str("G7: the run holds the second before the patch, 0.3 s after entering it and the second after leaving it, ", label), windows);
    guard windows else { return; }
    if crossing.wet {
        harness::within(str("G7: the speed held through the recovery, ", label, ", share off"),
                        motion::speed_error(trace[..], speed, 0.0, trace[rear_out + (RETURN_WITHIN / dt + 0.5) as i64].time), 0.0, motion::HELD_SPEED_TOLERANCE);
    }
    let before_patch = sweep::mean_abs(filtered[..], trace[..], enters - BEFORE_ENTRY, enters);
    let after = abs(filtered[after_at]);
    harness::measure(str("G7: the lateral acceleration before the patch, ", label, ", m/s^2"), before_patch);
    harness::measure(str("G7: the lateral acceleration 0.3 s after the front axle enters, ", label, ", m/s^2"), after);
    harness::within(str("G7: the lateral acceleration falls under the patch's limit in time, ", label, ", share of its mu g"),
                    after / patch_grip, 0.0, DROP_TO);
    var back: f32 = 0.0;
    for i in (RETURN_WITHIN / dt + 0.5) as i64 + 1 {
        back = max(back, abs(filtered[rear_out - 1 + i]));
    }
    harness::measure(str("G7: the most lateral acceleration within 1 s of the rear axle's exit, ", label, ", share of before"), back / before_patch);
    if crossing.wet {
        harness::check(str("G7: the lateral acceleration returns to ", RETURN_TO, " of its value before the wet stripe, ", label),
                       back >= RETURN_TO * before_patch);
    }
    harness::measure(str("G7: the heading turned over the crossing, ", label, ", degrees"), motion::degrees(motion::heading_excursion(trace[front_in..finished + 1])));
}
