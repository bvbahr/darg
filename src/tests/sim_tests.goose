// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The simulation driven by scripted commands alone: no window, no device, no frame clock.

namespace sim_tests;

import car;
import command;
import course;
import course_load;
import engine;
import frame;
import math;
import physics;
import readout;
import rig;
import sim;
import target;
import tests.fixtures;
import tests.harness;
import tuning;
import vec;

// The 4x4 settles on its springs from its spawn; a centimetre is still "put".
let SETTLE_TOLERANCE: f32 = 0.01;
// A straight drive may bleed this share of its travel sideways.
let CROSS_AXIS_SHARE: f32 = 0.01;
// Ten seconds at 60 Hz: the fixture's target is out and on its way back by then.
let TARGET_STEPS = 600;
// The kinematic body is moved by a velocity that reaches the pose in one step; f32 leaves it this near.
let TARGET_TOLERANCE: f32 = 0.001;
// Box3D turns a kinematic body by the sine of half its target turn and integrates that to first
// order, so a step of pi/8 falls about 0.003 rad short (theta^3 / 24 and the sub-steps'
// own); the next step aims at the path again, so it never adds up. Turning past Box3D's cap, a half turn a step misses by 2.4 rad.
let TURN_TOLERANCE: f32 = 0.004;
// Across the ground from where it was dropped: a cube left alone settles in place, well within this.
let STRUCK_DISTANCE: f32 = 1.0;
// How far a still car moves in the one step after a reset: it starts at rest at its loaded height.
let RESET_STEP_TOLERANCE: f32 = 0.002;

// The most steps a launch at full throttle takes to its first shift, at 60 Hz: ten seconds.
let SHIFT_SEARCH_STEPS = 600;
// The acceleration the one step after a reset may read: it settles on its springs from rest (0.0006 measured).
let RESET_ACCELERATION_BOUND: f32 = 0.01;

let FULL_THROTTLE = command::Command { throttle: 1.0, brake: 0.0, handbrake: 0.0, steer: 0.0, reset: false };
let FULL_BRAKE = command::Command { throttle: 0.0, brake: 1.0, handbrake: 0.0, steer: 0.0, reset: false };
let RESET = command::Command { throttle: 0.0, brake: 0.0, handbrake: 0.0, steer: 0.0, reset: true };

fn run() {
    let t = fixtures::read_tuning();
    var c = course::Course { .. };
    let err = fixtures::read_course(c);
    harness::check(str("the fixture course loads: ", err), err.len == 0);
    let start = course::start_named(c, t.vehicle.start);
    harness::check("the fixture tuning's start is the fixture course's", start != course::NO_START);
    harness::check("a start the course does not have is none", course::start_named(c, "nowhere") == course::NO_START);
    ticks_advance_time_exactly(t, c, start);
    stands_at_its_start(t, c, start);
    throttle_drives_forward(t, c, start);
    steer_turns_right(t, c, start);
    brakes_then_reverses(t, c, start);
    the_brake_pedal_turns_to_reverse();
    out_of_range_commands_are_clamped(t, c, start);
    same_commands_give_the_same_world(t, c, start);
    poses_follow_steps(t, c, start);
    resets_to_its_start(t, c, start);
    reads_its_acceleration(t, c, start);
    reads_a_known_acceleration(t, c, start);
    reads_a_shift_in_the_gear_line(t, c, start);
    resets_the_gearbox(t, c, start);
    target_follows_its_path(t, c, start);
    target_turns_with_its_path(t);
    targets_and_cubes_replay_exactly(t, c, start);
}

fn create(t: tuning::Tuning, c: const course::Course&, start: i64) -> sim::Sim {
    return sim::create(t, c, fixtures::the_4x4(), fixtures::chassis_boxes(), start);
}

fn hold(s: sim::Sim&, cmd: command::Command, steps: i64) {
    for _ in steps { sim::step(s, cmd); }
}

