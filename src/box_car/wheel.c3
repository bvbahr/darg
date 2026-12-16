// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The wheel seam: how a scenario builds, drives and reads a wheel, and all it sees of one. A scenario holds the chassis, the
// commands and these three calls, which is what lets the 4x4 take the box car's place and lets a failed scenario stand as
// evidence against a cast-based wheel (D-NX224MMW3L42D7YP).
//
// A wheel is a sphere body of the tyre's radius on a Box3D wheel joint: the joint slides it on the chassis's up and spins it
// about its axle, and both frames turn x to up and z to the axle (L-7GPZS5R3EZML2HV3), the third of a turn about (1, 1, 1).
module darg::box_car::wheel;

import darg::box_car::maths;
import darg::box_car::spec;
import darg::physics;
import std::math;

const physics::Quat AXES = { { 0.5f, 0.5f, 0.5f }, 0.5f };
const float[<3>] SLIDE = { 1.0f, 0.0f, 0.0f }; // frame A's x, which the frames turn to up
const float[<3>] SPIN = { 0.0f, 0.0f, 1.0f }; // frame B's z, which the frames turn to the axle
const float[<3>] HANG = { 0.0f, 1.0f, 0.0f }; // the vehicle's up, which a wheel hangs below

// What a scenario asks of a wheel.
struct Command
{
	float spin_speed; // rad/s the motor drives the wheel to
	float spin_torque; // N m the motor may use to get there
	float steer_angle; // rad the steering is turned to, on a steered wheel only
}

fn bool Command.is(&self, Command other) => self.spin_speed == other.spin_speed && self.spin_torque == other.spin_torque && self.steer_angle == other.steer_angle;

// What a scenario sees of a wheel.
struct State
{
	float travel; // m the wheel stands up its joint's axis from the spring's free point
	float spin_speed; // rad/s
	float steering_angle; // rad
	float load; // N the ground presses it with, as the solver's last sub-step has it
	float separation; // m the wheel's centre is off the joint's axis: zero where the joint holds
	float angular_separation; // rad the wheel's axle is off square to the joint's axis: zero where the joint holds
	bool grounded; // whether the tyre presses anything but its own chassis
	bool touches_chassis; // whether the tyre presses its own chassis, which the joint's filter keeps apart
	float step_impulse; // N s the tyre's contacts pushed with over the whole step, the relax pass included: no force
	float[<3>] friction_force; // N, in the world's axes, the pressing contacts' friction pushes the wheel with, as the solver's last sub-step has it
}

struct Wheel
{
	BodyId chassis;
	BodyId body;
	ShapeId shape; // the tyre
	JointId joint;
	bool steered;
	Command held;
}

// The tyre's shape: a sphere, or for `sides` of 3 to 32 a prism of that many sides along the axle (the body's x), its corners
// on the tyre's radius as Goose's cylinder hull has them.
fn ShapeId tyre_shape(BodyId body, ShapeDef* shape_def, spec::Spec* spec, int sides)
{
	if (sides == 0)
	{
		Sphere sphere = { { 0.0f, 0.0f, 0.0f }, spec.tyre_radius };
		return physics::create_sphere_shape(body, shape_def, &sphere);
	}
	assert(sides >= 3 && sides <= 32, "a tyre's prism has 3 to 32 sides");
	physics::Vec3[64] points;
	float half = 0.5f * spec.tyre_width;
	for (int side = 0; side < sides; side++)
	{
		float angle = 2.0f * math::PI * (float)side / (float)sides;
		float y = spec.tyre_radius * math::cos(angle);
		float z = spec.tyre_radius * math::sin(angle);
		points[2 * side] = { -half, y, z };
		points[2 * side + 1] = { half, y, z };
	}
	HullData* hull = physics::create_hull(&points, 2 * sides, 2 * sides);
	assert(hull != null, "a tyre's prism made no hull");
	defer physics::destroy_hull(hull);
	return physics::create_hull_shape(body, shape_def, hull);
}

