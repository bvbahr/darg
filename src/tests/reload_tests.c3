// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The reload (src/app/reload.c3, D-D27DHMNKZT2EEBU4): the drive built again from the files beside the running one and
// swapped in whole, or not at all. The drive is the game's own, the shipped tuning with an override file laid over it, the
// pinned 4x4 and the picture of a course (src/app/picture.c3) on a GPU that only counts (fake_gpu.c3). A good reload shows
// in the new simulation and the new drawing; a refusal at each stage, the tuning's, the car's, the simulation's, the
// drawing's and the upload's, leaves every pose and velocity of the old simulation and every mesh of its picture as they
// were, and has asked the stages after it for nothing.
module darg::tests::reload_tests;

import darg::app::picture;
import darg::app::reload;
import darg::physics;
import darg::sim::command;
import darg::sim::content;
import darg::sim::course;
import darg::sim::frame;
import darg::sim::pose;
import darg::sim::rig;
import darg::tests::fake_gpu;
import darg::tests::fixtures;
import darg::tests::pinned_car;
import darg::view::course_drawing;
import std::io::file;
import std::io::path;
import std::math;

// The shipped content: the tuning the override is laid over, and the vehicle tuning.
const String CONTENT = "content";

// The fixture course with two more starts, `second` turned 30 degrees and launched at 6 m/s, and `blocked` with a crate
// standing where the 4x4's cabin would be.
fn fixtures::CourseTexts course_texts()
{
	String starts = "\"starts\": [\n    { \"id\": \"second\", \"note\": \"turned and launched\", \"position\": [-5.0, 0.0, -10.0], \"yaw_deg\": 30.0, \"speed\": 6.0 },\n"
		"    { \"id\": \"blocked\", \"note\": \"a crate in the cabin\", \"position\": [-5.0, 0.0, 5.0], \"yaw_deg\": 0.0, \"speed\": 0.0 },\n";
	String crate = "\"props\": [\n    { \"id\": \"inside\", \"material\": \"dirt\", \"mass\": 20.0, \"shape\": { \"kind\": \"box\", \"half_extents\": [0.3, 0.3, 0.3] }, \"position\": [-5.0, 0.8, 5.0] },";
	return fixtures::fixture_course_texts().mutated("ground.json", "\"starts\": [", starts).mutated("ground.json", "\"props\": [", crate);
}

// The override of a drive that starts at `start`, the course's first.
const String FIRST = "{ \"vehicle\": { \"start\": \"start\" } }";

// What a drive is run in: the course, the GPU, and the drive built from FIRST.
struct Run
{
	course::Course course;
	fake_gpu::Gpu gpu;
	picture::Uploader uploader;
	reload::Drive drive;
}

// `text` as the override file `name` of this process, whose path is returned.
fn String written(String name, String text)
{
	path::Path? directory = path::temp_directory(tmem);
	assert(!@catch(directory), "no temporary directory");
	String file = string::tformat("%s/darg-reload-tests-%s.json", (String)directory!!, name);
	assert(!@catch(file::save(file, text)), "cannot write %s", file);
	return file;
}

fn void erase(String file) => (void)file::delete(file);

// Opens `run`: its course read and its drive built, on the start FIRST names, and its car driven for a second so that every
// body is moving.
fn void Run.open(&self)
{
	fixtures::read_course(course_texts(), &self.course);
	self.uploader = self.gpu.uploader();
	String first = written("first", FIRST);
	defer erase(first);
	content::Refusal refusal;
	assert(reload::build(&self.drive, CONTENT, first, &self.course, &self.uploader, &refusal), "the first drive: %s", refusal.message());
	for (int i = 0; i < self.drive.tuning.step_hz; i++) self.drive.sim.step({ .throttle = 1.0f, .steer = 0.3f });
}

fn void Run.close(&self)
{
	self.drive.picture.free(&self.uploader);
	self.drive.sim.destroy();
	self.drive.car.free(mem);
	self.course.free();
	assert(self.gpu.live == 0, "%d meshes are still on the GPU", self.gpu.live);
}

// Everything of the running drive a refused reload must leave as it is: the simulation's poses and velocities, and the
// picture's meshes and what the GPU holds of them.
struct Snapshot
{
	float[256] numbers;
	usz count;
	long tick;
	bool world_alive;
	usz* meshes;
	usz mesh_count;
	usz parts;
	usz live;
	usz released;
	float hertz;
	usz car_models;
}

fn void Snapshot.note(&self, float number) => self.numbers[self.count++] = number;

fn void Snapshot.note_transform(&self, pose::Transform at)
{
	self.note(at.position.x);
	self.note(at.position.y);
	self.note(at.position.z);
	foreach (part : at.rotation.v) self.note(part);
}

