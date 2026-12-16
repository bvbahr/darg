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
// The bodies are made in a fixed order (D-YSJDWFH3TAOY6YOA): the course's elements, its targets, then what the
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

// The stand-in is on the ground when a ray from its centre reaches a surface this far below its underside: a few of
// Box3D's 5 mm slops, which it rests within.
const float GROUND_REACH = 0.05f;
const String STAND_IN_NAME = "stand_in";

struct Sim
{
	Tuning tuning;
	world::Settings settings;
	WorldId world;
	mesh_store::Store meshes;
	// The course's bodies, by its indices: elements, then targets.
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
	sim.add_stand_in(course.starts.get_ref((sz)start));
	return true;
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
	self.body.advance(self.stand_in_solid.transform());
	self.tick++;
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

// Whether a surface of the course is just under the stand-in's underside, anywhere under its footprint: on a slope the
// box rests on its uphill edge, with the ground under its centre farther down than the reach. A ray down from each
// corner of the footprint and one from the centre are cast.
fn bool Sim.on_ground(&self)
{
	float half = self.tuning.stand_in.half_extent;
	physics::Vec3 centre = physics::body_get_position(self.stand_in_solid.body);
	physics::Vec3 ahead = solid::vec_to_box3d(self.forward * half);
	physics::Vec3 aside = solid::vec_to_box3d(self.right * half);
	physics::Vec3 down = { 0.0f, -(half + GROUND_REACH), 0.0f };
	float[5] along = { 0.0f, 1.0f, 1.0f, -1.0f, -1.0f };
	float[5] across = { 0.0f, 1.0f, -1.0f, 1.0f, -1.0f };
	for (usz i = 0; i < 5; i++)
	{
		physics::Vec3 from = {
			centre.x + along[i] * ahead.x + across[i] * aside.x,
			centre.y,
			centre.z + along[i] * ahead.z + across[i] * aside.z,
		};
		if (physics::world_cast_ray_closest(self.world, from, down, solid::seeing(solid::ELEMENT)).hit) return true;
	}
	return false;
}

// The ground speed of the stand-in, in m/s: what the input side scales a held key's steering by.
fn float Sim.speed(&self)
{
	physics::Vec3 velocity = physics::body_get_linear_velocity(self.stand_in_solid.body);
	return math::sqrt(velocity.x * velocity.x + velocity.z * velocity.z);
}

// Simulated seconds so far: whole steps over the rate, so it never drifts.
fn double Sim.elapsed(&self) => (double)self.tick / self.tuning.step_hz;
