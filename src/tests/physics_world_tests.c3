// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// Box3D driven from C3, headless: a world, a ground, a chassis on four wheel joints, stepped as the simulation will step
// a vehicle. The test builds the world through the binding's own calls and reads it back through them, so it fails if a
// call, a definition or a result does not mean in C3 what it means in C.
//
// Box3D's solver slides a wheel along frame A's x axis and spins it about frame B's z axis, so both frames turn x to
// world up and z to the axle (world x): the third of a turn about (1, 1, 1), the quaternion (0.5, 0.5, 0.5, 0.5),
// takes x to y, y to z and z to x. The car faces +z.
module darg::tests::physics_world_tests;

import darg::physics;
import darg::sim::tuning;
import darg::tests::fixtures;
import std::math;

// std::math has a Vec3 and a Quat of its own; these are the binding's.
alias Vec3 = physics::Vec3;
alias Quat = physics::Quat;

// The world steps as the game does: the rate and the gravity are the shipped tuning's (D-WLIIH7NBQGAYV46D), read through
// fixtures::read_game_tuning, and a time is turned into steps by that rate, never counted at an assumed one. The
// number of solver sub-steps is Box3D's own recommendation; the tuning has no key for it, and W settles it.
const CInt SUB_STEPS = 4;
const float SETTLE_SECONDS = 3.0f;
const float DRIVE_SECONDS = 2.0f;
const float SLEEP_CHECK_SECONDS = 1.0f;

const float CHASSIS_MASS = 1000.0f;
const Vec3 CHASSIS_HALF = { 0.9f, 0.2f, 1.8f };
const float WHEEL_MASS = 20.0f;
const float WHEEL_RADIUS = 0.35f;
const float HALF_TRACK = 1.3f;
const float HALF_BASE = 1.4f;
const float SUSPENSION_HERTZ = 8.0f;
const float SUSPENSION_DAMPING = 2.0f;
const float SUSPENSION_LIMIT = 0.15f;
const float SPIN_SPEED = 5.0f;
const float SPIN_TORQUE = 200.0f;

const Quat AXES_TO_WORLD = { { 0.5f, 0.5f, 0.5f }, 0.5f };

struct Car
{
	int step_hz;
	float gravity_y;
	WorldId world;
	BodyId ground;
	BodyId chassis;
	BodyId[4] wheels;
	JointId[4] joints;
}

// Wheel i's anchor on the chassis, which is also where the wheel starts: wheels 0 and 1 are the front pair.
fn Vec3 wheel_anchor(int i)
{
	float x = i % 2 == 0 ? -HALF_TRACK : HALF_TRACK;
	float z = i < 2 ? HALF_BASE : -HALF_BASE;
	return { x, 0.0f, z };
}

// A solid box's mass and its inertia about its centre.
fn MassData mass_of_box(float mass, Vec3 half)
{
	float k = mass / 3.0f;
	return {
		mass,
		{ 0, 0, 0 },
		{
			{ k * (half.y * half.y + half.z * half.z), 0, 0 },
			{ 0, k * (half.x * half.x + half.z * half.z), 0 },
			{ 0, 0, k * (half.x * half.x + half.y * half.y) },
		},
	};
}

fn MassData mass_of_sphere(float mass, float radius)
{
	float i = 0.4f * mass * radius * radius;
	return { mass, { 0, 0, 0 }, { { i, 0, 0 }, { 0, i, 0 }, { 0, 0, i } } };
}