fn void Snapshot.note_pose(&self, pose::Pose* held)
{
	self.note_transform(held.previous);
	self.note_transform(held.current);
}

fn void Snapshot.note_body(&self, BodyId body)
{
	physics::Vec3 v = physics::body_get_linear_velocity(body);
	physics::Vec3 w = physics::body_get_angular_velocity(body);
	self.note(v.x);
	self.note(v.y);
	self.note(v.z);
	self.note(w.x);
	self.note(w.y);
	self.note(w.z);
}

fn Snapshot Run.snapshot(&self)
{
	reload::Drive* drive = &self.drive;
	Snapshot taken = {
		.tick = drive.sim.tick,
		.world_alive = physics::world_is_valid(drive.sim.world),
		.meshes = drive.picture.uploaded.ptr,
		.mesh_count = drive.picture.uploaded.len,
		.parts = (usz)drive.picture.drawing.parts.len(),
		.live = self.gpu.live,
		.released = self.gpu.released,
		.hertz = drive.sim.tuning.vehicle.steering.hertz,
		.car_models = drive.car.driven.loaded.meshes.len,
	};
	taken.note_pose(&drive.sim.body);
	taken.note_body(drive.sim.car.chassis);
	foreach (i, &wheel : drive.sim.wheels)
	{
		taken.note_pose(wheel);
		taken.note_body(drive.sim.car.wheels[i].body);
	}
	foreach (&target : drive.sim.course.targets) taken.note_pose(&target.pose);
	foreach (&prop : drive.sim.course.props) taken.note_pose(&prop.pose);
	return taken;
}

fn void assert_same(String what, Snapshot* before, Snapshot* after)
{
	assert(after.world_alive, "%s: the running simulation's world was destroyed", what);
	assert(before.tick == after.tick && before.count == after.count, "%s: the simulation's step count changed", what);
	for (usz i = 0; i < before.count; i++)
	{
		assert(bitcast(before.numbers[i], uint) == bitcast(after.numbers[i], uint), "%s: pose or velocity %d changed, from %g to %g", what, i, before.numbers[i], after.numbers[i]);
	}
	assert(before.meshes == after.meshes && before.mesh_count == after.mesh_count && before.parts == after.parts, "%s: the picture was replaced", what);
	assert(before.live == after.live
		&& before.released == after.released, "%s: the GPU's meshes changed, %d held and %d released from %d and %d", what, after.live, after.released, before.live, before.released);
	assert(before.hertz == after.hertz && before.car_models == after.car_models, "%s: the drive's tuning or car changed", what);
}

// Reloads `run` with the override `text` and refuses a result that is not a refusal, naming `mentions`; the running drive is
// left as it was, and it still steps.
fn void refuses(Run* run, String name, String text, String mentions)
{
	String file = written(name, text);
	defer erase(file);
	Snapshot before = run.snapshot();
	usz asked = run.gpu.attempts;
	content::Refusal refusal;
	assert(!reload::reload(&run.drive, CONTENT, file, &run.course, &run.uploader, &refusal), "%s: the reload was taken", name);
	assert(refusal.message().contains(mentions), "%s: refused with '%s', which does not mention '%s'", name, refusal.message(), mentions);
	Snapshot after = run.snapshot();
	assert_same(name, &before, &after);
	assert(run.gpu.attempts == asked, "%s: a refused tuning or simulation had a picture built", name);
	run.drive.sim.step({ .throttle = 1.0f });
	assert(run.drive.sim.tick == before.tick + 1, "%s: the running simulation does not step", name);
}