// The acceleration `sim::acceleration` reads is the mean of the steps' over the latest tenth of a second, from
// the fixed steps alone: nothing before a step, nothing left by a reset, and under full throttle from rest a
// positive forward acceleration that the speed gained over that tenth confirms.
fn reads_its_acceleration(t: tuning::Tuning, c: const course::Course&, start: i64) {
    var s = create(t, c, start);
    defer sim::destroy(s);
    harness::check("acceleration: none before the first step", sim::acceleration(s) == 0.0);
    harness::check("readout: a car at rest reads 1st at idle", readout::gear_line(s.car) == str("gear 1   ", readout::fixed(s.car.rig.drive.idle, 0), " rpm"));
    harness::check("readout: and no acceleration", readout::accel_line(s) == "accel 0.00 m/s2 (0.00 g)");
    let window = (sim::ACCELERATION_SECONDS * t.step_hz + 0.5) as i64;
    hold(s, FULL_THROTTLE, t.step_hz);
    let before = car::speed(s.car);
    hold(s, FULL_THROTTLE, window);
    let gained = (car::speed(s.car) - before) / sim::ACCELERATION_SECONDS;
    harness::measure("acceleration: the speed gained over the latest tenth of a second, per second", gained);
    harness::measure("acceleration: the readout, m/s2", sim::acceleration(s));
    harness::near("acceleration: it is the speed gained over the latest tenth, per second", sim::acceleration(s), gained, 0.001);
    harness::check("acceleration: it is forward under full throttle", sim::acceleration(s) > 0.0);
    sim::step(s, RESET);
    harness::measure("acceleration: the step after a reset, m/s2", sim::acceleration(s));
    harness::within("acceleration: a reset empties it, the step after it starting from rest, m/s2", abs(sim::acceleration(s)), 0.0, RESET_ACCELERATION_BOUND);
    harness::check("acceleration: and the steps after it start from the reset's own speed", abs(s.last_speed) < 0.5);
    harness::check("readout: the gear line after a reset is 1st at exactly idle's revs",
                   readout::gear_line(s.car) == str("gear 1   ", readout::fixed(s.car.rig.drive.idle, 0), " rpm"));
}

// A car whose speed is set to `a` m/s² times each step's time reads exactly `a`, the readout in m/s² and in g.
fn reads_a_known_acceleration(t: tuning::Tuning, c: const course::Course&, start: i64) {
    var s = create(t, c, start);
    defer sim::destroy(s);
    let seconds = 1.0 / t.step_hz;
    let a: f32 = 3.0;
    let forward = physics::rotate(physics::transform(s.car.chassis).q, frame::FORWARD);
    for k in 2 * t.step_hz {
        physics::set_linear_velocity(s.car.chassis, forward * (a * seconds * (k + 1)));
        sim::record_acceleration(s, seconds);
    }
    harness::near("acceleration: a speed rising 3 m/s each second reads 3 m/s2", sim::acceleration(s), a, 0.001);
    let g = length(t.gravity);
    harness::check("readout: and the line says it in m/s2 and g",
                   readout::accel_line(s) == str("accel ", readout::fixed(a, 2), " m/s2 (", readout::fixed(a / g, 2), " g)"));
    var weightless = t;
    weightless.gravity = float3_0;
    var w = create(weightless, c, start);
    defer sim::destroy(w);
    harness::check("readout: with no gravity the line is in m/s2 alone and does not divide by it", readout::accel_line(w) == "accel 0.00 m/s2");
}

