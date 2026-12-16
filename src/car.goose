// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// A car on four wheel joints: its chassis and corners from a rig (rig.goose), a wheel at each corner
// (wheel.goose) sprung as the ride asks (suspension.goose), and the driver's controls turned into what
// each wheel is told through the engine and gears. Everything a car does goes through the wheel seam, so
// a different kind of wheel changes `wheel` and nothing here.

namespace car;

import frame;
import mass;
import math;
import physics;
import rig;
import suspension;
import vec;
import wheel;

// What the driver asks, each from its rest: throttle from -1 (reverse) to 1, the pedal brake and the
// handbrake from 0 to 1, and steer from -1 (right lock) to 1 (left lock). A brake beats the throttle.
struct Controls { throttle: f32, brake: f32, handbrake: f32, steer: f32 }

let COASTING = Controls { throttle: 0.0, brake: 0.0, handbrake: 0.0, steer: 0.0 };

// Where a car starts: the vehicle frame's origin and rotation, and how far below the loaded rest the
// wheels hang (0 is the loaded rest; the spring-free hub is `rest_travel` below it; negative presses them in).
struct Spawn { position: float3, rotation: physics::Quat, hang: f32 }

// The gear the drive is in: an index into the rig's forward ratios, or REVERSE.
let REVERSE = -1;

struct Car {
    rig:     rig::Rig,
    corners: suspension::Corner[rig::CORNERS],
    chassis: physics::Body,
    wheels:  wheel::Wheel[rig::CORNERS],
    gear:    i64,
}

// A car of rig `r` in `world`, its chassis's collision boxes `boxes` in the vehicle frame.
fn create(world: physics::World, r: rig::Rig, boxes: const mass::Box[:], spawn: Spawn) -> Car {
    let c = r.chassis;
    let chassis = physics::create_body(world, physics::BodyDef {
        body_type: physics::DYNAMIC,
        position:  spawn.position,
        rotation:  spawn.rotation,
        ..
    });
    add_shapes(chassis, c.friction, boxes);
    physics::set_mass_data(chassis, physics::MassData {
        mass:   c.mass,
        center: c.center,
        inertia: physics::Mat3 { cx: float3 { c.inertia.x, 0.0, 0.0 }, cy: float3 { 0.0, c.inertia.y, 0.0 },
                                 cz: float3 { 0.0, 0.0, c.inertia.z } },
    });
    let gravity = length(physics::gravity(world));
    var corners = [default<suspension::Corner>(); rig::CORNERS];
    var wheels = [default<wheel::Wheel>(); rig::CORNERS];
    for i in rig::CORNERS {
        corners[i] = suspension::corner(r, i, gravity);
        wheels[i] = wheel::build(world, chassis, wheel_def(r, corners[i], i), spawn.hang);
    }
    return Car { rig: r, corners: corners, chassis: chassis, wheels: wheels, gear: 0 };
}

// The chassis's boxes, which carry no mass of their own: the assembly's mass data is set whole.
fn add_shapes(chassis: physics::Body, friction: f32, boxes: const mass::Box[:]) {
    let def = physics::ShapeDef {
        material:         physics::SurfaceMaterial { friction: friction, .. },
        update_body_mass: false,
        ..
    };
    for b in boxes {
        let at = physics::Transform { p: (b.min + b.max) * 0.5, q: physics::quat_identity };
        physics::create_box_shape(chassis, def, (b.max - b.min) * 0.5, at);
    }
}

fn wheel_def(r: rig::Rig, corner: suspension::Corner, i: i64) -> wheel::Def {
    let s = r.steering;
    return wheel::Def {
        tyre:     r.corners[i].tyre,
        spring:   corner.spring,
        steered:  r.corners[i].steered,
        steering: wheel::Steering { hertz: s.hertz, damping_ratio: s.damping_ratio, max_torque: s.max_torque, limit: s.limit },
        hold:     r.hold,
    };
}

// --- the drive -----------------------------------------------------------------------------------

let RPM_PER_RADIAN_PER_SECOND: f32 = 60.0 / (2.0 * PI as f32);

// The engine's torque at `rpm`, along its curve, held at the curve's ends past them.
fn engine_torque(d: rig::Drive, rpm: f32) -> f32 {
    let first = d.curve[0];
    if rpm <= first.x { return first.y; }
    for i in 1..d.curve.len {
        let a = d.curve[i - 1];
        let b = d.curve[i];
        if rpm <= b.x { return a.y + (b.y - a.y) * (rpm - a.x) / (b.x - a.x); }
    }
    return d.curve[d.curve.len - 1].y;
}

// The engine's revs at gear `ratio` with the gearbox's output at `shaft` rad/s, held at idle below it,
// as a slipping clutch holds it.
fn revs(d: rig::Drive, ratio: f32, shaft: f32) -> f32 {
    return max(d.idle, abs(shaft) * ratio * RPM_PER_RADIAN_PER_SECOND);
}

