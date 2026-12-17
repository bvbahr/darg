// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The simulation: the proving ground built into a Box3D world, the 4x4 on it, stepped at a fixed rate by commands alone.
// It never reads a device, a window or the frame clock, and no file: time here is a count of steps, so the same commands
// over the same course always produce the same world, on a screen or in a test. The 4x4 is given whole, as an assembly, a
// typed vehicle and the vehicle tuning the caller read (`CarSource`), and the simulation derives the rig it is built from.
//
// One world per simulation, with no state outside it, so two simulations exist at once and a reload can build and
// check a new one whole before letting the running one go. The simulation owns the world and every mesh its shapes
// point at, and destroys the world first and frees the meshes after (mesh_store.c3); the course it was built from stays
// its loader's, and it holds no reference to it, nor to the car's documents.
//
// The bodies are made in a fixed order (D-YSJDWFH3TAOY6YOA): the course's elements, its targets, its props, then the car's
// chassis and its four wheels. Static bodies keep no pose. Every moving body keeps a `pose::Pose` beside its record, read
// from the body after each step and never computed, so what a renderer interpolates is what collided.
module darg::sim::sim;

import darg::physics;
import darg::sim::assembly;
import darg::sim::car;
import darg::sim::chassis;
import darg::sim::command;
import darg::sim::content;
import darg::sim::controls;
import darg::sim::course;
import darg::sim::course_world;
import darg::sim::frame;
import darg::sim::mesh_store;
import darg::sim::pose;
import darg::sim::rig;
import darg::sim::solid;
import darg::sim::target;
import darg::sim::tuning;
import darg::sim::vehicle;
import darg::sim::vehicle_tuning;
import darg::sim::wheel;
import darg::sim::world;
import std::math;

// How deep into the tyre a course shape may reach at the spawn: a tyre standing on the ground at its start touches it, and
// that is no overlap. A start's ground may be up to `START_GROUND_TOLERANCE` off the start's height and the tyre rests on it
// where the standing height puts it, so the tyre may be that far in, and 0.5 mm more (Box3D's overlap slop, below) is the band
// in which a shape may go either way, so that none the course allows is refused. Depth is how far inside the tyre's surface the shape's deepest point lies.
const float TYRE_DEPTH = course_world::START_GROUND_TOLERANCE + 0.0005f;

// How far the spawn check's tyre is drawn in on every face (a sphere's radius, a prism's flats and ends, each by the same
// distance d, `TYRE_DEPTH`): the points of a convex shape further than d from its surface are exactly the ones inside the
// shape so drawn in, in every direction at once (a rim's corner is drawn in by more than the faces are, and a point there is
// no deeper than the faces it is nearest). Box3D's query also flags what lies within its overlap slop s (0.1 of the 5 mm
// linear slop, B3_OVERLAP_SLOP, 0.5 mm) of the drawn-in tyre, which does not widen it into the parallel body (its edges are
// rounded) but gives the check a band:
//  - a shape reaching deeper than d is always refused (it meets the drawn-in tyre, and its bounds, which a mesh is culled by);
//  - a shape reaching less than d - s (2.0 mm, the ground's allowance) is always accepted;
//  - between 2.0 and 2.5 mm the query may go either way.
// Box3D has no query for the depth of a shape in one of its world's: a distance reads zero where shapes overlap, and the
// manifold calls take a hull and a triangle or a hull, not a shape of the world.
const float TYRE_DRAWN_IN = TYRE_DEPTH;

// What the 4x4 is built from, read by the caller from the sources and the content: the assembly of the vehicle the
// tuning names, its typed vehicle, and the vehicle tuning. All three are borrowed, and are not kept.
struct CarSource
{
	assembly::Assembly* assembly;
	vehicle::Vehicle* vehicle;
	vehicle_tuning::VehicleTuning* tuning;
}

struct Sim
{
	Tuning tuning;
	world::Settings settings;
	WorldId world;
	mesh_store::Store meshes;
	// The course's bodies, by its indices: elements, then targets, then props.
	course_world::Built course;
	car::Car car;
	// Where a reset puts the car: the start's position raised by the rig's standing height, turned by its heading.
	pose::Transform home;
	// The chassis's pose across the latest step, and each wheel's, in the rig's corner order.
	pose::Pose body;
	pose::Pose[rig::CORNERS] wheels;
	long tick;
}