// Through a shift the clutch is open: the revs read are the free ones of the throttle held, the gear line says the
// shift's time left in milliseconds, and once it closes the line has no shift in it.
fn reads_a_shift_in_the_gear_line(t: tuning::Tuning, c: const course::Course&, start: i64) {
    var s = create(t, c, start);
    defer sim::destroy(s);
    var shifting = false;
    for _ in SHIFT_SEARCH_STEPS {
        sim::step(s, FULL_THROTTLE);
        if car::shift_left(s.car) > 0.0 { shifting = true; break; }
    }
    harness::check("readout: a launch at full throttle reaches its first shift", shifting);
    guard shifting else { return; }
    harness::check("readout: it is the 1st to 2nd", car::gear(s.car) == 1);
    harness::near("readout: the revs through the shift are the free revs of the throttle, rpm", s.car.box.revs, engine::free_revs(s.car.rig.drive, 1.0), 0.001);
    harness::check("readout: the gear line names the gear, the free revs and the shift's time left",
                   readout::gear_line(s.car) == str("gear 2   ", readout::fixed(s.car.box.revs, 0), " rpm   shifting ", readout::fixed(car::shift_left(s.car) * 1000.0, 0), " ms"));
    for _ in (s.car.rig.drive.shift_seconds * t.step_hz) as i64 + 2 { sim::step(s, FULL_THROTTLE); }
    harness::check("readout: the shift over, the line has the gear and the revs alone",
                   readout::gear_line(s.car) == str("gear ", car::gear(s.car) + 1, "   ", readout::fixed(s.car.box.revs, 0), " rpm"));
}

// A reset in the middle of a shift, with the gear, the inhibit and the anti-hunting timers all set, leaves the box in
// 1st with the clutch closed, the inhibit clear and the timers run out.
fn resets_the_gearbox(t: tuning::Tuning, c: const course::Course&, start: i64) {
    var s = create(t, c, start);
    defer sim::destroy(s);
    hold(s, FULL_THROTTLE, 10);
    s.car.box.gear = 3;
    s.car.box.shift_left = 0.2;
    s.car.box.downshift_hold = 0.4;
    s.car.box.wheelspin_veto = 1.0;
    car::set_inhibit(s.car, true);
    sim::step(s, RESET);
    let box = s.car.box;
    harness::check("reset: the box is in 1st with the clutch closed", car::gear(s.car) == 0 && car::shift_left(s.car) == 0.0);
    harness::check("reset: the inhibit is clear", !car::inhibited(s.car));
    harness::check("reset: the hold and the wheelspin veto have run out", box.downshift_hold == 0.0 && box.wheelspin_veto == 0.0);
}

fn ticks_advance_time_exactly(t: tuning::Tuning, c: const course::Course&, start: i64) {
    var s = create(t, c, start);
    defer sim::destroy(s);
    hold(s, command::IDLE, 2 * t.step_hz);
    harness::check("two seconds of steps are 2 * step_hz ticks", s.tick == 2 * t.step_hz);
    harness::check("two seconds of steps elapse exactly two seconds", sim::elapsed(s) == 2.0);
}

fn stands_at_its_start(t: tuning::Tuning, c: const course::Course&, start: i64) {
    var s = create(t, c, start);
    defer sim::destroy(s);
    hold(s, command::IDLE, 2 * t.step_hz);
    let p = s.chassis_pose.current.p;
    let at = c.starts[start].position;
    harness::check("an idle 4x4 does not roll off its start", abs(p.x - at.x) < SETTLE_TOLERANCE && abs(p.z - at.z) < SETTLE_TOLERANCE);
    harness::within("an idle 4x4 stands at its loaded height above the start",
                    p.y - at.y - s.car.rig.standing_height, -SETTLE_TOLERANCE, SETTLE_TOLERANCE);
}

fn throttle_drives_forward(t: tuning::Tuning, c: const course::Course&, start: i64) {
    var s = create(t, c, start);
    defer sim::destroy(s);
    hold(s, FULL_THROTTLE, t.step_hz);
    let p = s.chassis_pose.current.p;
    let at = c.starts[start].position;
    harness::check("full throttle drives the 4x4 forward, along +z", p.z > at.z + 0.5);
    harness::check("full throttle does not move it sideways", abs(p.x - at.x) < CROSS_AXIS_SHARE * abs(p.z - at.z));
}

