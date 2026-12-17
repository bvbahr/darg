// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// What the 4x4 should do, worked out from its rig and never from a first run: a scenario's gate is one of these, so a figure
// that moves because the rig's inputs moved moves the gate with it, and one that moves alone fails. A wheel's index is a place of
// the golden's order (fixture.c3), as a scenario's samples have it.
module darg::scenario::theory;

import darg::scenario::fixture;
import darg::sim::mass;
import darg::sim::rig;
import darg::sim::wheel;
import std::math;

// The rig's corner at `place` of the golden's order.
fn rig::Corner* corner_at(rig::Rig* rig, sz place) => &rig.corners[fixture::GOLDEN_ORDER[place]];

// The tyre all four wheels share, the first corner's: a rig's wheels are one tyre.
fn wheel::Tyre* tyre_of(rig::Rig* rig) => &rig.corners[0].wheel.tyre;

// The tyre's radius.
fn float tyre_radius(rig::Rig* rig) => tyre_of(rig).radius;

// How far a spring is compressed at rest, the same at every corner: the body frequency's own, g / w^2.
fn float rest(rig::Rig* rig)
{
	float omega = 2.0f * (float)math::PI * rig.ride_hertz;
	return rig.gravity / (omega * omega);
}

// The friction two surfaces make where they touch: the product of their two coefficients (D-G56RCNKVLOCELJNC, D-TVSIFMAR4FP3YKBI),
// worked here and not asked of the world's own callback, so a fault in that rule fails the gate that depends on it.
fn float mixed_friction(float tyre, float ground) => tyre * ground;

// The travel a joint's upper stop leaves above the rest, the same at every corner.
fn float bump(rig::Rig* rig) => rig.corners[0].wheel.spring.bump;

// The travel a joint's lower stop leaves below the rest, the same at every corner.
fn float droop(rig::Rig* rig) => rig.corners[0].wheel.spring.droop;

// Where the whole car's mass centres in the vehicle's frame: the chassis's and each wheel's at its site.
fn float[<3>] whole_centre(rig::Rig* rig)
{
	float[<3>] weighed = rig.chassis.centre * rig.chassis.mass;
	foreach (&corner : rig.corners) weighed += corner.wheel.site * corner.wheel.tyre.mass;
	return weighed / rig.total_mass();
}

// How high the car's whole centre stands on level ground: its height in the vehicle's frame, and the lift that stands the car on
// its lowest wheel.
fn float standing_height(rig::Rig* rig) => whole_centre(rig).y + rig.standing_height;

// How high the chassis's own centre stands.
fn float chassis_standing_height(rig::Rig* rig) => rig.chassis.centre.y + rig.standing_height;

// What each wheel's tyre presses the ground with, standing still on level ground: its corner's share of the chassis and its
// own weight.
fn float[rig::CORNERS] static_loads(rig::Rig* rig)
{
	float[rig::CORNERS] loads;
	foreach (place, &load : loads)
	{
		rig::Corner* corner = corner_at(rig, place);
		*load = (corner.share * rig.chassis.mass + corner.wheel.tyre.mass) * rig.gravity;
	}
	return loads;
}

// What the whole car weighs.
fn float weight(rig::Rig* rig) => rig.total_mass() * rig.gravity;

// ---- W12: the tilt table (Goose's tests/theory.goose, `tipping_bank`) ----

// The bank, in radians, at which a rigid car on ground banked with its left side raised tips over, its tyres unable to slide: the
// weight's line through the whole car's centre of mass reaches the right wheels' contact, which stand `track / 2` from the midline
// for a centred car, so the centred car tips at `atan(track / 2h)`. The centre's own distance from the right wheels is used, as
// the golden's centre is off the midline.
fn float tipping_bank(rig::Rig* rig)
{
	float right = 0.5f * (rig.corners[rig::FRONT_RIGHT].wheel.site.x + rig.corners[rig::REAR_RIGHT].wheel.site.x);
	return math::atan((whole_centre(rig).x - right) / standing_height(rig));
}

// ---- W6: the springs over a bump and on crossed ground (Goose's tests/theory.goose and bump_tests.goose) ----