// A good reload with a changed steering rate and a changed start, read back from the new simulation: its tuning, its car
// turned and launched at the new start's heading and speed, its clock at zero, and a picture of the course that is the
// course's own.
fn void a_good_reload_restarts_the_drive_on_the_new_tuning() @test
{
	Run run;
	run.open();
	defer run.close();
	WorldId old_world = run.drive.sim.world;
	usz old_meshes = run.drive.picture.uploaded.len;
	float old_hertz = run.drive.sim.tuning.vehicle.steering.hertz;
	String file = written("second", "{ \"vehicle\": { \"start\": \"second\", \"steering\": { \"hertz\": 4.0 } } }");
	defer erase(file);
	content::Refusal refusal;
	assert(reload::reload(&run.drive, CONTENT, file, &run.course, &run.uploader, &refusal), "the reload: %s", refusal.message());

	reload::Drive* drive = &run.drive;
	assert(old_hertz != 4.0f && drive.sim.tuning.vehicle.steering.hertz == 4.0f && drive.tuning.vehicle.steering.hertz == 4.0f, "the steering rate is %g", drive.sim.tuning.vehicle.steering.hertz);
	assert(drive.sim.tuning.vehicle.start.str() == "second" && drive.tuning.vehicle.start.str() == "second", "the start is %s", drive.sim.tuning.vehicle.start.str());
	assert(!physics::world_is_valid(old_world) && physics::world_is_valid(drive.sim.world), "the old world was not replaced by the new one");
	assert(drive.sim.tick == 0, "the new drive's clock is at %d", drive.sim.tick);
	// At `second`: turned 30 degrees and launched at 6 m/s along that heading.
	frame::Vec3 start = run.course.starts[(sz)run.course.start_named("second")!!].position;
	frame::Vec3 home = start + frame::UP * drive.sim.car.rig.standing_height;
	frame::Vec3 offset = drive.sim.body.current.position - home;
	assert(math::sqrt(offset.dot(offset)) < 0.0001f, "the chassis is placed %g, %g, %g from the new start", offset.x, offset.y, offset.z);
	frame::Vec3 ahead = drive.sim.body.current.rotation.rotate_vec3(frame::FORWARD);
	frame::Vec3 turned = { 0.5f, 0.0f, 0.8660254f };
	frame::Vec3 off = ahead - turned;
	assert(math::sqrt(off.dot(off)) < 0.0001f, "the car faces %g, %g, %g, not 30 degrees to the left", ahead.x, ahead.y, ahead.z);
	assert(math::abs(drive.sim.speed() - 6.0f) < 0.001f, "the car restarts at %g m/s, not the start's 6", drive.sim.speed());
	// The picture is the new course's: the old uploads are given back and the GPU holds this picture's alone.
	assert(run.gpu.live == drive.picture.uploaded.len, "the GPU holds %d meshes of the picture's %d", run.gpu.live, drive.picture.uploaded.len);
	assert(run.gpu.released == old_meshes, "%d of the old picture's %d meshes were released", run.gpu.released, old_meshes);
	assert(drive.picture.part_meshes.len
		== (usz)drive.picture.drawing.parts.len(), "the picture names a mesh for %d of its %d parts", drive.picture.part_meshes.len, drive.picture.drawing.parts.len());
	course_drawing::Drawing expected;
	assert(course_drawing::build(&run.course, &expected, &refusal), "%s", refusal.message());
	defer expected.free();
	assert(drive.picture.drawing.parts.len() == expected.parts.len(), "the new drawing has %d parts, the course's has %d", drive.picture.drawing.parts.len(), expected.parts.len());
	usz targets, props;
	foreach (i, &part : drive.picture.drawing.parts)
	{
		course_drawing::Part* want = &expected.parts[i];
		assert(part.follows == want.follows && part.index == want.index && part.triangles.count() == want.triangles.count(), "part %d is not the course's part", i);
		targets += part.follows == course_drawing::Follows.TARGET ? 1 : 0;
		props += part.follows == course_drawing::Follows.PROP ? 1 : 0;
	}
	assert(targets == (usz)drive.sim.course.targets.len()
		&& props
			== (usz)drive.sim.course.props.len(), "the drawing has %d target and %d prop parts for the simulation's %d and %d", targets, props, drive.sim.course.targets.len(), drive.sim.course.props.len());
	// Every model of the car has its meshes, and the picture holds the course's parts and those alone.
	usz primitives;
	foreach (&model : pinned_car::models()) primitives += model.primitives.len;
	assert(drive.picture.uploaded.len
		== (usz)drive.picture.drawing.parts.len() + primitives, "the picture uploaded %d meshes, not the parts and the car's %d primitives", drive.picture.uploaded.len, primitives);
	// And it drives.
	for (int i = 0; i < 20; i++) drive.sim.step({ .throttle = 1.0f });
	assert(drive.sim.tick == 20, "the new simulation does not step");
}

// A start the course has no record of is refused where the simulation looks it up, naming the tuning's key.
fn void a_start_the_course_lacks_is_refused_and_the_drive_kept() @test
{
	Run run;
	run.open();
	defer run.close();
	refuses(&run, "nowhere", "{ \"vehicle\": { \"start\": \"nowhere\" } }", "tuning: vehicle.start \"nowhere\" is not a start of the course");
}

fn void an_unknown_key_is_refused_and_the_drive_kept() @test
{
	Run run;
	run.open();
	defer run.close();
	refuses(&run, "unknown", "{ \"vehicle\": { \"start\": \"second\", \"steering\": { \"hertzes\": 4.0 } } }", "tuning override: vehicle.steering.hertzes is not a key of the base");
}

fn void a_key_given_twice_is_refused_and_the_drive_kept() @test
{
	Run run;
	run.open();
	defer run.close();
	refuses(&run, "twice", "{ \"vehicle\": { \"start\": \"second\", \"start\": \"start\" } }", "tuning override: vehicle.start is given 2 times");
}

