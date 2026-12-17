// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The wheel seam: how a car builds, drives and reads a wheel, and all it sees of one. A car holds the chassis, the commands and
// these three calls, which is what lets a failed scenario stand as evidence against a cast-based wheel (D-NX224MMW3L42D7YP).
// The seam takes each wheel's figures as plain data, a `Def`, which whatever derives a car's figures fills: the 4x4's rig
// (rig.c3) is one, and the scenarios' own specs another.
//
// A wheel is a body of the tyre's radius on a Box3D wheel joint: the joint slides it on the chassis's up and spins it about its
// axle, and both frames turn x to up and z to the axle (L-7GPZS5R3EZML2HV3), the third of a turn about (1, 1, 1).
module darg::sim::wheel;

import darg::physics;
import darg::sim::maths;
import darg::sim::tuning;
import std::math;

const physics::Quat AXES = { { 0.5f, 0.5f, 0.5f }, 0.5f };
const float[<3>] SLIDE = { 1.0f, 0.0f, 0.0f }; // frame A's x, which the frames turn to up
const float[<3>] SPIN = { 0.0f, 0.0f, 1.0f }; // frame B's z, which the frames turn to the axle
const float[<3>] AXLE = { 1.0f, 0.0f, 0.0f }; // the wheel body's x, which a wheel rolling forward turns about, positive
const float[<3>] HANG = { 0.0f, 1.0f, 0.0f }; // the vehicle's up, which a wheel hangs below
// The category Box3D gives a shape that is given none: what a scenario's car is, where no query tells a car from the ground.
const ulong BOX3D_CATEGORY = 0x1;

// The tyre, as the seam builds it: a body of `mass` at the hub whose inertia is the diagonal about the hub, `axle` about its
// axle (the body's x) and `diameter` about the other two, a shape of `radius` and `width`, and Box3D's one friction and rolling
// resistance. `sides` is 0 for a sphere, else the sides of the prism a scenario swaps in (W1.4, W10).
struct Tyre
{
	float mass;
	float axle_inertia;
	float diameter_inertia;
	float radius;
	float width;
	float friction;
	float rolling_resistance;
	int sides;
}

// What a wheel joint's spring is asked for at a corner: its sag under the corner's share of the chassis, its hertz and damping
// ratio in the solver's terms (`spring`), and its travel below and above that sag.
struct Spring
{
	float rest;
	float hertz;
	float damping_ratio;
	float droop;
	float bump;
}

// Everything the seam builds one wheel from, as plain data. `site` is where the wheel's centre stands at the loaded rest, in
// the vehicle's frame; the joint is anchored a spring's `rest` below it, so the hub settles at its site.
struct Def
{
	float[<3>] site;
	Tyre tyre;
	Spring spring;
	bool steered;
	float steering_limit; // rad the joint's stop is at on a steered wheel
	tuning::Steering steering;
	tuning::Hold hold;
}

// How far a spring of `hertz` is compressed under the weight it carries, the same at every corner: g / w^2.
fn float sag(float gravity, float hertz)
{
	float omega = 2.0f * (float)math::PI * hertz;
	return gravity / (omega * omega);
}

// The mass the solver's spring meets at a corner (L-7GPZS5R3EZML2HV3): the chassis, the wheel and the anchor's lever about
// the chassis's centre, each along the one axis the wheel slides on, which is up. `anchor` is the joint's frame from the
// chassis's centre of mass, and `inertia` the chassis's about it, on the diagonal.
fn float reduced_mass(float chassis_mass, float[<3>] inertia, float wheel_mass, float[<3>] anchor)
{
	float turning = anchor.z * anchor.z / inertia.x + anchor.x * anchor.x / inertia.z;
	return 1.0f / (1.0f / chassis_mass + 1.0f / wheel_mass + turning);
}

// What a corner's spring must be to carry `sprung` kilograms at `body_hertz` and `body_damping_ratio`, in the solver's terms:
// a stiffness of sprung * w^2 is a frequency of body_hertz over the reduced mass, and a damping ratio of the body's over the
// same.
fn Spring spring(float gravity, float body_hertz, float body_damping_ratio, float sprung, float reduced, float droop, float bump)
{
	float ratio = math::sqrt(sprung / reduced);
	return { .rest = sag(gravity, body_hertz), .hertz = body_hertz * ratio, .damping_ratio = body_damping_ratio * ratio, .droop = droop, .bump = bump };
}

// Where a wheel's joint sits on the chassis, in the vehicle's frame: its spring's free length below the wheel.
fn float[<3>] Def.anchor(&self) => self.site - HANG * self.spring.rest;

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
fn ShapeId tyre_shape(BodyId body, ShapeDef* shape_def, Tyre* tyre)
{
	int sides = tyre.sides;
	if (sides == 0)
	{
		Sphere sphere = { { 0.0f, 0.0f, 0.0f }, tyre.radius };
		return physics::create_sphere_shape(body, shape_def, &sphere);
	}
	physics::Vec3[MAX_PRISM_POINTS] points;
	int count = prism_points(tyre, 0.0f, &points);
	HullData* hull = physics::create_hull(&points, count, count);
	assert(hull != null, "a tyre's prism made no hull");
	defer physics::destroy_hull(hull);
	return physics::create_hull_shape(body, shape_def, hull);
}

const int MAX_PRISM_POINTS = 64;

