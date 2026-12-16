// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// What the scenarios predict, worked from a car's rig and the world's gravity, so that a prediction
// moves with the content and is never a number typed into a test. The 4x4's four tyres are one tyre, so
// a prediction that needs the tyre takes the front left's.

namespace theory;

import car;
import mass;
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

// --- the road: drag, engine braking, grip and the integrals over them ---------------------------------
//
// What the 4x4 does on a road, worked from its rig as skelly's driveline works it, for the gates to hold the
// car to. Each is a prediction and none reads the car: where one steps through time it steps in `STEP`
// seconds, far finer than the game's, so what it adds is the model's and not the integrator's.

// No air at all, for a prediction that leaves the drag out.
let NO_AIR = rig::Air { density: 0.0, coefficient: 0.0, area: 0.0 };

// The time step of the integrals below.
let STEP: f32 = 0.002;
// A stepwise integral stops at this many steps: a run that has not ended by then has no answer.
let MAX_STEPS = 100000;
// Below this speed a stop has ended; an acceleration has reached its top speed under this acceleration.
let STOPPED: f32 = 0.05;
let SETTLED: f32 = 5.0e-3;

// The span of every box across the car and up it: skelly's frontal area (`driveline.ts:37–41`), of the
// boxes of every fitting, wheels included, in the vehicle frame.
fn frontal_area(boxes: const mass::Box[:]) -> f32 {
    var low = float3 { INF, INF, INF };
    var high = float3 { -INF, -INF, -INF };
    for b in boxes {
        low = float3 { min(low.x, b.min.x), min(low.y, b.min.y), 0.0 };
        high = float3 { max(high.x, b.max.x), max(high.y, b.max.y), 0.0 };
    }
    return (high.x - low.x) * (high.y - low.y);
}

// The air's pull against a car moving at `speed`: half the density, the coefficient, the area and the speed
// squared.
fn drag_force(air: rig::Air, speed: f32) -> f32 {
    return 0.5 * air.density * air.coefficient * air.area * speed * speed;
}

// What the driven wheels' final drives turn the gearbox's output by, and what torque at the output comes to
// at the wheels: the mean final drive over the driven wheels, and the sum of each one's share of it.
fn final_drive(r: rig::Rig) -> f32 {
    var sum: f32 = 0.0;
    var driven = 0;
    for c in r.corners {
        if c.drive_share > 0.0 { sum += c.final_drive; driven++; }
    }
    return sum / driven;
}

fn driven_gain(r: rig::Rig) -> f32 {
    var gain: f32 = 0.0;
    for c in r.corners { gain += c.drive_share * c.final_drive; }
    return gain;
}

// The engine's revs in forward gear `gear` with the wheels rolling at road `speed`, no slip: unclamped.
fn gear_revs(r: rig::Rig, gear: i64, speed: f32) -> f32 {
    return speed / tyre(r).radius * final_drive(r) * r.drive.ratios[gear] * car::RPM_PER_RADIAN_PER_SECOND;
}

// The road speed at which forward gear `gear` reaches the redline.
fn redline_speed(r: rig::Rig, gear: i64) -> f32 {
    return r.drive.redline / car::RPM_PER_RADIAN_PER_SECOND / (final_drive(r) * r.drive.ratios[gear]) * tyre(r).radius;
}

// A gear is legal at a road speed when its revs there lie between idle and redline.
fn legal_gear(r: rig::Rig, gear: i64, speed: f32) -> bool {
    let revs = gear_revs(r, gear, speed);
    return revs >= r.drive.idle && revs <= r.drive.redline;
}

// The revs of the engine's peak torque, which an automatic box's launch holds the engine at least at.
fn launch_revs(d: rig::Drive) -> f32 {
    var best = d.curve[0];
    for p in d.curve { if p.y > best.y { best = p; } }
    return best.x;
}

// The torque the driven wheels get together from the engine in `gear` under `throttle` at road `speed`: the
// curve at the revs, never below the launch revs, through the gear and final drives; none past the redline,
// where the limiter holds the engine.
fn drive_torque(r: rig::Rig, gear: i64, throttle: f32, speed: f32) -> f32 {
    let revs = gear_revs(r, gear, speed);
    guard revs <= r.drive.redline else { return 0.0; }
    return throttle * car::engine_torque(r.drive, max(revs, launch_revs(r.drive))) * r.drive.ratios[gear] * driven_gain(r);
}

// What engine braking holds the driven wheels back with, together, in `gear` at road `speed` (skelly's
// `vehicleDriveline.ts:731`): the throttle's closed share of the braking torque, over the revs between idle
// and redline, through the gear and final drives.
fn engine_braking_torque(r: rig::Rig, braking: f32, gear: i64, throttle: f32, speed: f32) -> f32 {
    let d = r.drive;
    let revs = clamp(gear_revs(r, gear, speed), d.idle, d.redline);
    return (1.0 - throttle) * braking * (revs - d.idle) / (d.redline - d.idle) * d.ratios[gear] * driven_gain(r);
}

