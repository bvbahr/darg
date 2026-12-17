// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The simulation: the proving ground built into a Box3D world, a stand-in body on it, stepped at a fixed rate by
// commands alone. It never reads a device, a window or the frame clock, and no file: time here is a count of steps,
// so the same commands over the same course always produce the same world, on a screen or in a test. The vehicle
// replaces the stand-in; its numbers are the tuning's `stand_in` section.
//
// One world per simulation, with no state outside it, so two simulations exist at once and a reload can build and
// check a new one whole before letting the running one go. The simulation owns the world and every mesh its shapes
// point at, and destroys the world first and frees the meshes after (mesh_store.c3); the course it was built from stays
// its loader's, and it holds no reference to it.
//
// The bodies are made in a fixed order (D-YSJDWFH3TAOY6YOA): the course's elements, its targets, its props, then what the
// simulation adds. Static bodies keep no pose. Every moving body keeps a `pose::Pose` beside its record, read from the
// body after each step and never computed, so what a renderer interpolates is what collided.
module darg::sim::sim;

import darg::physics;
import darg::sim::command;
import darg::sim::content;
import darg::sim::course;
import darg::sim::course_world;
import darg::sim::frame;
import darg::sim::mesh_store;
import darg::sim::pose;
import darg::sim::solid;
import darg::sim::target;
import darg::sim::tuning;
import darg::sim::world;
import std::math;
import std::math::quaternion;

// The stand-in is on the ground when it touches a surface whose normal is this near up (cos 60 degrees): a wall or a
// kerb's face is no ground, a ramp or a hill's slope is.
const float SUPPORT_MIN_UP = 0.5f;
const String STAND_IN_NAME = "stand_in";

struct Sim
{
	Tuning tuning;
	world::Settings settings;
	WorldId world;
	mesh_store::Store meshes;
	// The course's bodies, by its indices: elements, then targets, then props.
	course_world::Built course;
	solid::Solid stand_in_solid;
	// The stand-in's pose across the latest step. It never turns: its heading is the start's.
	pose::Pose body;
	float stand_in_mass;
	frame::Vec3 forward;
	frame::Vec3 right;
	long tick;
}

// Builds the simulation of `course` under `tuning`, the stand-in at the start the tuning names, into `sim`, which then
// owns a world, and false, with the reason in `refusal`, if the tuning or the course is refused; `sim` is then empty
// and nothing is left behind. `sim` must be empty (zeroed, or destroyed): one that holds a live simulation is refused
// and left as it was. The course is read, never kept. The observer, none in the game, is told of each mesh as
// it is made (mesh_store.c3).
fn bool create(Tuning* tuning, course::Course* course, Sim* sim, content::Refusal* refusal, mesh_store::Observer observer = { })
{
	refusal.len = 0;
	if (physics::world_is_valid(sim.world))
	{
		// Building over a live simulation would leak its world, its meshes and its lists: it is destroyed by its owner,
		// or a replacement is built into another `Sim` and swapped in once it is built.
		(void)refusal.refuse("sim: the output already holds a live simulation; destroy it first");
		return false;
	}
	*sim = { };
	usz? start = course.start_named(tuning.vehicle.start.str());
	if (catch start)
	{
		(void)refusal.refuse("tuning: vehicle.start \"%s\" is not a start of the course", tuning.vehicle.start.str());
		return false;
	}
	sim.tuning = *tuning;
	sim.settings = world::settings(tuning);
	sim.course.init();
	sim.meshes.init(observer);
	sim.world = world::create(&sim.settings);
	if (!course_world::build(sim.world, &sim.meshes, course, tuning.step_hz, &sim.course, refusal))
	{
		sim.destroy();
		return false;
	}
	course::Start* at = course.starts.get_ref((sz)start);
	if (!sim.spawn_is_clear(course, at, refusal))
	{
		sim.destroy();
		return false;
	}
	sim.add_stand_in(at);
	return true;
}

