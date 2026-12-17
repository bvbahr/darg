// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// G6, the stop on each material: the full pedal on uniform wet, loose and ice ground, and from the course's own
// braking starts, in the reference brakes (1000 and 600 N m a wheel) and skelly's 900/850 (the shipped balance), drag
// and engine braking on. `theory::stop` is the force balance the uniform runs are held to (DESIGN G6); the
// course runs are held to the uniform run from the speed they crossed the material line at, so a material's
// grip is judged on the car's road and not on the model alone. G5 holds the dry stop.

namespace g6_tests;

import car;
import course;
import course_load;
import frame;
import math;
import physics;
import rig;
import sim;
import tests.fixtures;
import tests.harness;
import tests.motion;
import tests.scenario;
import tests.theory;
import vec;

let GRAVITY:    f32 = 9.81;
let ROAD_SPEED: f32 = 100.0 / 3.6;
let ICE_SPEED:  f32 = 50.0 / 3.6;
let FULL_PEDAL = car::Controls { throttle: 0.0, brake: 1.0, handbrake: 0.0, steer: 0.0 };

// The reference brakes of G5 and G6 (DESIGN), N m a wheel.
let REFERENCE_FRONT: f32 = 1000.0;
let REFERENCE_REAR:  f32 = 600.0;

// G6's bounds (DESIGN): the time to rest within this many times the model's; the path to rest within this share of
// the model's, and on the course of the uniform run's from the same entry speed; the heading strays no more than this
// many degrees and the car no more than this many metres, over at least this many seconds of samples over
// LOOK_FROM m/s; a car in a 6 m lane stays within this many metres of its centre line.
let REST_TIMES:     f32 = 1.5;
let DISTANCE_SHARE: f32 = 0.07;
let COURSE_SHARE:   f32 = 0.10;
let MAX_HEADING:    f32 = 2.0;
let MAX_LATERAL:    f32 = 1.0;
let MIN_SAMPLES:    f32 = 1.0;
let LOOK_FROM:      f32 = 2.0;
let LANE_HALF:      f32 = 2.05;

// The marker that is the braking line the course's lanes start at, how far ahead of the starts the notes put it, and
// the seconds a course run may take after the pedal goes down.
let LINE_MARKER:    const u8[:] = "braking_line";
let LINE_AHEAD:     f32         = 60.0;
let COURSE_SECONDS: f32         = 30.0;

// A material of the course and the speed it is braked from, from the start `start` that the course gives it.
struct Surface { material: const u8[:], speed: f32, start: const u8[:] }

let SURFACES = [Surface { material: "asphalt_dry", speed: ROAD_SPEED, start: "s5a_brake_dry_100" },
                Surface { material: "asphalt_wet", speed: ROAD_SPEED, start: "s5a_brake_wet_100" },
                Surface { material: "loose_gravel", speed: ROAD_SPEED, start: "s5a_brake_loose_100" },
                Surface { material: "ice", speed: ICE_SPEED, start: "s5a_brake_ice_50" }];

fn run() {
    var c = course::Course { .. };
    let err = course_load::read(fixtures::SHIPPED_COURSE_PATH, c);
    harness::check(str("G6: the shipped course loads: ", err), err.len == 0);
    guard err.len == 0 else { return; }
    let reference = fixtures::the_4x4_with_brakes(REFERENCE_FRONT, REFERENCE_REAR);
    stops_on_each_material(c, reference, "the reference brakes");
    stops_on_each_material(c, fixtures::the_4x4(), "skelly's 900/850");
    notes_state_the_model(c, reference);
}

// Every material's uniform stop (dry is G5's) and its course stop.
fn stops_on_each_material(c: const course::Course&, r: rig::Rig, name: const u8[:]) {
    for surface in SURFACES {
        if surface.material != "asphalt_dry" { let _ = uniform_stop(r, surface, surface.speed, name); }
        course_stop(c, r, surface, name);
    }
}

// What a stop is judged on: the course the car took from the start to rest, and the model's.
struct Gate { rest: f32, path: f32, heading: f32, lateral: f32, seconds: f32, locked: i64 }

// The lighter figures of a stop: when it rested (-1 never), the path and what the car did to its line.
fn gate(r: rig::Rig, trace: scenario::Sample[:]) -> Gate {
    let rest = motion::rest_time(trace);
    let stopped = if rest >= 0.0 { motion::until(trace, rest) } else { trace[..] };
    let locks = motion::lock_samples(r, stopped);
    var out = Gate { rest: rest, path: motion::path_length(stopped), heading: motion::degrees(motion::heading_excursion(stopped)),
                     lateral: motion::lateral_excursion(stopped), seconds: 0.0, locked: 0 };
    for i in rig::CORNERS {
        out.seconds = if i == 0 { motion::lock_seconds(stopped, locks, i) } else { min(out.seconds, motion::lock_seconds(stopped, locks, i)) };
        out.locked += locks.locked[i];
    }
    return out;
}