// The deceleration of a car rolling free at `speed`, grip not asked: rolling resistance, the air's drag and
// engine braking at `braking_torque` of the wheels', over the mass a push along the road feels.
fn coast_deceleration(r: rig::Rig, gravity: f32, air: rig::Air, speed: f32, braking_torque: f32) -> f32 {
    return (rolling_drag(r, gravity) + drag_force(air, speed) + braking_torque / tyre(r).radius) / effective_mass(r);
}

// The speed a coast from `speed` has lost after `seconds`.
fn coast_speed_lost(r: rig::Rig, gravity: f32, air: rig::Air, speed: f32, seconds: f32) -> f32 {
    var v = speed;
    for _ in (seconds / STEP + 0.5) as i64 { v -= coast_deceleration(r, gravity, air, v, 0.0) * STEP; }
    return speed - v;
}

// Net torque at the wheels in `gear` under `throttle` and road `speed`, as skelly's box weighs a gear
// (`pullIn`): the drive less engine braking, never below nothing.
fn pull_in(r: rig::Rig, braking: f32, gear: i64, throttle: f32, speed: f32) -> f32 {
    return max(0.0, drive_torque(r, gear, throttle, speed) - engine_braking_torque(r, braking, gear, throttle, speed));
}

// The gear skelly's automatic rule takes from `gear` under `throttle` at road `speed`, with `margin`, and
// darg's guard that no downshift goes to a gear whose redline is under the road speed. `hold` says a
// downshift is held off, as the box's post-upshift hold does.
fn next_gear(r: rig::Rig, braking: f32, margin: f32, gear: i64, throttle: f32, speed: f32) -> i64 {
    return next_gear_held(r, braking, margin, false, gear, throttle, speed);
}

fn next_gear_held(r: rig::Rig, braking: f32, margin: f32, hold: bool, gear: i64, throttle: f32, speed: f32) -> i64 {
    let top = r.drive.ratios.len - 1;
    let held = pull_in(r, braking, gear, throttle, speed);
    if gear < top && pull_in(r, braking, gear + 1, throttle, speed) > held * (1.0 + margin) { return gear + 1; }
    if !hold && gear > 0 && redline_speed(r, gear - 1) >= speed
       && pull_in(r, braking, gear - 1, throttle, speed) > held * (1.0 + margin) { return gear - 1; }
    return gear;
}

// How an acceleration from rest went: the time it took, the speed and gear it ended at, and the shifts.
struct Launch { time: f32, speed: f32, gear: i64, shifts: i64 }

// How the box shifts: a shift opens the clutch for `interruption` seconds, in which nothing is driven, and
// an upshift holds off any downshift for `hold` seconds of engaged drive.
struct Shifting { interruption: f32, hold: f32 }

let INSTANT = Shifting { interruption: 0.0, hold: 0.0 };

// Full throttle from rest on level ground with grip `mu` (the tyre's friction on the ground's): each step the
// box picks its gear for the road speed, the wheels give the lesser of the engine's pull and the grip
// `mu m g`, and drag and rolling resistance take their share, over the mass the wheels' spin adds to. Ends at
// `target` speed, or where the acceleration has fallen under SETTLED: the top speed, drag-limited.
fn launch(r: rig::Rig, gravity: f32, air: rig::Air, mu: f32, shifting: Shifting, margin: f32, target: f32) -> Launch {
    var out = Launch { time: 0.0, speed: 0.0, gear: 0, shifts: 0 };
    var left: f32 = 0.0;
    var held: f32 = 0.0;
    let grip = mu * rig::total_mass(r) * gravity;
    for _ in MAX_STEPS {
        if left <= 0.0 {
            let next = next_gear_held(r, 0.0, margin, held > 0.0, out.gear, 1.0, out.speed);
            if next != out.gear {
                if next > out.gear { held = shifting.hold; }
                out.gear = next;
                out.shifts++;
                left = shifting.interruption;
            }
            held -= STEP;
        }
        let pull = if left > 0.0 { 0.0 } else { min(drive_torque(r, out.gear, 1.0, out.speed) / tyre(r).radius, grip) };
        let a = (pull - rolling_drag(r, gravity) - drag_force(air, out.speed)) / effective_mass(r);
        if left <= 0.0 && a < SETTLED && out.speed > 0.0 { return out; }
        left -= STEP;
        out.speed += a * STEP;
        out.time += STEP;
        if out.speed >= target { return out; }
    }
    return out;
}

