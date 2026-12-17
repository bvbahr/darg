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
import gearbox;
import host;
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
    reverses_from_rest_and_keeps_reversing(t, c, start);
    does_not_reverse_through_a_spin(t, c, start);
    enters_reverse_on_the_step_under_the_threshold(t, c, start);
    enters_reverse_and_clears_a_shift(t, c, start);
    leaves_reverse_on_release_or_throttle(t, c, start);
    brakes_again_while_rolling_backwards(t, c, start);
    reverses_again_on_a_reset_with_the_brake_held(t, c, start);
    keeps_reverse_under_the_handbrake(t, c, start);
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

// The pedal brakes above the reversing speed and drives backwards below it, unless the throttle is on, and once
// driving backwards keeps on at any speed while it is held and the throttle stays off (the latch).
fn the_brake_pedal_turns_to_reverse() {
    let below: f32 = 1.0;
    let rolling = sim::controls(FULL_BRAKE, 5.0, false, below);
    harness::check("the brake at speed brakes", rolling.controls.brake == 1.0 && rolling.controls.throttle == 0.0 && !rolling.reversing);
    let slow = sim::controls(FULL_BRAKE, 0.5, false, below);
    harness::check("the brake near a stop drives backwards and latches", slow.controls.brake == 0.0 && slow.controls.throttle == -1.0 && slow.reversing);
    let held = sim::controls(FULL_BRAKE, 5.0, true, below);
    harness::check("a latched brake keeps driving backwards above the threshold", held.controls.brake == 0.0 && held.controls.throttle == -1.0 && held.reversing);
    let half = sim::controls(command::Command { throttle: 0.0, brake: 0.5, handbrake: 0.0, steer: 0.0, reset: false }, 0.0, true, below);
    harness::check("the drive backwards is the brake's own travel", half.controls.throttle == -0.5);
    let released = sim::controls(command::IDLE, 5.0, true, below);
    harness::check("releasing the brake leaves the latch", !released.reversing && released.controls.throttle == 0.0 && released.controls.brake == 0.0);
    let touched = sim::controls(command::Command { throttle: 0.2, brake: 1.0, handbrake: 0.0, steer: 0.0, reset: false }, 0.5, true, below);
    harness::check("touching the throttle leaves the latch, and the brake with it brakes",
                   !touched.reversing && touched.controls.brake == 1.0 && touched.controls.throttle == 0.2);
    let both = sim::controls(command::Command { throttle: 1.0, brake: 1.0, handbrake: 0.0, steer: 0.0, reset: false }, 0.0, false, below);
    harness::check("the brake with the throttle on brakes", both.controls.brake == 1.0 && both.controls.throttle == 1.0 && !both.reversing);
    let right = sim::controls(command::Command { throttle: 0.0, brake: 0.0, handbrake: 0.0, steer: 0.25, reset: false }, 0.0, false, below);
    harness::check("a steer to the right is the car's steer away from its left", right.controls.steer == -0.25);
}

// Sets the chassis moving at `velocity` m/s in the world, the wheels not turning.
fn set_moving(s: sim::Sim&, velocity: float3) {
    physics::set_linear_velocity(s.car.chassis, velocity);
}

// A speed along the chassis's own forward, which is the car's start heading.
fn along_forward(s: sim::Sim&, speed: f32) -> float3 {
    return physics::rotate(physics::transform(s.car.chassis).q, frame::FORWARD) * speed;
}

fn driving_backwards(s: sim::Sim&) -> bool {
    return car::gear(s.car) == gearbox::REVERSE;
}

// The brake held from rest accelerates the car backwards past the reversing speed, and the latch keeps it
// reversing there, where the threshold alone would brake it back to a hover.
fn reverses_from_rest_and_keeps_reversing(t: tuning::Tuning, c: const course::Course&, start: i64) {
    var s = create(t, c, start);
    defer sim::destroy(s);
    hold(s, FULL_BRAKE, 2 * t.step_hz);
    let earlier = car::speed(s.car);
    hold(s, FULL_BRAKE, t.step_hz);
    harness::measure("reverse: forward speed 2 s into the held brake, m/s", earlier);
    harness::measure("reverse: forward speed 3 s into the held brake, m/s", car::speed(s.car));
    harness::check("reverse: the held brake takes the car backwards past the reversing speed", car::speed(s.car) < -2.0 * t.vehicle.reverse_below);
    harness::check("reverse: and it is still speeding up backwards a second later, not hovering", car::speed(s.car) < earlier - 0.1);
    harness::check("reverse: the latch is set and the box is in reverse", s.reversing && driving_backwards(s));
}

