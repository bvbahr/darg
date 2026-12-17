// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// What the box car should do, worked out from its spec and never from a first run: a scenario's gate is one of these, so a
// figure that moves because the spec's inputs moved moves the gate with it, and one that moves alone fails.
module darg::scenario::theory;

import darg::box_car::spec;
import std::math;

// How high the car's whole centre stands on level ground: the golden's height in the vehicle's frame, and the lift that
// stands the car on its lowest wheel.
fn float standing_height(spec::Spec* spec) => spec.whole_centre.y + spec.lift();

// How high the chassis's own centre stands.
fn float chassis_standing_height(spec::Spec* spec) => spec.chassis_centre.y + spec.lift();

// What each wheel's tyre presses the ground with, standing still on level ground: its corner's share of the chassis and its
// own weight.
fn float[spec::WHEELS] static_loads(spec::Spec* spec)
{
	float[spec::WHEELS] shares = spec.corner_shares();
	float[spec::WHEELS] loads;
	foreach (i, share : shares) loads[i] = (share * spec.chassis_mass + spec.tyre_mass) * spec.gravity;
	return loads;
}

// What the whole car weighs.
fn float weight(spec::Spec* spec) => spec.whole_mass * spec.gravity;

// ---- W12: the tilt table (Goose's tests/theory.goose, `tipping_bank`) ----

// The bank, in radians, at which a rigid car on ground banked with its left side raised tips over, its tyres unable to slide: the
// weight's line through the whole car's centre of mass reaches the right wheels' contact, which stand `track / 2` from the midline
// for a centred car, so the centred car tips at `atan(track / 2h)`. The centre's own distance from the right wheels is used, as
// the golden's centre is off the midline.
fn float tipping_bank(spec::Spec* spec)
{
	float right = 0.5f * (spec.wheels[0].hub.x + spec.wheels[2].hub.x);
	return math::atan((spec.whole_centre.x - right) / standing_height(spec));
}

// ---- W6: the springs over a bump and on crossed ground (Goose's tests/theory.goose and bump_tests.goose) ----

// Where a corner's travel stops at its upper limit, along its joint from the spring's free point: the sag it stands at and the
// bump above it.
fn float upper_travel(spec::Spec* spec) => spec.rest() + spec.bump;

// The share of its static load the lightest wheel keeps on crossed ground with two diagonal corners lifted by `lift`. The
// springs push and the chassis is rigid, so the other two corners are left `lift / 2` below the chassis's plane and a wheel
// keeps load until that reaches the spring's sag: statically `1 - lift / (2 sag)`, whose zero is a lift of twice the sag.
fn float crossed_lightest_share(spec::Spec* spec, float lift) => 1.0f - 0.5f * lift / spec.rest();

// The torque at each of `wheels` wheels that Goose's 4x4 gives at `throttle` pulling away in first gear: the engine's torque
// at idle (`idle_torque`), through the first ratio and the final drive, shared by the wheels (owner's ruling on W6.3, match-torque).
fn float reference_wheel_torque(float throttle, float idle_torque, float first_ratio, float final_drive, int wheels) => throttle * idle_torque * first_ratio * final_drive / (float)wheels;

// The throttle on the box car's constant drive, which gives `steady` N m a wheel at full throttle, that gives each wheel `torque`.
fn float matching_throttle(float torque, float steady) => torque / steady;

// The share of the whole car's weight the rear axle carries at rest, from the whole car's centre.
fn float rear_share(spec::Spec* spec) => (spec.wheels[0].hub.z - spec.whole_centre.z) / spec.wheelbase();

// The mass a push along the road feels: the car's, and the four wheels' spin as inertia.
fn float effective_mass(spec::Spec* spec) => spec.whole_mass + (float)spec::WHEELS * spec.axle_inertia() / (spec.tyre_radius * spec.tyre_radius);

// The drag of the tyres' rolling resistance on level ground: their share of the whole car's weight.
fn float rolling_drag(spec::Spec* spec) => spec.rolling_resistance * spec.whole_mass * spec.gravity;

// What the tyres' rolling resistance slows a coasting car by on level ground, as Goose forms it (wheel_shape_tests): their share
// of gravity, the car's mass cancelling.
fn float rolling_deceleration(spec::Spec* spec) => rolling_drag(spec) / spec.whole_mass;

// How far a car with free wheels rolls from rest down a slope of `slope` radians in `seconds`: gravity along the slope, less the
// tyres' rolling drag, over the car's mass and what the wheels' spin takes as inertia.
fn float free_roll_distance(spec::Spec* spec, float slope, float seconds)
{
	float pull = spec.whole_mass * spec.gravity * math::sin(slope) - rolling_drag(spec) * math::cos(slope);
	return 0.5f * pull / effective_mass(spec) * seconds * seconds;
}

