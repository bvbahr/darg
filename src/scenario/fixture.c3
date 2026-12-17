// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The car a scenario runs on, behind one choice: the box car, or the 4x4 the rig describes (DESIGN, S4 PR 8). Both reach a
// scenario the same way, as a chassis and four wheels in the golden's order (front right, front left, rear right, rear left,
// where the rig's own is front left, front right, rear left, rear right), so that a gate's index means one wheel on either.
//
// What a prediction reads of the car is a `spec::Spec`. The box car's is read from its documents. The 4x4's is described from
// its rig, every figure of it the rig's, so that the theory (theory.c3) predicts the 4x4 from what the 4x4 is made of and never
// from the driver's own formula (D-XNVOZVUSGPVTDVFY).
//
// The scenarios' constant drive (D-ONPBCD7BAKR2L2P6) is the 4x4's drivetrain on a rig copy: a flat curve at the asked torque, one
// gear, the final drives and shares at one, and a redline at the drive's top road speed. Its throttle then gives each wheel
// the torque a scenario asks for, through the same code that gives the 4x4 its real drive.
module darg::scenario::fixture;

import darg::box_car::car;
import darg::box_car::driver;
import darg::box_car::spec;
import darg::physics;
import darg::sim::assembly;
import darg::sim::car;
import darg::sim::command;
import darg::sim::controls;
import darg::sim::drivetrain;
import darg::sim::rig;
import darg::sim::wheel;
import std::math;

// The rig's corner at each place of the golden's order.
const sz[spec::WHEELS] GOLDEN_ORDER = { rig::FRONT_RIGHT, rig::FRONT_LEFT, rig::REAR_RIGHT, rig::REAR_LEFT };

struct Fixture
{
	box_car::car::Rig rig; // what a prediction reads: the box car's, or the 4x4's described from `real`
	bool four_by_four;
	rig::Rig real; // the 4x4's, whole when `four_by_four`
	assembly::Assembly* assembly; // its chassis's boxes
}

// The box car as `rig` has it.
fn Fixture box(box_car::car::Rig* rig) => { .rig = *rig };

// The 4x4 `real` derived from `assembly`, whose tyre friction and sides are the rig's own.
fn Fixture four_by_four(rig::Rig* real, assembly::Assembly* assembly)
{
	Fixture fixture = { .four_by_four = true, .real = *real, .assembly = assembly };
	fixture.describe();
	return fixture;
}

// The spec and the tyre of the box car's kind, from the rig. The tyre is the rig's, so its friction and sides move with it.
fn void Fixture.describe(&self)
{
	rig::Rig* real = &self.real;
	rig::Corner* first = &real.corners[0];
	spec::Spec spec = {
		.chassis_mass = real.chassis.mass,
		.chassis_centre = real.chassis.centre,
		.chassis_inertia = real.chassis.inertia,
		.chassis_friction = real.chassis.friction,
		.whole_mass = real.total_mass(),
		.tyre_mass = first.wheel.tyre.mass,
		.tyre_radius = first.wheel.tyre.radius,
		.tyre_width = first.wheel.tyre.width,
		.wheel_axle_inertia = first.wheel.tyre.axle_inertia,
		.gravity = real.gravity,
		.body_hertz = real.ride_hertz,
		.body_damping_ratio = real.ride_damping_ratio,
		.droop = first.wheel.spring.droop,
		.bump = first.wheel.spring.bump,
		.steering_lock = real.steering_lock,
		.steering_limit = first.wheel.steering_limit,
		.steering = first.wheel.steering,
		.hold = first.wheel.hold,
		.rolling_resistance = first.wheel.tyre.rolling_resistance,
	};
	float[<3>] weighed = real.chassis.centre * real.chassis.mass;
	foreach (place, corner : GOLDEN_ORDER)
	{
		rig::Corner* held = &real.corners[corner];
		spec.wheels[place] = { .hub = held.wheel.site, .steered = held.wheel.steered, .pedal = held.brake.pedal, .handbrake = held.brake.handbrake };
		weighed += held.wheel.site * held.wheel.tyre.mass;
	}
	spec.whole_centre = weighed / spec.whole_mass;
	self.rig = { .spec = spec, .tyre_friction = first.wheel.tyre.friction, .tyre_sides = first.wheel.tyre.sides };
}

// The same car with every tyre of `sides` sides (0 for a sphere): W1.4's prism. A tyre is round about its axle either way, so
// the inertias stay.
fn Fixture Fixture.with_tyre_sides(&self, int sides)
{
	Fixture moved = *self;
	if (!moved.four_by_four)
	{
		moved.rig.tyre_sides = sides;
		return moved;
	}
	foreach (&corner : moved.real.corners) corner.wheel.tyre.sides = sides;
	moved.describe();
	return moved;
}

// The same car with every wheel's brake pedal holding `torque` at full travel: W3.1's locking brake.
fn Fixture Fixture.with_pedal(&self, float torque)
{
	Fixture moved = *self;
	if (!moved.four_by_four)
	{
		foreach (&wheel : moved.rig.spec.wheels) wheel.pedal = torque;
		return moved;
	}
	foreach (&corner : moved.real.corners) corner.brake.pedal = torque;
	moved.describe();
	return moved;
}

