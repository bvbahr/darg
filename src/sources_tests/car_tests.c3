// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The 4x4 built into a Box3D world from its rig, placed, and left to settle on flat ground: the bodies are where the rig says,
// every figure the joints hold is the rig's, and a car released at its standing height stays there.
module darg::sources_tests::car_tests;

import darg::physics;
import darg::sim::car;
import darg::sim::frame;
import darg::sim::maths;
import darg::sim::rig;
import darg::sim::wheel;
import darg::sim::world;
import darg::sources_tests::rig_tests;
import std::math;

const float POSITION_TOLERANCE = 0.00001f;
const int SETTLE_HZ = 60;
const int SETTLE_SUB_STEPS = 4;
const float SETTLE_SECONDS = 4.0f;
// What a car at rest may differ from the level pose it is built in: a settled spring is a few millimetres off its theory, a
// lean a few thousandths of a degree.
const float SETTLED_HEIGHT = 0.005f;
const float SETTLED_TRAVEL = 0.2f;
const float SETTLED_LEAN = 0.02f;

fn world::Settings settings(rig_tests::Pinned* pinned)
{
	world::Settings settings = world::settings(&pinned.game);
	settings.step_hz = SETTLE_HZ;
	settings.sub_steps = SETTLE_SUB_STEPS;
	settings.workers = 1;
	settings.enable_sleep = false;
	return settings;
}

// A flat ground, its top at y = 0, large enough to stand a car on.
fn void add_ground(WorldId world)
{
	BodyDef ground_def = physics::default_body_def();
	ground_def.body_type = BodyType.STATIC;
	ground_def.position = { 0.0f, -1.0f, 0.0f };
	BodyId ground = physics::create_body(world, &ground_def);
	ShapeDef shape_def = physics::default_shape_def();
	shape_def.base_material.friction = 0.8f;
	BoxHull hull = physics::make_box_hull(50.0f, 1.0f, 50.0f);
	physics::create_hull_shape(ground, &shape_def, &hull.base);
}

fn physics::Quat yaw(float angle) => { { 0.0f, math::sin(0.5f * angle), 0.0f }, math::cos(0.5f * angle) };

fn bool near(float a, float b, float tolerance) => math::abs(a - b) <= tolerance;

fn bool at(physics::Vec3 position, float[<3>] expected) => (maths::vector(position) - expected).length() <= POSITION_TOLERANCE;

fn void the_built_car_holds_the_rigs_masses_frictions_and_joints() @test
{
	@pool()
	{
		rig_tests::Pinned pinned;
		pinned.open();
		defer pinned.close();
		world::Settings world_settings = settings(&pinned);
		WorldId world = world::create(&world_settings);
		defer physics::destroy_world(world);
		car::Car built = car::build(world, &pinned.rig, &pinned.loaded.assembly, { 0.0f, 1.0f, 0.0f })!!;
		rig::Rig* rig = &pinned.rig;

		assert(physics::body_get_shape_count(built.chassis) == 742, "the chassis has %d shapes", physics::body_get_shape_count(built.chassis));
		MassData mass = physics::body_get_mass_data(built.chassis);
		assert(near(mass.mass, rig.chassis.mass, 0.001f) && near(mass.mass, 1580.6f, 0.001f), "the chassis weighs %g kg", mass.mass);
		assert(at(mass.center, rig.chassis.centre), "the chassis's centre is (%g, %g, %g)", mass.center.x, mass.center.y, mass.center.z);
		float[<3>] inertia = { mass.inertia.cx.x, mass.inertia.cy.y, mass.inertia.cz.z };
		assert((inertia - rig.chassis.inertia).length() <= 0.001f * rig.chassis.inertia.length(), "the chassis turns with (%g, %g, %g)", inertia.x, inertia.y, inertia.z);
		assert(near(built.mass(), 1687.0f, 0.01f), "the car weighs %g kg", built.mass());
		assert(near(built.mass(), rig.total_mass(), 0.01f));

		ShapeId[1] first;
		assert(physics::body_get_shapes(built.chassis, &first, 1) == 1);
		assert(physics::shape_get_friction(first[0]) == rig.chassis.friction);

		foreach (corner, &held : built.wheels)
		{
			wheel::Def* def = &rig.corners[corner].wheel;
			assert(near(physics::body_get_mass(held.body), def.tyre.mass, 0.0001f), "corner %d's wheel weighs %g kg", corner, physics::body_get_mass(held.body));
			assert(physics::shape_get_friction(held.shape) == def.tyre.friction);
			JointId joint = held.joint;
			assert(physics::wheel_joint_get_suspension_hertz(joint) == def.spring.hertz, "corner %d's spring is %g Hz", corner, physics::wheel_joint_get_suspension_hertz(joint));
			assert(physics::wheel_joint_get_suspension_damping_ratio(joint) == def.spring.damping_ratio);
			assert(physics::wheel_joint_get_lower_suspension_limit(joint) == def.spring.rest - def.spring.droop);
			assert(physics::wheel_joint_get_upper_suspension_limit(joint) == def.spring.rest + def.spring.bump);
			assert(physics::wheel_joint_get_steering_hertz(joint) == def.steering.hertz);
			assert(physics::wheel_joint_get_max_steering_torque(joint) == def.steering.max_torque);
			float reach = def.steered ? def.steering_limit : 0.0f;
			assert(physics::wheel_joint_get_upper_steering_limit(joint) == reach && physics::wheel_joint_get_lower_steering_limit(joint) == -reach, "corner %d may steer %g rad", corner, reach);
			assert(held.steered == def.steered);
			// The joint hangs from the chassis a spring's sag below the site, and the wheel's end of it is its hub.
			assert(at(physics::joint_get_local_frame_a(joint).p, def.anchor()), "corner %d's joint is anchored elsewhere", corner);
			assert(at(physics::joint_get_local_frame_b(joint).p, { }));
		}
	};
}