// Builds the simulation of `course` under `tuning`, the 4x4 of `source` at the start the tuning names, going at the start's
// authored speed, into `sim`, which then owns a world, and false, with the reason in `refusal`, if the tuning, the course or
// the car is refused; `sim` is then empty and nothing is left behind. `sim` must be empty (zeroed, or destroyed): one that
// holds a live simulation is refused and left as it was. The course and the source are read, never kept. The observer, none
// in the game, is told of each mesh as it is made (mesh_store.c3).
fn bool create(Tuning* tuning, course::Course* course, CarSource* source, Sim* sim, content::Refusal* refusal, mesh_store::Observer observer = { })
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
	rig::Rig rig;
	if (!rig::derive(source.assembly, source.vehicle, source.tuning, tuning, &rig, refusal)) return false;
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
	sim.home = {
		.position = at.position + frame::UP * rig.standing_height,
		.rotation = target::heading_rotation((double)at.yaw),
	};
	if (!sim.spawn_is_clear(course, at, source.assembly, &rig, refusal))
	{
		sim.destroy();
		return false;
	}
	physics::Transform placed = solid::to_box3d(sim.home);
	car::Car? built = car::build(sim.world, &rig, source.assembly, sim.home.position, placed.q, 0.0f, solid::VEHICLE);
	if (catch built)
	{
		(void)refusal.refuse("car: %s: Box3D made no shape for a box of the chassis", course.place(at.origin));
		sim.destroy();
		return false;
	}
	sim.car = built;
	sim.car.place(sim.home.position, placed.q, at.speed);
	sim.set_poses();
	return true;
}

// Whether the car, where it is made (the start's position raised by the standing height, turned to the start's heading),
// overlaps no element, target or prop at its first pose: its chassis's boxes and its tyres, each as the car builds it (a
// sphere, or a prism of `tyre_sides` sides) drawn in on every face by `TYRE_DRAWN_IN`, so that no shape reaches deeper into a
// tyre than `TYRE_DEPTH`, and a tyre standing on the ground is not an overlap. The start's own envelope is checked when the
// course is built, and the envelope is not the car's volume. The refusal names the start's record and the body. It is made before the
// car, so the car's own shapes are never in the way.
fn bool Sim.spawn_is_clear(&self, course::Course* course, course::Start* start, assembly::Assembly* source, rig::Rig* rig, content::Refusal* refusal)
{
	ShapeProxy proxy = { .count = 8, .radius = 0.0f };
	physics::Vec3[8] corners;
	proxy.points = &corners;
	pose::Transform home = self.home;
	physics::Vec3 centre = solid::vec_to_box3d(home.position);
	QueryFilter sees = solid::seeing(solid::ELEMENT | solid::TARGET | solid::PROP);
	@pool()
	{
		foreach (box : chassis::boxes(source))
		{
			foreach (i, &corner : corners)
			{
				frame::Vec3 local = {
					(float)((i & 1) != 0 ? box.max.x : box.min.x),
					(float)((i & 2) != 0 ? box.max.y : box.min.y),
					(float)((i & 4) != 0 ? box.max.z : box.min.z),
				};
				*corner = solid::vec_to_box3d(home.rotation.rotate_vec3(local));
			}
			ShapeId hit = self.first_hit(centre, &proxy, sees);
			if (hit.index1 != 0) return self.overlaps(course, start, "the chassis", hit, refusal);
		}
		foreach (c, &corner : rig.corners)
		{
			wheel::Def* def = &corner.wheel;
			// The tyre as the car builds it, drawn in by `TYRE_DRAWN_IN`: a sphere is a point with a radius, a prism its own
			// corners with each face moved in by it.
			physics::Vec3 hub = solid::vec_to_box3d(home.rotation.rotate_vec3(def.site));
			physics::Vec3[wheel::MAX_PRISM_POINTS] prism;
			ShapeProxy tyre = { .points = &hub, .count = 1, .radius = def.tyre.radius - TYRE_DRAWN_IN };
			if (def.tyre.sides != 0)
			{
				tyre.count = wheel::prism_points(&def.tyre, TYRE_DRAWN_IN, &prism);
				tyre.points = &prism;
				tyre.radius = 0.0f;
				foreach (&point : prism[:tyre.count])
				{
					// The body's frame is the car's, turned to the heading, and the hub is where its site is.
					frame::Vec3 local = def.site + (frame::Vec3) { point.x, point.y, point.z };
					*point = solid::vec_to_box3d(home.rotation.rotate_vec3(local));
				}
			}
			ShapeId hit = self.first_hit(centre, &tyre, sees);
			if (hit.index1 != 0) return self.overlaps(course, start, string::tformat("the %s wheel", rig::CORNER_NAMES[c]), hit, refusal);
		}
		return true;
	};
}

// The first shape `proxy`, about `centre`, overlaps among those `sees` names, or no shape (index 0).
fn ShapeId Sim.first_hit(&self, physics::Vec3 centre, ShapeProxy* proxy, QueryFilter sees)
{
	course_world::Overlapped overlapped;
	physics::world_overlap_shape(self.world, centre, proxy, sees, &course_world::first_shape, &overlapped);
	return overlapped.found ? overlapped.shape : (ShapeId) { };
}