// Box3D reads the hulls for as long as the world stands, so the caller holds them.
fn Car build(BoxHull* ground_hull, BoxHull* chassis_hull, bool sleeping)
{
	tuning::Tuning game = fixtures::read_game_tuning();
	Car car;
	car.step_hz = game.step_hz;
	car.gravity_y = game.gravity.y;
	WorldDef world_def = physics::default_world_def();
	world_def.gravity = { game.gravity.x, game.gravity.y, game.gravity.z };
	world_def.enable_sleep = sleeping;
	world_def.worker_count = 1;
	car.world = physics::create_world(&world_def);

	ShapeDef shape_def = physics::default_shape_def();

	BodyDef ground_def = physics::default_body_def();
	ground_def.body_type = BodyType.STATIC;
	ground_def.position = { 0.0f, -1.0f, 0.0f };
	car.ground = physics::create_body(car.world, &ground_def);
	*ground_hull = physics::make_box_hull(50.0f, 1.0f, 50.0f);
	physics::create_hull_shape(car.ground, &shape_def, &ground_hull.base);

	BodyDef chassis_def = physics::default_body_def();
	chassis_def.body_type = BodyType.DYNAMIC;
	chassis_def.position = { 0.0f, WHEEL_RADIUS, 0.0f };
	car.chassis = physics::create_body(car.world, &chassis_def);
	*chassis_hull = physics::make_box_hull(CHASSIS_HALF.x, CHASSIS_HALF.y, CHASSIS_HALF.z);
	physics::create_hull_shape(car.chassis, &shape_def, &chassis_hull.base);
	// The mass is set after the shapes: a shape added later would recompute it.
	physics::body_set_mass_data(car.chassis, mass_of_box(CHASSIS_MASS, CHASSIS_HALF));

	for (int i = 0; i < 4; i++)
	{
		Vec3 anchor = wheel_anchor(i);
		BodyDef wheel_def = physics::default_body_def();
		wheel_def.body_type = BodyType.DYNAMIC;
		wheel_def.position = { anchor.x, WHEEL_RADIUS, anchor.z };
		wheel_def.allow_fast_rotation = true;
		car.wheels[i] = physics::create_body(car.world, &wheel_def);
		Sphere sphere = { { 0, 0, 0 }, WHEEL_RADIUS };
		physics::create_sphere_shape(car.wheels[i], &shape_def, &sphere);
		physics::body_set_mass_data(car.wheels[i], mass_of_sphere(WHEEL_MASS, WHEEL_RADIUS));

		WheelJointDef joint_def = physics::default_wheel_joint_def();
		joint_def.base.body_id_a = car.chassis;
		joint_def.base.body_id_b = car.wheels[i];
		joint_def.base.local_frame_a = { anchor, AXES_TO_WORLD };
		joint_def.base.local_frame_b = { { 0, 0, 0 }, AXES_TO_WORLD };
		joint_def.enable_suspension_spring = true;
		joint_def.suspension_hertz = SUSPENSION_HERTZ;
		joint_def.suspension_damping_ratio = SUSPENSION_DAMPING;
		joint_def.enable_suspension_limit = true;
		joint_def.lower_suspension_limit = -SUSPENSION_LIMIT;
		joint_def.upper_suspension_limit = SUSPENSION_LIMIT;
		joint_def.max_spin_torque = SPIN_TORQUE;
		car.joints[i] = physics::create_wheel_joint(car.world, &joint_def);
	}
	return car;
}

// Steps the world for the time given, in the game's steps.
fn void run_for(Car* car, float seconds)
{
	int steps = (int)(seconds * car.step_hz + 0.5f);
	for (int i = 0; i < steps; i++) physics::world_step(car.world, 1.0f / car.step_hz, SUB_STEPS);
}

fn void set_motors(Car* car)
{
	foreach (joint : car.joints)
	{
		physics::wheel_joint_set_spin_motor_speed(joint, SPIN_SPEED);
		physics::wheel_joint_enable_spin_motor(joint, true);
	}
}

fn Vec3 sub(Vec3 a, Vec3 b) => { a.x - b.x, a.y - b.y, a.z - b.z };

fn Vec3 add(Vec3 a, Vec3 b) => { a.x + b.x, a.y + b.y, a.z + b.z };

fn float dot(Vec3 a, Vec3 b) => a.x * b.x + a.y * b.y + a.z * b.z;

fn Vec3 cross(Vec3 a, Vec3 b) => { a.y * b.z - a.z * b.y, a.z * b.x - a.x * b.z, a.x * b.y - a.y * b.x };

// Rotates a vector by a unit quaternion: v + s t + u x t with t = 2 u x v and u the quaternion's vector part.
fn Vec3 rotate(Quat q, Vec3 v)
{
	Vec3 t = cross(q.v, v);
	t = { 2.0f * t.x, 2.0f * t.y, 2.0f * t.z };
	Vec3 c = cross(q.v, t);
	return { v.x + q.s * t.x + c.x, v.y + q.s * t.y + c.y, v.z + q.s * t.z + c.z };
}

// How far wheel i sits up its joint's axis from the anchor: the two frames' origins in the world, projected on frame A's
// x axis in the world. The wheel joint has no getter for it.
fn float travel(Car* car, int i)
{
	Transform chassis = physics::body_get_transform(car.chassis);
	Transform wheel = physics::body_get_transform(car.wheels[i]);
	Transform frame_a = physics::joint_get_local_frame_a(car.joints[i]);
	Transform frame_b = physics::joint_get_local_frame_b(car.joints[i]);
	Vec3 on_chassis = add(chassis.p, rotate(chassis.q, frame_a.p));
	Vec3 on_wheel = add(wheel.p, rotate(wheel.q, frame_b.p));
	Vec3 axis = rotate(chassis.q, rotate(frame_a.q, { 1.0f, 0.0f, 0.0f }));
	return dot(sub(on_wheel, on_chassis), axis);
}

fn float speed_of(Car* car)
{
	Vec3 v = physics::body_get_linear_velocity(car.chassis);
	return math::sqrt(dot(v, v));
}