// The corners of a tyre's prism (`tyre.sides` of 3 to 32), in the body's frame: the tyre itself at 0, and for `inset` the
// prism with each face moved `inset` in, which holds exactly the points further than `inset` from the tyre's surface. Each
// end is `inset` in from its width, and each flat's distance from the axle (the radius times cos(pi / sides)) is `inset`
// less, which puts its corners on a radius less by `inset` / cos(pi / sides). Returns how many.
fn int prism_points(Tyre* tyre, float inset, physics::Vec3[MAX_PRISM_POINTS]* points)
{
	int sides = tyre.sides;
	assert(sides >= 3 && sides <= 32, "a tyre's prism has 3 to 32 sides");
	float half = 0.5f * tyre.width - inset;
	float radius = tyre.radius - inset / (float)math::cos(math::PI / (double)sides);
	for (int side = 0; side < sides; side++)
	{
		float angle = 2.0f * math::PI * (float)side / (float)sides;
		float y = radius * math::cos(angle);
		float z = radius * math::sin(angle);
		(*points)[2 * side] = { -half, y, z };
		(*points)[2 * side + 1] = { half, y, z };
	}
	return 2 * sides;
}

// Where a wheel's body stands for a vehicle frame at `origin` turned by `orientation`, the wheel hanging `hang` metres below
// where its spring stands it.
fn float[<3>] Def.hub(&self, float[<3>] origin, physics::Quat orientation, float hang) => origin + maths::rotate(orientation, self.site - HANG * hang);

// Builds the wheel `def` describes: its body at the hub, its tyre, and its joint to `chassis`, whose pose is at `origin` of the
// vehicle's frame, turned by `orientation`. The wheel hangs `hang` metres below where its spring stands it. Every wheel has its
// steering on, an unsteered one held at a zero limit, because the solver warm-starts a wheel's spin impulse twice where
// steering is off (wheel_joint.c). The tyre's shape is of `category`, which is what a query's mask names it by.
fn Wheel build(WorldId world, BodyId chassis, Def* wheel, float[<3>] origin, physics::Quat orientation, float hang, ulong category = BOX3D_CATEGORY)
{
	BodyDef body_def = physics::default_body_def();
	body_def.body_type = BodyType.DYNAMIC;
	body_def.position = maths::plain(wheel.hub(origin, orientation, hang));
	body_def.rotation = orientation;
	// A wheel turns faster than Box3D's rotation limit would let it.
	body_def.allow_fast_rotation = true;
	BodyId body = physics::create_body(world, &body_def);

	Tyre* tyre = &wheel.tyre;
	ShapeDef shape_def = physics::default_shape_def();
	shape_def.base_material.friction = tyre.friction;
	shape_def.base_material.rolling_resistance = tyre.rolling_resistance;
	shape_def.filter.category_bits = category;
	ShapeId shape = tyre_shape(body, &shape_def, tyre);
	// The mass is set after the shape: the shape's own would be a solid sphere's, and a tyre's inertia is its model's boxes'.
	float axle = tyre.axle_inertia;
	float diameter = tyre.diameter_inertia;
	physics::body_set_mass_data(
		body,
		{
			tyre.mass,
			{ 0.0f, 0.0f, 0.0f },
			{ { axle, 0.0f, 0.0f }, { 0.0f, diameter, 0.0f }, { 0.0f, 0.0f, diameter } },
		}
	);

	return { .chassis = chassis, .body = body, .shape = shape, .joint = join(world, chassis, body, wheel), .steered = wheel.steered };
}

// The joint of `wheel` between `chassis` and `body`, which hold the poses they are in: its frames are local to them, so it
// does not depend on where they stand, and a joint made new has no impulse in it that a solver would warm-start from.
fn JointId join(WorldId world, BodyId chassis, BodyId body, Def* wheel)
{
	float reach = wheel.steered ? wheel.steering_limit : 0.0f;
	Spring* spring = &wheel.spring;
	WheelJointDef def = physics::default_wheel_joint_def();
	def.base.body_id_a = chassis;
	def.base.body_id_b = body;
	def.base.local_frame_a = { maths::plain(wheel.anchor()), AXES };
	def.base.local_frame_b = { { 0.0f, 0.0f, 0.0f }, AXES };
	def.base.collide_connected = false;
	def.base.constraint_hertz = wheel.hold.hertz;
	def.base.constraint_damping_ratio = wheel.hold.damping_ratio;
	def.enable_suspension_spring = true;
	def.suspension_hertz = spring.hertz;
	def.suspension_damping_ratio = spring.damping_ratio;
	def.enable_suspension_limit = true;
	def.lower_suspension_limit = spring.rest - spring.droop;
	def.upper_suspension_limit = spring.rest + spring.bump;
	def.enable_spin_motor = true;
	def.max_spin_torque = 0.0f;
	def.enable_steering = true;
	def.steering_hertz = wheel.steering.hertz;
	def.steering_damping_ratio = wheel.steering.damping_ratio;
	def.max_steering_torque = wheel.steering.max_torque;
	def.enable_steering_limit = true;
	def.lower_steering_limit = -reach;
	def.upper_steering_limit = reach;
	return physics::create_wheel_joint(world, &def);
}

// Makes the wheel's joint anew, of the figures `wheel` is built of, with nothing asked of it. Box3D keeps the impulses a joint
// last applied, to start the next step from (wheel_joint.c), and gives no call to clear the whole set: a joint that outlives a
// placement would carry the last drive's into the next. The commands held are the new joint's own, none.
fn void Wheel.rejoin(&self, WorldId world, Def* wheel)
{
	physics::destroy_joint(self.joint, false);
	self.joint = join(world, self.chassis, self.body, wheel);
	self.held = { };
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

// How fast the wheel turns, rad/s, positive rolling forward: the one reading a drive needs, without the contacts' walk.
fn float Wheel.spin(&self) => physics::wheel_joint_get_spin_speed(self.joint);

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
		.spin_speed = self.spin(),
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