// Whether the stand-in's box, where it is made (the start's position raised by the spawn height, turned to its
// heading), overlaps no element or target at its first pose: the start's own envelope is checked when the course is
// built, and the box is not that volume. The refusal names the start's record and the body.
fn bool Sim.spawn_is_clear(&self, course::Course* course, course::Start* start, content::Refusal* refusal)
{
	tuning::StandIn* stand_in = &self.tuning.stand_in;
	quaternion::Quat heading = target::heading_rotation((double)start.yaw);
	physics::Vec3[8] corners;
	foreach (i, &corner : corners)
	{
		float half = stand_in.half_extent;
		frame::Vec3 local = { (i & 1) != 0 ? half : -half, (i & 2) != 0 ? half : -half, (i & 4) != 0 ? half : -half };
		*corner = solid::vec_to_box3d(heading.rotate_vec3(local));
	}
	course_world::Overlapped overlapped;
	ShapeProxy box = { .points = &corners, .count = 8, .radius = 0.0f };
	physics::Vec3 centre = solid::vec_to_box3d(start.position + frame::UP * stand_in.spawn_height);
	physics::world_overlap_shape(self.world, centre, &box, solid::seeing(solid::ELEMENT | solid::TARGET), &course_world::first_shape, &overlapped);
	if (!overlapped.found) return true;
	ZString name = physics::body_get_name(physics::shape_get_body(overlapped.shape));
	(void)refusal.refuse("course: %s: the stand-in's spawn volume overlaps \"%s\"", course.place(start.origin), name);
	return false;
}

// Destroys the world, and only then frees the meshes its shapes pointed at. The simulation is empty afterwards.
fn void Sim.destroy(&self)
{
	if (physics::world_is_valid(self.world)) physics::destroy_world(self.world);
	self.meshes.free();
	self.course.free();
	*self = { };
}

// The stand-in: a box on the start, heading the way the start does at the start's speed, that the command pushes and
// brakes by force through its centre and that never turns. It has no friction of its own, so what it feels is the
// command and its drag, as when it was integrated by hand.
fn void Sim.add_stand_in(&self, course::Start* start)
{
	tuning::StandIn* stand_in = &self.tuning.stand_in;
	quaternion::Quat heading = target::heading_rotation((double)start.yaw);
	self.forward = heading.rotate_vec3(frame::FORWARD);
	self.right = heading.rotate_vec3(frame::RIGHT);
	pose::Transform spawn = { .position = start.position + frame::UP * stand_in.spawn_height, .rotation = heading };
	physics::Transform placed = solid::to_box3d(spawn);
	BodyDef def = physics::default_body_def();
	def.body_type = BodyType.DYNAMIC;
	def.position = placed.p;
	def.rotation = placed.q;
	def.linear_velocity = solid::vec_to_box3d(self.forward * start.speed);
	def.motion_locks = { .angular_x = true, .angular_y = true, .angular_z = true };
	BodyId body = physics::create_body(self.world, &def);
	physics::body_set_name(body, STAND_IN_NAME.zstr_tcopy());
	// A body the player drives is never put to sleep under a command.
	physics::body_enable_sleep(body, false);
	float half = stand_in.half_extent;
	BoxHull hull = physics::make_box_hull(half, half, half);
	ShapeDef shape_def = physics::default_shape_def();
	shape_def.base_material.friction = 0.0f;
	shape_def.filter.category_bits = solid::STAND_IN;
	ShapeId shape = physics::create_hull_shape(body, &shape_def, &hull.base);
	self.stand_in_solid = { body, shape };
	self.stand_in_mass = physics::body_get_mass(body);
	self.body = pose::at_rest(spawn);
}

// The length of one fixed step: the rate comes from the tuning and nowhere else.
fn double Sim.step_seconds(&self) => 1.0 / self.tuning.step_hz;

// Advances the world by one fixed step under `command`. A pedal, the lever or the steer beyond its range is its limit.
// The stand-in has no handbrake: the vehicle's is the 4x4's. A target is set to the pose its path gives for the step
// about to be taken, so it ends the step there; each moving body's pose is then read from the world.
fn void Sim.step(&self, command::Command command)
{
	float dt = (float)self.step_seconds();
	foreach (&t : self.course.targets)
	{
		pose::Transform next = target::pose_at(&t.path, self.tick + 1, self.tuning.step_hz);
		physics::body_set_target_transform(t.solid.body, solid::to_box3d(next), dt, true);
	}
	self.push_stand_in(command.clamped(), dt);
	world::step(self.world, &self.settings);
	foreach (&t : self.course.targets) t.pose.advance(t.solid.transform());
	foreach (&p : self.course.props) p.pose.advance(p.solid.transform());
	self.body.advance(self.stand_in_solid.transform());
	self.tick++;
}