// The static sag the spring predicts at wheel i with the chassis level: the spring carries a quarter of the chassis,
// and its stiffness is the soft constraint's, m_eff (2 pi f)^2, on the joint's reduced mass: the two bodies' inverse
// masses plus the anchor's lever arm about each axis of the chassis, from the mass data Box3D reports back.
fn float predicted_sag(Car* car, int i)
{
	MassData chassis = physics::body_get_mass_data(car.chassis);
	MassData wheel = physics::body_get_mass_data(car.wheels[i]);
	Transform frame_a = physics::joint_get_local_frame_a(car.joints[i]);
	Vec3 axis = rotate(frame_a.q, { 1.0f, 0.0f, 0.0f });
	Vec3 lever = cross(sub(frame_a.p, chassis.center), axis);
	float turning = lever.x * lever.x / chassis.inertia.cx.x + lever.y * lever.y / chassis.inertia.cy.y + lever.z * lever.z / chassis.inertia.cz.z;
	float reduced_mass = 1.0f / (1.0f / chassis.mass + 1.0f / wheel.mass + turning);
	float omega = 2.0f * math::PI * SUSPENSION_HERTZ;
	return chassis.mass / 4.0f * -car.gravity_y / (reduced_mass * omega * omega);
}

fn void destroy(Car* car)
{
	physics::destroy_world(car.world);
	assert(!physics::world_is_valid(car.world), "the world is still valid after it was destroyed");
}

fn void the_car_settles_on_its_springs() @test
{
	BoxHull ground_hull, chassis_hull;
	Car car = build(&ground_hull, &chassis_hull, false);
	assert(physics::world_is_valid(car.world), "a created world is not valid");
	assert(physics::body_is_valid(car.chassis), "a created body is not valid");
	foreach (joint : car.joints) assert(physics::joint_is_valid(joint), "a created joint is not valid");

	run_for(&car, SETTLE_SECONDS);
	assert(speed_of(&car) < 0.01f, "the chassis still moves after 3 s");
	for (int i = 0; i < 4; i++)
	{
		float measured = travel(&car, i);
		float predicted = predicted_sag(&car, i);
		assert(math::abs(measured - predicted) <= 0.2f * predicted, "a wheel sits where its spring does not put it");
	}
	destroy(&car);
}

fn void the_spin_motors_drive_the_car_forward() @test
{
	BoxHull ground_hull, chassis_hull;
	Car car = build(&ground_hull, &chassis_hull, false);
	run_for(&car, SETTLE_SECONDS);
	Pos start = physics::body_get_position(car.chassis);
	set_motors(&car);
	run_for(&car, DRIVE_SECONDS);
	for (int i = 0; i < 4; i++)
	{
		float spin = physics::wheel_joint_get_spin_speed(car.joints[i]);
		assert(math::abs(spin - SPIN_SPEED) <= 0.05f * SPIN_SPEED, "a wheel does not spin at the motor's speed");
	}
	Pos end = physics::body_get_position(car.chassis);
	assert(end.z - start.z > 0.5f, "the car did not move along +z");
	destroy(&car);
}

// Box3D's behaviour, which the wake call is there for: a settled car sleeps, setting the motors does not wake it, and
// waking it lets the motors drive it.
fn void a_sleeping_car_needs_waking_to_drive() @test
{
	BoxHull ground_hull, chassis_hull;
	Car car = build(&ground_hull, &chassis_hull, true);
	run_for(&car, SETTLE_SECONDS);
	assert(!physics::body_is_awake(car.chassis), "the settled car is still awake");
	assert(physics::world_get_awake_body_count(car.world) == 0, "bodies are awake in a world of sleepers");
	Pos start = physics::body_get_position(car.chassis);
	set_motors(&car);
	run_for(&car, SLEEP_CHECK_SECONDS);
	assert(!physics::body_is_awake(car.chassis), "setting the motors woke the car");
	assert(math::abs(physics::body_get_position(car.chassis).z - start.z) < 0.001f, "the sleeping car moved");
	physics::body_set_awake(car.chassis, true);
	assert(physics::body_is_awake(car.chassis), "the car is asleep after it was woken");
	run_for(&car, DRIVE_SECONDS);
	assert(physics::body_get_position(car.chassis).z - start.z > 0.5f, "the woken car did not move along +z");
	destroy(&car);
}