// The acceleration a torque of `torque` at each of the four wheels gives on level ground, grip permitting, less the tyres'
// rolling drag.
fn float drive_acceleration(spec::Spec* spec, float torque) => ((float)spec::WHEELS * torque / spec.tyre_radius - rolling_drag(spec)) / effective_mass(spec);

// The most a tyre can push the car along: the whole car's weight at the friction `friction` the world mixes.
fn float grip_acceleration(spec::Spec* spec, float friction) => friction * spec.gravity;

// The road speed at which a wheel's spin reaches Box3D's clamp of pi/4 radians (an eighth of a turn) a step, which a wheel without
// `allow_fast_rotation` cannot pass.
fn float spin_clamp_speed(spec::Spec* spec, float step) => 0.25f * (float)math::PI * spec.tyre_radius / step;

// The angle of the front wheel on the inside of a turn, and of the one outside it, for a steer `command` of 0 to 1 (Ackermann):
// the command scales the tangent of the centre-line wheel's lock (as Goose's rig does, and the bicycle below), which puts the
// turn's centre on the rear axle's line at `radius` from the car's midline, and each front wheel then points at that centre from
// its own side. A straight command has no turn's centre, so it is not asked of these.
fn float inner_wheel_angle(spec::Spec* spec, float command)
{
	float radius = spec.wheelbase() / bicycle_tan_steer(spec, command);
	return math::atan(spec.wheelbase() / (radius - spec.half_track()));
}

fn float outer_wheel_angle(spec::Spec* spec, float command)
{
	float radius = spec.wheelbase() / bicycle_tan_steer(spec, command);
	return math::atan(spec.wheelbase() / (radius + spec.half_track()));
}

// The tangent of the kinematic bicycle's front angle for a steer `command` of 0 to 1: the command's share of the centre-line
// wheel's lock, which is what the bicycle's one front wheel is.
fn float bicycle_tan_steer(spec::Spec* spec, float command) => command * math::tan(spec.steering_lock);

// The curvature, yaw rate over speed, of the kinematic bicycle at a front-wheel angle whose tangent is `tan_steer`, steady and
// with no slip: the whole car's centre is `rear_arm` ahead of the rear axle.
fn float bicycle_curvature(spec::Spec* spec, float tan_steer)
{
	float wheelbase = spec.wheelbase();
	float rear_arm = spec.whole_centre.z - spec.wheels[2].hub.z;
	float beta = math::atan(rear_arm * tan_steer / wheelbase);
	return math::cos(beta) * tan_steer / wheelbase;
}

// The roll, left side up in radians, of a car turning left under `lateral` along its own left: the sideways force at the chassis's
// centre of mass, its height above the ground, against the springs' stiffness at the half track. The chassis's mass and height are
// the sprung body's, as Goose's roll has them: the springs carry the chassis and not the wheels.
fn float roll(spec::Spec* spec, float lateral)
{
	Axles axles = axle_stiffness(spec);
	float half = spec.half_track();
	return spec.chassis_mass * lateral * chassis_standing_height(spec) / ((axles.front + axles.rear) * half * half);
}

