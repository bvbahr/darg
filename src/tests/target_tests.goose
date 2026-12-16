// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// A scripted target's pose as a function of the step count, against poses worked out by hand.
// The paths are the test's own: an L of two segments run at different speeds, and a square. Times
// are in steps at 60 Hz, where a turn of pi/8 a step takes 4 steps for a quarter turn and 8
// for a half.

namespace target_tests;

import frame;
import math;
import physics;
import target;
import tests.harness;
import vec;

let STEP_HZ = 60;
let TOLERANCE: f32 = 0.0001;
// A turn's length comes from f32 headings, a ten-millionth of a radian out, a hundred-millionth of a second.
let PERIOD_TOLERANCE: f64 = 1e-6;

// Heading +x, a quarter turn left of forward.
let LEFT = float3 { 1.0, 0.0, 0.0 };

fn run() {
    // 10 m along +z at 2 m/s (300 steps), a quarter turn left (4), then 10 m along +x at 5 m/s (120).
    var l = target::Path { mode: target::Mode.Once, waypoints: [] };
    l.waypoints.push(target::Waypoint { position: float3_0, speed: 2.0 });
    l.waypoints.push(target::Waypoint { position: float3 { 0.0, 0.0, 10.0 }, speed: 5.0 });
    l.waypoints.push(target::Waypoint { position: float3 { 10.0, 0.0, 10.0 }, speed: 1.0 });
    once_holds_at_the_end(l);
    pingpong_returns_at_twice_the_period(l);
    loop_repeats_with_its_period();
}

fn at(path: const target::Path&, tick: i64) -> physics::Transform {
    return target::pose_at(path, tick, STEP_HZ);
}

fn is(pose: physics::Transform, position: float3, heading: float3) -> bool {
    return length(pose.p - position) < TOLERANCE && length(physics::rotate(pose.q, frame::FORWARD) - heading) < TOLERANCE;
}

fn period_is(path: const target::Path&, steps: i64) -> bool {
    return abs(target::period(path, STEP_HZ) - steps as f64 / STEP_HZ) < PERIOD_TOLERANCE;
}

fn once_holds_at_the_end(l: const target::Path&) {
    harness::check("a target starts at its first waypoint, heading along the first segment",
                   is(at(l, 0), float3_0, frame::FORWARD));
    harness::check("at 2 m/s it is 5 m along after 2.5 s", is(at(l, 150), float3 { 0.0, 0.0, 5.0 }, frame::FORWARD));
    harness::check("it stands at the waypoint to turn, half way round 2 of its 4 steps in",
                   is(at(l, 302), float3 { 0.0, 0.0, 10.0 }, normalize(frame::FORWARD + LEFT)));
    harness::check("no step of a turn is more than a sixteenth of a turn", turns_at_most_a_sixteenth(l, 424));
    harness::check("the second segment, at its own 5 m/s, is half run 1 s into it",
                   is(at(l, 364), float3 { 5.0, 0.0, 10.0 }, LEFT));
    harness::check("its period is the segments' lengths over their speeds and its turn", period_is(l, 424));
    harness::check("once stops at the last waypoint", is(at(l, 424), float3 { 10.0, 0.0, 10.0 }, LEFT));
    harness::check("and stays there", is(at(l, 6000), float3 { 10.0, 0.0, 10.0 }, LEFT));
}

fn pingpong_returns_at_twice_the_period(once: const target::Path&) {
    var l = once;
    l.mode = target::Mode.Pingpong;
    harness::check("pingpong runs out as once does", is(at(l, 364), float3 { 5.0, 0.0, 10.0 }, LEFT));
    harness::check("and turns round at the last waypoint, half way after 4 of its 8 steps",
                   is(at(l, 428), float3 { 10.0, 0.0, 10.0 }, -frame::FORWARD));
    harness::check("and comes back along the same segment at the same speed, turned round",
                   is(at(l, 492), float3 { 5.0, 0.0, 10.0 }, -LEFT));
    harness::check("the first segment back is run at its own speed",
                   is(at(l, 706), float3 { 0.0, 0.0, 5.0 }, -frame::FORWARD));
    harness::check("no step of a pingpong turns more than a sixteenth of a turn", turns_at_most_a_sixteenth(l, 864));
    harness::check("its period is out and back with a turn at each waypoint", period_is(l, 864));
    harness::check("at its period it is back at the start", length(at(l, 864).p) < TOLERANCE);
    harness::check("and sets out again", is(at(l, 1014), float3 { 0.0, 0.0, 5.0 }, frame::FORWARD));
}

fn loop_repeats_with_its_period() {
    // A 10 m square: 300, 120, 120, then 60 steps back to the start, with a quarter turn left (4) after each.
    var square = target::Path { mode: target::Mode.Loop, waypoints: [] };
    square.waypoints.push(target::Waypoint { position: float3_0, speed: 2.0 });
    square.waypoints.push(target::Waypoint { position: float3 { 0.0, 0.0, 10.0 }, speed: 5.0 });
    square.waypoints.push(target::Waypoint { position: float3 { 10.0, 0.0, 10.0 }, speed: 5.0 });
    square.waypoints.push(target::Waypoint { position: float3 { 10.0, 0.0, 0.0 }, speed: 10.0 });
    harness::check("a loop's period includes the way back to its first waypoint and the turn there",
                   period_is(square, 616));
    harness::check("a loop closes from its last waypoint to its first at the last one's speed",
                   is(at(square, 582), float3 { 5.0, 0.0, 0.0 }, -LEFT));
    harness::check("a loop turns back onto its first segment",
                   is(at(square, 614), float3_0, normalize(frame::FORWARD - LEFT)));
    harness::check("a loop repeats with its period", is(at(square, 766), float3 { 0.0, 0.0, 5.0 }, frame::FORWARD));
    var same = true;
    for tick in 616 {
        let a = at(square, tick);
        let b = at(square, tick + 616);
        same = same && is(b, a.p, physics::rotate(a.q, frame::FORWARD));
    }
    harness::check("every step of a lap is where and how the same step of the next lap is", same);
}

// Over `steps`, the heading never turns more than pi/8, a sixteenth of a turn, from one step to the next.
fn turns_at_most_a_sixteenth(path: const target::Path&, steps: i64) -> bool {
    var most: f32 = 0.0;
    for tick in steps {
        let a = physics::rotate(at(path, tick).q, frame::FORWARD);
        let b = physics::rotate(at(path, tick + 1).q, frame::FORWARD);
        most = max(most, acos(clamp(dot(a, b), -1.0, 1.0)));
    }
    return most <= PI / 8.0 + TOLERANCE;
}
