// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// A course's props as bodies in the simulation: they weigh what they were authored to, rest where they
// were put, are knocked by what moves into them, are drawn at the pose the simulation records between
// steps, and go back to their authored pose when reset, alone or with the car. The fixture course's crate stands in the path
// of its target, which runs from 10 m south of it at 5 m/s, and its cone stands clear of it.

namespace prop_tests;

import command;
import course;
import math;
import physics;
import sim;
import tests.fixtures;
import tests.harness;
import tuning;
import vec;

let CRATE = 0;
let CONE = 1;
let WEDGE = 2;
// The cone is a frustum of a 0.5 m square base, a 0.2 m square top and 0.6 m height: 0.078 m^3.
let CONE_VOLUME:    f32 = 0.078;
let MASS_TOLERANCE: f64 = 0.001;
// Resting on level ground, a prop settles under a millimetre in three seconds.
let REST_STEPS = 180;
let SETTLED: f32 = 0.002;
// The target reaches the crate 1.74 s in and pushes it along as far as the end of its run, 4 s in.
let KNOCK_STEPS = 270;
let KNOCKED_DISTANCE: f32 = 5.0;
// The steps a thrown prop flies before it is reset: it has left the ground and not yet landed.
let THROWN_STEPS = 6;

fn run() {
    let t = fixtures::read_tuning();
    var c = course::Course { .. };
    let err = fixtures::read_course(c);
    harness::check(str("the fixture course loads ", err), err.len == 0);
    weighs_what_it_was_authored_to(t, c);
    rests_where_it_was_put(t, c);
    is_knocked_by_a_moving_body(t, c);
    resets_to_its_authored_pose(t, c);
    resets_while_asleep(t, c);
    resets_with_the_car(t, c);
    is_drawn_between_its_steps(t, c);
}

// The game on the fixture course, its 4x4 at the tuning's start, clear of every prop.
fn create(t: tuning::Tuning, c: const course::Course&) -> sim::Sim {
    return sim::create(t, c, fixtures::the_4x4(), fixtures::chassis_boxes(), course::start_named(c, t.vehicle.start));
}

fn weighs_what_it_was_authored_to(t: tuning::Tuning, c: const course::Course&) {
    var s = create(t, c);
    defer sim::destroy(s);
    harness::near("the crate's mass in kilograms, as authored", physics::mass(sim::prop_body(s, CRATE)), 20.0,
                  MASS_TOLERANCE);
    harness::near("the cone's mass in kilograms, its density over its volume", physics::mass(sim::prop_body(s, CONE)),
                  400.0 * CONE_VOLUME, MASS_TOLERANCE * 10.0);
    // A mass over a shape that is not a box: the wedge's volume is a triangular prism's, not its bounding box's.
    harness::near("the wedge's mass in kilograms, as authored on a profile", physics::mass(sim::prop_body(s, WEDGE)),
                  40.0, MASS_TOLERANCE);
}

// A prop placed on the ground, and not touched, stays where it is.
fn rests_where_it_was_put(t: tuning::Tuning, c: const course::Course&) {
    var s = create(t, c);
    defer sim::destroy(s);
    for _ in REST_STEPS { sim::step(s, command::IDLE); }
    let cone = physics::transform(sim::prop_body(s, CONE));
    harness::within("the cone's drift from its authored place after 3 s, in metres",
                    length(cone.p - c.props[CONE].transform.p), 0.0, SETTLED);
    harness::within("the cone's speed after 3 s, in metres per second",
                    length(physics::linear_velocity(sim::prop_body(s, CONE))), 0.0, SETTLED);
    // The crate is in the target's way, which has not yet reached it at 1 s.
    var early = create(t, c);
    defer sim::destroy(early);
    for _ in t.step_hz { sim::step(early, command::IDLE); }
    harness::within("the crate's drift from its authored place after 1 s, in metres",
                    length(physics::position(sim::prop_body(early, CRATE)) - c.props[CRATE].transform.p), 0.0, SETTLED);
}