// A car spinning at road speed passes through zero forward speed under the brake; it is not slow over the
// ground, so it brakes and does not reverse. The spin is the velocity turned through half a turn about the car
// at 8 m/s, each step's start set so, with the brake held throughout.
fn does_not_reverse_through_a_spin(t: tuning::Tuning, c: const course::Course&, start: i64) {
    var s = create(t, c, start);
    defer sim::destroy(s);
    let forward = along_forward(s, 1.0);
    let side = cross(forward, frame::UP);
    let steps = t.step_hz / 2;
    var reversed = false;
    var slowest = 8.0;
    var most_forward:  f32 = 0.0;
    var most_backward: f32 = 0.0;
    for i in steps {
        let turn = 3.14159265 * i / ((steps - 1) as f32);
        set_moving(s, forward * (8.0 * cos(turn)) + side * (8.0 * sin(turn)));
        most_forward = max(most_forward, car::speed(s.car));
        most_backward = min(most_backward, car::speed(s.car));
        slowest = min(slowest, car::planar_speed(s.car));
        sim::step(s, FULL_BRAKE);
        reversed = reversed || s.reversing || driving_backwards(s);
    }
    harness::measure("spin: the most forward speed of the half turn, m/s", most_forward);
    harness::measure("spin: its most backward, m/s", most_backward);
    harness::check("spin: the forward speed crosses zero, from over to under the reversing speed", most_forward > t.vehicle.reverse_below && most_backward < -t.vehicle.reverse_below);
    harness::check("spin: the planar speed starts every step at or above the reversing speed", slowest >= t.vehicle.reverse_below);
    harness::check("spin: the brake held through it engages no reverse on any step", !reversed && !s.reversing && !driving_backwards(s));
}

// The step the car's entry into reverse comes on: braking to rest from `speed` forward, the
// step (counting from 1) the latch first sets on, or 0 if it never does.
fn entry_step(t: tuning::Tuning, c: const course::Course&, start: i64, speed: f32) -> i64 {
    var s = create(t, c, start);
    defer sim::destroy(s);
    set_moving(s, along_forward(s, speed));
    for i in 2 * t.step_hz {
        sim::step(s, FULL_BRAKE);
        if s.reversing { return i + 1; }
    }
    return 0;
}

// Braking to rest enters reverse on the step the planar speed starts under the reversing speed, with no
// sustained rest, and not a step before; the same whether the steps come one at a time or inside a frame.
fn enters_reverse_on_the_step_under_the_threshold(t: tuning::Tuning, c: const course::Course&, start: i64) {
    var s = create(t, c, start);
    defer sim::destroy(s);
    set_moving(s, along_forward(s, 3.0));
    var entered = false;
    var early = false;
    var before = car::planar_speed(s.car);
    for _ in 2 * t.step_hz {
        sim::step(s, FULL_BRAKE);
        if s.reversing && !entered {
            entered = true;
            harness::check("entry: the speed the step began at was under the reversing speed", before < t.vehicle.reverse_below);
            harness::check("entry: the box is in reverse on that same step", driving_backwards(s));
        }
        if !entered && (before < t.vehicle.reverse_below || s.reversing) { early = true; }
        before = car::planar_speed(s.car);
    }
    harness::check("entry: no step before it began under the reversing speed", !early);
    harness::check("entry: braking from 3 m/s enters reverse", entered);
    harness::check("entry: and goes on to roll backwards", car::speed(s.car) < 0.0);

    let entry = entry_step(t, c, start, 3.0);
    var frame = 0;
    for f in 3..9 {
        if frame == 0 && (entry - 1) % f > 0 && (entry - 1) % f < f - 1 { frame = f; }
    }
    harness::check("entry: the car enters reverse braking from 3 m/s", entry > 0);
    harness::check("entry: some frame of 3 to 8 steps holds the entry strictly inside it", frame > 0);
    guard entry > 0 && frame > 0 else { return; }
    let frames = entry / frame + 1;
    var single = create(t, c, start);
    defer sim::destroy(single);
    var framed = create(t, c, start);
    defer sim::destroy(framed);
    set_moving(single, along_forward(single, 3.0));
    set_moving(framed, along_forward(framed, 3.0));
    var held = host::held();
    var agrees = true;
    for _ in frames {
        for _ in frame { sim::step(single, FULL_BRAKE); }
        host::run(framed, held, FULL_BRAKE, frame);
        agrees = agrees && same(single.chassis_pose.current, framed.chassis_pose.current) && single.reversing == framed.reversing;
    }
    harness::check("entry: a frame that crosses the threshold midway leaves the world as the same steps one at a time do", agrees);
    harness::check("entry: the frame's last steps drive backwards, from the step the threshold was crossed on", framed.reversing && driving_backwards(framed));
}

