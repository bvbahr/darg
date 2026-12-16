// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// What the box car should do, worked out from its spec and never from a first run: a scenario's gate is one of these, so a
// figure that moves because the spec's inputs moved moves the gate with it, and one that moves alone fails.
module darg::box_car::theory;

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

// How deep a body of damping ratio `damping` swings below rest the first time, as a share of the height it was released from
// (a second-order system released at rest: the first minimum is half a damped period on).
fn float undershoot(float damping) => math::exp(-(float)math::PI * damping / math::sqrt(1.0f - damping * damping));

// When it first reaches that depth, for a body of `hertz` undamped.
fn float first_minimum_time(float hertz, float damping) => 1.0f / (2.0f * hertz * math::sqrt(1.0f - damping * damping));
