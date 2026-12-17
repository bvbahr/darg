// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The reload (src/app/reload.c3, D-D27DHMNKZT2EEBU4): every document of the drive read again and the drive built beside the
// running one, swapped in whole or not at all. The drive is the game's own, read from a content directory of the test's own
// (content_dir.c3: the shipped tuning, look and vehicle tuning, a fixture course, an override file), with the pinned 4x4 and
// the picture of the course (src/app/picture.c3) on a GPU that only counts (fake_gpu.c3). A good reload shows in the new
// simulation and the new drawing, whether it changed the tuning, the start or the course; a refusal at each stage, the
// tuning's, the look's, the course's, the car's, the simulation's, the drawing's and the upload's, leaves every pose and
// velocity of every body of the old simulation and every mesh of its picture as they were, and has asked the stages after it
// for nothing.
module darg::tests::reload_tests;

import darg::app::picture;
import darg::app::reload;
import darg::physics;
import darg::sim::command;
import darg::sim::content;
import darg::sim::frame;
import darg::sim::pose;
import darg::view::identity;
import darg::view::overlay;
import darg::tests::content_dir;
import darg::tests::fake_gpu;
import darg::tests::fixtures;
import darg::tests::pinned_car;
import darg::view::course_drawing;
import std::math;

// The fixture course with two more starts, `second` turned 30 degrees and launched at 6 m/s, and `blocked` with a crate
// standing where the 4x4's cabin would be.
fn fixtures::CourseTexts course_texts()
{
	String starts = "\"starts\": [\n    { \"id\": \"second\", \"note\": \"turned and launched\", \"position\": [-5.0, 0.0, -10.0], \"yaw_deg\": 30.0, \"speed\": 6.0 },\n"
		"    { \"id\": \"blocked\", \"note\": \"a crate in the cabin\", \"position\": [-5.0, 0.0, 5.0], \"yaw_deg\": 0.0, \"speed\": 0.0 },\n";
	String crate = "\"props\": [\n    { \"id\": \"inside\", \"material\": \"dirt\", \"mass\": 20.0, \"shape\": { \"kind\": \"box\", \"half_extents\": [0.3, 0.3, 0.3] }, \"position\": [-5.0, 0.8, 5.0] },";
	return fixtures::fixture_course_texts().mutated("ground.json", "\"starts\": [", starts).mutated("ground.json", "\"props\": [", crate);
}

// What the game was built from, as the build task would give it: carried through every reload, whatever it does to the rest.
identity::Build built = { .commit = "89abcdef0123456789abcdef0123456789abcdef", .tree = identity::Tree.DIRTY, .content_tree = "76543210fedcba9876543210fedcba9876543210" };

// The override of a drive that starts at `start`, the course's first.
const String FIRST = "{ \"vehicle\": { \"start\": \"start\" } }";

// What a drive is run in: its content directory, the GPU, and the drive built from FIRST.
struct Run
{
	content_dir::Dir dir;
	fake_gpu::Gpu gpu;
	picture::Uploader uploader;
	reload::Drive drive;
}

// Opens `run` for the test `tag`: its drive built on the start FIRST names, and its car driven for a second so that every body
// is moving.
fn void Run.open(&self, String tag)
{
	self.dir = content_dir::open(tag, course_texts());
	self.uploader = self.gpu.uploader();
	String first = self.dir.write("first.json", FIRST);
	content::Refusal refusal;
	assert(reload::build(&self.drive, self.dir.root, first, &self.uploader, &refusal), "the first drive: %s", refusal.message());
	for (int i = 0; i < self.drive.tuning.step_hz; i++) self.drive.sim.step({ .throttle = 1.0f, .steer = 0.3f });
}

fn void Run.close(&self)
{
	self.drive.free(&self.uploader);
	assert(self.gpu.live == 0, "%d meshes are still on the GPU", self.gpu.live);
	self.dir.close();
}