// The time from rest to `target` speed, by `launch`.
fn acceleration_time(r: rig::Rig, gravity: f32, air: rig::Air, mu: f32, shifting: Shifting, margin: f32, target: f32) -> f32 {
    return launch(r, gravity, air, mu, shifting, margin, target).time;
}

// The top speed of the drag-limited car and the gear it holds there: `launch` with no target.
fn top_speed(r: rig::Rig, gravity: f32, air: rig::Air, mu: f32, margin: f32) -> Launch {
    return launch(r, gravity, air, mu, INSTANT, margin, INF);
}

// What a stop is given: the grip `mu`, the pedal's torque at each axle (both its wheels together), the
// engine braking in a held `gear` (none if its `braking` is 0), the air, and the most tyre force the centre
// coupling carries from one axle to the other (0 for none).
struct Stopping { mu: f32, front_pedal: f32, rear_pedal: f32, braking: f32, gear: i64, air: rig::Air, centre_force: f32 }

// A stop's course: the time and the path to rest, whether either axle locked at any step, and how many steps
// had not exactly one consistent lock state (always 0 from `stop`, which aborts on the first; counted by `survey`).
struct Stop { time: f32, distance: f32, front_locked: bool, rear_locked: bool, unresolved: i64 }

// What the tyres give at one deceleration `a` when the axles are locked as `front_locked` and `rear_locked`
// suppose, and the lock state those forces imply. Each axle's brake demand is `D = (pedal + its engine
// braking) / r + its rolling resistance`; of that a rolling axle's wheels spend `W a` slowing their own spin
// (`W` the two wheels' inertia over the radius squared), so the tyres must give it `D - W a`, and can give at
// most `L = mu N`, the load `N` moving by `m a h / L` with `a`. An axle that needs more than it can give
// passes the excess to the other through the centre coupling: the least of the excess, the other's headroom
// and the cap. It is locked if some excess is left. The coupling is a rigid shaft below its cap, so an axle the
// transfer has filled to its grip, while the other is still over, is held by that one and locks with it; at
// its cap the coupling slips and does not. A locked axle's tyres give `L`; a rolling axle's give what it needs.
struct Balance { force: f32, front_locked: bool, rear_locked: bool }

fn balance(r: rig::Rig, gravity: f32, s: Stopping, braking: f32, a: f32, front_locked: bool, rear_locked: bool) -> Balance {
    let m = rig::total_mass(r);
    let radius = tyre(r).radius;
    let wheels = 2.0 * tyre(r).inertia.x / (radius * radius);
    let rear = rear_share(r);
    let lever = m * centre_height(r) / rig::wheelbase(r);
    let engine_front = front_driven_share(r);
    let front_load = max(0.0, (1.0 - rear) * m * gravity + lever * a);
    let rear_load = max(0.0, rear * m * gravity - lever * a);
    let need_front = (s.front_pedal + braking * engine_front) / radius + tyre(r).rolling_resistance * front_load - wheels * a;
    let need_rear = (s.rear_pedal + braking * (1.0 - engine_front)) / radius + tyre(r).rolling_resistance * rear_load - wheels * a;
    let limit_front = s.mu * front_load;
    let limit_rear = s.mu * rear_load;
    let excess_front = max(0.0, need_front - limit_front);
    let excess_rear = max(0.0, need_rear - limit_rear);
    let room_front = max(0.0, limit_front - need_front);
    let room_rear = max(0.0, limit_rear - need_rear);
    let give_front = min(min(excess_front, room_rear), s.centre_force);
    let give_rear = min(min(excess_rear, room_front), s.centre_force);
    let held_front = excess_rear > give_rear && give_rear == room_front && give_rear < s.centre_force;
    let held_rear = excess_front > give_front && give_front == room_rear && give_front < s.centre_force;
    let force_front = if front_locked { limit_front } else { need_front + give_rear - give_front };
    let force_rear = if rear_locked { limit_rear } else { need_rear + give_front - give_rear };
    return Balance { force: force_front + force_rear,
                     front_locked: excess_front > give_front || held_front, rear_locked: excess_rear > give_rear || held_rear };
}

// The deceleration of a car whose axles are locked as supposed: the tyres' force from `balance` and the air's
// drag over the car's mass. The load moving with `a` makes it a fixed point, `a = (force(a) + drag) / m`,
// which this iterates. Within one supposed lock state that is a contraction: a change of `a` moves the force
// by at most `mu m h / L` of itself, about 0.16 of the mass's, so 32 rounds settle it to the float's
// precision. The lock state is never iterated: that is `settle`'s to choose.
fn decelerate(r: rig::Rig, gravity: f32, s: Stopping, braking: f32, drag: f32, front_locked: bool, rear_locked: bool) -> f32 {
    var a: f32 = 0.0;
    for _ in 32 { a = (balance(r, gravity, s, braking, a, front_locked, rear_locked).force + drag) / rig::total_mass(r); }
    return a;
}