fn void a_bad_value_is_refused_and_the_drive_kept() @test
{
	Run run;
	run.open();
	defer run.close();
	refuses(&run, "bad", "{ \"vehicle\": { \"steering\": { \"hertz\": -4.0 } } }", "tuning: vehicle.steering.hertz must be greater than 0, got -4");
}

fn void an_override_that_cannot_be_read_is_refused_and_the_drive_kept() @test
{
	Run run;
	run.open();
	defer run.close();
	Snapshot before = run.snapshot();
	content::Refusal refusal;
	assert(!reload::reload(&run.drive, CONTENT, "content/no-such-override.json", &run.course, &run.uploader, &refusal));
	assert(refusal.message().contains("tuning override: cannot read content/no-such-override.json"), "refused with '%s'", refusal.message());
	Snapshot after = run.snapshot();
	assert_same("an unreadable override", &before, &after);
}

fn void a_vehicle_the_sources_lack_is_refused_and_the_drive_kept() @test
{
	Run run;
	run.open();
	defer run.close();
	refuses(&run, "blueprint", "{ \"vehicle\": { \"blueprint\": \"no_such_vehicle\" } }", "no_such_vehicle");
}

// The 4x4 stands where the start puts it, and a crate there is in its cabin: the simulation refuses it, naming the crate.
fn void a_start_the_4x4_does_not_fit_is_refused_and_the_drive_kept() @test
{
	Run run;
	run.open();
	defer run.close();
	refuses(&run, "blocked", "{ \"vehicle\": { \"start\": \"blocked\" } }", "the chassis of the 4x4, where it spawns, overlaps \"inside\"");
}

// A marker is drawn and never simulated, so a marker whose points make no hull is a course the world builds and the drawing
// cannot (the course's own checks keep such a shape from being read, so it is flattened after it is).
fn void a_drawing_that_cannot_be_built_is_refused_and_the_drive_kept() @test
{
	Run run;
	run.open();
	defer run.close();
	foreach (&point : run.course.points_of(run.course.markers[0].shape)) point.y = 0.0f;
	refuses(&run, "flat", "{ \"vehicle\": { \"start\": \"second\" } }", "the shape's points make no hull to draw");
}

// The GPU refuses one mesh of the course's parts, or one of the car's: what the reload had uploaded before it is given back,
// the old picture stays on the GPU, and the drive is as it was.
fn void an_upload_that_fails_gives_back_the_picture_and_the_drive_is_kept() @test
{
	usz[3] failing = { 1, 3, 0 };
	foreach (i, which : failing)
	{
		Run run;
		run.open();
		defer run.close();
		// The first three uploads are the course's parts; the last case refuses the first mesh of the car.
		usz at = which == 0 ? (usz)run.drive.picture.drawing.parts.len() + 1 : which;
		String file = written("upload", "{ \"vehicle\": { \"start\": \"second\" } }");
		defer erase(file);
		Snapshot before = run.snapshot();
		run.gpu.refuse_the_next(at);
		content::Refusal refusal;
		assert(!reload::reload(&run.drive, CONTENT, file, &run.course, &run.uploader, &refusal), "case %d: the reload was taken", i);
		String wanted = which == 0 ? "the GPU refused a mesh of the 4x4" : "the GPU refused a mesh of the course";
		assert(refusal.message().contains(wanted), "case %d: refused with '%s'", i, refusal.message());
		Snapshot after = run.snapshot();
		assert(after.live == before.live && after.mesh_count == before.mesh_count && after.meshes == before.meshes, "case %d: the GPU holds %d meshes, not %d", i, after.live, before.live);
		// What the failed build had uploaded is the uploads before the refused one, and every one was released.
		assert(run.gpu.released == before.released + (at - 1), "case %d: %d meshes were released for %d uploaded", i, run.gpu.released - before.released, at - 1);
		after.released = before.released;
		assert_same("an upload refused", &before, &after);
	}
}

// Reloading twice in a row, and a refusal between two good ones, leaves one picture on the GPU each time.
fn void reloads_in_a_row_leave_one_picture_on_the_gpu() @test
{
	Run run;
	run.open();
	defer run.close();
	usz each = run.drive.picture.uploaded.len;
	foreach (i, text : (String[]) { "{ \"vehicle\": { \"start\": \"second\" } }", "{ \"vehicle\": { \"start\": \"nowhere\" } }", "{ \"vehicle\": { \"start\": \"start\" } }" })
	{
		String file = written("row", text);
		defer erase(file);
		content::Refusal refusal;
		bool taken = reload::reload(&run.drive, CONTENT, file, &run.course, &run.uploader, &refusal);
		assert(taken == (i != 1), "reload %d: %s", i, refusal.message());
		assert(run.gpu.live == each, "reload %d: the GPU holds %d meshes, not %d", i, run.gpu.live, each);
	}
}