fn void what_is_set_is_read_back() @test
{
	BoxHull ground_hull, chassis_hull;
	Car car = build(&ground_hull, &chassis_hull, false);
	JointId joint = car.joints[0];

	physics::wheel_joint_set_suspension_hertz(joint, 3.5f);
	assert(physics::wheel_joint_get_suspension_hertz(joint) == 3.5f, "suspension hertz");
	physics::wheel_joint_set_suspension_damping_ratio(joint, 0.75f);
	assert(physics::wheel_joint_get_suspension_damping_ratio(joint) == 0.75f, "suspension damping");
	physics::wheel_joint_set_suspension_limits(joint, -0.25f, 0.5f);
	assert(physics::wheel_joint_get_lower_suspension_limit(joint) == -0.25f, "lower suspension limit");
	assert(physics::wheel_joint_get_upper_suspension_limit(joint) == 0.5f, "upper suspension limit");
	physics::wheel_joint_enable_spin_motor(joint, true);
	assert(physics::wheel_joint_is_spin_motor_enabled(joint), "spin motor enabled");
	physics::wheel_joint_set_spin_motor_speed(joint, -2.0f);
	assert(physics::wheel_joint_get_spin_motor_speed(joint) == -2.0f, "spin motor speed");
	physics::wheel_joint_set_max_spin_torque(joint, 12.0f);
	assert(physics::wheel_joint_get_max_spin_torque(joint) == 12.0f, "max spin torque");
	physics::wheel_joint_enable_steering(joint, true);
	assert(physics::wheel_joint_is_steering_enabled(joint), "steering enabled");
	physics::wheel_joint_set_steering_hertz(joint, 6.0f);
	assert(physics::wheel_joint_get_steering_hertz(joint) == 6.0f, "steering hertz");
	physics::wheel_joint_set_steering_damping_ratio(joint, 0.5f);
	assert(physics::wheel_joint_get_steering_damping_ratio(joint) == 0.5f, "steering damping");
	physics::wheel_joint_set_max_steering_torque(joint, 90.0f);
	assert(physics::wheel_joint_get_max_steering_torque(joint) == 90.0f, "max steering torque");
	physics::wheel_joint_enable_steering_limit(joint, true);
	assert(physics::wheel_joint_is_steering_limit_enabled(joint), "steering limit enabled");
	physics::wheel_joint_set_steering_limits(joint, -0.5f, 0.5f);
	assert(physics::wheel_joint_get_lower_steering_limit(joint) == -0.5f, "lower steering limit");
	assert(physics::wheel_joint_get_upper_steering_limit(joint) == 0.5f, "upper steering limit");
	physics::wheel_joint_set_target_steering_angle(joint, 0.25f);
	assert(physics::wheel_joint_get_target_steering_angle(joint) == 0.25f, "target steering angle");

	Vec3 velocity = { 1.0f, 2.0f, 3.0f };
	physics::body_set_linear_velocity(car.chassis, velocity);
	Vec3 got = physics::body_get_linear_velocity(car.chassis);
	assert(got.x == 1.0f && got.y == 2.0f && got.z == 3.0f, "linear velocity");
	Vec3 spin = { 0.5f, -0.5f, 0.25f };
	physics::body_set_angular_velocity(car.chassis, spin);
	Vec3 got_spin = physics::body_get_angular_velocity(car.chassis);
	assert(got_spin.x == 0.5f && got_spin.y == -0.5f && got_spin.z == 0.25f, "angular velocity");

	Vec3 gravity = physics::world_get_gravity(car.world);
	assert(gravity.x == 0.0f && gravity.y == car.gravity_y && gravity.z == 0.0f, "gravity");
	assert(physics::world_get_worker_count(car.world) == 1, "worker count");
	assert(physics::body_get_mass(car.chassis) == CHASSIS_MASS, "the mass set after the shape");

	physics::destroy_joint(joint, true);
	assert(!physics::joint_is_valid(joint), "a destroyed joint is still valid");
	physics::destroy_body(car.wheels[0]);
	assert(!physics::body_is_valid(car.wheels[0]), "a destroyed body is still valid");
	destroy(&car);
}

// A run, and where every body ends up: each body's transform, seven floats.
fn float[35] run_and_collect()
{
	BoxHull ground_hull, chassis_hull;
	Car car = build(&ground_hull, &chassis_hull, false);
	run_for(&car, SETTLE_SECONDS);
	set_motors(&car);
	run_for(&car, DRIVE_SECONDS);
	float[35] ends;
	BodyId[5] bodies = { car.chassis, car.wheels[0], car.wheels[1], car.wheels[2], car.wheels[3] };
	foreach (i, body : bodies)
	{
		Transform t = physics::body_get_transform(body);
		float[7] values = { t.p.x, t.p.y, t.p.z, t.q.v.x, t.q.v.y, t.q.v.z, t.q.s };
		foreach (j, value : values) ends[i * 7 + j] = value;
	}
	destroy(&car);
	return ends;
}

fn void two_runs_end_bit_for_bit_alike() @test
{
	float[35] first = run_and_collect();
	float[35] second = run_and_collect();
	foreach (i, value : first) assert(bitcast(value, uint) == bitcast(second[i], uint), "a body ends differently on the second run");
}