// Where a corner's travel stops at its upper limit, along its joint from the spring's free point: the sag it stands at and the
// bump above it.
fn float upper_travel(rig::Rig* rig) => rest(rig) + bump(rig);

// The share of its static load the lightest wheel keeps on crossed ground with two diagonal corners lifted by `lift`. The
// springs push and the chassis is rigid, so the other two corners are left `lift / 2` below the chassis's plane and a wheel
// keeps load until that reaches the spring's sag: statically `1 - lift / (2 sag)`, whose zero is a lift of twice the sag.
fn float crossed_lightest_share(rig::Rig* rig, float lift) => 1.0f - 0.5f * lift / rest(rig);

// The share of the whole car's weight the rear axle carries at rest, from the whole car's centre.
fn float rear_share(rig::Rig* rig) => (rig.front_z() - whole_centre(rig).z) / rig.wheelbase();

// The mass a push along the road feels: the car's, and the four wheels' spin as inertia.
fn float effective_mass(rig::Rig* rig) => rig.total_mass() + (float)rig::CORNERS * tyre_of(rig).axle_inertia / (tyre_radius(rig) * tyre_radius(rig));

// The drag of the tyres' rolling resistance on level ground: their share of the whole car's weight.
fn float rolling_drag(rig::Rig* rig) => tyre_of(rig).rolling_resistance * rig.total_mass() * rig.gravity;

// What the tyres' rolling resistance slows a coasting car by on level ground, as Goose forms it (wheel_shape_tests): their share
// of gravity, the car's mass cancelling.
fn float rolling_deceleration(rig::Rig* rig) => rolling_drag(rig) / rig.total_mass();

// How far a car with free wheels rolls from rest down a slope of `slope` radians in `seconds`: gravity along the slope, less the
// tyres' rolling drag, over the car's mass and what the wheels' spin takes as inertia.
fn float free_roll_distance(rig::Rig* rig, float slope, float seconds)
{
	float pull = rig.total_mass() * rig.gravity * math::sin(slope) - rolling_drag(rig) * math::cos(slope);
	return 0.5f * pull / effective_mass(rig) * seconds * seconds;
}

// The acceleration a torque of `torque` at each of the four wheels gives on level ground, grip permitting, less the tyres'
// rolling drag.
fn float drive_acceleration(rig::Rig* rig, float torque) => ((float)rig::CORNERS * torque / tyre_radius(rig) - rolling_drag(rig)) / effective_mass(rig);

// The most a tyre can push the car along: the whole car's weight at the friction `friction` the world mixes.
fn float grip_acceleration(rig::Rig* rig, float friction) => friction * rig.gravity;

// The road speed at which a wheel's spin reaches Box3D's clamp of pi/4 radians (an eighth of a turn) a step, which a wheel without
// `allow_fast_rotation` cannot pass.
fn float spin_clamp_speed(rig::Rig* rig, float step) => 0.25f * (float)math::PI * tyre_radius(rig) / step;

// The angle of the front wheel on the inside of a turn, and of the one outside it, for a steer `command` of 0 to 1 (Ackermann):
// the command scales the tangent of the centre-line wheel's lock (as Goose's rig does, and the bicycle below), which puts the
// turn's centre on the rear axle's line at `radius` from the car's midline, and each front wheel then points at that centre from
// its own side. A straight command has no turn's centre, so it is not asked of these.
fn float inner_wheel_angle(rig::Rig* rig, float command)
{
	float radius = rig.wheelbase() / bicycle_tan_steer(rig, command);
	return math::atan(rig.wheelbase() / (radius - rig.half_track()));
}

fn float outer_wheel_angle(rig::Rig* rig, float command)
{
	float radius = rig.wheelbase() / bicycle_tan_steer(rig, command);
	return math::atan(rig.wheelbase() / (radius + rig.half_track()));
}

// The tangent of the kinematic bicycle's front angle for a steer `command` of 0 to 1: the command's share of the centre-line
// wheel's lock, which is what the bicycle's one front wheel is.
fn float bicycle_tan_steer(rig::Rig* rig, float command) => command * math::tan(rig.steering_lock);