// The command steers to the right; the 4x4's forward turns from +z towards -x.
fn steer_turns_right(t: tuning::Tuning, c: const course::Course&, start: i64) {
    var s = create(t, c, start);
    defer sim::destroy(s);
    hold(s, command::Command { throttle: 0.5, brake: 0.0, handbrake: 0.0, steer: 1.0, reset: false }, 2 * t.step_hz);
    let forward = physics::rotate(s.chassis_pose.current.q, frame::FORWARD);
    harness::check("full right steer turns the 4x4's forward towards -x", forward.x < -0.1);
}

// From a standstill the brake pedal drives backwards.
fn brakes_then_reverses(t: tuning::Tuning, c: const course::Course&, start: i64) {
    var s = create(t, c, start);
    defer sim::destroy(s);
    hold(s, FULL_BRAKE, t.step_hz);
    harness::check("the brake held from a standstill reverses the 4x4, along -z",
                   s.chassis_pose.current.p.z < c.starts[start].position.z - 0.1);
}

// The pedal brakes above the reversing speed and drives backwards below it, unless the throttle is on.
fn the_brake_pedal_turns_to_reverse() {
    let below: f32 = 1.0;
    let rolling = sim::controls(FULL_BRAKE, 5.0, below);
    harness::check("the brake at speed brakes", rolling.brake == 1.0 && rolling.throttle == 0.0);
    let slow = sim::controls(FULL_BRAKE, 0.5, below);
    harness::check("the brake near a stop drives backwards", slow.brake == 0.0 && slow.throttle == -1.0);
    let both = sim::controls(command::Command { throttle: 1.0, brake: 1.0, handbrake: 0.0, steer: 0.0, reset: false }, 0.0, below);
    harness::check("the brake with the throttle on brakes", both.brake == 1.0 && both.throttle == 1.0);
    let right = sim::controls(command::Command { throttle: 0.0, brake: 0.0, handbrake: 0.0, steer: 0.25, reset: false }, 0.0, below);
    harness::check("a steer to the right is the car's steer away from its left", right.steer == -0.25);
}

// The boundary defends the simulation: a bound lies in the command's range, not in the caller.
fn out_of_range_commands_are_clamped(t: tuning::Tuning, c: const course::Course&, start: i64) {
    var full = create(t, c, start);
    defer sim::destroy(full);
    var over = create(t, c, start);
    defer sim::destroy(over);
    for _ in t.step_hz {
        sim::step(full, FULL_THROTTLE);
        sim::step(over, command::Command { throttle: 50.0, brake: -3.0, handbrake: -1.0, steer: 0.0, reset: false });
    }
    harness::check("a throttle of 50 is a throttle of 1", full.chassis_pose.current.p.z == over.chassis_pose.current.p.z);
}

fn same_commands_give_the_same_world(t: tuning::Tuning, c: const course::Course&, start: i64) {
    var a = create(t, c, start);
    defer sim::destroy(a);
    var b = create(t, c, start);
    defer sim::destroy(b);
    for i in t.step_hz {
        let cmd = command::Command { throttle: if i % 7 < 3 { 1.0 } else { 0.0 }, brake: 0.0, handbrake: 0.0, steer: 0.5, reset: false };
        sim::step(a, cmd);
        sim::step(b, cmd);
    }
    harness::check("two runs of the same commands end at the same pose", same(a.chassis_pose.current, b.chassis_pose.current));
}

fn same(a: physics::Transform, b: physics::Transform) -> bool {
    return a.p.x == b.p.x && a.p.y == b.p.y && a.p.z == b.p.z
        && a.q.x == b.q.x && a.q.y == b.q.y && a.q.z == b.q.z && a.q.w == b.q.w;
}