// Puts every prop back at its authored pose, at rest and awake, whatever it was doing, asleep included, and records that
// pose as the one the last step ended at, so the next step is drawn from the authored pose at any alpha. The rest of the
// world carries on from where it is. It is not a command: the input's reset calls it (D-YSJDWFH3TAOY6YOA).
fn void Sim.reset_props(&self)
{
	foreach (&p : self.course.props)
	{
		physics::BodyId body = p.solid.body;
		physics::Transform authored = solid::to_box3d(p.authored);
		// Awake first, so the pose and the stillness are set on a body that is simulated and not on a sleeper's.
		physics::body_set_awake(body, true);
		physics::body_set_transform(body, authored.p, authored.q);
		physics::body_set_linear_velocity(body, { 0.0f, 0.0f, 0.0f });
		physics::body_set_angular_velocity(body, { 0.0f, 0.0f, 0.0f });
		p.pose = pose::at_rest(p.authored);
	}
}

// The command as forces through the stand-in's centre, of the mass it weighs: a push along its heading or across it
// and, on the ground, a deceleration of the brake and the drag along its ground velocity that stops it and never
// reverses it within a step.
fn void Sim.push_stand_in(&self, command::Command held, float dt)
{
	tuning::StandIn* stand_in = &self.tuning.stand_in;
	frame::Vec3 push = (self.forward * held.throttle + self.right * held.steer) * stand_in.push;
	frame::Vec3 velocity = solid::vec_from_box3d(physics::body_get_linear_velocity(self.stand_in_solid.body));
	frame::Vec3 along = { velocity.x, 0.0f, velocity.z };
	float speed = math::sqrt(along.x * along.x + along.z * along.z);
	if (speed > 0.0f && self.on_ground())
	{
		float slowing = math::min(speed / dt, stand_in.rolling_drag * speed + stand_in.brake * held.brake);
		push -= along * (slowing / speed);
	}
	physics::body_apply_force_to_center(self.stand_in_solid.body, solid::vec_to_box3d(push * self.stand_in_mass), true);
}

// Whether the stand-in rests on something: one of its contacts, as Box3D has it after the last step, presses up (its
// normal within SUPPORT_MIN_UP of up) with an impulse over zero, so a speculative point that has yet to touch is no
// support. The reading is the last step's: it lags a landing or a take-off by a step. Where it touches is the world's to say, whatever the footprint, a lip
// or a slope's uphill edge, and a wall beside it gives no support.
fn bool Sim.on_ground(&self)
{
	BodyId body = self.stand_in_solid.body;
	ShapeId own = self.stand_in_solid.shape;
	CInt capacity = physics::body_get_contact_capacity(body);
	if (capacity <= 0) return false;
	@pool()
	{
		ContactData[] contacts = mem::talloc_array(ContactData, (usz)capacity);
		CInt count = physics::body_get_contact_data(body, contacts.ptr, capacity);
		for (CInt c = 0; c < count; c++)
		{
			ContactData* contact = &contacts[c];
			// The manifold's normal runs from shape A to shape B: up from the ground is with it when the stand-in is B.
			float sign = contact.shape_id_a.index1 == own.index1 ? -1.0f : 1.0f;
			for (CInt m = 0; m < contact.manifold_count; m++)
			{
				Manifold* manifold = &contact.manifolds[m];
				if (sign * manifold.normal.y < SUPPORT_MIN_UP) continue;
				for (int p = 0; p < manifold.point_count; p++)
				{
					// A point inside Box3D's speculative margin is in the manifold before it touches; it holds the body up
					// only when the solver pressed on it (its total normal impulse, which is over zero then).
					if (manifold.points[p].total_normal_impulse > 0.0f) return true;
				}
			}
		}
		return false;
	};
}

// The ground speed of the stand-in, in m/s: what the input side scales a held key's steering by.
fn float Sim.speed(&self)
{
	physics::Vec3 velocity = physics::body_get_linear_velocity(self.stand_in_solid.body);
	return math::sqrt(velocity.x * velocity.x + velocity.z * velocity.z);
}

// Simulated seconds so far: whole steps over the rate, so it never drifts.
fn double Sim.elapsed(&self) => (double)self.tick / self.tuning.step_hz;
