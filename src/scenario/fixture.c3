// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The car a scenario runs on: the 4x4 the rig describes, built through the wheel seam with the assembly's chassis boxes
// (DESIGN, S4 PR 9). A scenario sees a chassis and four wheels in the golden's order (front right, front left, rear right,
// rear left, where the rig's own is front left, front right, rear left, rear right), so that a gate's index means one wheel
// as it did on the box car the gates were first held to.
//
// What a prediction reads of the car is the rig itself (theory.c3), every figure of it the rig's, so that the theory predicts
// the 4x4 from what the 4x4 is made of and never from the driver's own formula (D-XNVOZVUSGPVTDVFY).
//
// The scenarios' constant drive (D-ONPBCD7BAKR2L2P6) is the 4x4's drivetrain on a rig copy: a flat curve at the asked torque, one
// gear, the final drives and shares at one, and a redline at the drive's top road speed. Its throttle then gives each wheel
// the torque a scenario asks for, through the same code that gives the 4x4 its real drive.
module darg::scenario::fixture;

import darg::physics;
import darg::sim::assembly;
import darg::sim::car;
import darg::sim::command;
import darg::sim::controls;
import darg::sim::drivetrain;
import darg::sim::mass;
import darg::sim::maths;
import darg::sim::rig;
import darg::sim::wheel;
import std::collections::list;
import std::math;

// The rig's corner at each place of the golden's order.
const sz[rig::CORNERS] GOLDEN_ORDER = { rig::FRONT_RIGHT, rig::FRONT_LEFT, rig::REAR_RIGHT, rig::REAR_LEFT };

// The road speed the constant drive's wheels are driven towards: above any the scenarios reach, and low enough that a wheel
// spinning free of the road turns well under a radian a sub-step. A tyre spun at an engine's redline through no gearing sinks
// into the ground, as the contact's anchors turn away from the ground within the step (D-ONPBCD7BAKR2L2P6).
const float CONSTANT_DRIVE_TOP_SPEED = 40.0f; // m/s

// The torque at each wheel the constant drive gives at full throttle: skelly's peak 400 N m through third gear 1.4 and final
// drive 3.5 over four wheels, a middling pull the spin clamp's speed is reached under (Goose, tests/scenario.goose).
const float STEADY_TORQUE = 490.0f; // N m

// What a scenario drives: a chassis and four wheels, the golden's order.
struct Car
{
	BodyId chassis;
	wheel::Wheel[rig::CORNERS] wheels;
}

struct Fixture
{
	rig::Rig rig;
	assembly::Assembly* assembly; // its chassis's boxes
	List{mass::Box} boxes; // the chassis's boxes in the vehicle's frame, in the temporary allocator
}

// The 4x4 `rig` derived from `assembly`, whose tyre friction and sides are the rig's own.
fn Fixture four_by_four(rig::Rig* rig, assembly::Assembly* assembly)
{
	return { .rig = *rig, .assembly = assembly, .boxes = chassis_boxes(assembly) };
}

// The boxes the chassis carries, in the vehicle's frame: everything of the build but its four road wheels, the stowed kit
// among it.
fn List{mass::Box} chassis_boxes(assembly::Assembly* assembly)
{
	List{mass::Body} bodies;
	bodies.tinit();
	assembly.collect(false, &bodies);
	List{mass::Box} boxes;
	boxes.tinit();
	foreach (part : bodies)
	{
		for (usz i = 0; i < part.count; i++) boxes.push(assembly.boxes[(sz)(part.first + i)]);
	}
	return boxes;
}

// The same car with every tyre of `sides` sides (0 for a sphere): W1.4's prism. A tyre is round about its axle either way, so
// the inertias stay.
fn Fixture Fixture.with_tyre_sides(&self, int sides)
{
	Fixture moved = *self;
	foreach (&corner : moved.rig.corners) corner.wheel.tyre.sides = sides;
	return moved;
}

// The same car with the rolling resistance `resistance` on every tyre.
fn Fixture Fixture.with_rolling_resistance(&self, float resistance)
{
	Fixture moved = *self;
	foreach (&corner : moved.rig.corners) corner.wheel.tyre.rolling_resistance = resistance;
	return moved;
}

// The same car with every joint held at `hertz`: W8's constraint frequency.
fn Fixture Fixture.with_hold_hertz(&self, float hertz)
{
	Fixture moved = *self;
	foreach (&corner : moved.rig.corners) corner.wheel.hold.hertz = hertz;
	return moved;
}

// The same car with every wheel's brake pedal holding `torque` at full travel: W3.1's locking brake.
fn Fixture Fixture.with_pedal(&self, float torque)
{
	Fixture moved = *self;
	foreach (&corner : moved.rig.corners) corner.brake.pedal = torque;
	return moved;
}

// The same car with its chassis's centre of mass moved across to `x` (W2.1's control puts it on the midline): each corner's share
// of the weight is worked again from the new centre by the lever rule, and its spring sized again to carry that share.
fn Fixture Fixture.with_chassis_centre_x(&self, float x)
{
	Fixture moved = *self;
	rig::Rig* rig = &moved.rig;
	rig.chassis.centre.x = x;
	float[<3>] mean;
	foreach (&corner : rig.corners) mean += corner.wheel.site / (float)rig::CORNERS;
	float[<3>] spread;
	foreach (&corner : rig.corners) spread += (corner.wheel.site - mean) * (corner.wheel.site - mean);
	float lever_x = (rig.chassis.centre.x - mean.x) / spread.x;
	float lever_z = (rig.chassis.centre.z - mean.z) / spread.z;
	foreach (&corner : rig.corners)
	{
		float[<3>] site = corner.wheel.site;
		corner.share = 1.0f / (float)rig::CORNERS + lever_x * (site.x - mean.x) + lever_z * (site.z - mean.z);
		float reduced = wheel::reduced_mass(rig.chassis.mass, rig.chassis.inertia, corner.wheel.tyre.mass, corner.wheel.anchor() - rig.chassis.centre);
		corner.wheel.spring = wheel::spring(rig.gravity, rig.ride_hertz, rig.ride_damping_ratio, rig.chassis.mass * corner.share, reduced, corner.wheel.spring.droop, corner.wheel.spring.bump);
	}
	return moved;
}

