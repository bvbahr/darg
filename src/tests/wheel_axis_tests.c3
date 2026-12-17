// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// W0, the axes: which axes of a wheel joint's frames are the suspension, the spin and the steering, and which way a steer
// turns the wheel. Box3D's wheel joint reads its suspension along frame A's x, its spin about frame B's z and its steering
// about frame A's x (L-7GPZS5R3EZML2HV3), and every later scenario rests on that, so this runs on its own first: one wheel
// on a static chassis, no gravity and no contacts, then the car's own frames through the seam. The probe is Goose's, carried
// through this line's binding, and what it confirms or contradicts is Goose's claim on the axes.
module darg::tests::wheel_axis_tests;

import darg::physics;
import darg::scenario::harness;
import darg::sim::maths;
import darg::sim::wheel;
import darg::sim::world;
import std::math;

// Velocities, so the result does not depend on the probe wheel's mass.
const float PUSH_SPEED = 4.0f;
const float SPIN_SPEED = 10.0f;
const int PROBE_STEPS = 30;
const float PROBE_HERTZ = 2.0f;
const float STEER_TARGET = 0.3f;
const float STEER_HERTZ = 10.0f;
const float STEER_TORQUE = 1000.0f;
const float DENSITY = 500.0f;
const float PROBE_RADIUS = 0.3f;

// How far the wheel got along each world axis at its farthest after a push along it, and the share of a spin about each
// that it kept.
struct Reach
{
	float[<3>] slide;
	float[<3>] spin_kept;
}

// One wheel joined at the origin to a static chassis, both joint frames turned by `frame`.
struct Probe
{
	world::Settings settings;
	WorldId world;
	BodyId wheel;
	JointId joint;
}

fn Probe build(physics::Quat frame, bool steering)
{
	Probe probe = { .settings = harness::defaults().world };
	probe.settings.gravity = { 0.0f, 0.0f, 0.0f };
	probe.world = world::create(&probe.settings);
	BodyDef chassis_def = physics::default_body_def();
	chassis_def.body_type = BodyType.STATIC;
	BodyId chassis = physics::create_body(probe.world, &chassis_def);
	BodyDef wheel_def = physics::default_body_def();
	wheel_def.body_type = BodyType.DYNAMIC;
	probe.wheel = physics::create_body(probe.world, &wheel_def);
	ShapeDef shape_def = physics::default_shape_def();
	shape_def.density = DENSITY;
	Sphere sphere = { { 0.0f, 0.0f, 0.0f }, PROBE_RADIUS };
	physics::create_sphere_shape(probe.wheel, &shape_def, &sphere);

	Transform at_origin = { { 0.0f, 0.0f, 0.0f }, frame };
	WheelJointDef def = physics::default_wheel_joint_def();
	def.base.body_id_a = chassis;
	def.base.body_id_b = probe.wheel;
	def.base.local_frame_a = at_origin;
	def.base.local_frame_b = at_origin;
	def.enable_suspension_spring = true;
	def.suspension_hertz = PROBE_HERTZ;
	def.enable_steering = steering;
	def.steering_hertz = STEER_HERTZ;
	def.steering_damping_ratio = 1.0f;
	def.max_steering_torque = STEER_TORQUE;
	def.target_steering_angle = steering ? STEER_TARGET : 0.0f;
	probe.joint = physics::create_wheel_joint(probe.world, &def);
	return probe;
}

fn void Probe.run(&self)
{
	for (int i = 0; i < PROBE_STEPS; i++) world::step(self.world, &self.settings);
}

fn float[<3>] unit(int axis)
{
	float[<3>] v;
	v[axis] = 1.0f;
	return v;
}

// The farthest the wheel gets along `axis` after a push along it, each push in a world of its own.
fn float slide_along(physics::Quat frame, int axis)
{
	Probe probe = build(frame, false);
	defer physics::destroy_world(probe.world);
	physics::body_set_linear_velocity(probe.wheel, maths::plain(unit(axis) * PUSH_SPEED));
	float reach;
	for (int i = 0; i < PROBE_STEPS; i++)
	{
		world::step(probe.world, &probe.settings);
		reach = math::max(reach, math::abs(maths::vector(physics::body_get_position(probe.wheel))[axis]));
	}
	return reach;
}