// The model's stop: the grip the tyre and the ground mix to (DESIGN's MIX_MULTIPLY), the reference's pedal at each
// axle, the engine's braking in the gear the box holds at the speed, and the centre coupling at its physical limit.
fn model_stop(r: rig::Rig, surface: Surface, speed: f32) -> theory::Stop {
    let mu = theory::tyre(r).friction * fixtures::material_friction(surface.material);
    let stopping = theory::Stopping { mu: mu, front_pedal: 2.0 * r.corners[rig::FRONT_LEFT].brake.pedal,
                                      rear_pedal: 2.0 * r.corners[rig::REAR_LEFT].brake.pedal, braking: r.drive.braking,
                                      gear: scenario::settled_gear(r, speed), air: r.air, centre_force: theory::centre_force_cap(r) };
    let model, err = theory::try_stop(r, GRAVITY, stopping, speed);
    harness::check(str("G6: the model covers the stop on ", surface.material, " from ", speed, " m/s: ", err), err.len == 0);
    return model;
}

// The full pedal from `speed` on uniform ground of the surface's material, held to the model and to G6's bounds.
fn uniform_stop(r: rig::Rig, surface: Surface, speed: f32, name: const u8[:]) -> Gate {
    let label = str("uniform ", surface.material, " from ", speed, " m/s, ", name);
    let model = model_stop(r, surface, speed);
    var s = scenario::rolling(r, scenario::uniform(scenario::the_games(), surface.material), speed);
    defer scenario::destroy(s);
    let trace = scenario::run_held(s, FULL_PEDAL, REST_TIMES * model.time + motion::REST_HELD + 0.1);
    let g = gate(r, trace);
    harness::measure(str("G6: the model's time to rest, ", label, ", s"), model.time);
    harness::measure(str("G6: the model's path to rest, ", label, ", m"), model.distance);
    harness::check(str("G6: ", label, " comes to rest, finite"), g.rest >= 0.0 && motion::all_finite(trace));
    harness::within(str("G6: the time to rest, ", label, ", s"), g.rest, 0.0, REST_TIMES * model.time);
    harness::near(str("G6: the path to rest against the model's, ", label, ", m"), g.path, model.distance, DISTANCE_SHARE);
    directs(label, g);
    harness::measure(str("G6: the locked wheel samples, ", label), g.locked);
    if g.locked > 0 { locked_deceleration(r, surface, speed, label, trace, g.rest); }
    return g;
}

// The speeds, as shares of the start's, that the window of the locked deceleration lies between, and its bound.
let LOCKED_FROM:  f32 = 0.8;
let LOCKED_TO:    f32 = 0.4;
let LOCKED_SHARE: f32 = 0.03;

// With the wheels locked the tyres give `mu m g` and the air's drag adds to it, so the mean deceleration from 0.8 to
// 0.4 of the start speed is mu g plus the mean of drag over m: a stop that left the drag out of the locked case is
// short of it by the drag's share (11 % on wet from 100 km/h) though its distance may stay inside G6's.
fn locked_deceleration(r: rig::Rig, surface: Surface, speed: f32, label: const u8[:], trace: scenario::Sample[:], rest: f32) {
    let stopped = motion::until(trace, rest);
    var from = -1;
    var to = -1;
    var drag: f32 = 0.0;
    var counted = 0;
    for i in stopped.len {
        let v = motion::ground_speed(stopped[i]);
        if from < 0 && v <= LOCKED_FROM * speed { from = i; }
        if from >= 0 && to < 0 {
            drag += theory::drag_force(r.air, v);
            counted++;
            if v <= LOCKED_TO * speed { to = i; }
        }
    }
    guard from >= 0 && to > from else { harness::check(str("G6: ", label, " has a window of locked deceleration"), false); return; }
    // Every wheel locked on every sample of the window, or the check would be of saturated braking and not of locked.
    let forward = motion::forward_spins(trace[0]);
    var locked = true;
    for i in from..to + 1 {
        for w in rig::CORNERS { locked = locked && motion::tread_share(r, stopped[i], w, forward[w]) < motion::LOCKED_SHARE; }
    }
    harness::check(str("G6: every wheel is locked through the window of locked deceleration, ", label), locked);
    let measured = (motion::ground_speed(stopped[from]) - motion::ground_speed(stopped[to])) / (stopped[to].time - stopped[from].time);
    let mu = theory::tyre(r).friction * fixtures::material_friction(surface.material);
    let predicted = mu * GRAVITY + drag / counted / rig::total_mass(r);
    harness::near(str("G6: the deceleration with the wheels locked, ", label, ", m/s^2"), measured, predicted, LOCKED_SHARE);
}