// The curvature, yaw rate over speed, of the kinematic bicycle at a front-wheel angle whose tangent is `tan_steer`, steady and
// with no slip: the whole car's centre is `rear_arm` ahead of the rear axle.
fn float bicycle_curvature(rig::Rig* rig, float tan_steer)
{
	float wheelbase = rig.wheelbase();
	float rear_arm = whole_centre(rig).z - rig.rear_z();
	float beta = math::atan(rear_arm * tan_steer / wheelbase);
	return math::cos(beta) * tan_steer / wheelbase;
}

// The roll, left side up in radians, of a car turning left under `lateral` along its own left: the sideways force at the chassis's
// centre of mass, its height above the ground, against the springs' stiffness at the half track. The chassis's mass and height are
// the sprung body's, as Goose's roll has them: the springs carry the chassis and not the wheels.
fn float roll(rig::Rig* rig, float lateral)
{
	Axles axles = axle_stiffness(rig);
	float half = rig.half_track();
	return rig.chassis.mass * lateral * chassis_standing_height(rig) / ((axles.front + axles.rear) * half * half);
}

// The combined stiffness of the front springs and of the rear, each corner's the sprung mass it carries at the body frequency.
fn Axles axle_stiffness(rig::Rig* rig)
{
	float omega = 2.0f * (float)math::PI * rig.ride_hertz;
	Axles axles;
	foreach (&corner : rig.corners)
	{
		float stiffness = rig.chassis.mass * corner.share * omega * omega;
		if (corner.wheel.steered)
		{
			axles.front += stiffness;
		}
		else
		{
			axles.rear += stiffness;
		}
	}
	return axles;
}

struct Axles
{
	float front;
	float rear;
}

// The steady pitch, nose up in radians, of a car accelerating at `accel` (owner's ruling 3b): the drive's reaction moves load
// `M a h / L` of the whole car from the front axle to the rear, and each axle's springs give by their stiffness.
fn float squat(rig::Rig* rig, float accel)
{
	float wheelbase = rig.wheelbase();
	float transfer = rig.total_mass() * accel * standing_height(rig) / wheelbase;
	Axles axles = axle_stiffness(rig);
	return (transfer / axles.front + transfer / axles.rear) / wheelbase;
}

// The pedal's brake torque over all four wheels, at full travel.
fn float pedal_torque(rig::Rig* rig)
{
	float total;
	foreach (&corner : rig.corners) total += corner.brake.pedal;
	return total;
}

// The deceleration `total` of brake torque over all four wheels gives a rolling car, grip permitting, the tyres' rolling drag
// with it.
fn float brake_deceleration(rig::Rig* rig, float total) => (total / tyre_radius(rig) + rolling_drag(rig)) / effective_mass(rig);

// The deceleration of a car whose rear wheels alone slide at the friction `friction` the world mixes, with load moving off them
// as it slows: the rear axle's static load less `M a h / L`, at that friction, over the car's mass.
fn float rear_lock_deceleration(rig::Rig* rig, float friction)
{
	return friction * rear_share(rig) * rig.gravity / (1.0f + friction * standing_height(rig) / rig.wheelbase());
}

// The rear corner, a place of the golden's order, that presses the less at rest.
fn sz lighter_rear(rig::Rig* rig)
{
	float[rig::CORNERS] loads = static_loads(rig);
	return loads[2] <= loads[3] ? 2 : 3;
}

// The most brake torque the lighter rear wheel's grip holds while the car slows at `decel`: its static load less its half of the
// `M a h / L` the slowing moves to the front, at the friction the world mixes, on the tyre's radius.
fn float rear_grip_torque(rig::Rig* rig, float decel, float friction)
{
	float[rig::CORNERS] loads = static_loads(rig);
	float transfer = 0.5f * rig.total_mass() * decel * standing_height(rig) / rig.wheelbase();
	return friction * (loads[lighter_rear(rig)] - transfer) * tyre_radius(rig);
}