// A hash of what a part of a drawing holds: every vertex and index, its bounds, colour, grid, and what it follows.
fn ulong part_sum(course_drawing::Part* part)
{
	ulong h = 0xcbf29ce484222325;
	foreach (v : part.triangles.vertices) h = (h ^ (ulong)bitcast(v, uint)) * 0x100000001b3;
	foreach (i : part.triangles.indices) h = (h ^ (ulong)i) * 0x100000001b3;
	foreach (v : part.triangles.bounds.min) h = (h ^ (ulong)bitcast(v, uint)) * 0x100000001b3;
	foreach (v : part.triangles.bounds.max) h = (h ^ (ulong)bitcast(v, uint)) * 0x100000001b3;
	foreach (v : part.colour) h = (h ^ (ulong)bitcast(v, uint)) * 0x100000001b3;
	h = (h ^ (ulong)part.gridded) * 0x100000001b3;
	h = (h ^ (ulong)part.follows) * 0x100000001b3;
	h = (h ^ (ulong)part.index) * 0x100000001b3;
	return h;
}

// Everything of the running drive a refused reload must leave as it is: the pose and velocity of every body of the
// simulation (the chassis, the wheels, every target and every prop), its clock, the picture's mesh ids and what each of its
// parts draws, and what the GPU holds.
struct Snapshot
{
	float[] numbers;
	usz count;
	long tick;
	bool world_alive;
	usz[] meshes;
	// The ids that pick the car's meshes among them (`car_drawing::draws`).
	usz[] first_primitive;
	ulong[] sums;
	usz live;
	usz released;
	float hertz;
	usz car_models;
	usz starts;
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
	sz bodies = 5 + drive.sim.course.targets.len() + drive.sim.course.props.len();
	Snapshot taken = {
		.numbers = mem::talloc_array(float, bodies * 20),
		.tick = drive.sim.tick,
		.world_alive = physics::world_is_valid(drive.sim.world),
		.meshes = mem::talloc_array(usz, drive.picture.uploaded.len),
		.first_primitive = mem::talloc_array(usz, drive.picture.first_primitive.len),
		.sums = mem::talloc_array(ulong, drive.picture.drawing.parts.len()),
		.live = self.gpu.live,
		.released = self.gpu.released,
		.hertz = drive.sim.tuning.vehicle.steering.hertz,
		.car_models = drive.car.driven.loaded.meshes.len,
		.starts = (usz)drive.course.starts.len(),
	};
	taken.meshes[..] = drive.picture.uploaded[..];
	taken.first_primitive[..] = drive.picture.first_primitive[..];
	foreach (i, &part : drive.picture.drawing.parts) taken.sums[i] = part_sum(part);
	taken.note_pose(&drive.sim.body);
	taken.note_body(drive.sim.car.chassis);
	foreach (i, &wheel : drive.sim.wheels)
	{
		taken.note_pose(wheel);
		taken.note_body(drive.sim.car.wheels[i].body);
	}
	foreach (&target : drive.sim.course.targets)
	{
		taken.note_pose(&target.pose);
		taken.note_body(target.solid.body);
	}
	foreach (&prop : drive.sim.course.props)
	{
		taken.note_pose(&prop.pose);
		taken.note_body(prop.solid.body);
	}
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
	assert(before.meshes.len == after.meshes.len && before.sums.len == after.sums.len, "%s: the picture was replaced", what);
	foreach (i, id : before.meshes) assert(id == after.meshes[i], "%s: the picture's mesh %d is %d, not %d", what, i, after.meshes[i], id);
	assert(before.first_primitive.len == after.first_primitive.len, "%s: the car's models were replaced", what);
	foreach (i, id : before.first_primitive) assert(id == after.first_primitive[i], "%s: the car's model %d starts at mesh %d, not %d", what, i, after.first_primitive[i], id);
	foreach (i, sum : before.sums) assert(sum == after.sums[i], "%s: the picture's part %d draws something else", what, i);
	assert(before.live == after.live
		&& before.released == after.released, "%s: the GPU's meshes changed, %d held and %d released from %d and %d", what, after.live, after.released, before.live, before.released);
	assert(before.hertz == after.hertz && before.car_models == after.car_models && before.starts == after.starts, "%s: the drive's tuning, car or course changed", what);
}