// Builds corner `corner` of the car: its body at the hub, its sphere with `tyre_friction`, and its joint to `chassis`, whose
// pose is at `origin` of the vehicle's frame, turned by `orientation`. The wheel hangs `hang` metres below where its spring
// stands it. The spring and the steering are the spec's; every wheel has its steering on, an unsteered one held at a zero
// limit, because the solver warm-starts a wheel's spin impulse twice where steering is off (wheel_joint.c).
fn Wheel build(WorldId world, BodyId chassis, spec::Spec* spec, sz corner, float[<3>] origin, physics::Quat orientation, float hang, float tyre_friction, int tyre_sides = 0)
{
	float[<3>] hub = origin + maths::rotate(orientation, spec.wheels[corner].hub - HANG * hang);
	BodyDef body_def = physics::default_body_def();
	body_def.body_type = BodyType.DYNAMIC;
	body_def.position = maths::plain(hub);
	body_def.rotation = orientation;
	// A wheel turns faster than Box3D's rotation limit would let it.
	body_def.allow_fast_rotation = true;
	BodyId body = physics::create_body(world, &body_def);

	ShapeDef shape_def = physics::default_shape_def();
	shape_def.base_material.friction = tyre_friction;
	shape_def.base_material.rolling_resistance = spec.rolling_resistance;
	ShapeId shape = tyre_shape(body, &shape_def, spec, tyre_sides);
	// The mass is set after the shape: the shape's own would be a solid sphere's, and a tyre's inertia is its model's boxes'.
	float axle = spec.axle_inertia();
	float diameter = spec.diameter_inertia();
	physics::body_set_mass_data(
		body,
		{
			spec.tyre_mass,
			{ 0.0f, 0.0f, 0.0f },
			{ { axle, 0.0f, 0.0f }, { 0.0f, diameter, 0.0f }, { 0.0f, 0.0f, diameter } },
		}
	);

	float reach = spec.wheels[corner].steered ? spec.steering_limit : 0.0f;
	float rest = spec.rest();
	WheelJointDef def = physics::default_wheel_joint_def();
	def.base.body_id_a = chassis;
	def.base.body_id_b = body;
	def.base.local_frame_a = { maths::plain(spec.anchor(corner)), AXES };
	def.base.local_frame_b = { { 0.0f, 0.0f, 0.0f }, AXES };
	def.base.collide_connected = false;
	def.base.constraint_hertz = spec.hold.hertz;
	def.base.constraint_damping_ratio = spec.hold.damping_ratio;
	def.enable_suspension_spring = true;
	def.suspension_hertz = spec.joint_hertz(corner);
	def.suspension_damping_ratio = spec.joint_damping_ratio(corner);
	def.enable_suspension_limit = true;
	def.lower_suspension_limit = rest - spec.droop;
	def.upper_suspension_limit = rest + spec.bump;
	def.enable_spin_motor = true;
	def.max_spin_torque = 0.0f;
	def.enable_steering = true;
	def.steering_hertz = spec.steering.hertz;
	def.steering_damping_ratio = spec.steering.damping_ratio;
	def.max_steering_torque = spec.steering.max_torque;
	def.enable_steering_limit = true;
	def.lower_steering_limit = -reach;
	def.upper_steering_limit = reach;
	return { .chassis = chassis, .body = body, .shape = shape, .joint = physics::create_wheel_joint(world, &def), .steered = spec.wheels[corner].steered };
}

// Sets the motor's speed and torque and, on a steered wheel, the steering's target. The motor setters do not wake an island
// (joint.c), so the chassis is woken whenever the command differs from the one held.
fn void Wheel.apply(&self, Command command)
{
	physics::wheel_joint_set_spin_motor_speed(self.joint, command.spin_speed);
	physics::wheel_joint_set_max_spin_torque(self.joint, command.spin_torque);
	Command asked = command;
	if (self.steered)
	{
		physics::wheel_joint_set_target_steering_angle(self.joint, command.steer_angle);
	}
	else
	{
		asked.steer_angle = 0.0f;
	}
	if (!asked.is(self.held)) physics::body_set_awake(self.chassis, true);
	self.held = asked;
}

