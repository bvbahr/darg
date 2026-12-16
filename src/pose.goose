// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// A body's pose across the latest fixed step, and the pose a frame shows between two steps. The
// simulation records poses (sim.goose); only a renderer asks for one in between, with the stepper's
// alpha (stepper.goose), so motion is smooth at any frame rate. Pure, so it is tested without a window.

namespace pose;

import physics;
import quat;
import vec;

// A body's pose before and after the latest step.
struct Pose { previous: physics::Transform, current: physics::Transform }

// A pose that has not moved yet: no step has run.
fn at_rest(t: physics::Transform) -> Pose {
    return Pose { previous: t, current: t };
}

// Records the pose a step ended at.
fn advance(p: Pose&, next: physics::Transform) {
    p.previous = p.current;
    p.current = next;
}

// The pose `alpha` of the way from the previous step to the current one: 0 is the previous pose and 1
// the current. Position is a straight line and rotation the shorter arc at constant angular speed.
fn between(p: Pose, alpha: f32) -> physics::Transform {
    let a = p.previous.q;
    let b = p.current.q;
    let q = slerp(floatq { a.x, a.y, a.z, a.w }, floatq { b.x, b.y, b.z, b.w }, alpha);
    return physics::Transform {
        p: lerp(p.previous.p, p.current.p, alpha),
        q: physics::Quat { x: q.x, y: q.y, z: q.z, w: q.w },
    };
}
