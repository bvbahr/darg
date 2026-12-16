// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The simulation driven by scripted commands alone: no window, no device, no frame clock.

namespace sim_tests;

import command;
import math;
import tests.harness;
import physics;
import sim;
import tuning;

let TUNING_PATH = "content/tuning.json";
// The box lands from its spawn height with a little sideways settling; a centimetre is still "put".
let SETTLE_TOLERANCE: f32 = 0.01;
// A push along one axis may bleed this fraction of its travel into the other.
let CROSS_AXIS_SHARE: f32 = 0.01;
let SECOND_OF_STEPS = 60;

fn run() {
    let t, err = tuning::read(TUNING_PATH);
    guard err.len == 0 else { abort(err); }

    ticks_advance_time_exactly(t);
    idle_box_stays_put(t);
    throttle_pushes_forward(t);
    steer_pushes_right(t);
    out_of_range_commands_are_clamped(t);
    same_commands_give_the_same_world(t);
    poses_follow_steps(t);
}

fn ticks_advance_time_exactly(t: tuning::Tuning) {
    var s = sim::create(t);
    defer sim::destroy(s);
    for _ in 2 * t.step_hz { sim::step(s, command::IDLE); }
    harness::check("two seconds of steps are 2 * step_hz ticks", s.tick == 2 * t.step_hz);
    harness::check("two seconds of steps elapse exactly two seconds", sim::elapsed(s) == 2.0);
}

fn idle_box_stays_put(t: tuning::Tuning) {
    var s = sim::create(t);
    defer sim::destroy(s);
    for _ in 2 * SECOND_OF_STEPS { sim::step(s, command::IDLE); }
    let p = s.box_pose.current.p;
    harness::check("an idle box does not slide", abs(p.x - t.box.spawn.x) < SETTLE_TOLERANCE
                                               && abs(p.z - t.box.spawn.z) < SETTLE_TOLERANCE);
    harness::check("an idle box rests on the ground", abs(p.y - t.box.half_extents.y) < 0.01);
}

fn throttle_pushes_forward(t: tuning::Tuning) {
    var s = sim::create(t);
    defer sim::destroy(s);
    for _ in SECOND_OF_STEPS { sim::step(s, command::Command { throttle: 1.0, steer: 0.0 }); }
    let p = s.box_pose.current.p;
    harness::check("full throttle moves the box forward, along +z", p.z > t.box.spawn.z + 0.1);
    harness::check("full throttle does not move it sideways",
                   abs(p.x - t.box.spawn.x) < CROSS_AXIS_SHARE * abs(p.z - t.box.spawn.z));
}

fn steer_pushes_right(t: tuning::Tuning) {
    var s = sim::create(t);
    defer sim::destroy(s);
    for _ in SECOND_OF_STEPS { sim::step(s, command::Command { throttle: 0.0, steer: 1.0 }); }
    let p = s.box_pose.current.p;
    harness::check("full steer moves the box right, along -x", p.x < t.box.spawn.x - 0.1);
}

// The boundary defends the simulation: a bound lies in the command's range, not in the caller.
fn out_of_range_commands_are_clamped(t: tuning::Tuning) {
    var full = sim::create(t);
    defer sim::destroy(full);
    var over = sim::create(t);
    defer sim::destroy(over);
    for _ in SECOND_OF_STEPS {
        sim::step(full, command::Command { throttle: 1.0, steer: 0.0 });
        sim::step(over, command::Command { throttle: 50.0, steer: 0.0 });
    }
    harness::check("a throttle of 50 is a throttle of 1", full.box_pose.current.p.z == over.box_pose.current.p.z);
}

fn same_commands_give_the_same_world(t: tuning::Tuning) {
    var a = sim::create(t);
    defer sim::destroy(a);
    var b = sim::create(t);
    defer sim::destroy(b);
    for i in SECOND_OF_STEPS {
        let c = command::Command { throttle: if i % 7 < 3 { 1.0 } else { 0.0 }, steer: 0.5 };
        sim::step(a, c);
        sim::step(b, c);
    }
    let pa = a.box_pose.current;
    let pb = b.box_pose.current;
    harness::check("two runs of the same commands end at the same pose",
                   pa.p.x == pb.p.x && pa.p.y == pb.p.y && pa.p.z == pb.p.z && pa.q.w == pb.q.w);
}

fn poses_follow_steps(t: tuning::Tuning) {
    var s = sim::create(t);
    defer sim::destroy(s);
    harness::check("before any step the previous and current poses are the spawn",
                   s.box_pose.previous.p.y == s.box_pose.current.p.y
                   && s.box_pose.current.p.y == t.box.spawn.y);
    sim::step(s, command::Command { throttle: 1.0, steer: 0.0 });
    let after_one = s.box_pose.current.p.z;
    sim::step(s, command::Command { throttle: 1.0, steer: 0.0 });
    harness::check("the previous pose is the pose before the latest step", s.box_pose.previous.p.z == after_one);
}