// Entering reverse is no shift: a shift in progress is cleared and the clutch is closed on the step.
fn enters_reverse_and_clears_a_shift(t: tuning::Tuning, c: const course::Course&, start: i64) {
    var s = create(t, c, start);
    defer sim::destroy(s);
    s.car.box.shift_left = 0.2;
    sim::step(s, FULL_BRAKE);
    harness::check("entry: reverse is selected on the first step from rest", driving_backwards(s));
    harness::check("entry: a shift in progress is cleared, not carried into reverse", car::shift_left(s.car) == 0.0);
    harness::check("entry: the drive is backwards on that step", s.car.delivered.shaft < 0.0);
}

// Releasing the brake, or touching the throttle, leaves reverse on that step: the forward gear is taken, the
// drive's direction turns with it and no shift is begun.
fn leaves_reverse_on_release_or_throttle(t: tuning::Tuning, c: const course::Course&, start: i64) {
    var s = create(t, c, start);
    defer sim::destroy(s);
    hold(s, FULL_BRAKE, 3 * t.step_hz / 2);
    harness::check("leave: the car is rolling backwards over the reversing speed", car::speed(s.car) < -t.vehicle.reverse_below && s.reversing);
    var touched = create(t, c, start);
    defer sim::destroy(touched);
    hold(touched, FULL_BRAKE, 3 * t.step_hz / 2);

    sim::step(s, command::IDLE);
    harness::check("leave: releasing the brake clears the latch", !s.reversing);
    harness::check("leave: and takes the forward gear on that step", !driving_backwards(s));
    harness::check("leave: with no interruption", car::shift_left(s.car) == 0.0);

    sim::step(touched, FULL_THROTTLE);
    harness::check("leave: touching the throttle clears the latch", !touched.reversing);
    harness::check("leave: and takes the forward gear on that step", !driving_backwards(touched));
    harness::check("leave: with no interruption", car::shift_left(touched.car) == 0.0);
    harness::check("leave: and the drive is forward on that step, the car still rolling backwards", touched.car.delivered.shaft > 0.0 && car::speed(touched.car) < 0.0);
}

// Pressing the brake again while rolling backwards faster than the reversing speed brakes, as it does going
// forwards.
fn brakes_again_while_rolling_backwards(t: tuning::Tuning, c: const course::Course&, start: i64) {
    var s = create(t, c, start);
    defer sim::destroy(s);
    hold(s, FULL_BRAKE, 3 * t.step_hz / 2);
    sim::step(s, command::IDLE);
    let rolling = car::planar_speed(s.car);
    harness::check("rebrake: the car is rolling backwards over the reversing speed", car::speed(s.car) < 0.0 && rolling > 2.0 * t.vehicle.reverse_below);
    sim::step(s, FULL_BRAKE);
    harness::check("rebrake: the brake pressed again does not latch reverse", !s.reversing && !driving_backwards(s));
    hold(s, FULL_BRAKE, t.step_hz / 6);
    harness::check("rebrake: and slows the car", car::planar_speed(s.car) < rolling);
}