// The wheel as the solver last left it. `sub_step` is the length in seconds of one of the step's sub-steps, which the
// load is the contact impulse of: the solver keeps the last sub-step's, so a wheel rolling over a point may read none while
// it touches.
fn State Wheel.read(&self, float sub_step)
{
	Transform chassis = physics::body_get_transform(self.chassis);
	Transform wheel = physics::body_get_transform(self.body);
	Transform frame_a = physics::joint_get_local_frame_a(self.joint);
	Transform frame_b = physics::joint_get_local_frame_b(self.joint);
	float[<3>] anchor = maths::vector(chassis.p) + maths::rotate(chassis.q, maths::vector(frame_a.p));
	float[<3>] hub = maths::vector(wheel.p) + maths::rotate(wheel.q, maths::vector(frame_b.p));
	float[<3>] axis = maths::rotate(chassis.q, maths::rotate(frame_a.q, SLIDE));
	float[<3>] offset = hub - anchor;
	float travel = maths::dot(offset, axis);
	State state = {
		.travel = travel,
		.spin_speed = physics::wheel_joint_get_spin_speed(self.joint),
		.steering_angle = physics::wheel_joint_get_steering_angle(self.joint),
		.separation = (offset - axis * travel).length(),
	};
	float[<3>] axle = maths::rotate(wheel.q, maths::rotate(frame_b.q, SPIN));
	state.angular_separation = math::abs(math::asin(math::clamp(maths::dot(axle, axis), -1.0f, 1.0f)));
	self.read_contacts(sub_step, &state);
	return state;
}

fn bool same_body(BodyId a, BodyId b) => a.index1 == b.index1 && a.world0 == b.world0 && a.generation == b.generation;

// The tyre's contacts into `state`: a point of one that is closed or pressing counts, as touching the chassis where the other
// shape is the chassis's and as grounded where it is not, and its load is what the pressing points push with.
fn void Wheel.read_contacts(&self, float sub_step, State* state)
{
	CInt capacity = physics::body_get_contact_capacity(self.body);
	if (capacity <= 0) return;
	@pool()
	{
		ContactData[] contacts = mem::talloc_array(ContactData, (usz)capacity);
		CInt count = physics::body_get_contact_data(self.body, contacts.ptr, capacity);
		for (int c = 0; c < count; c++)
		{
			bool wheel_is_a = same_body(physics::shape_get_body(contacts[c].shape_id_a), self.body);
			BodyId other = physics::shape_get_body(wheel_is_a ? contacts[c].shape_id_b : contacts[c].shape_id_a);
			bool chassis = same_body(other, self.chassis);
			for (int m = 0; m < contacts[c].manifold_count; m++)
			{
				Manifold* manifold = &contacts[c].manifolds[m];
				bool pressed;
				for (int p = 0; p < manifold.point_count; p++)
				{
					ManifoldPoint* point = &manifold.points[p];
					// The step's impulse counts whatever the point's state at its end: a point that read open and had pushed still pushed.
					state.step_impulse += point.total_normal_impulse;
					if (!(point.separation < 0.0f || point.normal_impulse > 0.0f)) continue;
					if (chassis)
					{
						state.touches_chassis = true;
					}
					else
					{
						state.grounded = true;
					}
					state.load += point.normal_impulse / sub_step;
					pressed = true;
				}
				// The manifold's friction impulse is on shape B; the wheel's share is its sign, and only a pressing manifold counts.
				if (pressed) state.friction_force += maths::vector(manifold.friction_impulse) * ((wheel_is_a ? -1.0f : 1.0f) / sub_step);
			}
		}
	};
}