// The share of a spin about `axis` that is left after the probe's steps.
fn float spin_kept_about(physics::Quat frame, int axis)
{
	Probe probe = build(frame, false);
	defer physics::destroy_world(probe.world);
	physics::body_set_angular_velocity(probe.wheel, maths::plain(unit(axis) * SPIN_SPEED));
	probe.run();
	return maths::vector(physics::body_get_angular_velocity(probe.wheel))[axis] / SPIN_SPEED;
}

fn Reach reach_of(physics::Quat frame)
{
	return {
		.slide = { slide_along(frame, 0), slide_along(frame, 1), slide_along(frame, 2) },
		.spin_kept = { spin_kept_about(frame, 0), spin_kept_about(frame, 1), spin_kept_about(frame, 2) },
	};
}

fn void report(String name, Reach reach)
{
	harness::measure(string::tformat("%s slide x", name), reach.slide.x);
	harness::measure(string::tformat("%s slide y", name), reach.slide.y);
	harness::measure(string::tformat("%s slide z", name), reach.slide.z);
	harness::measure(string::tformat("%s spin kept x", name), reach.spin_kept.x);
	harness::measure(string::tformat("%s spin kept y", name), reach.spin_kept.y);
	harness::measure(string::tformat("%s spin kept z", name), reach.spin_kept.z);
}

// The solver's own axes, as Box3D's wheel joint code reads them: the suspension on frame A's x and the spin about frame B's z.
// Goose's WheelJointDef comment (A's z, B's x) disagrees, which is why this runs first.
fn void identity_frames_slide_on_x_and_spin_about_z() @test
{
	Reach plain = reach_of(maths::NO_TURN);
	report("W0 identity frames", plain);
	harness::check("W0: the wheel slides along the frame's x, the suspension axis", plain.slide.x > 0.05f && plain.slide.y < 0.001f && plain.slide.z < 0.001f);
	harness::check("W0: the wheel keeps a spin about the frame's z, the spin axis", plain.spin_kept.z > 0.95f && math::abs(plain.spin_kept.x) < 0.05f && math::abs(plain.spin_kept.y) < 0.05f);
}

// The box car's frames, the seam's own `wheel::AXES`: both turned the third of a turn about (1, 1, 1), which takes x to y, y
// to z and z to x, so the suspension is world up, the spin axis is the world x and the steering is about up.
fn void the_cars_frames_slide_up_and_spin_about_the_axle() @test
{
	Reach car = reach_of(wheel::AXES);
	report("W0 car frames", car);
	harness::check("W0: in the car's frames the wheel slides along up (y)", car.slide.y > 0.05f && car.slide.x < 0.001f && car.slide.z < 0.001f);
	harness::check("W0: in the car's frames the wheel spins about x, the axle", car.spin_kept.x > 0.95f && math::abs(car.spin_kept.y) < 0.05f && math::abs(car.spin_kept.z) < 0.05f);
}

// A positive steering target turns the wheel about up so that where it rolls leans towards +x, the car's left: a left turn.
fn void a_positive_steering_target_turns_the_wheel_to_the_left() @test
{
	Probe probe = build(wheel::AXES, true);
	defer physics::destroy_world(probe.world);
	probe.run();
	probe.run();
	float angle = physics::wheel_joint_get_steering_angle(probe.joint);
	float[<3>] rolls_towards = maths::rotate(physics::body_get_rotation(probe.wheel), { 0.0f, 0.0f, 1.0f });
	harness::measure("W0 steering angle", angle);
	harness::measure("W0 rolling direction x", rolls_towards.x);
	harness::check("W0: a positive steering target reaches its angle", math::abs(angle - STEER_TARGET) < 0.02f);
	harness::check("W0: a positive steering angle turns the wheel towards +x, a left turn", rolls_towards.x > 0.25f && math::abs(rolls_towards.y) < 0.01f);
}

// The same signs through the seam on the 4x4's own wheels are src/sources_tests/axis_tests.c3's: they need the pinned sources.
