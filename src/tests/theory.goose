// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// What the scenarios predict, worked from a car's rig and the world's gravity, so that a prediction
// moves with the content and is never a number typed into a test. The 4x4's four tyres are one tyre, so
// a prediction that needs the tyre takes the front left's.

namespace theory;

import math;
import rig;
import suspension;
import vec;
import wheel;

fn tyre(r: rig::Rig) -> wheel::Tyre {
    return r.corners[rig::FRONT_LEFT].tyre;
}

// The whole car's centre of mass in the vehicle frame: the chassis's, and each wheel's on its hub.
fn centre(r: rig::Rig) -> float3 {
    var moment = r.chassis.center * r.chassis.mass;
    for c in r.corners { moment += c.site * c.tyre.mass; }
    return moment / rig::total_mass(r);
}

// How high the whole car's centre of mass stands above level ground at rest.
fn centre_height(r: rig::Rig) -> f32 {
    return centre(r).y + r.standing_height;
}

// How high the chassis's centre of mass, which the springs carry, stands above level ground at rest.
fn chassis_height(r: rig::Rig) -> f32 {
    return r.chassis.center.y + r.standing_height;
}

// The mass a push along the road feels: the car's, and the four wheels' spin as inertia.
fn effective_mass(r: rig::Rig) -> f32 {
    var m = rig::total_mass(r);
    for c in r.corners { m += c.tyre.inertia.x / (c.tyre.radius * c.tyre.radius); }
    return m;
}

// The drag of the tyres' rolling resistance on level ground: their share of the whole car's weight.
fn rolling_drag(r: rig::Rig, gravity: f32) -> f32 {
    return tyre(r).rolling_resistance * rig::total_mass(r) * gravity;
}

// The acceleration a torque of `torque` at each of the four wheels gives on level ground, grip
// permitting, less the tyres' rolling drag.
fn drive_acceleration(r: rig::Rig, torque: f32, gravity: f32) -> f32 {
    return (4.0 * torque / tyre(r).radius - rolling_drag(r, gravity)) / effective_mass(r);
}

// The most a tyre can push the car along: the whole car's weight at the tyre's friction.
fn grip_acceleration(r: rig::Rig, gravity: f32) -> f32 {
    return tyre(r).friction * gravity;
}

// The combined stiffness of the front and of the rear springs.
fn axle_stiffness(r: rig::Rig, gravity: f32) -> f32, f32 {
    var front: f32 = 0.0;
    var rear:  f32 = 0.0;
    for i in rig::CORNERS {
        let k = suspension::corner(r, i, gravity).stiffness;
        if i < rig::REAR_LEFT { front += k; } else { rear += k; }
    }
    return front, rear;
}

// The steady pitch, nose up in radians, of a car accelerating at `accel`: the drive's reaction moves load
// `m a h / L` from the front axle to the rear, and each axle's springs give by their stiffness.
fn squat(r: rig::Rig, accel: f32, gravity: f32) -> f32 {
    let wheelbase = rig::wheelbase(r);
    let transfer = r.chassis.mass * accel * chassis_height(r) / wheelbase;
    let front, rear = axle_stiffness(r, gravity);
    return (transfer / front + transfer / rear) / wheelbase;
}

// The deceleration `total` of brake torque, over all four wheels, gives a rolling car, grip permitting,
// the tyres' rolling drag with it.
fn brake_deceleration(r: rig::Rig, total: f32, gravity: f32) -> f32 {
    return (total / tyre(r).radius + rolling_drag(r, gravity)) / effective_mass(r);
}

// The pedal's brake torque over all four wheels.
fn pedal_torque(r: rig::Rig) -> f32 {
    var total: f32 = 0.0;
    for c in r.corners { total += c.brake.pedal; }
    return total;
}

// The share of the whole car's weight on the rear axle at rest.
fn rear_share(r: rig::Rig) -> f32 {
    return (rig::front_z(r) - centre(r).z) / rig::wheelbase(r);
}

// The deceleration of a car whose rear wheels alone slide, with load moving off them as it slows: the
// rear axle's static load, less `m a h / L`, at the tyre's friction, over the car's mass.
fn rear_lock_deceleration(r: rig::Rig, gravity: f32) -> f32 {
    let mu = tyre(r).friction;
    return mu * rear_share(r) * gravity / (1.0 + mu * centre_height(r) / rig::wheelbase(r));
}

// The most brake torque the lighter rear wheel's grip holds while the car slows at `decel`: its static
// share of the weight, less its half of the `m a h / L` the slowing moves to the front, at the tyre's
// friction, on the tyre's radius.
fn rear_grip_torque(r: rig::Rig, decel: f32, gravity: f32) -> f32 {
    let c = r.corners[lighter_rear(r)];
    let transfer = 0.5 * rig::total_mass(r) * decel * centre_height(r) / rig::wheelbase(r);
    return c.tyre.friction * (static_load(r, lighter_rear(r), gravity) - transfer) * c.tyre.radius;
}

// What corner `i` presses on level ground at rest: its share of the chassis's weight and its own wheel's.
fn static_load(r: rig::Rig, i: i64, gravity: f32) -> f32 {
    return (r.corners[i].share * r.chassis.mass + r.corners[i].tyre.mass) * gravity;
}

// The rear corner that presses the less at rest.
fn lighter_rear(r: rig::Rig) -> i64 {
    let g: f32 = 1.0;
    return if static_load(r, rig::REAR_LEFT, g) <= static_load(r, rig::REAR_RIGHT, g) { rig::REAR_LEFT } else { rig::REAR_RIGHT };
}

// The roll, left side up in radians, of a car turning left under `lateral` acceleration: the sideways
// force at the chassis's centre of mass, its height above the ground, against the springs' stiffness at
// the half track. Positive for a left turn, which lifts the inside.
fn roll(r: rig::Rig, lateral: f32, gravity: f32) -> f32 {
    let front, rear = axle_stiffness(r, gravity);
    let t = rig::half_track(r);
    return r.chassis.mass * lateral * chassis_height(r) / ((front + rear) * t * t);
}

// The curvature, yaw rate over speed, of the kinematic bicycle at a front-wheel angle whose tangent is
// `tan_steer`, steady and with no slip: the centre of mass is `rear_arm` ahead of the rear axle.
fn curvature(r: rig::Rig, tan_steer: f32) -> f32 {
    let wheelbase = rig::wheelbase(r);
    let rear_arm = centre(r).z - rig::rear_z(r);
    let beta = atan(rear_arm * tan_steer / wheelbase);
    return cos(beta) * tan_steer / wheelbase;
}

// The tangent of the bicycle's front angle for a steer command: the command's share of the centreline
// wheel's lock, which is what the bicycle's one front wheel is.
fn tan_steer(r: rig::Rig, command: f32) -> f32 {
    return command * tan(r.steering.centre_lock);
}

// The ground's bank, in radians, at which a rigid car with its left side raised tips over: its weight's
// line through the centre of mass reaches the right wheels' contact.
fn tipping_bank(r: rig::Rig) -> f32 {
    let right = 0.5 * (r.corners[rig::FRONT_RIGHT].site.x + r.corners[rig::REAR_RIGHT].site.x);
    return atan((centre(r).x - right) / centre_height(r));
}