// Reloads `run` with the override at `file`, which must be refused naming `mentions`; the running drive is left as it was, and
// it still steps. A refusal before the picture asks the GPU for nothing.
fn void refuses_with(Run* run, String name, String file, String mentions)
{
	Snapshot before = run.snapshot();
	usz asked = run.gpu.attempts;
	content::Refusal refusal;
	// The identity the drive prints is kept as a copy, as a refusal that freed or changed what it was made of would change it.
	String identity_before = run.drive.identity_block(&built).copy(mem);
	defer free(identity_before.ptr);
	assert(!reload::reload(&run.drive, run.dir.root, file, &run.uploader, &refusal), "%s: the reload was taken", name);
	assert(refusal.message().contains(mentions), "%s: refused with '%s', which does not mention '%s'", name, refusal.message(), mentions);
	// A refused reload prints only the refusal, and leaves the identity as it was.
	@pool()
	{
		reload::Announcement announced = reload::announce(&run.drive, &built, false, &refusal);
		assert(announced.printed == overlay::refused(refusal.message()) && announced.said == announced.printed, "%s: a refusal printed '%s'", name, announced.printed);
		assert(!announced.printed.contains("identity") && !announced.printed.contains("commit"), "%s: a refusal printed an identity: '%s'", name, announced.printed);
		assert(run.drive.identity_block(&built) == identity_before, "%s: the refusal changed the identity to\n%s", name, run.drive.identity_block(&built));
	};
	Snapshot after = run.snapshot();
	assert_same(name, &before, &after);
	assert(run.gpu.attempts == asked, "%s: a refusal before the picture's uploads had one asked of the GPU", name);
	run.drive.sim.step({ .throttle = 1.0f });
	assert(run.drive.sim.tick == before.tick + 1, "%s: the running simulation does not step", name);
}

// As `refuses_with`, for the override `text`.
fn void refuses(Run* run, String name, String text, String mentions) => refuses_with(run, name, run.dir.write("override.json", text), mentions);

// The simulation's chassis is placed at the start `name` of the course the drive holds, turned and launched as that start says.
fn void assert_at_start(reload::Drive* drive, String name, frame::Vec3 ahead_wanted, float speed)
{
	frame::Vec3 start = drive.course.starts[(sz)drive.course.start_named(name)!!].position;
	frame::Vec3 home = start + frame::UP * drive.sim.car.rig.standing_height;
	frame::Vec3 offset = drive.sim.body.current.position - home;
	assert(math::sqrt(offset.dot(offset)) < 0.0001f, "the chassis is placed %g, %g, %g from the start %s", offset.x, offset.y, offset.z, name);
	frame::Vec3 ahead = drive.sim.body.current.rotation.rotate_vec3(frame::FORWARD);
	frame::Vec3 off = ahead - ahead_wanted;
	assert(math::sqrt(off.dot(off)) < 0.0001f, "the car faces %g, %g, %g", ahead.x, ahead.y, ahead.z);
	assert(math::abs(drive.sim.speed() - speed) < 0.001f, "the car restarts at %g m/s, not %g", drive.sim.speed(), speed);
}