// The wheel the seam builds, read back from Box3D: its inertia on the three axes the rig gave it, the frames that turn the joint's
// slide to up and its spin to the axle, and the motor and steering switched on with the motor free.
fn void a_built_wheel_holds_its_inertia_its_frames_and_its_switches() @test
{
	@pool()
	{
		rig_tests::Pinned pinned;
		pinned.open();
		defer pinned.close();
		world::Settings world_settings = settings(&pinned);
		WorldId world = world::create(&world_settings);
		defer physics::destroy_world(world);
		car::Car built = car::build(world, &pinned.rig, &pinned.loaded.assembly, { 0.0f, 1.0f, 0.0f })!!;
		foreach (corner, &held : built.wheels)
		{
			wheel::Def* def = &pinned.rig.corners[corner].wheel;
			MassData mass = physics::body_get_mass_data(held.body);
			assert(def.tyre.axle_inertia != def.tyre.diameter_inertia, "the pinned tyre's inertias do not tell the axle from the diameter");
			assert(near(mass.inertia.cx.x, def.tyre.axle_inertia, 0.0001f), "corner %d's wheel turns about its axle with %g, not %g", corner, mass.inertia.cx.x, def.tyre.axle_inertia);
			assert(near(mass.inertia.cy.y, def.tyre.diameter_inertia, 0.0001f), "corner %d's wheel turns about its y with %g, not %g", corner, mass.inertia.cy.y, def.tyre.diameter_inertia);
			assert(near(mass.inertia.cz.z, def.tyre.diameter_inertia, 0.0001f), "corner %d's wheel turns about its z with %g, not %g", corner, mass.inertia.cz.z, def.tyre.diameter_inertia);

			JointId joint = held.joint;
			Transform a = physics::joint_get_local_frame_a(joint);
			Transform b = physics::joint_get_local_frame_b(joint);
			assert(near(
				a.q.s,
				0.5f,
				0.00001f
			) && near(a.q.v.x, 0.5f, 0.00001f) && near(a.q.v.y, 0.5f, 0.00001f) && near(a.q.v.z, 0.5f, 0.00001f), "corner %d's frame A is not the third of a turn about (1, 1, 1)", corner);
			assert(near(
				b.q.s,
				0.5f,
				0.00001f
			) && near(b.q.v.x, 0.5f, 0.00001f) && near(b.q.v.y, 0.5f, 0.00001f) && near(b.q.v.z, 0.5f, 0.00001f), "corner %d's frame B is not the third of a turn about (1, 1, 1)", corner);
			float[<3>] slide = maths::rotate(a.q, wheel::SLIDE);
			float[<3>] axle = maths::rotate(b.q, wheel::SPIN);
			assert((slide - frame::UP).length() <= 0.0001f, "corner %d slides along (%g, %g, %g)", corner, slide.x, slide.y, slide.z);
			assert((axle - frame::LEFT).length() <= 0.0001f, "corner %d spins about (%g, %g, %g)", corner, axle.x, axle.y, axle.z);

			assert(physics::wheel_joint_is_suspension_enabled(joint) && physics::wheel_joint_is_suspension_limit_enabled(joint), "corner %d's spring is not on", corner);
			assert(physics::wheel_joint_is_spin_motor_enabled(joint), "corner %d's motor is not on", corner);
			assert(physics::wheel_joint_get_max_spin_torque(joint) == 0.0f && physics::wheel_joint_get_spin_motor_speed(joint) == 0.0f, "corner %d's motor is not free at the start", corner);
			assert(physics::wheel_joint_is_steering_enabled(joint) && physics::wheel_joint_is_steering_limit_enabled(joint), "corner %d's steering is not on, steered or not", corner);
		}
	};
}