// What `settle` chose: the deceleration, the lock state, and how many of the four hypotheses were consistent.
struct Settled { a: f32, front_locked: bool, rear_locked: bool, consistent: i64 }

// The lock state of the car at one instant, as a complementarity problem. Take each of the four hypotheses
// (none, front, rear, both locked), work the deceleration it implies, and keep it if the lock state the forces
// at that deceleration give is the hypothesis itself: a rolling axle needs no more than its grip and a locked
// axle needs more, after the transfer. The two tests do not overlap: an axle is locked exactly when rolling is
// out of its reach, so a wheel that could still roll is never taken as locked. Exactly one hypothesis is
// consistent; the first is returned and `consistent` says how many were, for `stop` to refuse any other count.
fn settle(r: rig::Rig, gravity: f32, s: Stopping, braking: f32, drag: f32) -> Settled {
    var out = Settled { a: 0.0, front_locked: false, rear_locked: false, consistent: 0 };
    for h in 4 {
        let front_locked = h == 1 || h == 3;
        let rear_locked = h >= 2;
        let a = decelerate(r, gravity, s, braking, drag, front_locked, rear_locked);
        let b = balance(r, gravity, s, braking, a, front_locked, rear_locked);
        if b.front_locked == front_locked && b.rear_locked == rear_locked {
            if out.consistent == 0 { out = Settled { a: a, front_locked: front_locked, rear_locked: rear_locked, consistent: 0 }; }
            out.consistent++;
        }
    }
    if out.consistent == 0 { out.a = decelerate(r, gravity, s, braking, drag, false, false); }
    return out;
}

// A car braked from `speed` with `s`, step by step, by G6's force balance and the lock state `settle` finds.
// The air pulls outside the tyres, whether or not the wheels lock. Aborts if a step has no consistent lock
// state or more than one: that is the model's error and not a case to pick from.
fn stop(r: rig::Rig, gravity: f32, s: Stopping, speed: f32) -> Stop {
    let out = survey(r, gravity, s, speed);
    if out.unresolved > 0 { abort(str("the stop's lock state is not unique at ", out.unresolved, " steps (cap ", s.centre_force, " N)")); }
    return out;
}

// `stop`, which counts the steps without a unique lock state and goes on, for a test to assert on.
fn survey(r: rig::Rig, gravity: f32, s: Stopping, speed: f32) -> Stop {
    var out = Stop { time: 0.0, distance: 0.0, front_locked: false, rear_locked: false, unresolved: 0 };
    var v = speed;
    for _ in MAX_STEPS {
        guard v > STOPPED else { return out; }
        let braking = engine_braking_torque(r, s.braking, s.gear, 0.0, v);
        let lock = settle(r, gravity, s, braking, drag_force(s.air, v));
        if lock.consistent != 1 { out.unresolved++; }
        out.front_locked = out.front_locked || lock.front_locked;
        out.rear_locked = out.rear_locked || lock.rear_locked;
        out.distance += v * STEP - 0.5 * lock.a * STEP * STEP;
        v -= lock.a * STEP;
        out.time += STEP;
    }
    return out;
}

// The share of the driven wheels' torque the front axle takes.
fn front_driven_share(r: rig::Rig) -> f32 {
    var front: f32 = 0.0;
    var all:   f32 = 0.0;
    for c, i in r.corners {
        all += c.drive_share;
        if i < rig::REAR_LEFT { front += c.drive_share; }
    }
    return front / all;
}

// The share of a tyre's grip left for cornering when it also holds the car's speed against `force` of drag
// and rolling resistance, over four tyres, by the friction circle: the root of one less the square of the
// force's share of the grip `mu m g`.
fn circle_share(r: rig::Rig, gravity: f32, air: rig::Air, mu: f32, speed: f32) -> f32 {
    let force = drag_force(air, speed) + rolling_drag(r, gravity);
    let share = force / (mu * rig::total_mass(r) * gravity);
    return sqrt(max(0.0, 1.0 - share * share));
}

// The empirical allowance, in units of mu g, between the friction circle and the lateral acceleration the
// 4x4 reaches: tyre forces pointing off the car's lateral, rounded up (DESIGN G7).
let CIRCLE_ALLOWANCE: f32 = 0.10;

// The least a steady corner at `speed` should reach, in units of mu g, by the circle.
fn cornering_floor(r: rig::Rig, gravity: f32, air: rig::Air, mu: f32, speed: f32) -> f32 {
    return circle_share(r, gravity, air, mu, speed) - CIRCLE_ALLOWANCE;
}