// The picture of `drive` is the picture of its course: every part equal to a fresh drawing of the course the drive holds, one
// part for each target and prop the simulation holds, the car's primitives after them, and the GPU holding these and no more.
fn void assert_picture_of_course(Run* run)
{
	reload::Drive* drive = &run.drive;
	content::Refusal refusal;
	course_drawing::Drawing expected;
	assert(course_drawing::build(&drive.course, &expected, &refusal), "%s", refusal.message());
	defer expected.free();
	assert(drive.picture.drawing.parts.len() == expected.parts.len(), "the new drawing has %d parts, the course's has %d", drive.picture.drawing.parts.len(), expected.parts.len());
	usz targets, props;
	foreach (i, &part : drive.picture.drawing.parts)
	{
		assert(part_sum(part) == part_sum(&expected.parts[i]), "part %d is not the course's part", i);
		targets += part.follows == course_drawing::Follows.TARGET ? 1 : 0;
		props += part.follows == course_drawing::Follows.PROP ? 1 : 0;
	}
	assert(targets == (usz)drive.sim.course.targets.len()
		&& props
			== (usz)drive.sim.course.props.len(), "the drawing has %d target and %d prop parts for the simulation's %d and %d", targets, props, drive.sim.course.targets.len(), drive.sim.course.props.len());
	usz primitives;
	foreach (&model : pinned_car::models()) primitives += model.primitives.len;
	assert(drive.picture.uploaded.len
		== (usz)drive.picture.drawing.parts.len() + primitives, "the picture uploaded %d meshes, not the parts and the car's %d primitives", drive.picture.uploaded.len, primitives);
	assert(run.gpu.live == drive.picture.uploaded.len, "the GPU holds %d meshes of the picture's %d", run.gpu.live, drive.picture.uploaded.len);
	assert(drive.picture.part_meshes.len
		== (usz)drive.picture.drawing.parts.len(), "the picture names a mesh for %d of its %d parts", drive.picture.part_meshes.len, drive.picture.drawing.parts.len());
}

// A good reload with a changed steering rate and a changed start, read back from the new simulation: its tuning, its car
// turned and launched at the new start's heading and speed, its clock at zero, and a picture of the course.
fn void a_good_reload_restarts_the_drive_on_the_new_tuning() @test
{
	Run run;
	run.open("good");
	defer run.close();
	WorldId old_world = run.drive.sim.world;
	usz old_meshes = run.drive.picture.uploaded.len;
	float old_hertz = run.drive.sim.tuning.vehicle.steering.hertz;
	String file = run.dir.write("second.json", "{ \"vehicle\": { \"start\": \"second\", \"steering\": { \"hertz\": 4.0 } } }");
	content::Refusal refusal;
	assert(reload::reload(&run.drive, run.dir.root, file, &run.uploader, &refusal), "the reload: %s", refusal.message());

	reload::Drive* drive = &run.drive;
	assert(old_hertz != 4.0f && drive.sim.tuning.vehicle.steering.hertz == 4.0f && drive.tuning.vehicle.steering.hertz == 4.0f, "the steering rate is %g", drive.sim.tuning.vehicle.steering.hertz);
	assert(drive.sim.tuning.vehicle.start.str() == "second" && drive.tuning.vehicle.start.str() == "second", "the start is %s", drive.sim.tuning.vehicle.start.str());
	assert(!physics::world_is_valid(old_world) && physics::world_is_valid(drive.sim.world), "the old world was not replaced by the new one");
	assert(drive.sim.tick == 0, "the new drive's clock is at %d", drive.sim.tick);
	// At `second`: turned 30 degrees and launched at 6 m/s along that heading.
	assert_at_start(drive, "second", { 0.5f, 0.0f, 0.8660254f }, 6.0f);
	assert(run.gpu.released == old_meshes, "%d of the old picture's %d meshes were released", run.gpu.released, old_meshes);
	assert_picture_of_course(&run);
	// And it drives.
	for (int i = 0; i < 20; i++) drive.sim.step({ .throttle = 1.0f });
	assert(drive.sim.tick == 20, "the new simulation does not step");
}