// The tyre's real shape, as a ray meets it: a sphere reaches its radius along the axle at its centre and falls away with the
// chord beside it, where a prism of the same radius and width would stand flat at half its width.
fn void the_normal_tyre_is_a_sphere_of_the_rigs_radius() @test
{
	@pool()
	{
		rig_tests::Pinned pinned;
		pinned.open();
		defer pinned.close();
		world::Settings world_settings = settings(&pinned);
		WorldId world = world::create(&world_settings);
		defer physics::destroy_world(world);
		car::Car built = car::build(world, &pinned.rig, &pinned.loaded.assembly, { 0.0f, 1.0f, 0.0f })!!;
		foreach (corner, &held : built.wheels)
		{
			wheel::Def* def = &pinned.rig.corners[corner].wheel;
			assert(def.tyre.sides == 0, "corner %d's tyre has %d sides", corner, def.tyre.sides);
			float[<3>] hub = maths::vector(physics::body_get_transform(held.body).p);
			float outward = hub.x > 0.0f ? 1.0f : -1.0f;
			float radius = def.tyre.radius;
			// From well outside, toward the car, at the hub's height: the first face is the tyre's outer side.
			RayResult centre = physics::world_cast_ray_closest(world, { hub.x + outward * 5.0f, hub.y, hub.z }, { -outward * 10.0f, 0.0f, 0.0f }, physics::default_query_filter());
			assert(centre.hit && near(centre.point.x, hub.x + outward * radius, 0.001f), "corner %d's tyre reaches %g m out, not a radius", corner, centre.point.x - hub.x);
			float chord = math::sqrt(radius * radius - 0.2f * 0.2f);
			RayResult beside = physics::world_cast_ray_closest(world, { hub.x + outward * 5.0f, hub.y, hub.z + 0.2f }, { -outward * 10.0f, 0.0f, 0.0f }, physics::default_query_filter());
			assert(beside.hit && near(
				beside.point.x,
				hub.x + outward * chord,
				0.001f
			), "corner %d's tyre is not a sphere: it reaches %g m out 0.2 m beside its centre", corner, beside.point.x - hub.x);
		}
	};
}

// W2.1's centred control derives a rig with the chassis's centre moved onto the midline: the body must turn about that centre, as
// its springs were sized to it, and not about the assembly's.
fn void a_rig_with_a_moved_centre_builds_a_chassis_on_that_centre() @test
{
	@pool()
	{
		rig_tests::Pinned pinned;
		pinned.open();
		defer pinned.close();
		world::Settings world_settings = settings(&pinned);
		WorldId world = world::create(&world_settings);
		defer physics::destroy_world(world);
		rig::Rig moved = pinned.rig;
		moved.chassis.centre.x = 0.0f;
		moved.chassis.centre.y += 0.05f;
		moved.chassis.mass += 10.0f;
		moved.chassis.inertia *= 1.1f;
		assert(moved.chassis.centre.x != pinned.rig.chassis.centre.x);
		car::Car built = car::build(world, &moved, &pinned.loaded.assembly, { 0.0f, 1.0f, 0.0f })!!;
		MassData mass = physics::body_get_mass_data(built.chassis);
		assert(at(mass.center, moved.chassis.centre), "the chassis turns about (%g, %g, %g)", mass.center.x, mass.center.y, mass.center.z);
		assert(near(mass.mass, moved.chassis.mass, 0.001f), "the chassis weighs %g kg", mass.mass);
		float[<3>] inertia = { mass.inertia.cx.x, mass.inertia.cy.y, mass.inertia.cz.z };
		assert((inertia - moved.chassis.inertia).length() <= 0.001f * moved.chassis.inertia.length());
		assert(physics::body_get_shape_count(built.chassis) == 742);
	};
}