// The target runs into the crate and carries it along ahead of it; the cone it never nears stays.
fn is_knocked_by_a_moving_body(t: tuning::Tuning, c: const course::Course&) {
    var s = create(t, c);
    defer sim::destroy(s);
    for _ in KNOCK_STEPS { sim::step(s, command::IDLE); }
    let pushed = physics::position(sim::prop_body(s, CRATE)) - c.props[CRATE].transform.p;
    harness::measure("the crate's distance from its authored place after the target ran into it, in metres", length(pushed));
    harness::check(str("the target pushed the crate ", KNOCKED_DISTANCE, " m, north, the way it was running"),
                   pushed.z >= KNOCKED_DISTANCE);
    harness::check("the cone, far from the target's path, did not move",
                   length(physics::position(sim::prop_body(s, CONE)) - c.props[CONE].transform.p) <= SETTLED);
}

fn resets_to_its_authored_pose(t: tuning::Tuning, c: const course::Course&) {
    var s = create(t, c);
    defer sim::destroy(s);
    for _ in KNOCK_STEPS - THROWN_STEPS { sim::step(s, command::IDLE); }
    // The cone is thrown up and spun, and still in the air when it is reset.
    physics::set_linear_velocity(sim::prop_body(s, CONE), float3 { 1.0, 5.0, 0.0 });
    physics::set_angular_velocity(sim::prop_body(s, CONE), float3 { 2.0, 0.0, 0.0 });
    for _ in THROWN_STEPS { sim::step(s, command::IDLE); }
    harness::check("before the reset the crate is away from its authored place",
                   length(physics::position(sim::prop_body(s, CRATE)) - c.props[CRATE].transform.p) > SETTLED);
    harness::check("and the cone is in the air, away from its authored place",
                   length(physics::position(sim::prop_body(s, CONE)) - c.props[CONE].transform.p) > SETTLED);
    sim::reset_props(s);
    for i in c.props.len {
        let authored = c.props[i].transform;
        let body = sim::prop_body(s, i);
        harness::check(str("after the reset the ", c.props[i].id, " is awake"), physics::is_awake(body));
        harness::check(str("after the reset the ", c.props[i].id, " is at its authored pose"),
                       same(physics::transform(body), authored));
        harness::check(str("and stands still: ", c.props[i].id),
                       length(physics::linear_velocity(body)) == 0.0 && length(physics::angular_velocity(body)) == 0.0);
        harness::check(str("and is drawn there from the frame the reset made: ", c.props[i].id),
                       same(sim::prop_pose(s, i, 0.0), authored) && same(sim::prop_pose(s, i, 1.0), authored));
    }
    for _ in REST_STEPS / 3 { sim::step(s, command::IDLE); }
    harness::check("stepped on, a reset prop rests where it was authored (the target has run on)",
                   length(physics::position(sim::prop_body(s, CRATE)) - c.props[CRATE].transform.p) <= SETTLED
                   && length(physics::position(sim::prop_body(s, CONE)) - c.props[CONE].transform.p) <= SETTLED);
}

// A prop reset while asleep, and away from its authored place, wakes and goes back.
fn resets_while_asleep(t: tuning::Tuning, c: const course::Course&) {
    var s = create(t, c);
    defer sim::destroy(s);
    for _ in REST_STEPS { sim::step(s, command::IDLE); }
    let body = sim::prop_body(s, CONE);
    harness::check("the cone, at rest for 3 s, is asleep", !physics::is_awake(body));
    let authored = c.props[CONE].transform;
    physics::set_transform(body, authored.p + float3 { 0.0, 0.0, 3.0 }, authored.q);
    physics::set_awake(body, false);
    harness::check("and still asleep where it was moved to", !physics::is_awake(body));
    sim::reset_props(s);
    harness::check("a sleeping prop is awake after the reset", physics::is_awake(body));
    harness::check("and back at its authored pose", same(physics::transform(body), authored));
}

