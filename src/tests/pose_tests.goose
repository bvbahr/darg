// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The pose a frame draws between two fixed steps.

namespace pose_tests;

import frame;
import math;
import physics;
import pose;
import tests.harness;
import vec;

let TOLERANCE: f32 = 0.0001;

fn run() {
    // From standing at the origin to two metres on and a quarter turn left, about +y.
    let quarter_turn = physics::quat_axis_angle(frame::UP, PI / 2.0);
    let p = pose::Pose {
        previous: physics::Transform { p: float3 { 0.0, 1.0, 0.0 }, q: physics::quat_identity },
        current:  physics::Transform { p: float3 { 2.0, 1.0, 4.0 }, q: quarter_turn },
    };

    harness::check("alpha 0 is the previous pose", same(pose::between(p, 0.0), p.previous));
    harness::check("alpha 1 is the current pose", same(pose::between(p, 1.0), p.current));
    let eighth_turn = physics::quat_axis_angle(frame::UP, PI / 4.0);
    let halfway = physics::Transform { p: float3 { 1.0, 1.0, 2.0 }, q: eighth_turn };
    harness::check("alpha 0.5 is halfway along and half turned", same(pose::between(p, 0.5), halfway));

    // -q is the same rotation as q: the pose between still takes the shorter way.
    let q = quarter_turn;
    let flipped = pose::Pose { previous: p.previous,
                               current: physics::Transform { p: p.current.p, q: physics::Quat {
                                   x: -q.x, y: -q.y, z: -q.z, w: -q.w } } };
    harness::check("a negated rotation turns the shorter way", same(pose::between(flipped, 0.5), halfway));

    var stepped = pose::at_rest(p.previous);
    pose::advance(stepped, p.current);
    harness::check("a step's pose becomes current and the last one previous",
                   same(stepped.previous, p.previous) && same(stepped.current, p.current));
}

// Two transforms place a body alike: the same position, and the same forward and up.
fn same(a: physics::Transform, b: physics::Transform) -> bool {
    return close(a.p, b.p) && close(physics::rotate(a.q, frame::FORWARD), physics::rotate(b.q, frame::FORWARD))
           && close(physics::rotate(a.q, frame::UP), physics::rotate(b.q, frame::UP));
}

fn close(a: float3, b: float3) -> bool {
    return length(a - b) < TOLERANCE;
}