// The forward gear for the gearbox's output at `shaft` rad/s: of the gears that keep the engine below
// its redline, the one that gives the most torque at the output; the top gear if none does.
fn best_gear(d: rig::Drive, shaft: f32) -> i64 {
    var best = d.ratios.len - 1;
    var most: f32 = -1.0;
    for ratio, i in d.ratios {
        let rpm = revs(d, ratio, shaft);
        if rpm > d.redline { continue; }
        let torque = engine_torque(d, rpm) * ratio;
        if torque > most { most = torque; best = i; }
    }
    return best;
}

fn ratio_of(d: rig::Drive, gear: i64) -> f32 {
    return if gear == REVERSE { d.reverse } else { d.ratios[gear] };
}

// The gearbox's output speed the wheels show: the driven wheels' mean spin through their final drives.
fn shaft_speed(car: Car) -> f32 {
    var sum: f32 = 0.0;
    var driven = 0;
    for c, i in car.rig.corners {
        if c.drive_share > 0.0 {
            sum += physics::spin_speed(car.wheels[i].joint) * c.final_drive;
            driven++;
        }
    }
    return if driven == 0 { 0.0 } else { sum / driven };
}

// What corner `i` is told: a brake holds it at a stop with the brake's torque, else the throttle drives
// it through the gear and its leg towards the engine's redline, with the throttle's share of the
// engine's torque there; with neither it turns free.
fn wheel_command(car: Car, i: i64, c: Controls, steer_angle: f32, shaft: f32) -> wheel::Command {
    let corner = car.rig.corners[i];
    let braking = clamp(c.brake, 0.0, 1.0) * corner.brake.pedal + clamp(c.handbrake, 0.0, 1.0) * corner.brake.handbrake;
    if braking > 0.0 {
        return wheel::Command { spin_speed: 0.0, spin_torque: braking, steer_angle: steer_angle };
    }
    let throttle = clamp(c.throttle, -1.0, 1.0);
    let d = car.rig.drive;
    let ratio = ratio_of(d, car.gear);
    let gearing = ratio * corner.final_drive;
    guard gearing > 0.0 && throttle != 0.0 else { return wheel::Command { spin_speed: 0.0, spin_torque: 0.0, steer_angle: steer_angle }; }
    let redline = d.redline / RPM_PER_RADIAN_PER_SECOND / gearing;
    return wheel::Command {
        spin_speed:  if throttle < 0.0 { -redline } else { redline },
        spin_torque: abs(throttle) * engine_torque(d, revs(d, ratio, shaft)) * gearing * corner.drive_share,
        steer_angle: steer_angle,
    };
}

// The air's pull on the car as skelly applies it (`raycastModel.ts:636–639`): half the density, the drag
// coefficient and the frontal area, against the whole velocity and its size, so it holds in the air too.
fn drag(car: Car) -> float3 {
    let air = car.rig.air;
    let v = physics::linear_velocity(car.chassis);
    return v * (-0.5 * air.density * air.coefficient * air.area * length(v));
}

// Sets every wheel's command from the controls, the gear first, from where the wheels turn now, and puts
// the air's drag on the chassis's centre of mass.
fn apply(car: Car&, c: Controls) {
    physics::apply_force_to_center(car.chassis, drag(car), false);
    let shaft = shaft_speed(car);
    car.gear = if c.throttle < 0.0 { REVERSE } else { best_gear(car.rig.drive, shaft) };
    let left, right = rig::steering_angles(car.rig, c.steer);
    for i in rig::CORNERS {
        let angle = if !car.rig.corners[i].steered { 0.0 } else if i == rig::FRONT_LEFT { left } else { right };
        wheel::apply(car.wheels[i], wheel_command(car, i, c, angle, shaft));
    }
}

// --- placing and reading -------------------------------------------------------------------------

// Gives the whole car this velocity with every wheel rolling along with it.
fn set_velocity(car: Car, velocity: float3) {
    physics::set_linear_velocity(car.chassis, velocity);
    for w, i in car.wheels { wheel::roll_with(w, car.rig.corners[i].tyre, velocity); }
}

// Puts the car at `position` and `rotation` at its loaded rest, still: its chassis and every wheel
// moved and their velocities cleared, as a reset needs.
fn place(car: Car, position: float3, rotation: physics::Quat) {
    let at = physics::Transform { p: position, q: rotation };
    physics::set_transform(car.chassis, position, rotation);
    physics::set_linear_velocity(car.chassis, float3_0);
    physics::set_angular_velocity(car.chassis, float3_0);
    for w, i in car.wheels {
        let hub = car.corners[i].spring.anchor + frame::UP * car.corners[i].spring.rest_travel;
        physics::set_transform(w.body, physics::transform_point(at, hub), rotation);
        physics::set_linear_velocity(w.body, float3_0);
        physics::set_angular_velocity(w.body, float3_0);
    }
}

// Speed along the chassis's own forward.
fn speed(car: Car) -> f32 {
    return dot(physics::linear_velocity(car.chassis), physics::rotate(physics::transform(car.chassis).q, frame::FORWARD));
}

fn read(car: Car, sub_step: f32) -> wheel::State[rig::CORNERS] {
    var states = [default<wheel::State>(); rig::CORNERS];
    for i in rig::CORNERS { states[i] = wheel::read(car.wheels[i], sub_step); }
    return states;
}