fn bool Sim.overlaps(&self, course::Course* course, course::Start* start, String what, ShapeId hit, content::Refusal* refusal)
{
	ZString name = physics::body_get_name(physics::shape_get_body(hit));
	(void)refusal.refuse("course: %s: %s of the 4x4, where it spawns, overlaps \"%s\"", course.place(start.origin), what, name);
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

// The length of one fixed step: the rate comes from the tuning and nowhere else.
fn double Sim.step_seconds(&self) => 1.0 / self.tuning.step_hz;

// Advances the world by one fixed step under `command`. A pedal, the lever or the steer beyond its range is its limit. A
// reset in the command puts the course back as it started and the car at its start at rest (recover), before the step is taken.
// The car takes the command as controls, a brake from rest driving backwards (controls.c3). A target is set to the pose its
// path gives for the step about to be taken, so it ends the step there; each moving body's pose is then read from the world.
fn void Sim.step(&self, command::Command command)
{
	command::Command held = command.clamped();
	if (held.reset)
	{
		// The step that puts the car back is taken with nothing asked of it, so a pedal held through the press does not kick it
		// away from the start; the next step takes the command as it comes.
		self.recover();
		held = command::IDLE;
	}
	float dt = (float)self.step_seconds();
	foreach (&t : self.course.targets)
	{
		pose::Transform next = target::pose_at(&t.path, self.tick + 1, self.tuning.step_hz);
		physics::body_set_target_transform(t.solid.body, solid::to_box3d(next), dt, true);
	}
	self.car.apply(controls::from_command(held, self.car.speed(), self.tuning.vehicle.reverse_below));
	world::step(self.world, &self.settings);
	foreach (&t : self.course.targets) t.pose.advance(t.solid.transform());
	foreach (&p : self.course.props) p.pose.advance(p.solid.transform());
	self.body.advance(chassis_transform(&self.car));
	foreach (i, &tyre : self.car.wheels) self.wheels[i].advance(wheel_transform(tyre));
	self.tick++;
}

// Puts the course back as it was when the simulation was made, and the car at its start in it, at rest: every target at the
// first pose of its path and the clock at zero, every prop at its authored pose, each body's previous pose where it now is so
// that nothing is drawn sliding from the old place. The spawn was checked clear of the course as it was made (spawn_is_clear),
// so putting back the whole of it is what makes the car's return clear too: a target that kept its timeline could be across
// the start when the car came back. It is not a command's to call: the command's reset does (D-YSJDWFH3TAOY6YOA).
fn void Sim.recover(&self)
{
	self.tick = 0;
	self.reset_targets();
	self.reset_props();
	physics::Transform placed = solid::to_box3d(self.home);
	self.car.place(self.home.position, placed.q);
	self.set_poses();
}

// Every target at the first pose of its path, still, as it is made, and its previous pose there too.
fn void Sim.reset_targets(&self)
{
	foreach (&t : self.course.targets)
	{
		pose::Transform first = target::pose_at(&t.path, 0, self.tuning.step_hz);
		physics::Transform placed = solid::to_box3d(first);
		physics::body_set_transform(t.solid.body, placed.p, placed.q);
		physics::body_set_linear_velocity(t.solid.body, { 0.0f, 0.0f, 0.0f });
		physics::body_set_angular_velocity(t.solid.body, { 0.0f, 0.0f, 0.0f });
		t.pose = pose::at_rest(first);
	}
}

// Every body of the car at rest in the pose it has now: the pose a step has yet to move from.
fn void Sim.set_poses(&self)
{
	self.body = pose::at_rest(chassis_transform(&self.car));
	foreach (i, &tyre : self.car.wheels) self.wheels[i] = pose::at_rest(wheel_transform(tyre));
}

fn pose::Transform chassis_transform(car::Car* car) => solid::from_box3d(physics::body_get_transform(car.chassis));

fn pose::Transform wheel_transform(wheel::Wheel* tyre) => solid::from_box3d(physics::body_get_transform(tyre.body));

// Puts every prop back at its authored pose, at rest and awake, whatever it was doing, asleep included, and records that
// pose as the one the last step ended at, so the next step is drawn from the authored pose at any alpha. The rest of the
// world carries on from where it is.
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

// The ground speed of the chassis, in m/s: what the input side scales a held key's steering by.
fn float Sim.speed(&self)
{
	physics::Vec3 velocity = physics::body_get_linear_velocity(self.car.chassis);
	return math::sqrt(velocity.x * velocity.x + velocity.z * velocity.z);
}

// Simulated seconds so far: whole steps over the rate, so it never drifts.
fn double Sim.elapsed(&self) => (double)self.tick / self.tuning.step_hz;
