// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The simulation driven by scripted commands alone: no window, no device, no frame clock.

namespace sim_tests;

import command;
import course;
import course_load;
import math;
import tests.harness;
import physics;
import sim;
import target;
import tests.fixtures;
import tuning;
import vec;

// The box lands from its spawn height with a little sideways settling; a centimetre is still "put".
let SETTLE_TOLERANCE: f32 = 0.01;
// A push along one axis may bleed this fraction of its travel into the other.
let CROSS_AXIS_SHARE: f32 = 0.01;
// Ten seconds at 60 Hz: the fixture's target is out and on its way back by then.
let TARGET_STEPS = 600;
// The kinematic body is moved by a velocity that reaches the pose in one step; f32 leaves it this near.
let TARGET_TOLERANCE: f32 = 0.001;
// Box3D turns a kinematic body by the sine of half its target turn and integrates that to first
// order, so a step of an eighth of a turn falls about 0.003 rad short (theta^3 / 24 and the sub-steps'
// own); the next step aims at the path again, so it never adds up. Turning past Box3D's cap, a half turn a step misses by 2.4 rad.
let TURN_TOLERANCE: f32 = 0.004;
// Across the ground from where it was dropped: a cube left alone settles in place, well within this.
let STRUCK_DISTANCE: f32 = 1.0;

fn run() {
    let t = fixtures::read_tuning();
    var c = course::Course { .. };
    let err = fixtures::read_course(c);
    harness::check(str("the fixture course loads: ", err), err.len == 0);
    ticks_advance_time_exactly(t, c);
    idle_box_stays_put(t, c);
    throttle_pushes_forward(t, c);
    steer_pushes_right(t, c);
    out_of_range_commands_are_clamped(t, c);
    same_commands_give_the_same_world(t, c);
    poses_follow_steps(t, c);
    target_follows_its_path(t, c);
    target_turns_with_its_path(t);
    targets_and_cubes_replay_exactly(t, c);
}

fn ticks_advance_time_exactly(t: tuning::Tuning, c: const course::Course&) {
    var s = sim::create(t, c);
    defer sim::destroy(s);
    for _ in 2 * t.step_hz { sim::step(s, command::IDLE); }
    harness::check("two seconds of steps are 2 * step_hz ticks", s.tick == 2 * t.step_hz);
    harness::check("two seconds of steps elapse exactly two seconds", sim::elapsed(s) == 2.0);
}

fn idle_box_stays_put(t: tuning::Tuning, c: const course::Course&) {
    var s = sim::create(t, c);
    defer sim::destroy(s);
    for _ in 2 * t.step_hz { sim::step(s, command::IDLE); }
    let p = s.box_pose.current.p;
    harness::check("an idle box does not slide", abs(p.x - t.box.spawn.x) < SETTLE_TOLERANCE
                                               && abs(p.z - t.box.spawn.z) < SETTLE_TOLERANCE);
    harness::check("an idle box rests on the ground", abs(p.y - t.box.half_extents.y) < 0.01);
}

fn throttle_pushes_forward(t: tuning::Tuning, c: const course::Course&) {
    var s = sim::create(t, c);
    defer sim::destroy(s);
    for _ in t.step_hz { sim::step(s, command::Command { throttle: 1.0, steer: 0.0 }); }
    let p = s.box_pose.current.p;
    harness::check("full throttle moves the box forward, along +z", p.z > t.box.spawn.z + 0.1);
    harness::check("full throttle does not move it sideways",
                   abs(p.x - t.box.spawn.x) < CROSS_AXIS_SHARE * abs(p.z - t.box.spawn.z));
}

fn steer_pushes_right(t: tuning::Tuning, c: const course::Course&) {
    var s = sim::create(t, c);
    defer sim::destroy(s);
    for _ in t.step_hz { sim::step(s, command::Command { throttle: 0.0, steer: 1.0 }); }
    let p = s.box_pose.current.p;
    harness::check("full steer moves the box right, along -x", p.x < t.box.spawn.x - 0.1);
}

// The boundary defends the simulation: a bound lies in the command's range, not in the caller.
fn out_of_range_commands_are_clamped(t: tuning::Tuning, c: const course::Course&) {
    var full = sim::create(t, c);
    defer sim::destroy(full);
    var over = sim::create(t, c);
    defer sim::destroy(over);
    for _ in t.step_hz {
        sim::step(full, command::Command { throttle: 1.0, steer: 0.0 });
        sim::step(over, command::Command { throttle: 50.0, steer: 0.0 });
    }
    harness::check("a throttle of 50 is a throttle of 1", full.box_pose.current.p.z == over.box_pose.current.p.z);
}

fn same_commands_give_the_same_world(t: tuning::Tuning, c: const course::Course&) {
    var a = sim::create(t, c);
    defer sim::destroy(a);
    var b = sim::create(t, c);
    defer sim::destroy(b);
    for i in t.step_hz {
        let cmd = command::Command { throttle: if i % 7 < 3 { 1.0 } else { 0.0 }, steer: 0.5 };
        sim::step(a, cmd);
        sim::step(b, cmd);
    }
    let pa = a.box_pose.current;
    let pb = b.box_pose.current;
    harness::check("two runs of the same commands end at the same pose", same(pa, pb));
}