// The torque the road must take off a wheel to slow it with the car at `decel`: the wheel's own spin-down (the owner's ruling 4a
// takes it off the pedal's torque in the margin that is printed).
fn float spin_down_torque(rig::Rig* rig, float decel) => tyre_of(rig).axle_inertia * decel / tyre_radius(rig);

// The torque the wheels must hold against, in all, to keep the car still on a slope of `slope` radians.
fn float slope_torque(rig::Rig* rig, float slope) => rig.total_mass() * rig.gravity * math::sin(slope) * tyre_radius(rig);

// The torque the handbrake holds the car with, in all, fully pulled.
fn float handbrake_torque(rig::Rig* rig)
{
	float total;
	foreach (&corner : rig.corners) total += corner.brake.handbrake;
	return total;
}

// ---- W11: obstacles thinner than a step's travel (Goose's tests/obstacle_tests.goose) ----

// How far a car at `speed` goes in one of the step's solver sub-steps: a wall thinner than this is jumped by discrete collision.
fn float sub_step_travel(float speed, int step_hz, int sub_steps) => speed / (float)(step_hz * sub_steps);

// What the tyres' rolling resistance slows a coasting car by: the drag over what a push feels as mass.
fn float coast_deceleration(rig::Rig* rig) => rolling_drag(rig) / effective_mass(rig);

// How far a car coasting at `speed` goes before the tyres' rolling resistance stops it.
fn float coast_distance(rig::Rig* rig, float speed) => speed * speed / (2.0f * coast_deceleration(rig));

// The share of `speed` a car coasting on flat ground has after `seconds`.
fn float coast_share(rig::Rig* rig, float speed, float seconds) => 1.0f - coast_deceleration(rig) * seconds / speed;

// How far ahead of the vehicle's origin the chassis's boxes reach on a level car.
fn float chassis_front(mass::Box[] boxes)
{
	float front = -math::FLOAT_MAX;
	foreach (box : boxes) front = math::max(front, (float)box.max.z);
	return front;
}

// How far ahead of the origin the tyres reach on a level car: the front axle's hub and the tyre's radius.
fn float tyre_front(rig::Rig* rig) => math::max(rig.corners[rig::FRONT_LEFT].wheel.site.z, rig.corners[rig::FRONT_RIGHT].wheel.site.z) + tyre_radius(rig);

// How far the chassis's front stands ahead of the front tyres'. A car stopped by a wall with its chassis against it has its tyres
// this far short of it, so a gate on the tyres' reach holds only where the chassis does not lead them by more.
fn float chassis_lead(rig::Rig* rig, mass::Box[] boxes) => chassis_front(boxes) - tyre_front(rig);

// How high the chassis's underside stands over level ground on a level car standing at its springs' static height: a step lower
// than this passes under the chassis if the tyres carry the car over it.
fn float chassis_height(rig::Rig* rig, mass::Box[] boxes)
{
	float lowest = math::FLOAT_MAX;
	foreach (box : boxes) lowest = math::min(lowest, (float)box.min.y);
	return rig.standing_height + lowest;
}

// The share of a car's kinetic energy at `speed` that lifting it a `height` takes.
fn float climb_energy_share(float height, float speed, float gravity) => 2.0f * gravity * height / (speed * speed);

// How deep a body of damping ratio `damping` swings below rest the first time, as a share of the height it was released from
// (a second-order system released at rest: the first minimum is half a damped period on).
fn float undershoot(float damping) => math::exp(-(float)math::PI * damping / math::sqrt(1.0f - damping * damping));

// When it first reaches that depth, for a body of `hertz` undamped.
fn float first_minimum_time(float hertz, float damping) => 1.0f / (2.0f * hertz * math::sqrt(1.0f - damping * damping));

// ---- a drop (W8) ----

// The speed a body has fallen `height` metres from rest at: no landing hands the car more than this back.
fn float fall_speed(rig::Rig* rig, float height) => math::sqrt(2.0f * rig.gravity * height);

// How far below its loaded rest a hanging wheel is held, so that its spring is at its free length: the spring's whole sag.
fn float free_hang(rig::Rig* rig) => rest(rig);