// What a reload taken prints: its line, then the identity of the drive it made, which is the block of that drive, with the
// override and start it was made with, the tuning in force as JSON and the build the game carries. The overlay's line is the
// first of it.
fn void a_good_reload_prints_the_new_drives_identity_with_its_line() @test
{
	Run run;
	run.open("identity");
	defer run.close();
	@pool()
	{
		String first = run.drive.identity_block(&built);
		assert(first.contains(
			string::tformat("commit        %s\n", built.commit)
		) && first.contains("tree          dirty\n") && first.contains(string::tformat("content tree  %s\n", built.content_tree)), "the first block lacks the build:\n%s", first);
		assert(first.contains("override      ") && first.contains("first.json\n") && first.contains("start         start\n"), "the first block lacks its override and start:\n%s", first);
		assert(first.contains("\"sub_steps\":8,") && !first.contains("\"hertz\":4.0"), "the first block's tuning is not the first drive's:\n%s", first);
		String file = run.dir.write("second.json", "{ \"vehicle\": { \"start\": \"second\", \"steering\": { \"hertz\": 4.0 } }, \"sub_steps\": 12 }");
		content::Refusal refusal;
		assert(reload::reload(&run.drive, run.dir.root, file, &run.uploader, &refusal), "the reload: %s", refusal.message());
		reload::Announcement announced = reload::announce(&run.drive, &built, true, &refusal);
		String second = run.drive.identity_block(&built);
		assert(announced.said == overlay::reloaded("second"), "the line is '%s'", announced.said);
		assert(announced.printed == string::tformat("%s\n%s", announced.said, second), "the reload printed '%s'", announced.printed);
		assert(second != first && second.contains("second.json\n") && second.contains("start         second\n"), "the second block is not the second drive's:\n%s", second);
		assert(second.contains(
			"\"sub_steps\":12,"
		) && second.contains("\"steering\":{\"hertz\":4.0,") && !second.contains("\"sub_steps\":8,"), "the second block's tuning is not the override's laid on the base:\n%s", second);
		assert(second.contains(string::tformat("commit        %s\n", built.commit)), "the build is not carried across the reload:\n%s", second);
	};
}

// The course is read again, with the tuning (DESIGN: a course edit needs no restart): the start moved, the target's first
// waypoint moved and the marker moved, in the file, and the new simulation and the new drawing hold the new course.
fn void a_changed_course_is_read_again_and_drawn_again() @test
{
	Run run;
	run.open("course");
	defer run.close();
	Snapshot before = run.snapshot();
	fixtures::CourseTexts moved = course_texts().mutated("ground.json", "\"position\": [-5.0, 0.0, -10.0], \"yaw_deg\": 30.0", "\"position\": [3.0, 0.0, -14.0], \"yaw_deg\": 30.0")
		.mutated("ground.json", "{ \"position\": [-12.0, 0.52, -10.0], \"speed\": 5.0 }", "{ \"position\": [-14.0, 0.52, -10.0], \"speed\": 5.0 }")
		.mutated("ground.json", "\"position\": [0.0, 0.0025, -5.0]", "\"position\": [0.0, 0.0025, -6.0]");
	run.dir.set_course(moved);
	String file = run.dir.write("second.json", "{ \"vehicle\": { \"start\": \"second\" } }");
	content::Refusal refusal;
	assert(reload::reload(&run.drive, run.dir.root, file, &run.uploader, &refusal), "the reload: %s", refusal.message());
	reload::Drive* drive = &run.drive;

	// The start is where the file now puts it, read back from the new simulation.
	frame::Vec3 start = drive.course.starts[(sz)drive.course.start_named("second")!!].position;
	assert(start.x == 3.0f && start.z == -14.0f, "the course holds the start at %g, %g", start.x, start.z);
	assert_at_start(drive, "second", { 0.5f, 0.0f, 0.8660254f }, 6.0f);
	// The target begins at its new first waypoint, in the simulation.
	assert(math::abs(
		drive.sim.course.targets[0].pose.current.position.x - -14.0f
	) < 0.0001f, "the target is at x %g, not at the new waypoint -14", drive.sim.course.targets[0].pose.current.position.x);
	// And the drawing is the new course's, which is not the old one's: the moved marker is drawn elsewhere.
	assert_picture_of_course(&run);
	usz changed;
	foreach (i, &part : drive.picture.drawing.parts) changed += part_sum(part) != before.sums[i] ? 1 : 0;
	assert(changed >= 1, "no part of the drawing changed with the course");
}

