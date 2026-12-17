// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The 4x4 as bodies of Box3D's: one chassis, a body with the assembly's chassis boxes and the rig's mass, centre and inertia
// set last so that nothing recomputes them (L-6JJLEMEGT4QHZDLX), and four wheels on their joints through the wheel seam
// (wheel.c3), every figure of them the rig's (rig.c3). The car builds, places, reads and takes controls, which the drivetrain
// (drivetrain.c3) turns into what each wheel is told.
//
// Two offsets are kept apart. The frame is placed at the typed vehicle's standing height, which lifts the export's assembled
// pose by the 7 mm its wheel centres sit below their rolling radius (L-H2CW5SSIRP6KKUPV): that is the export's geometry. And
// each joint is anchored for its spring's static sag, the spring sized to its corner's share, so that the hub settles at its
// site: that is the suspension's.
module darg::sim::car;

import darg::physics;
import darg::sim::assembly;
import darg::sim::chassis;
import darg::sim::controls;
import darg::sim::drivetrain;
import darg::sim::frame;
import darg::sim::mass;
import darg::sim::maths;
import darg::sim::rig;
import darg::sim::wheel;

struct Car
{
	rig::Rig rig;
	WorldId world;
	BodyId chassis;
	wheel::Wheel[rig::CORNERS] wheels;
	int gear; // the drivetrain's: an index into the rig's forward ratios, or drivetrain::REVERSE
}

// Builds the car of `rig` into `world`, its chassis's boxes from `assembly`, with the vehicle's origin at `origin` turned by
// `orientation` and every wheel hanging `hang` metres below where its spring stands it (0 puts each hub at its site). The
// fault CHASSIS_REFUSED, with nothing left in the world, where Box3D makes no shape for a box: the world is locked or holds
// its most shapes. Every shape of the car, chassis and tyres, is of `category`.
fn Car? build(WorldId world, rig::Rig* rig, assembly::Assembly* assembly, float[<3>] origin, Quat orientation = maths::NO_TURN, float hang = 0.0f, ulong category = wheel::BOX3D_CATEGORY)
{
	BodyDef body_def = physics::default_body_def();
	body_def.body_type = BodyType.DYNAMIC;
	body_def.position = maths::plain(origin);
	body_def.rotation = orientation;
	BodyId body = physics::create_body(world, &body_def);
	ShapeDef shape_def = physics::default_shape_def();
	shape_def.base_material.friction = rig.chassis.friction;
	shape_def.filter.category_bits = category;
	if (catch chassis::add_boxes(body, assembly, &shape_def))
	{
		physics::destroy_body(body);
		return CHASSIS_REFUSED~;
	}
	// The rig's figures, not the assembly's: a rig whose centre was moved (W2.1's centred control) has its springs sized to that
	// centre, so the body must turn about it.
	mass::Properties held = { .mass = rig.chassis.mass, .centre = (mass::Vec3)rig.chassis.centre, .inertia = (mass::Vec3)rig.chassis.inertia };
	physics::body_set_mass_data(body, chassis::mass_data(held));
	Car car = { .rig = *rig, .world = world, .chassis = body };
	foreach (corner, &slot : car.wheels) *slot = wheel::build(world, body, &rig.corners[corner].wheel, origin, orientation, hang, category);
	return car;
}

faultdef CHASSIS_REFUSED;

// Sets every wheel's motor and steering from `asked` through the drivetrain, which also takes the gear from where the wheels
// turn now. The car never reverses on the brake: that is the game's conversion of a command (controls.c3).
fn void Car.apply(&self, controls::Controls asked)
{
	float[rig::CORNERS] spins;
	foreach (corner, &wheel : self.wheels) spins[corner] = wheel.spin();
	drivetrain::Answer answer = drivetrain::answer(&self.rig, asked, spins);
	self.gear = answer.gear;
	foreach (corner, &wheel : self.wheels) wheel.apply(answer.commands[corner]);
}

// The car's signed speed along its own nose, m/s: positive going forward, negative reversing.
fn float Car.speed(&self) => maths::dot(maths::vector(physics::body_get_linear_velocity(self.chassis)), maths::rotate(physics::body_get_rotation(self.chassis), frame::FORWARD));

// Puts the car with the vehicle's origin at `origin`, turned by `orientation`, going `speed` m/s along its nose, as if rolling
// on its tyres (`speed` 0 is at rest): the chassis and every wheel moved, each hub at its site, every body given the speed,
// each wheel spinning at speed over its radius about its axle (the wheel body's x, which positive speed turns forward),
// and nothing turning but them, the joints made new (Wheel.rejoin), and the gearbox back in first. A level ground's origin is the rig's `standing_height` above it.
fn void Car.place(&self, float[<3>] origin, Quat orientation, float speed = 0.0f)
{
	self.gear = 0;
	float[<3>] going = maths::rotate(orientation, frame::FORWARD) * speed;
	physics::body_set_transform(self.chassis, maths::plain(origin), orientation);
	physics::body_set_linear_velocity(self.chassis, maths::plain(going));
	physics::body_set_angular_velocity(self.chassis, { });
	foreach (corner, &wheel : self.wheels)
	{
		wheel::Def* def = &self.rig.corners[corner].wheel;
		physics::body_set_transform(wheel.body, maths::plain(def.hub(origin, orientation, 0.0f)), orientation);
		physics::body_set_linear_velocity(wheel.body, maths::plain(going));
		physics::body_set_angular_velocity(wheel.body, maths::plain(maths::rotate(orientation, wheel::AXLE) * (speed / def.tyre.radius)));
		// The joint is made new, so no impulse of the drive before is left in it to start the next step from.
		wheel.rejoin(self.world, def);
	}
	physics::body_set_awake(self.chassis, true);
}

// Each wheel as the solver last left it. `sub_step` is the length in seconds of one of the step's sub-steps (Wheel.read).
fn wheel::State[rig::CORNERS] Car.read(&self, float sub_step)
{
	wheel::State[rig::CORNERS] states;
	foreach (corner, &wheel : self.wheels) states[corner] = wheel.read(sub_step);
	return states;
}

// The whole car's mass: the chassis's and the four wheels'.
fn float Car.mass(&self)
{
	float mass = physics::body_get_mass(self.chassis);
	foreach (&wheel : self.wheels) mass += physics::body_get_mass(wheel.body);
	return mass;
}