fn void a_placed_car_has_its_bodies_where_the_rig_says_and_is_at_rest() @test
{
	@pool()
	{
		rig_tests::Pinned pinned;
		pinned.open();
		defer pinned.close();
		world::Settings world_settings = settings(&pinned);
		WorldId world = world::create(&world_settings);
		defer physics::destroy_world(world);
		float[<3>] elsewhere = { -4.0f, 3.0f, 7.0f };
		physics::Quat turned = yaw(0.5f);
		car::Car built = car::build(world, &pinned.rig, &pinned.loaded.assembly, elsewhere, turned)!!;

		// Built there, every wheel is at its site, turned with the car.
		foreach (corner, &held : built.wheels)
		{
			float[<3>] site = pinned.rig.corners[corner].wheel.site;
			float[<3>] expected = elsewhere + maths::rotate(turned, site);
			assert(at(physics::body_get_position(held.body), expected), "corner %d's hub is not at its site", corner);
		}

		// Set going, then placed: wherever it was, it is now at the new pose with no velocity at all.
		physics::body_set_linear_velocity(built.chassis, { 3.0f, 2.0f, 1.0f });
		physics::body_set_angular_velocity(built.chassis, { 1.0f, 1.0f, 1.0f });
		foreach (&held : built.wheels)
		{
			physics::body_set_linear_velocity(held.body, { 5.0f, 0.0f, 0.0f });
			physics::body_set_angular_velocity(held.body, { 40.0f, 0.0f, 0.0f });
		}
		float[<3>] origin = { 12.0f, pinned.rig.standing_height, -30.0f };
		physics::Quat heading = yaw(-1.2f);
		built.place(origin, heading);
		assert(at(physics::body_get_position(built.chassis), origin));
		physics::Quat held = physics::body_get_rotation(built.chassis);
		assert(near(held.v.y, heading.v.y, 0.000001f) && near(held.s, heading.s, 0.000001f));
		assert(maths::vector(physics::body_get_linear_velocity(built.chassis)).length() == 0.0f);
		assert(maths::vector(physics::body_get_angular_velocity(built.chassis)).length() == 0.0f);
		foreach (corner, &wheel : built.wheels)
		{
			float[<3>] site = pinned.rig.corners[corner].wheel.site;
			assert(at(physics::body_get_position(wheel.body), origin + maths::rotate(heading, site)), "corner %d's hub is not at its site once placed", corner);
			assert(maths::vector(physics::body_get_linear_velocity(wheel.body)).length() == 0.0f);
			assert(maths::vector(physics::body_get_angular_velocity(wheel.body)).length() == 0.0f, "corner %d's wheel still spins", corner);
			// A hub at the standing height is a tyre's radius above the ground, as the rolling radius says.
			assert(near(
				physics::body_get_position(wheel.body).y - pinned.rig.corners[corner].wheel.tyre.radius,
				0.0f,
				0.0001f
			), "corner %d's hub is %g m up", corner, physics::body_get_position(wheel.body).y);
		}

		// Placed where another car was built, it is where that car is.
		car::Car twin = car::build(world, &pinned.rig, &pinned.loaded.assembly, origin, heading)!!;
		foreach (corner, &wheel : built.wheels)
		{
			assert(at(physics::body_get_position(wheel.body), maths::vector(physics::body_get_position(twin.wheels[corner].body))));
		}
	};
}

fn void a_car_set_down_at_its_standing_height_settles_where_it_stood() @test
{
	@pool()
	{
		rig_tests::Pinned pinned;
		pinned.open();
		defer pinned.close();
		world::Settings world_settings = settings(&pinned);
		WorldId world = world::create(&world_settings);
		defer physics::destroy_world(world);
		add_ground(world);
		rig::Rig* rig = &pinned.rig;
		car::Car built = car::build(world, rig, &pinned.loaded.assembly, { 0.0f, rig.standing_height, 0.0f })!!;
		int steps = (int)(SETTLE_SECONDS * (float)SETTLE_HZ);
		for (int i = 0; i < steps; i++) world::step(world, &world_settings);

		float height = physics::body_get_position(built.chassis).y;
		float[<3>] up = maths::rotate(physics::body_get_rotation(built.chassis), { 0.0f, 1.0f, 0.0f });
		float lean = math::atan2(math::sqrt(up.x * up.x + up.z * up.z), up.y) * 180.0f / (float)math::PI;
		float sub_step = 1.0f / (float)(SETTLE_HZ * SETTLE_SUB_STEPS);
		wheel::State[rig::CORNERS] states = built.read(sub_step);
		float worst_travel;
		float worst_hub;
		foreach (corner, &state : states)
		{
			worst_travel = math::max(worst_travel, math::abs(state.travel - rig.corners[corner].wheel.spring.rest));
			float hub = physics::body_get_position(built.wheels[corner].body).y - rig.corners[corner].wheel.tyre.radius;
			worst_hub = math::max(worst_hub, math::abs(hub));
			assert(state.grounded && !state.touches_chassis, "corner %d is not on the ground alone", corner);
		}
		assert(near(height, rig.standing_height, SETTLED_HEIGHT), "the frame settled %g m from its standing height", height - rig.standing_height);
		assert(worst_hub <= SETTLED_HEIGHT, "a hub settled %g m off its tyre radius", worst_hub);
		assert(worst_travel <= SETTLED_TRAVEL * rig.corners[0].wheel.spring.rest, "a spring settled %g m off its sag of %g", worst_travel, rig.corners[0].wheel.spring.rest);
		assert(lean <= SETTLED_LEAN, "the car leans %g degrees", lean);
	};
}