fn same(a: physics::Transform, b: physics::Transform) -> bool {
    return a.p.x == b.p.x && a.p.y == b.p.y && a.p.z == b.p.z
        && a.q.x == b.q.x && a.q.y == b.q.y && a.q.z == b.q.z && a.q.w == b.q.w;
}

// The kinematic body is where its path says for the step count, however long it has run.
fn target_follows_its_path(t: tuning::Tuning, c: const course::Course&) {
    var s = sim::create(t, c);
    defer sim::destroy(s);
    for _ in TARGET_STEPS { sim::step(s, command::IDLE); }
    let path = c.targets[0].path;
    let expected = target::pose_at(path, TARGET_STEPS, t.step_hz);
    harness::check(str("after ", TARGET_STEPS, " steps the target body is within a millimetre of its path's pose"),
                   length(physics::position(sim::target_body(s, 0)) - expected.p) <= TARGET_TOLERANCE);
    harness::check("the drawn target pose at the latest step is its path's pose",
                   length(sim::target_pose(s, 0, 1.0).p - expected.p) <= TARGET_TOLERANCE);
}

// At every step of a run out and back along an L, through its quarter turn and its half turns, the
// target's body has the pose the target is drawn at.
fn target_turns_with_its_path(t: tuning::Tuning) {
    var c = course::Course { .. };
    let err = course_load::read(fixtures::TURNS_PATH, c);
    harness::check(str("the turns fixture loads: ", err), err.len == 0);
    var s = sim::create(t, c);
    defer sim::destroy(s);
    let steps = (target::period(c.targets[0].path, t.step_hz) * t.step_hz) as i64 + 1;
    var apart:  f32 = 0.0;
    var turned: f32 = 0.0;
    for _ in steps {
        sim::step(s, command::IDLE);
        let body = physics::transform(sim::target_body(s, 0));
        let drawn = sim::target_pose(s, 0, 1.0);
        apart = max(apart, length(body.p - drawn.p));
        turned = max(turned, angle_between(body.q, drawn.q));
    }
    harness::measure("the target body's largest turn from its drawn pose in radians", turned);
    harness::check(str("through its turns the target body is within ", TARGET_TOLERANCE, " m of its drawn pose"),
                   apart <= TARGET_TOLERANCE);
    harness::check(str("and within ", TURN_TOLERANCE, " radians of its drawn heading"), turned <= TURN_TOLERANCE);
}

// The angle of the rotation from `a` to `b`.
fn angle_between(a: physics::Quat, b: physics::Quat) -> f32 {
    let cosine = abs(a.x * b.x + a.y * b.y + a.z * b.z + a.w * b.w);
    return 2.0 * acos(min(cosine, 1.0));
}

// Two worlds stepped alike agree exactly, a box knocked about by the target included.
fn targets_and_cubes_replay_exactly(t: tuning::Tuning, c: const course::Course&) {
    var a = sim::create(t, c);
    defer sim::destroy(a);
    var b = sim::create(t, c);
    defer sim::destroy(b);
    let in_a = drop_in_the_targets_way(a, c);
    let in_b = drop_in_the_targets_way(b, c);
    let spawn = physics::position(in_a);
    for _ in TARGET_STEPS {
        sim::step(a, command::IDLE);
        sim::step(b, command::IDLE);
    }
    harness::check("two sims stepped alike have their targets at the same pose",
                   same(physics::transform(sim::target_body(a, 0)), physics::transform(sim::target_body(b, 0))));
    harness::check("and a box the target struck at the same pose",
                   same(physics::transform(in_a), physics::transform(in_b)));
    let pushed = physics::position(in_a) - spawn;
    harness::check(str("which the target did strike: it was pushed ", STRUCK_DISTANCE, " m from where it was dropped"),
                   length(float3 { pushed.x, 0.0, pushed.z }) > STRUCK_DISTANCE);
}

// A box on the ground between the first target's first two waypoints.
fn drop_in_the_targets_way(s: sim::Sim&, c: const course::Course&) -> physics::Body {
    let w = c.targets[0].path.waypoints;
    let box = physics::create_body(s.world, physics::BodyDef {
        body_type: physics::DYNAMIC,
        position:  (w[0].position + w[1].position) * 0.5,
        ..
    });
    physics::create_box_shape(box, physics::ShapeDef { density: 200.0, .. }, float3 { 0.2, 0.2, 0.2 });
    return box;
}

fn poses_follow_steps(t: tuning::Tuning, c: const course::Course&) {
    var s = sim::create(t, c);
    defer sim::destroy(s);
    harness::check("before any step the previous and current poses are the spawn",
                   s.box_pose.previous.p.y == s.box_pose.current.p.y
                   && s.box_pose.current.p.y == t.box.spawn.y);
    sim::step(s, command::Command { throttle: 1.0, steer: 0.0 });
    let after_one = s.box_pose.current.p.z;
    sim::step(s, command::Command { throttle: 1.0, steer: 0.0 });
    harness::check("the previous pose is the pose before the latest step", s.box_pose.previous.p.z == after_one);
}