// A course that is malformed, or a look that is, is refused whole and the drive and its picture are as they were.
fn void a_malformed_course_is_refused_and_the_drive_kept() @test
{
	Run run;
	run.open("badcourse");
	defer run.close();
	String file = run.dir.write("second.json", "{ \"vehicle\": { \"start\": \"second\" } }");
	run.dir.set_course(course_texts().rewritten("ground.json", "{ \"materials\": "));
	refuses_with(&run, "a part that is not JSON", file, "course: ");
	run.dir.set_course(course_texts().mutated("ground.json", "\"material\": \"concrete\",\n      \"shape\": { \"kind\": \"box\"", "\"material\": \"gravel\",\n      \"shape\": { \"kind\": \"box\""));
	refuses_with(&run, "a material the course lacks", file, "course: ");
	run.dir.set_course(course_texts().rewritten("course.json", "{ \"format\": 1"));
	refuses_with(&run, "a root document that is not JSON", file, "course: ");
}

fn void a_malformed_look_is_refused_and_the_drive_kept() @test
{
	Run run;
	run.open("badlook");
	defer run.close();
	String file = run.dir.write("second.json", "{ \"vehicle\": { \"start\": \"second\" } }");
	run.dir.write("look.json", "{ \"camera\": ");
	refuses_with(&run, "a look that is not JSON", file, "look: ");
}

// The overlay's font is baked at start, so a look that gives another size is refused, naming the key, and what the window
// shows is kept; the size it already has is taken, and so is a change of the margin, which is read again every frame.
fn void a_changed_overlay_font_size_is_refused_and_the_drive_kept() @test
{
	Run run;
	run.open("fontsize");
	defer run.close();
	String file = run.dir.write("second.json", "{ \"vehicle\": { \"start\": \"second\" } }");
	String look = fixtures::look_text();
	assert(look.contains("\"font_pixels\": 13.0"), "the fixture look does not hold the font's size where this test changes it");
	// A width that holds the columns of the larger font, so that only the font's size is what the look changes.
	String larger = look.replace(tmem, "\"font_pixels\": 13.0", "\"font_pixels\": 14.0").replace(tmem, "\"width_pixels\": 380.0", "\"width_pixels\": 420.0");
	run.dir.write("look.json", larger);
	refuses_with(&run, "a larger font", file, "overlay.font_pixels is 14 and was 13");
	run.dir.write("look.json", look.replace(tmem, "\"margin_pixels\": 10.0", "\"margin_pixels\": 20.0"));
	content::Refusal refusal;
	assert(reload::reload(&run.drive, run.dir.root, file, &run.uploader, &refusal), "a new margin was refused: %s", refusal.message());
	assert(run.drive.look.overlay.margin_pixels == 20.0f, "the margin is %g", run.drive.look.overlay.margin_pixels);
}

// A start the course has no record of is refused where the simulation looks it up, naming the tuning's key.
fn void a_start_the_course_lacks_is_refused_and_the_drive_kept() @test
{
	Run run;
	run.open("nowhere");
	defer run.close();
	refuses(&run, "nowhere", "{ \"vehicle\": { \"start\": \"nowhere\" } }", "tuning: vehicle.start \"nowhere\" is not a start of the course");
}

fn void an_unknown_key_is_refused_and_the_drive_kept() @test
{
	Run run;
	run.open("unknown");
	defer run.close();
	refuses(&run, "unknown", "{ \"vehicle\": { \"start\": \"second\", \"steering\": { \"hertzes\": 4.0 } } }", "tuning override: vehicle.steering.hertzes is not a key of the base");
}