// The handbrake cuts the drive's torque and not its direction: with the brake held it still reverses the gear from
// rest, and pulled while reversing it leaves reverse only if the latch does.
fn keeps_reverse_under_the_handbrake(t: tuning::Tuning, c: const course::Course&, start: i64) {
    let both = command::Command { throttle: 0.0, brake: 1.0, handbrake: 1.0, steer: 0.0, reset: false };
    var s = create(t, c, start);
    defer sim::destroy(s);
    sim::step(s, both);
    harness::check("handbrake: the brake and the handbrake at rest select reverse and set the latch", s.reversing && driving_backwards(s));
    harness::check("handbrake: and the handbrake's override cuts the drive to nothing", s.car.delivered.shaft == 0.0);
    harness::near("handbrake: the engine turns at idle, not at the launch revs the pedal's reverse would ask for", s.car.box.revs, s.car.rig.drive.idle, 0.01);
    var moving = create(t, c, start);
    defer sim::destroy(moving);
    hold(moving, FULL_BRAKE, 3 * t.step_hz / 2);
    harness::check("handbrake: the car is reversing at speed", moving.reversing && car::speed(moving.car) < -t.vehicle.reverse_below);
    let drive = moving.car.rig.drive;
    let engine_braking = engine::braking_torque(drive, 0.0, drive.reverse, car::shaft_speed(moving.car));
    sim::step(moving, both);
    harness::check("handbrake: pulled while reversing, the latch and the reverse gear stay", moving.reversing && driving_backwards(moving));
    harness::near("handbrake: the first step's shaft torque is the zero-throttle engine braking at the shaft speed before it, and no drive",
                  moving.car.delivered.shaft, engine_braking, 0.01 * abs(engine_braking) + 0.001);
    harness::check("handbrake: which opposes the way the car rolls", engine_braking > 0.0);
    hold(moving, both, t.step_hz / 6);
    harness::check("handbrake: and the latch and the gear stay through the run", moving.reversing && driving_backwards(moving));
}

// A reset puts the car at rest at its start; with the brake still held it enters reverse on the reset step
// itself, and a frame of several steps takes the reset on its first alone.
fn reverses_again_on_a_reset_with_the_brake_held(t: tuning::Tuning, c: const course::Course&, start: i64) {
    let reset_and_brake = command::Command { throttle: 0.0, brake: 1.0, handbrake: 0.0, steer: 0.0, reset: true };
    var s = create(t, c, start);
    defer sim::destroy(s);
    hold(s, FULL_BRAKE, 3 * t.step_hz / 2);
    let at = c.starts[start].position;
    harness::check("reset: the car has driven off backwards", length(s.chassis_pose.current.p - at) > 1.0);
    sim::step(s, reset_and_brake);
    harness::check("reset: back at its start with the brake held, it drives backwards on the reset step", s.reversing && driving_backwards(s) && length(s.chassis_pose.current.p - at) < 0.1);
    sim::step(s, RESET);
    harness::check("reset: without the brake it leaves the latch", !s.reversing && !driving_backwards(s));

    // A frame of four steps against the reset step then three ordinary brake steps, from the same drive-off.
    var reference = create(t, c, start);
    defer sim::destroy(reference);
    var framed = create(t, c, start);
    defer sim::destroy(framed);
    hold(reference, FULL_BRAKE, 3 * t.step_hz / 2);
    hold(framed, FULL_BRAKE, 3 * t.step_hz / 2);
    let from = framed.tick;
    sim::step(reference, reset_and_brake);
    hold(reference, FULL_BRAKE, 3);
    var frames = host::held();
    host::run(framed, frames, reset_and_brake, 4);
    harness::check("reset: the frame of four steps advanced the clock four steps", framed.tick - from == 4);
    harness::check("reset: and left the world as one reset step then three brake steps do",
                   same(framed.chassis_pose.current, reference.chassis_pose.current) && framed.reversing == reference.reversing);
    harness::check("reset: reversing from its start, so reset once and not on every step", framed.reversing && driving_backwards(framed) && car::speed(framed.car) < 0.0);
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