fn poses_follow_steps(t: tuning::Tuning, c: const course::Course&, start: i64) {
    var s = create(t, c, start);
    defer sim::destroy(s);
    let spawn = sim::spawn_position(c.starts[start], s.car.rig);
    harness::check("before any step the previous and current poses are the spawn",
                   same(s.chassis_pose.previous, s.chassis_pose.current) && s.chassis_pose.current.p == spawn);
    sim::step(s, FULL_THROTTLE);
    let after_one = s.chassis_pose.current;
    let wheel_after_one = s.wheel_poses[rig::FRONT_LEFT].current;
    sim::step(s, FULL_THROTTLE);
    harness::check("the previous pose is the pose before the latest step", same(s.chassis_pose.previous, after_one));
    harness::check("and so it is for each wheel", same(s.wheel_poses[rig::FRONT_LEFT].previous, wheel_after_one));
}

// A reset puts the 4x4 back at its start, still, wherever it was and however it moved; it is drawn
// there with nothing to blend from where it was.
fn resets_to_its_start(t: tuning::Tuning, c: const course::Course&, start: i64) {
    var s = create(t, c, start);
    defer sim::destroy(s);
    hold(s, command::Command { throttle: 1.0, brake: 0.0, handbrake: 0.0, steer: 0.7, reset: false }, 2 * t.step_hz);
    let spawn = sim::spawn_position(c.starts[start], s.car.rig);
    harness::check("the 4x4 has driven away from its start", length(s.chassis_pose.current.p - spawn) > 1.0);
    sim::step(s, RESET);
    let moved = length(s.chassis_pose.current.p - spawn);
    harness::within("a reset's step leaves the chassis this far from its spawn", moved, 0.0, RESET_STEP_TOLERANCE);
    harness::within("a reset's step leaves the chassis's drawn motion this long",
                    length(s.chassis_pose.current.p - s.chassis_pose.previous.p), 0.0, RESET_STEP_TOLERANCE);
    var fastest: f32 = 0.0;
    for w in s.car.wheels {
        fastest = max(fastest, length(physics::linear_velocity(w.body)));
        fastest = max(fastest, length(physics::angular_velocity(w.body)));
    }
    fastest = max(fastest, length(physics::linear_velocity(s.car.chassis)));
    fastest = max(fastest, length(physics::angular_velocity(s.car.chassis)));
    harness::within("after a reset's step the fastest a body of the 4x4 moves or turns", fastest, 0.0, 0.1);
    let heading = physics::rotate(s.chassis_pose.current.q, frame::FORWARD);
    harness::within("after a reset the 4x4 faces its start's heading", dot(heading, physics::rotate(course::rotation(c.starts[start]), frame::FORWARD)), 0.999, 1.0);
}

// The kinematic body is where its path says for the step count, however long it has run.
fn target_follows_its_path(t: tuning::Tuning, c: const course::Course&, start: i64) {
    var s = create(t, c, start);
    defer sim::destroy(s);
    hold(s, command::IDLE, TARGET_STEPS);
    let path = c.targets[0].path;
    let expected = target::pose_at(path, TARGET_STEPS, t.step_hz);
    harness::check(str("after ", TARGET_STEPS, " steps the target body is within a millimetre of its path's pose"),
                   length(physics::position(sim::target_body(s, 0)) - expected.p) <= TARGET_TOLERANCE);
    harness::check("the drawn target pose at the latest step is its path's pose",
                   length(sim::target_pose(s, 0, 1.0).p - expected.p) <= TARGET_TOLERANCE);
}

// At every step of a run out and back along an L, through its quarter turn and its half turns, the
// target's body has the pose the target is drawn at. The turns fixture is the fixture course with its
// targets replaced, so it has the same start.
fn target_turns_with_its_path(t: tuning::Tuning) {
    var c = course::Course { .. };
    let err = course_load::read(fixtures::TURNS_PATH, c);
    harness::check(str("the turns fixture loads: ", err), err.len == 0);
    let start = course::start_named(c, t.vehicle.start);
    harness::check("the turns fixture has the tuning's start", start != course::NO_START);
    var s = create(t, c, start);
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
fn targets_and_cubes_replay_exactly(t: tuning::Tuning, c: const course::Course&, start: i64) {
    var a = create(t, c, start);
    defer sim::destroy(a);
    var b = create(t, c, start);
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