// The car held its line: at most MAX_HEADING degrees and MAX_LATERAL metres off it, judged over samples of the
// car moving at least MIN_SAMPLES seconds over LOOK_FROM m/s.
fn directs(label: const u8[:], g: Gate) {
    harness::within(str("G6: the largest heading excursion, ", label, ", degrees"), g.heading, 0.0, MAX_HEADING);
    harness::within(str("G6: the largest lateral displacement, ", label, ", m"), g.lateral, 0.0, MAX_LATERAL);
    harness::check(str("G6: ", label, " has ", MIN_SAMPLES, " s of samples over ", LOOK_FROM, " m/s to judge its direction on"), g.seconds >= MIN_SAMPLES);
}

// The course's own stop: from the start, coasting up to the braking line, then the pedal the step the rear axle
// reaches it: the uniform run it is held to has every wheel on the material, and with the front axle on the line the
// rear one still brakes on the approach, which on ice shortens the stop by 11.5 % (46.8 m against 52.9 m).
fn course_stop(c: const course::Course&, r: rig::Rig, surface: Surface, name: const u8[:]) {
    let t = fixtures::shipped_tuning();
    var s = scenario::on_course(t, c, r, surface.start);
    defer sim::destroy(s);
    let start = c.starts[course::start_named(c, surface.start)];
    let line = braking_line(c);
    let label = str("course ", surface.start, ", ", name);
    var trace: scenario::Sample[>..] = [scenario::course_sample(s)];
    var entry = -1;
    var apart: f32 = 0.0;
    var calm = 0;
    let limit = floor((COURSE_SECONDS + 4.0) * t.step_hz) as i64;
    for _ in limit {
        let at = trace[trace.len - 1];
        if entry < 0 && physics::transform_point(at.at, float3 { 0.0, 0.0, rig::rear_z(r) }).z >= line { entry = trace.len - 1; }
        scenario::course_step(s, car::Controls { throttle: 0.0, brake: if entry >= 0 { 1.0 } else { 0.0 }, handbrake: 0.0, steer: 0.0 });
        trace.push(scenario::course_sample(s));
        apart = max(apart, abs(trace[trace.len - 1].at.p.x - start.position.x));
        calm = if entry >= 0 && motion::ground_speed(trace[trace.len - 1]) < motion::REST_SPEED { calm + 1 } else { 0 };
        guard calm < floor(motion::REST_HELD * t.step_hz) as i64 + 1 else { break; }
    }
    harness::check(str("G6: ", label, " reaches the braking line"), entry >= 0);
    guard entry >= 0 else { return; }
    let stopping = trace[entry..];
    let entry_speed = motion::ground_speed(stopping[0]);
    let g = gate(r, stopping);
    // The uniform run from the speed the car met the line at, which is the car's own stop on the material alone.
    let from_entry = uniform_stop(r, Surface { material: surface.material, speed: entry_speed, start: surface.start }, entry_speed, name);
    harness::measure(str("G6: the speed at the line, ", label, ", m/s"), entry_speed);
    harness::check(str("G6: ", label, " comes to rest, finite"), g.rest >= 0.0 && motion::all_finite(trace[..]));
    harness::within(str("G6: the largest distance off its start's lane centre, ", label, ", m"), apart, 0.0, LANE_HALF);
    harness::near(str("G6: the path past the line against the uniform run's from the same speed, ", label, ", m"),
                  g.path, from_entry.path, COURSE_SHARE);
    harness::measure(str("G6: the uniform run's path from the speed at the line, ", label, ", m"), from_entry.path);
    harness::measure(str("G6: the locked wheel samples, ", label), g.locked);
}

// The z of the braking line: the marker the course draws across its lanes.
fn braking_line(c: const course::Course&) -> f32 {
    for m in c.markers {
        if m.id == LINE_MARKER { return m.transform.p.z; }
    }
    abort(str("the course has no marker ", LINE_MARKER));
}

// The braking starts' notes in road.json say where the model puts the stop, so the line a reader finds there is the
// figure the gate holds the car to: each note carries the model's distance to a tenth of a metre, and the line ahead.
fn notes_state_the_model(c: const course::Course&, r: rig::Rig) {
    for surface in SURFACES {
        let model = model_stop(r, surface, surface.speed);
        let tenths = round(model.distance * 10.0) as i64;
        let figure = str(tenths / 10, ".", tenths % 10, " m");
        let start = c.starts[course::start_named(c, surface.start)];
        harness::near(str("G6: the line is as far ahead of ", surface.start, " as its note says, m"), braking_line(c) - start.position.z, LINE_AHEAD, 0.0001);
        harness::check(str("G6: the note of ", surface.start, " gives the model's ", figure, ": \"", start.note, "\""), find(start.note, figure) >= 0);
    }
}
