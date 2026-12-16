// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The box car as a body of Box3D's: one chassis, its collision a tub of one box that reaches over the tyres (the owner's
// ruling on W's question 2a), and four wheels on their joints. The mass is not the tub's: it is skelly's golden, centre and
// inertia as given, set after the shape so that nothing recomputes it, which is what gives the car its off-centre mass.
module darg::box_car::car;

import darg::box_car::maths;
import darg::box_car::spec;
import darg::box_car::wheel;
import darg::physics;

// What a car is made of: the spec, and the friction of its tyres, which the simulation does not read from a file and so is
// handed as data (D-G56RCNKVLOCELJNC).
struct Rig
{
	spec::Spec spec;
	float tyre_friction;
	int tyre_sides; // 0 for the sphere the box car stands on, else the sides of the cylinder hull a scenario swaps in (W1.4, W10)
}

struct Car
{
	BodyId chassis;
	wheel::Wheel[spec::WHEELS] wheels;
}

const int TUB_CORNERS = 8;

// Builds the car in `world` with the vehicle's origin at `origin`, turned by `orientation`, and every wheel hanging `hang`
// metres below where its spring stands it. The corners come in the golden's order: the front pair first.
fn Car build(WorldId world, Rig* rig, float[<3>] origin, Quat orientation = maths::NO_TURN, float hang = 0.0f)
{
	spec::Spec* spec = &rig.spec;
	BodyDef body_def = physics::default_body_def();
	body_def.body_type = BodyType.DYNAMIC;
	body_def.position = maths::plain(origin);
	body_def.rotation = orientation;
	BodyId chassis = physics::create_body(world, &body_def);

	// The tub is a hull of its corners: a box is centred on its body, and the tub is not.
	Vec3[TUB_CORNERS] corners;
	for (int i = 0; i < TUB_CORNERS; i++)
	{
		float[<3>] sign = { i & 1 ? 1.0f : -1.0f, i & 2 ? 1.0f : -1.0f, i & 4 ? 1.0f : -1.0f };
		corners[i] = maths::plain(spec.tub_position + sign * spec.tub_half);
	}
	HullData* hull = physics::create_hull(&corners, TUB_CORNERS, TUB_CORNERS);
	assert(hull, "the tub's corners make no hull");
	defer physics::destroy_hull(hull);
	ShapeDef shape_def = physics::default_shape_def();
	shape_def.base_material.friction = spec.chassis_friction;
	physics::create_hull_shape(chassis, &shape_def, hull);
	float[<3>] inertia = spec.chassis_inertia;
	physics::body_set_mass_data(
		chassis,
		{
			spec.chassis_mass,
			maths::plain(spec.chassis_centre),
			{ { inertia.x, 0.0f, 0.0f }, { 0.0f, inertia.y, 0.0f }, { 0.0f, 0.0f, inertia.z } },
		}
	);

	Car car = { .chassis = chassis };
	foreach (corner, &slot : car.wheels) *slot = wheel::build(world, chassis, spec, corner, origin, orientation, hang, rig.tyre_friction, rig.tyre_sides);
	return car;
}

// The wheels' bodies and the chassis's together weigh what the golden's whole car does: what a test of the build reads.
fn float Car.mass(&self)
{
	float mass = physics::body_get_mass(self.chassis);
	foreach (&wheel : self.wheels) mass += physics::body_get_mass(wheel.body);
	return mass;
}

// Whether the chassis touches anything but a wheel of its own: the joints turn the wheels' contact off, so what remains is the
// tub on the road or on something else, whose impulse would be taken for a tyre's.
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

// Where the whole car's mass centres, in the world.
fn float[<3>] Car.centre(&self)
{
	float[<3>] sum = maths::vector(physics::body_get_world_center(self.chassis)) * physics::body_get_mass(self.chassis);
	foreach (&wheel : self.wheels) sum += maths::vector(physics::body_get_world_center(wheel.body)) * physics::body_get_mass(wheel.body);
	return sum / self.mass();
}