// The player's reset puts the props back as well as the car: the thrown cone is drawn from its authored
// pose in the reset's step and ends it where it was authored.
fn resets_with_the_car(t: tuning::Tuning, c: const course::Course&) {
    var s = create(t, c);
    defer sim::destroy(s);
    physics::set_linear_velocity(sim::prop_body(s, CONE), float3 { 1.0, 5.0, 0.0 });
    for _ in THROWN_STEPS { sim::step(s, command::IDLE); }
    let reset = command::Command { throttle: 0.0, brake: 0.0, handbrake: 0.0, steer: 0.0, reset: true };
    sim::step(s, reset);
    let authored = c.props[CONE].transform;
    harness::check("a reset command's step draws the thrown cone from its authored pose",
                   same(sim::prop_pose(s, CONE, 0.0), authored));
    harness::within("and leaves it this far from there, in metres",
                    length(physics::position(sim::prop_body(s, CONE)) - authored.p), 0.0, SETTLED);
}

// A prop is drawn at the pose its body had before the last step when `alpha` is 0 and at the pose it has
// after it when `alpha` is 1, and between the two at 0.5: the position half way and the rotation half way
// round. The cone is thrown spinning, so both move. The expected poses are the body's, read around the step.
fn is_drawn_between_its_steps(t: tuning::Tuning, c: const course::Course&) {
    var s = create(t, c);
    defer sim::destroy(s);
    let body = sim::prop_body(s, CONE);
    physics::set_linear_velocity(body, float3 { 1.0, 5.0, 0.0 });
    physics::set_angular_velocity(body, float3 { 2.0, 0.0, 0.0 });
    for _ in THROWN_STEPS { sim::step(s, command::IDLE); }
    let before = physics::transform(body);
    sim::step(s, command::IDLE);
    let after = physics::transform(body);
    harness::check("the cone moves and turns in the last step",
                   length(after.p - before.p) > SETTLED && abs(dot4(before.q, after.q)) < 1.0 - 1e-7);
    harness::check("drawn at alpha 0 it is where its body was before the step", same(sim::prop_pose(s, CONE, 0.0), before));
    harness::check("drawn at alpha 1 it is where its body is after the step", same(sim::prop_pose(s, CONE, 1.0), after));
    // The turn in one step is under a tenth of a radian, where a normalised mean of the two rotations is the
    // half way one to within f32 rounding.
    let sum = physics::Quat { x: before.q.x + sign(dot4(before.q, after.q)) * after.q.x,
                              y: before.q.y + sign(dot4(before.q, after.q)) * after.q.y,
                              z: before.q.z + sign(dot4(before.q, after.q)) * after.q.z,
                              w: before.q.w + sign(dot4(before.q, after.q)) * after.q.w };
    let norm = sqrt(dot4(sum, sum));
    let middle = physics::Transform { p: (before.p + after.p) * 0.5,
                                      q: physics::Quat { x: sum.x / norm, y: sum.y / norm, z: sum.z / norm,
                                                         w: sum.w / norm } };
    harness::check("and at alpha 0.5 it is half way, in position and in rotation",
                   same(sim::prop_pose(s, CONE, 0.5), middle));
}

fn dot4(a: physics::Quat, b: physics::Quat) -> f32 {
    return a.x * b.x + a.y * b.y + a.z * b.z + a.w * b.w;
}

fn sign(x: f32) -> f32 {
    return if x < 0.0 { -1.0 } else { 1.0 };
}

fn same(a: physics::Transform, b: physics::Transform) -> bool {
    return length(a.p - b.p) <= 1e-6 && abs(a.q.x * b.q.x + a.q.y * b.q.y + a.q.z * b.q.z + a.q.w * b.q.w) >= 1.0 - 1e-6;
}