// The combined stiffness of the front springs and of the rear, each corner's the sprung mass it carries at the body frequency.
fn Axles axle_stiffness(spec::Spec* spec)
{
	float omega = 2.0f * (float)math::PI * spec.body_hertz;
	Axles axles;
	foreach (i, wheel : spec.wheels)
	{
		float stiffness = spec.sprung_mass(i) * omega * omega;
		if (wheel.steered)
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
fn float squat(spec::Spec* spec, float accel)
{
	float wheelbase = spec.wheelbase();
	float transfer = spec.whole_mass * accel * standing_height(spec) / wheelbase;
	Axles axles = axle_stiffness(spec);
	return (transfer / axles.front + transfer / axles.rear) / wheelbase;
}

// The pedal's brake torque over all four wheels, at full travel.
fn float pedal_torque(spec::Spec* spec)
{
	float total;
	foreach (wheel : spec.wheels) total += wheel.pedal;
	return total;
}

// The deceleration `total` of brake torque over all four wheels gives a rolling car, grip permitting, the tyres' rolling drag
// with it.
fn float brake_deceleration(spec::Spec* spec, float total) => (total / spec.tyre_radius + rolling_drag(spec)) / effective_mass(spec);

// The deceleration of a car whose rear wheels alone slide at the friction `friction` the world mixes, with load moving off them
// as it slows: the rear axle's static load less `M a h / L`, at that friction, over the car's mass.
fn float rear_lock_deceleration(spec::Spec* spec, float friction)
{
	return friction * rear_share(spec) * spec.gravity / (1.0f + friction * standing_height(spec) / spec.wheelbase());
}

// The rear corner that presses the less at rest.
fn sz lighter_rear(spec::Spec* spec)
{
	float[spec::WHEELS] loads = static_loads(spec);
	return loads[2] <= loads[3] ? 2 : 3;
}

// The most brake torque the lighter rear wheel's grip holds while the car slows at `decel`: its static load less its half of the
// `M a h / L` the slowing moves to the front, at the friction the world mixes, on the tyre's radius.
fn float rear_grip_torque(spec::Spec* spec, float decel, float friction)
{
	float[spec::WHEELS] loads = static_loads(spec);
	float transfer = 0.5f * spec.whole_mass * decel * standing_height(spec) / spec.wheelbase();
	return friction * (loads[lighter_rear(spec)] - transfer) * spec.tyre_radius;
}

// The torque the road must take off a wheel to slow it with the car at `decel`: the wheel's own spin-down (the owner's ruling 4a
// takes it off the pedal's torque in the margin that is printed).
fn float spin_down_torque(spec::Spec* spec, float decel) => spec.axle_inertia() * decel / spec.tyre_radius;

// The torque the wheels must hold against, in all, to keep the car still on a slope of `slope` radians.
fn float slope_torque(spec::Spec* spec, float slope) => spec.whole_mass * spec.gravity * math::sin(slope) * spec.tyre_radius;

// The torque the handbrake holds the car with, in all, fully pulled.
fn float handbrake_torque(spec::Spec* spec)
{
	float total;
	foreach (wheel : spec.wheels) total += wheel.handbrake;
	return total;
}

// ---- W11: obstacles thinner than a step's travel (Goose's tests/obstacle_tests.goose) ----

// How far a car at `speed` goes in one of the step's solver sub-steps: a wall thinner than this is jumped by discrete collision.
fn float sub_step_travel(float speed, int step_hz, int sub_steps) => speed / (float)(step_hz * sub_steps);

// What the tyres' rolling resistance slows a coasting car by: the drag over what a push feels as mass.
fn float coast_deceleration(spec::Spec* spec) => rolling_drag(spec) / effective_mass(spec);

// How far a car coasting at `speed` goes before the tyres' rolling resistance stops it.
fn float coast_distance(spec::Spec* spec, float speed) => speed * speed / (2.0f * coast_deceleration(spec));

// The share of `speed` a car coasting on flat ground has after `seconds`.
fn float coast_share(spec::Spec* spec, float speed, float seconds) => 1.0f - coast_deceleration(spec) * seconds / speed;

// How far ahead of the vehicle's origin the chassis's boxes reach on a level car: the tub's front face (the fender probes stand
// inside it).
fn float chassis_front(spec::Spec* spec) => spec.tub_position.z + spec.tub_half.z;

// How far ahead of the origin the tyres reach on a level car: the front axle's hub and the tyre's radius.
fn float tyre_front(spec::Spec* spec) => math::max(spec.wheels[0].hub.z, spec.wheels[1].hub.z) + spec.tyre_radius;

// How far the tub's front face stands ahead of the front tyres'. A car stopped by a wall with its tub against it has its tyres
// this far short of it, so a gate on the tyres' reach holds only where the tub does not lead them by more.
fn float tub_lead(spec::Spec* spec) => chassis_front(spec) - tyre_front(spec);

// How high the tub's underside stands over level ground on a level car standing at its springs' static height: a step lower
// than this passes under the tub if the tyres carry the car over it.
fn float tub_height(spec::Spec* spec) => spec.lift() + spec.tub_position.y - spec.tub_half.y;

// The share of a car's kinetic energy at `speed` that lifting it a `height` takes.
fn float climb_energy_share(float height, float speed, float gravity) => 2.0f * gravity * height / (speed * speed);

// How deep a body of damping ratio `damping` swings below rest the first time, as a share of the height it was released from
// (a second-order system released at rest: the first minimum is half a damped period on).
fn float undershoot(float damping) => math::exp(-(float)math::PI * damping / math::sqrt(1.0f - damping * damping));

// When it first reaches that depth, for a body of `hertz` undamped.
fn float first_minimum_time(float hertz, float damping) => 1.0f / (2.0f * hertz * math::sqrt(1.0f - damping * damping));

// ---- a drop (W8) ----

// The speed a body has fallen `height` metres from rest at: no landing hands the car more than this back.
fn float fall_speed(spec::Spec* spec, float height) => math::sqrt(2.0f * spec.gravity * height);

// How far below its loaded rest a hanging wheel is held, so that its spring is at its free length: the spring's whole sag.
fn float free_hang(spec::Spec* spec) => spec.rest();