// The same car with its chassis's centre of mass moved across to `x` (W2.1's control puts it on the midline): each corner's share
// of the weight is worked again from the new centre by the lever rule, and its spring sized again to carry that share.
fn Fixture Fixture.with_chassis_centre_x(&self, float x)
{
	Fixture moved = *self;
	if (!moved.four_by_four)
	{
		moved.rig.spec = self.rig.spec.with_chassis_centre_x(x);
		return moved;
	}
	moved.real.chassis.centre.x = x;
	moved.describe();
	float[spec::WHEELS] shares = moved.rig.spec.corner_shares();
	foreach (place, corner : GOLDEN_ORDER)
	{
		rig::Corner* held = &moved.real.corners[corner];
		held.share = shares[place];
		float[<3>] anchor = held.wheel.anchor();
		float reduced = wheel::reduced_mass(moved.real.chassis.mass, moved.real.chassis.inertia, held.wheel.tyre.mass, anchor - moved.real.chassis.centre);
		held.wheel.spring = wheel::spring(
			moved.real.gravity,
			moved.real.ride_hertz,
			moved.real.ride_damping_ratio,
			moved.real.chassis.mass * held.share,
			reduced,
			held.wheel.spring.droop,
			held.wheel.spring.bump
		);
	}
	moved.describe();
	return moved;
}

// The rig of the scenarios' constant drive at `torque` a wheel (D-ONPBCD7BAKR2L2P6): the drivetrain, with a flat curve, one gear
// of ratio 1 through final drives of 1, and a redline at which the wheels turn the drive's top road speed.
fn rig::Rig constant_drive(rig::Rig* real, float torque)
{
	rig::Rig steady = *real;
	float redline = driver::CONSTANT_DRIVE_TOP_SPEED / real.corners[0].wheel.tyre.radius * drivetrain::RPM_PER_RADIAN_PER_SECOND;
	steady.drive = { .idle = 0.0f, .redline = redline, .curve_count = 2, .gear_count = 1, .reverse = 1.0f };
	steady.drive.ratios[0] = 1.0f;
	steady.drive.curve[0] = { 0.0f, torque };
	steady.drive.curve[1] = { redline, torque };
	foreach (&corner : steady.corners)
	{
		corner.drive_share = 1.0f;
		corner.final_drive = 1.0f;
	}
	return steady;
}

// What each wheel is asked for under `asked`, in the golden's order: the box car's driver, or the 4x4's drivetrain on the
// constant drive at `drive_torque`. The controls are the command's below the game's conversion of it, for a scenario that
// brakes holds the brake and never reverses on it (D-FPHPJDPBSYO2GXX2).
fn wheel::Command[spec::WHEELS] Fixture.commands(&self, command::Command asked, float drive_torque = driver::STEADY_TORQUE)
{
	if (!self.four_by_four) return driver::commands(&self.rig.spec, asked, drive_torque);
	command::Command held = asked.clamped();
	controls::Controls controls = { .throttle = held.throttle, .brake = held.brake, .handbrake = held.handbrake, .steer = -held.steer };
	rig::Rig steady = constant_drive(&self.real, drive_torque);
	float[rig::CORNERS] still;
	drivetrain::Answer answer = drivetrain::answer(&steady, controls, still);
	wheel::Command[spec::WHEELS] each;
	foreach (place, corner : GOLDEN_ORDER) each[place] = answer.commands[corner];
	return each;
}

// Builds the car in `world` with the vehicle's origin `lift` above the ground's origin, rotated by `at`, and every wheel hanging
// `hang` below its spring: the box car as it is, or the 4x4 with its wheels put in the golden's order.
fn box_car::car::Car Fixture.build(&self, WorldId world, float[<3>] origin, physics::Quat at, float hang)
{
	if (!self.four_by_four) return box_car::car::build(world, &self.rig, origin, at, hang);
	sim::car::Car built = sim::car::build(world, &self.real, self.assembly, origin, at, hang)!!;
	box_car::car::Car placed = { .chassis = built.chassis };
	foreach (place, corner : GOLDEN_ORDER) placed.wheels[place] = built.wheels[corner];
	return placed;
}

// How far the vehicle's origin stands above level ground at rest.
fn float Fixture.standing_height(&self) => self.four_by_four ? self.real.standing_height : self.rig.spec.lift();

// The joint angle each wheel is turned to by a steer of `steer`, from -1 to 1 towards the vehicle's right, in the golden's order.
fn float[spec::WHEELS] Fixture.steering_angles(&self, float steer)
{
	if (!self.four_by_four) return driver::steering_angles(&self.rig.spec, steer);
	rig::Angles angles = self.real.steering_angles(-steer);
	float[spec::WHEELS] each;
	each[0] = angles.right;
	each[1] = angles.left;
	return each;
}