fn void a_key_given_twice_is_refused_and_the_drive_kept() @test
{
	Run run;
	run.open("twice");
	defer run.close();
	refuses(&run, "twice", "{ \"vehicle\": { \"start\": \"second\", \"start\": \"start\" } }", "tuning override: vehicle.start is given 2 times");
}

fn void a_bad_value_is_refused_and_the_drive_kept() @test
{
	Run run;
	run.open("bad");
	defer run.close();
	refuses(&run, "bad", "{ \"vehicle\": { \"steering\": { \"hertz\": -4.0 } } }", "tuning: vehicle.steering.hertz must be greater than 0, got -4");
}

fn void an_override_that_cannot_be_read_is_refused_and_the_drive_kept() @test
{
	Run run;
	run.open("unreadable");
	defer run.close();
	String gone = string::tformat("%s/no-such-override.json", run.dir.root);
	refuses_with(&run, "unreadable", gone, "tuning override: cannot read ");
}

fn void a_vehicle_the_sources_lack_is_refused_and_the_drive_kept() @test
{
	Run run;
	run.open("blueprint");
	defer run.close();
	refuses(&run, "blueprint", "{ \"vehicle\": { \"blueprint\": \"no_such_vehicle\" } }", "no_such_vehicle");
}

// The 4x4 stands where the start puts it, and a crate there is in its cabin: the simulation refuses it, naming the crate.
fn void a_start_the_4x4_does_not_fit_is_refused_and_the_drive_kept() @test
{
	Run run;
	run.open("blocked");
	defer run.close();
	refuses(&run, "blocked", "{ \"vehicle\": { \"start\": \"blocked\" } }", "the chassis of the 4x4, where it spawns, overlaps \"inside\"");
}

// A marker is drawn and never simulated, and the loader asks of it only a positive thickness, so a marker thinner than the
// drawing's hull can hold is a course the world builds and the drawing cannot.
fn void a_drawing_that_cannot_be_built_is_refused_and_the_drive_kept() @test
{
	Run run;
	run.open("flat");
	defer run.close();
	run.dir.set_course(course_texts().mutated("ground.json", "\"half_extents\": [2.0, 0.0025, 0.1]", "\"half_extents\": [2.0, 1e-30, 0.1]"));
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
		run.open("upload");
		defer run.close();
		// The first three uploads are the course's parts; the last case refuses the first mesh of the car.
		usz at = which == 0 ? (usz)run.drive.picture.drawing.parts.len() + 1 : which;
		String file = run.dir.write("second.json", "{ \"vehicle\": { \"start\": \"second\" } }");
		Snapshot before = run.snapshot();
		run.gpu.refuse_the_next(at);
		content::Refusal refusal;
		assert(!reload::reload(&run.drive, run.dir.root, file, &run.uploader, &refusal), "case %d: the reload was taken", i);
		String wanted = which == 0 ? "the GPU refused a mesh of the 4x4" : "the GPU refused a mesh of the course";
		assert(refusal.message().contains(wanted), "case %d: refused with '%s'", i, refusal.message());
		Snapshot after = run.snapshot();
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
	run.open("row");
	defer run.close();
	usz each = run.drive.picture.uploaded.len;
	foreach (i, text : (String[]) { "{ \"vehicle\": { \"start\": \"second\" } }", "{ \"vehicle\": { \"start\": \"nowhere\" } }", "{ \"vehicle\": { \"start\": \"start\" } }" })
	{
		String file = run.dir.write("row.json", text);
		content::Refusal refusal;
		bool taken = reload::reload(&run.drive, run.dir.root, file, &run.uploader, &refusal);
		assert(taken == (i != 1), "reload %d: %s", i, refusal.message());
		assert(run.gpu.live == each, "reload %d: the GPU holds %d meshes, not %d", i, run.gpu.live, each);
	}
}
