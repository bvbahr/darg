// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// A scripted target's pose as a function of the step count, against positions worked out by hand.
// The paths are the test's own: an L of two segments run at different speeds, and a square.

namespace target_tests;

import frame;
import math;
import physics;
import target;
import tests.harness;
import vec;

let STEP_HZ = 60;
let TOLERANCE: f32 = 0.0001;

fn run() {
    // 10 m along +z at 2 m/s (5 s), then 10 m along +x at 5 m/s (2 s): T = 7 s.
    var l = target::Path { mode: target::Mode.Once, waypoints: [] };
    l.waypoints.push(target::Waypoint { position: float3_0, speed: 2.0 });
    l.waypoints.push(target::Waypoint { position: float3 { 0.0, 0.0, 10.0 }, speed: 5.0 });
    l.waypoints.push(target::Waypoint { position: float3 { 10.0, 0.0, 10.0 }, speed: 1.0 });
    once_holds_at_the_end(l);
    pingpong_returns_at_twice_the_period(l);
    loop_repeats_with_its_period();
}

fn at(path: const target::Path&, seconds: f64) -> physics::Transform {
    return target::pose_at(path, (seconds * STEP_HZ) as i64, STEP_HZ);
}

fn is(pose: physics::Transform, position: float3, heading: float3) -> bool {
    return length(pose.p - position) < TOLERANCE && length(physics::rotate(pose.q, frame::FORWARD) - heading) < TOLERANCE;
}

// Heading +x, a quarter turn left of forward.
let LEFT = float3 { 1.0, 0.0, 0.0 };

fn once_holds_at_the_end(l: const target::Path&) {
    harness::check("a target starts at its first waypoint, heading along the first segment",
                   is(at(l, 0.0), float3_0, frame::FORWARD));
    harness::check("at 2 m/s it is 5 m along after 2.5 s", is(at(l, 2.5), float3 { 0.0, 0.0, 5.0 }, frame::FORWARD));
    harness::check("the second segment, at its own 5 m/s, is half run 1 s into it",
                   is(at(l, 6.0), float3 { 5.0, 0.0, 10.0 }, LEFT));
    harness::check("its period is the segments' lengths over their speeds", target::period(l) == 7.0);
    harness::check("once stops at the last waypoint", is(at(l, 7.0), float3 { 10.0, 0.0, 10.0 }, LEFT));
    harness::check("and stays there", is(at(l, 100.0), float3 { 10.0, 0.0, 10.0 }, LEFT));
}

fn pingpong_returns_at_twice_the_period(once: const target::Path&) {
    var l = once;
    l.mode = target::Mode.Pingpong;
    harness::check("pingpong runs out as once does", is(at(l, 6.0), float3 { 5.0, 0.0, 10.0 }, LEFT));
    harness::check("and comes back along the same segment at the same speed, turned round",
                   is(at(l, 8.0), float3 { 5.0, 0.0, 10.0 }, -LEFT));
    harness::check("the first segment back is run at its own speed",
                   is(at(l, 11.5), float3 { 0.0, 0.0, 5.0 }, -frame::FORWARD));
    harness::check("at twice the period it is back at the start", length(at(l, 14.0).p) < TOLERANCE);
    harness::check("and sets out again", is(at(l, 16.5), float3 { 0.0, 0.0, 5.0 }, frame::FORWARD));
}

fn loop_repeats_with_its_period() {
    // A 10 m square: 5 s, 2 s, 2 s, then 1 s back to the start; T = 10 s.
    var square = target::Path { mode: target::Mode.Loop, waypoints: [] };
    square.waypoints.push(target::Waypoint { position: float3_0, speed: 2.0 });
    square.waypoints.push(target::Waypoint { position: float3 { 0.0, 0.0, 10.0 }, speed: 5.0 });
    square.waypoints.push(target::Waypoint { position: float3 { 10.0, 0.0, 10.0 }, speed: 5.0 });
    square.waypoints.push(target::Waypoint { position: float3 { 10.0, 0.0, 0.0 }, speed: 10.0 });
    harness::check("a loop's period includes the way back to its first waypoint", target::period(square) == 10.0);
    harness::check("a loop closes from its last waypoint to its first at the last one's speed",
                   is(at(square, 9.5), float3 { 5.0, 0.0, 0.0 }, -LEFT));
    harness::check("a loop repeats with its period", is(at(square, 12.5), float3 { 0.0, 0.0, 5.0 }, frame::FORWARD));
    var same = true;
    for tick in 600 {
        let a = target::pose_at(square, tick, STEP_HZ);
        let b = target::pose_at(square, tick + 600, STEP_HZ);
        same = same && length(a.p - b.p) < TOLERANCE;
    }
    harness::check("every step of a lap is where the same step of the next lap is", same);
}