// The rig of the scenarios' constant drive at `torque` a wheel (D-ONPBCD7BAKR2L2P6): the drivetrain, with a flat curve, one gear
// of ratio 1 through final drives of 1, and a redline at which the wheels turn the drive's top road speed.
fn rig::Rig constant_drive(rig::Rig* real, float torque)
{
	rig::Rig steady = *real;
	float redline = CONSTANT_DRIVE_TOP_SPEED / real.corners[0].wheel.tyre.radius * drivetrain::RPM_PER_RADIAN_PER_SECOND;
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

// What each wheel is asked for under `asked`, in the golden's order: the 4x4's drivetrain on the constant drive at
// `drive_torque`. The controls are the command's below the game's conversion of it, for a scenario that brakes holds the brake
// and never reverses on it (D-FPHPJDPBSYO2GXX2).
fn wheel::Command[rig::CORNERS] Fixture.commands(&self, command::Command asked, float drive_torque = STEADY_TORQUE)
{
	rig::Rig steady = constant_drive(&self.rig, drive_torque);
	float[rig::CORNERS] still;
	return golden_commands(&steady, asked, still);
}

// What each wheel is asked for under `asked` by the 4x4's own engine and gearbox, in the golden's order, the gear taken from where
// `car`'s wheels turn now (W6.3's throttle of 0.12, D-ONPBCD7BAKR2L2P6 keeping the constant drive for the other scenarios).
fn wheel::Command[rig::CORNERS] Fixture.driven(&self, command::Command asked, Car* car)
{
	float[rig::CORNERS] spins;
	foreach (place, corner : GOLDEN_ORDER) spins[corner] = car.wheels[place].spin();
	return golden_commands(&self.rig, asked, spins);
}

// The drivetrain of `rig` asked for `asked` with the wheels at `spins` (in the rig's corner order), the commands in the golden's order.
fn wheel::Command[rig::CORNERS] golden_commands(rig::Rig* rig, command::Command asked, float[rig::CORNERS] spins) @local
{
	command::Command held = asked.clamped();
	controls::Controls controls = { .throttle = held.throttle, .brake = held.brake, .handbrake = held.handbrake, .steer = -held.steer };
	drivetrain::Answer answer = drivetrain::answer(rig, controls, spins);
	wheel::Command[rig::CORNERS] each;
	foreach (place, corner : GOLDEN_ORDER) each[place] = answer.commands[corner];
	return each;
}

// Builds the car in `world` with the vehicle's origin `origin`, rotated by `at`, and every wheel hanging `hang` below its spring,
// the wheels put in the golden's order.
fn Car Fixture.build(&self, WorldId world, float[<3>] origin, physics::Quat at, float hang)
{
	car::Car built = car::build(world, &self.rig, self.assembly, origin, at, hang)!!;
	Car placed = { .chassis = built.chassis };
	foreach (place, corner : GOLDEN_ORDER) placed.wheels[place] = built.wheels[corner];
	return placed;
}

// How far the vehicle's origin stands above level ground at rest.
fn float Fixture.standing_height(&self) => self.rig.standing_height;

// The joint angle each wheel is turned to by a steer of `steer`, from -1 to 1 towards the vehicle's right, in the golden's order.
fn float[rig::CORNERS] Fixture.steering_angles(&self, float steer)
{
	rig::Angles angles = self.rig.steering_angles(-steer);
	float[rig::CORNERS] each;
	each[0] = angles.right;
	each[1] = angles.left;
	return each;
}

// Whether the chassis touches anything but a wheel of its own: the joints turn the wheels' contact off, so what remains is the
// chassis on the road or on something else, whose impulse would be taken for a tyre's.
fn bool Car.chassis_touched(&self)
{
	CInt capacity = physics::body_get_contact_capacity(self.chassis);
	if (capacity <= 0) return false;
	@pool()
	{
		ContactData[] contacts = mem::talloc_array(ContactData, (usz)capacity);
		CInt count = physics::body_get_contact_data(self.chassis, contacts.ptr, capacity);
		for (int c = 0; c < count; c++)
		{
			bool chassis_is_a = wheel::same_body(physics::shape_get_body(contacts[c].shape_id_a), self.chassis);
			BodyId other = physics::shape_get_body(chassis_is_a ? contacts[c].shape_id_b : contacts[c].shape_id_a);
			bool a_wheel;
			foreach (&road_wheel : self.wheels) a_wheel = a_wheel || wheel::same_body(other, road_wheel.body);
			if (!a_wheel) return true;
		}
		return false;
	};
}

// The whole car's mass: the chassis's and the four wheels'.
fn float Car.mass(&self)
{
	float mass = physics::body_get_mass(self.chassis);
	foreach (&wheel : self.wheels) mass += physics::body_get_mass(wheel.body);
	return mass;
}

// Where the whole car's mass centres, in the world.
fn float[<3>] Car.centre(&self)
{
	float[<3>] sum = maths::vector(physics::body_get_world_center(self.chassis)) * physics::body_get_mass(self.chassis);
	foreach (&wheel : self.wheels) sum += maths::vector(physics::body_get_world_center(wheel.body)) * physics::body_get_mass(wheel.body);
	return sum / self.mass();
}
