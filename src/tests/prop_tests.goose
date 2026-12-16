// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// A course's props as bodies in the simulation: they weigh what they were authored to, rest where they
// were put, are knocked by what moves into them, are drawn at the pose the simulation records between
// steps, and go back to their authored pose when reset. The fixture course's crate stands in the path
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
    is_drawn_between_its_steps(t, c);
}

fn weighs_what_it_was_authored_to(t: tuning::Tuning, c: const course::Course&) {
    var s = sim::create(t, c);
    defer sim::destroy(s);
    harness::near("the crate's mass in kilograms, as authored", physics::mass(sim::prop_body(s, CRATE)), 20.0,
                  MASS_TOLERANCE);
    harness::near("the cone's mass in kilograms, its density over its volume", physics::mass(sim::prop_body(s, CONE)),
                  400.0 * CONE_VOLUME, MASS_TOLERANCE * 10.0);
}

// A prop placed on the ground, and not touched, stays where it is.
fn rests_where_it_was_put(t: tuning::Tuning, c: const course::Course&) {
    var s = sim::create(t, c);
    defer sim::destroy(s);
    for _ in REST_STEPS { sim::step(s, command::IDLE); }
    let cone = physics::transform(sim::prop_body(s, CONE));
    harness::within("the cone's drift from its authored place after 3 s, in metres",
                    length(cone.p - c.props[CONE].transform.p), 0.0, SETTLED);
    harness::within("the cone's speed after 3 s, in metres per second",
                    length(physics::linear_velocity(sim::prop_body(s, CONE))), 0.0, SETTLED);
    // The crate is in the target's way, which has not yet reached it at 1 s.
    var early = sim::create(t, c);
    defer sim::destroy(early);
    for _ in t.step_hz { sim::step(early, command::IDLE); }
    harness::within("the crate's drift from its authored place after 1 s, in metres",
                    length(physics::position(sim::prop_body(early, CRATE)) - c.props[CRATE].transform.p), 0.0, SETTLED);
}

// The target runs into the crate and carries it along ahead of it; the cone it never nears stays.
fn is_knocked_by_a_moving_body(t: tuning::Tuning, c: const course::Course&) {
    var s = sim::create(t, c);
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
    var s = sim::create(t, c);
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

// A prop is drawn at the pose of its body at the step's end, and half way to it halfway from the step before.
fn is_drawn_between_its_steps(t: tuning::Tuning, c: const course::Course&) {
    var s = sim::create(t, c);
    defer sim::destroy(s);
    for _ in KNOCK_STEPS { sim::step(s, command::IDLE); }
    let body = physics::position(sim::prop_body(s, CRATE));
    harness::check("the crate is drawn at its body's pose at the end of the step",
                   length(sim::prop_pose(s, CRATE, 1.0).p - body) <= SETTLED / 100.0);
    let before = sim::prop_pose(s, CRATE, 0.0).p;
    harness::check("and half way to it half way from the step before",
                   length(sim::prop_pose(s, CRATE, 0.5).p - (before + body) * 0.5) <= SETTLED / 100.0);
    harness::check("while it moves, the step before is behind it", body.z - before.z > SETTLED);
}

fn same(a: physics::Transform, b: physics::Transform) -> bool {
    return length(a.p - b.p) <= 1e-6 && abs(a.q.x * b.q.x + a.q.y * b.q.y + a.q.z * b.q.z + a.q.w * b.q.w) >= 1.0 - 1e-6;
}
