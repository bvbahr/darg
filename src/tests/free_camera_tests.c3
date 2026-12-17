// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The free camera's maths and its bindings, without a window: what a command does to the camera, what the devices'
// readings make of a command, and what the camera shows from home on the course that ships. The course the maths is
// tested on is built here, so its starts and viewpoint are the test's own.
module darg::tests::free_camera_tests;

import darg::input::free_camera_bindings;
import darg::sim::content;
import darg::sim::course;
import darg::sim::frame;
import darg::sim::pose;
import darg::sim::tuning;
import darg::tests::fixtures;
import darg::view::camera;
import darg::view::free_camera;
import darg::view::look;
import std::math;
import std::math::quaternion;

const float TOLERANCE = 0.0001f;
const float SECONDS = 0.5f;
const float ASPECT = 16.0f / 9.0f;

fn bool close(frame::Vec3 a, frame::Vec3 b) => (a - b).length() < TOLERANCE;

fn bool near(float a, float b) => math::abs(a - b) < TOLERANCE;

fn course::Start start(String id, frame::Vec3 position, float yaw) => { .id = course::label(id), .note = course::label("a test start"), .position = position, .yaw = yaw };

// A course of two starts, one level and one turned a quarter, and a camera pose of its own.
fn void test_course(course::Course* course)
{
	course.init();
	course.manifest.camera = { .position = { 1.0f, 20.0f, -30.0f }, .yaw = 0.0f, .pitch = math::deg_to_rad(-25.0f) };
	course.starts.push(start("level", { 5.0f, 0.0f, 5.0f }, 0.0f));
	course.starts.push(start("turned", { -5.0f, 0.02f, 40.0f }, math::PI / 2.0f));
}

// A camera at the origin looking level along forward.
fn free_camera::Camera level(look::FreeCameraTuning* tuning, course::Course* course)
{
	free_camera::Camera camera = free_camera::create(tuning, course);
	camera.position = { };
	camera.pitch = 0.0f;
	return camera;
}

fn free_camera::Command moving(frame::Vec3 move) => { .move = move };

fn pose::Transform at(frame::Vec3 position, Quat rotation) => { .position = position, .rotation = rotation };

fn Quat turn(float angle) => quaternion::from_axis_angle{float}(frame::UP, angle);

fn void it_starts_at_the_courses_camera() @test
{
	look::Look look = fixtures::read_look();
	course::Course course;
	test_course(&course);
	defer course.free();
	free_camera::Camera camera = free_camera::create(&look.free_camera, &course);
	assert(close(camera.position, course.manifest.camera.position), "the free camera starts at the course's camera position");
	assert(camera.yaw == course.manifest.camera.yaw && camera.pitch == course.manifest.camera.pitch, "and at its yaw and pitch");
	assert(camera.speed == look.free_camera.move_speed, "and at its tuned speed");
}

fn void it_flies_along_its_own_axes() @test
{
	look::Look look = fixtures::read_look();
	look::FreeCameraTuning* tuning = &look.free_camera;
	course::Course course;
	test_course(&course);
	defer course.free();
	float reach = tuning.move_speed * SECONDS;

	free_camera::Camera ahead = level(tuning, &course);
	ahead.advance(moving({ 0.0f, 0.0f, 1.0f }), SECONDS, &course, { });
	assert(close(ahead.position, frame::FORWARD * reach), "forward flies along +z at its speed");

	free_camera::Camera aside = level(tuning, &course);
	aside.advance(moving({ 1.0f, 0.0f, 0.0f }), SECONDS, &course, { });
	assert(close(aside.position, frame::RIGHT * reach), "right flies along -x");

	free_camera::Camera tilted = level(tuning, &course);
	tilted.pitch = math::deg_to_rad(-45.0f);
	tilted.advance(moving({ 0.0f, 1.0f, 0.0f }), SECONDS, &course, { });
	assert(close(tilted.position, frame::UP * reach), "up flies straight up, whatever the pitch");

	free_camera::Camera turned = level(tuning, &course);
	turned.yaw = math::PI / 2.0f;
	turned.advance(moving({ 0.0f, 0.0f, 1.0f }), SECONDS, &course, { });
	assert(close(turned.position, frame::LEFT * reach), "a quarter turn of yaw flies forward along +x, to the left");

	free_camera::Camera fast = level(tuning, &course);
	free_camera::Command command = moving({ 0.0f, 0.0f, 1.0f });
	command.fast = true;
	fast.advance(command, SECONDS, &course, { });
	assert(near(fast.position.z, reach * tuning.fast_multiplier), "fast flies faster by its multiplier");
}

fn void it_flies_alike_at_any_frame_rate() @test
{
	look::Look look = fixtures::read_look();
	course::Course course;
	test_course(&course);
	defer course.free();
	free_camera::Command command = moving({ 0.3f, -0.2f, 0.8f });
	free_camera::Camera one = level(&look.free_camera, &course);
	one.advance(command, SECONDS, &course, { });
	free_camera::Camera two = level(&look.free_camera, &course);
	two.advance(command, SECONDS / 2.0f, &course, { });
	two.advance(command, SECONDS / 2.0f, &course, { });
	assert(close(one.position, two.position), "two half frames fly as far as one whole frame");
}

fn void the_same_commands_give_the_same_camera() @test
{
	look::Look look = fixtures::read_look();
	course::Course course;
	test_course(&course);
	defer course.free();
	free_camera::Camera a = free_camera::create(&look.free_camera, &course);
	free_camera::Camera b = free_camera::create(&look.free_camera, &course);
	for (int i = 0; i < 90; i++)
	{
		free_camera::Command command = moving({ 0.5f, i % 3 == 0 ? 1.0f : 0.0f, 1.0f });
		command.look = { 0.01f, -0.005f };
		command.fast = i % 5 == 0;
		command.speed_steps = i % 30 == 0 ? 1.0f : 0.0f;
		command.next_start = i == 45 ? 1 : 0;
		a.advance(command, SECONDS, &course, { });
		b.advance(command, SECONDS, &course, { });
	}
	assert((a.position - b.position).length() == 0.0f && a.yaw == b.yaw && a.pitch == b.pitch && a.speed == b.speed && a.start == b.start, "two cameras given the same commands end in the same state");
}

fn void a_diagonal_is_no_faster() @test
{
	look::Look look = fixtures::read_look();
	course::Course course;
	test_course(&course);
	defer course.free();
	float reach = look.free_camera.move_speed * SECONDS;
	free_camera::Camera camera = level(&look.free_camera, &course);
	camera.advance(moving({ 1.0f, 1.0f, 1.0f }), SECONDS, &course, { });
	assert(near(camera.position.length(), reach), "forward, right and up together fly no faster than one");

	// Pitched, forward is no longer at right angles to up, so a diagonal of the two is longer than one axis where they
	// point together (forward and down, looking down) and shorter where they point apart: it flies the displacement's own
	// length, and never more than the one speed, the way down and the way up alike.
	float[4] pitches = { -60.0f, -30.0f, 30.0f, 60.0f };
	frame::Vec3[5] moves = { { 0.0f, -1.0f, 1.0f }, { 0.0f, 1.0f, 1.0f }, { 1.0f, 1.0f, 1.0f }, { -1.0f, -1.0f, 1.0f }, { 0.0f, 0.0f, 1.0f } };
	foreach (pitch : pitches)
	{
		foreach (move : moves)
		{
			free_camera::Camera pitched = level(&look.free_camera, &course);
			pitched.pitch = math::deg_to_rad(pitch);
			frame::Vec3 together = pitched.right() * move.x + frame::UP * move.y + pitched.forward() * move.z;
			float expected = math::min(together.length(), 1.0f) * reach;
			pitched.advance(moving(move), SECONDS, &course, { });
			assert(near(pitched.position.length(), expected), "a pitch of %s degrees with %s flies %s a second, not %s", pitch, move, expected / SECONDS, pitched.position.length() / SECONDS);
		}
	}
}

// Flies forward for one second while turning at a steady rate, in `frames` equal frames, and returns where it ends.
fn frame::Vec3 fly_turning(look::FreeCameraTuning* tuning, course::Course* course, int frames)
{
	free_camera::Camera camera = level(tuning, course);
	float seconds = 1.0f / (float)frames;
	free_camera::Command command = moving({ 0.0f, 0.0f, 1.0f });
	command.look = { 2.0f * seconds, 0.3f * seconds };
	for (int i = 0; i < frames; i++) camera.advance(command, seconds, course, { });
	return camera.position;
}

// What the turn does is a rate and not a count of frames: flying while turning at a steady rate ends in the same place
// at any frame rate, to within what the order of the turn per frame squared leaves (a turn flown before or after the
// frame's flight would be out by a share of the turn per frame, which at 8 frames a second is over a metre here).
fn void turning_while_flying_is_alike_at_any_frame_rate() @test
{
	look::Look look = fixtures::read_look();
	course::Course course;
	test_course(&course);
	defer course.free();
	frame::Vec3 reference = fly_turning(&look.free_camera, &course, 960);
	int[4] rates = { 8, 15, 60, 240 };
	foreach (frames : rates)
	{
		frame::Vec3 ended = fly_turning(&look.free_camera, &course, frames);
		assert((ended - reference).length() < 0.05f, "%d frames a second end %s from the fine run's %s", frames, ended, reference);
	}
}

fn void speed_steps_stop_at_their_limits() @test
{
	look::Look look = fixtures::read_look();
	look::FreeCameraTuning* tuning = &look.free_camera;
	course::Course course;
	test_course(&course);
	defer course.free();
	free_camera::Camera camera = level(tuning, &course);
	free_camera::Command command = { .speed_steps = 1.0f };
	camera.advance(command, SECONDS, &course, { });
	assert(near(camera.speed, tuning.move_speed * tuning.speed_step), "a notch faster multiplies the speed by its step");
	command.speed_steps = 100.0f;
	camera.advance(command, SECONDS, &course, { });
	assert(camera.speed == tuning.speed_max, "the speed stops at its most");
	command.speed_steps = -100.0f;
	camera.advance(command, SECONDS, &course, { });
	assert(camera.speed == tuning.speed_min, "and at its least");
}

fn void it_looks_round_within_the_pitch_limit() @test
{
	look::Look look = fixtures::read_look();
	look::FreeCameraTuning* tuning = &look.free_camera;
	course::Course course;
	test_course(&course);
	defer course.free();
	free_camera::Camera camera = level(tuning, &course);
	free_camera::Command command = { .look = { 0.25f, 10.0f } };
	camera.advance(command, SECONDS, &course, { });
	assert(near(camera.yaw, 0.25f), "looking turns the yaw by the command's");
	assert(near(camera.pitch, math::deg_to_rad(tuning.pitch_limit_degrees)), "looking up stops at the pitch limit");
	command.look = { 0.0f, -20.0f };
	camera.advance(command, SECONDS, &course, { });
	assert(near(camera.pitch, -math::deg_to_rad(tuning.pitch_limit_degrees)), "and looking down at its negative");
}

// Whether the camera's view of `point` is inside the screen: x and y within the frame and the depth between the
// planes, in normalised device coordinates. False too if the view is not a number.
fn bool in_view(free_camera::Camera* camera, frame::Vec3 point)
{
	float[<4>] clip = camera.view_projection(ASPECT) * (float[<4>]) { point.x, point.y, point.z, 1.0f };
	return clip.w > 0.0f && math::abs(clip.x / clip.w) < 1.0f && math::abs(clip.y / clip.w) < 1.0f && math::abs(clip.z / clip.w) < 1.0f;
}

fn look::Look read_shipped_look()
{
	look::Look look;
	content::Refusal refusal;
	assert(look::load(fixtures::shipped_look_text(), &look, &refusal), "the shipped look: %s", refusal.message());
	return look;
}

// The game's own pitch limit, the nearest the view comes to along up, held up and down from a place off the origin and
// a turned heading: the view is still a view, with what is ahead and to its sides in it.
fn void the_view_is_well_formed_at_both_pitch_limits_of_the_shipped_look() @test
{
	look::Look look = read_shipped_look();
	look::FreeCameraTuning* tuning = &look.free_camera;
	assert(tuning.pitch_limit_degrees > 85.0f, "the shipped pitch limit is near vertical, the case to hold, not %s", tuning.pitch_limit_degrees);
	course::Course course;
	test_course(&course);
	defer course.free();
	float[2] looks = { 10.0f, -10.0f };
	foreach (way : looks)
	{
		free_camera::Camera camera = free_camera::create(tuning, &course);
		camera.position = { 30.0f, 12.0f, -45.0f };
		camera.yaw = 0.4f;
		camera.advance({ .look = { 0.0f, way } }, SECONDS, &course, { });
		assert(near(camera.pitch, math::sign(way) * math::deg_to_rad(tuning.pitch_limit_degrees)), "the camera looks %s as far as it may, not to %s", way > 0.0f ? "up" : "down", camera.pitch);
		assert(near(camera.forward().length(), 1.0f), "and still looks along a unit direction");
		frame::Vec3 ahead = camera.position + camera.forward() * 10.0f;
		frame::Vec3 aside = ahead + camera.right() * 2.0f;
		assert(in_view(&camera, ahead), "so what is straight ahead is in view, not lost to a view along up");
		assert(in_view(&camera, aside), "and what is beside it, so the view has a sideways of its own");
		assert(!in_view(&camera, camera.position - camera.forward() * 10.0f), "and what is behind is not");
	}
}

fn void it_jumps_to_the_starts_and_home() @test
{
	look::Look look = fixtures::read_look();
	look::FreeCameraTuning* tuning = &look.free_camera;
	course::Course course;
	test_course(&course);
	defer course.free();
	free_camera::Camera camera = level(tuning, &course);
	free_camera::Command next = { .next_start = 1 };
	camera.advance(next, SECONDS, &course, { });
	course::Start first = course.starts[0];
	assert(camera.start == 0, "the next start from none is the first");
	assert(close(camera.position, first.position + tuning.start_offset), "it is seen from its offset");
	assert(close(camera.forward(), (first.position - camera.position).normalize()), "looking down at it along its heading");

	camera.advance(next, SECONDS, &course, { });
	course::Start turned = course.starts[1];
	assert(close(camera.position, turned.position + turn(turned.yaw).rotate_vec3(tuning.start_offset)), "a turned start is seen from its offset turned with it");
	assert(near(camera.yaw, turned.yaw), "looking along its heading");

	camera.advance(next, SECONDS, &course, { });
	assert(camera.start == 0, "after the last start comes the first");
	free_camera::Command previous = { .next_start = -1 };
	camera.advance(previous, SECONDS, &course, { });
	assert(camera.start == 1, "before the first start comes the last");

	free_camera::Camera fresh = level(tuning, &course);
	fresh.advance(previous, SECONDS, &course, { });
	assert(fresh.start == 1, "the previous start from none is the last");

	camera.advance({ .home = true }, SECONDS, &course, { });
	assert(close(camera.position, course.manifest.camera.position) && camera.yaw == course.manifest.camera.yaw && camera.pitch == course.manifest.camera.pitch, "home is the course's camera pose");
}

// Presses gathered into one frame go as far as they would a frame each: two steps from none are two starts along, and two
// follows ride with the first target and then with none.
fn void presses_in_one_frame_go_as_far_as_presses_in_several() @test
{
	look::Look look = fixtures::read_look();
	course::Course course;
	test_course(&course);
	defer course.free();
	free_camera::Camera two = level(&look.free_camera, &course);
	two.advance({ .next_start = 2 }, SECONDS, &course, { });
	assert(two.start == 1, "two presses of next from none are the second start, not the first");
	free_camera::Camera round = level(&look.free_camera, &course);
	round.advance({ .next_start = 3 }, SECONDS, &course, { });
	assert(round.start == 0, "three presses from none wrap round to the first");
	free_camera::Camera back = level(&look.free_camera, &course);
	back.advance({ .next_start = -2 }, SECONDS, &course, { });
	assert(back.start == 0, "two presses of previous from none are the one before the last");
	pose::Transform[1] targets = { at({ 10.0f, 1.0f, 0.0f }, pose::IDENTITY.rotation) };
	free_camera::Camera ride = level(&look.free_camera, &course);
	ride.advance({ .follow = 2 }, SECONDS, &course, &targets);
	assert(ride.following == free_camera::NONE, "two presses of follow ride with the target and then with none");
	free_camera::Camera once = level(&look.free_camera, &course);
	once.advance({ .follow = 1 }, SECONDS, &course, &targets);
	assert(once.following == 0, "and one rides with it");
}

fn void it_rides_with_a_target() @test
{
	look::Look look = fixtures::read_look();
	course::Course course;
	test_course(&course);
	defer course.free();
	pose::Transform[1] targets = { at({ 10.0f, 1.0f, 0.0f }, pose::IDENTITY.rotation) };
	free_camera::Camera camera = level(&look.free_camera, &course);
	free_camera::Command follow = { .follow = 1 };
	camera.advance(follow, SECONDS, &course, &targets);
	assert(camera.following == 0, "follow rides with the first target");
	assert(close(camera.position, { }), "from where the camera was");

	targets[0].position += (frame::Vec3) { 0.0f, 0.0f, 7.0f };
	camera.advance(free_camera::IDLE, SECONDS, &course, &targets);
	assert(close(camera.position, { 0.0f, 0.0f, 7.0f }), "a target that moves carries the camera with it");

	Quat quarter = turn(math::PI / 2.0f);
	targets[0].rotation = quarter;
	camera.advance(free_camera::IDLE, SECONDS, &course, &targets);
	frame::Vec3 expected = targets[0].position + quarter.rotate_vec3({ -10.0f, -1.0f, 0.0f });
	assert(close(camera.position, expected), "a target that turns swings the camera round with it");
	assert(near(camera.yaw, math::PI / 2.0f), "and turns its view as much");

	camera.advance(follow, SECONDS, &course, &targets);
	assert(camera.following == free_camera::NONE, "after the last target follow rides with none");
	targets[0].position += (frame::Vec3) { 0.0f, 0.0f, 7.0f };
	camera.advance(free_camera::IDLE, SECONDS, &course, &targets);
	assert(close(camera.position, expected), "riding with none, the camera stays put");

	free_camera::Camera alone = level(&look.free_camera, &course);
	alone.advance(follow, SECONDS, &course, { });
	assert(alone.following == free_camera::NONE, "with no targets, follow rides with none");
}

// A turn about up of a target's heading, read from where its forward points, as the test's own way to know it.
fn float heading_of(pose::Transform transform)
{
	frame::Vec3 forward = transform.rotation.rotate_vec3(frame::FORWARD);
	return math::atan2(forward.x, forward.z);
}

// Riding keeps the place the camera took in the target's frame: with the target turned and tilted from the first and
// then carried between two steps' poses, the camera stays where a fixed offset in the target's frame puts it, found
// here apart from the camera's own code, and does not wander by what a recomputed place would round away.
fn void riding_holds_a_fixed_place_in_the_targets_frame() @test
{
	look::Look look = fixtures::read_look();
	course::Course course;
	test_course(&course);
	defer course.free();
	Quat tilted = turn(0.7f) * quaternion::from_axis_angle{float}({ 1.0f, 0.0f, 0.0f }, 0.35f);
	pose::Pose carried = pose::at_rest(at({ 10.0f, 1.0f, -4.0f }, tilted));
	carried.advance(at({ 14.0f, 1.5f, 3.0f }, turn(2.1f) * quaternion::from_axis_angle{float}({ 0.0f, 0.0f, 1.0f }, -0.2f)));
	free_camera::Camera camera = level(&look.free_camera, &course);
	camera.position = { 2.0f, 5.0f, -9.0f };
	camera.yaw = 0.9f;
	pose::Transform first = carried.between(0.0f);
	// The place in the target's frame, and the turn from its heading, worked out beside the camera's.
	frame::Vec3 offset = first.rotation.conjugate().rotate_vec3(camera.position - first.position);
	float turned_from = camera.yaw - heading_of(first);

	pose::Transform[1] targets = { first };
	camera.advance({ .follow = 1 }, SECONDS, &course, &targets);
	for (int i = 0; i <= 600; i++)
	{
		targets[0] = carried.between(math::min((float)i / 300.0f, 1.0f));
		// Idle frames: nothing asks the camera to move, so nothing may.
		camera.advance(free_camera::IDLE, SECONDS, &course, &targets);
		frame::Vec3 expected = targets[0].position + targets[0].rotation.rotate_vec3(offset);
		assert(close(camera.position, expected), "after %d frames the camera is %s from its fixed place", i, (camera.position - expected).length());
		assert(near(camera.yaw, heading_of(targets[0]) + turned_from), "and turned as far from the target's heading, at frame %d", i);
	}
}

// What a look changes of the place held in the target's frame is only what it moves: a look held against the pitch limit
// changes neither the offset nor the turn, and a turn of the yaw changes the turn alone. Compared exactly, as a place
// taken anew from the world every frame would differ in the last bits.
fn void a_look_changes_only_what_it_moves_of_the_place_held_while_riding() @test
{
	look::Look look = fixtures::read_look();
	course::Course course;
	test_course(&course);
	defer course.free();
	pose::Pose carried = pose::at_rest(at({ 10.0f, 1.0f, -4.0f }, turn(0.7f) * quaternion::from_axis_angle{float}({ 1.0f, 0.0f, 0.0f }, 0.35f)));
	carried.advance(at({ 14.0f, 1.5f, 3.0f }, turn(2.1f) * quaternion::from_axis_angle{float}({ 0.0f, 0.0f, 1.0f }, -0.2f)));
	free_camera::Camera camera = level(&look.free_camera, &course);
	camera.position = { 2.0f, 5.0f, -9.0f };
	camera.yaw = 0.9f;
	pose::Transform[1] targets = { carried.between(0.0f) };
	camera.advance({ .follow = 1 }, SECONDS, &course, &targets);
	frame::Vec3 offset = camera.offset;
	float turned_from = camera.turn;

	float limit = math::deg_to_rad(look.free_camera.pitch_limit_degrees);
	for (int i = 0; i <= 200; i++)
	{
		targets[0] = carried.between(math::min((float)i / 100.0f, 1.0f));
		camera.advance({ .look = { 0.0f, 0.5f } }, SECONDS, &course, &targets);
		assert((camera.offset - offset).length() == 0.0f && camera.turn == turned_from, "a look up changes neither the offset nor the turn, at frame %d", i);
	}
	assert(near(camera.pitch, limit), "the look was held against the pitch limit");

	camera.advance({ .look = { 0.25f, 0.5f } }, SECONDS, &course, &targets);
	assert((camera.offset - offset).length() == 0.0f, "a turn of the yaw leaves the offset as it was");
	assert(near(camera.turn, turned_from + 0.25f), "and adds its own to the turn");
}

// The shipped course seen from the shipped free camera's home (the owner's ruling on the home pose): the base's four
// top corners are all inside the view of a wide screen, so the whole course is seen at once.
fn void home_shows_the_whole_base() @test
{
	look::Look look = read_shipped_look();
	course::Course course;
	fixtures::read_course(fixtures::shipped_course_texts(), &course);
	defer course.free();
	free_camera::Camera camera = free_camera::create(&look.free_camera, &course);

	usz found = 0;
	foreach (element : course.elements)
	{
		if (element.id.str() != "base") continue;
		float top = -math::FLOAT_MAX;
		foreach (point : course.points_of(element.shape)) top = math::max(top, point.y);
		foreach (point : course.points_of(element.shape))
		{
			if (point.y != top) continue;
			frame::Vec3 corner = element.transform.position + element.transform.rotation.rotate_vec3(point);
			assert(in_view(&camera, corner), "the base's corner %s is in view from home", corner);
			found++;
		}
	}
	assert(found == 4, "the base has four top corners, found %d", found);
}

fn free_camera_bindings::Readings idle() => { };

// The command for `readings` under the tests' own tunings, whose numbers differ from the game's.
fn free_camera::Command bound(free_camera_bindings::Readings readings)
{
	look::Look look = fixtures::read_look();
	tuning::Tuning tuning = fixtures::read_tuning();
	return free_camera_bindings::to_command(readings, &look.free_camera, &tuning.input, SECONDS);
}

fn void no_input_is_the_idle_command() @test
{
	free_camera::Command command = bound(idle());
	bool still = close(command.move, { }) && command.look.x == 0.0f && command.look.y == 0.0f;
	bool unasked = !command.fast && command.speed_steps == 0.0f && !command.home && command.next_start == 0 && command.follow == 0;
	assert(still && unasked, "no input is the idle free camera command");
}

// The readings are what the devices said, not which key said it: each reading's own effect on the command is held, and
// which physical key or button makes each is the devices' side, not this one's.
fn void each_movement_reading_moves_along_its_own_axis() @test
{
	assert(close(bound({ .right = true }).move, { 1.0f, 0.0f, 0.0f }), "right moves along +x of the command");
	assert(close(bound({ .left = true }).move, { -1.0f, 0.0f, 0.0f }), "left moves along -x");
	assert(close(bound({ .up = true }).move, { 0.0f, 1.0f, 0.0f }), "up moves along +y");
	assert(close(bound({ .down = true }).move, { 0.0f, -1.0f, 0.0f }), "down moves along -y");
	assert(close(bound({ .forward = true }).move, { 0.0f, 0.0f, 1.0f }), "forward moves along +z");
	assert(close(bound({ .back = true }).move, { 0.0f, 0.0f, -1.0f }), "back moves along -z");
	assert(close(bound({ .forward = true, .back = true, .left = true, .right = true, .up = true, .down = true }).move, { }), "opposite readings cancel");
	assert(bound({ .fast = true }).fast, "fast is passed on");
}

fn void the_move_stick_flies_along_its_axes_outside_the_deadzone() @test
{
	tuning::Tuning tuning = fixtures::read_tuning();
	float zone = tuning.input.stick_deadzone;
	assert(close(bound({ .move_stick = { 1.0f, 0.0f } }).move, { 1.0f, 0.0f, 0.0f }), "the stick pushed over flies right");
	assert(close(bound({ .move_stick = { 0.0f, -1.0f } }).move, { 0.0f, 0.0f, 1.0f }), "the stick pushed away flies forward, as gamepads report it down the screen");
	assert(close(bound({ .move_stick = { 0.0f, 1.0f } }).move, { 0.0f, 0.0f, -1.0f }), "and pulled back flies back");
	assert(close(bound({ .move_stick = { zone * 0.5f, -zone * 0.5f } }).move, { }), "a stick inside the deadzone flies nowhere");
	float partial = zone + (1.0f - zone) * 0.5f;
	assert(close(bound({ .move_stick = { partial, 0.0f } }).move, { 0.5f, 0.0f, 0.0f }), "past the deadzone the stick rescales from zero");
	assert(close(bound({ .forward = true, .right = true, .up = true, .move_stick = { 1.0f, -1.0f }, .raise = 1.0f }).move, { 1.0f, 1.0f, 1.0f }), "readings together stay within the command's range");
}

fn void the_triggers_raise_and_lower_outside_their_own_deadzone() @test
{
	tuning::Tuning tuning = fixtures::read_tuning();
	float zone = tuning.input.trigger_deadzone;
	assert(close(bound({ .raise = 1.0f }).move, { 0.0f, 1.0f, 0.0f }), "a full raise trigger flies up");
	assert(close(bound({ .lower = 1.0f }).move, { 0.0f, -1.0f, 0.0f }), "a full lower trigger flies down");
	assert(close(bound({ .raise = zone * 0.5f }).move, { }), "a raise trigger at rest, inside its deadzone, flies nowhere");
	assert(close(bound({ .lower = zone * 0.5f }).move, { }), "and so does a lower trigger");
	float partial = zone + (1.0f - zone) * 0.5f;
	assert(close(bound({ .raise = partial }).move, { 0.0f, 0.5f, 0.0f }), "a raise trigger past its deadzone rescales from zero");
	assert(close(bound({ .lower = partial }).move, { 0.0f, -0.5f, 0.0f }), "and so does a lower trigger");
	assert(close(bound({ .raise = 1.0f, .lower = 1.0f }).move, { }), "both held cancel");
}

fn void the_mouse_looks_round_while_its_button_is_held() @test
{
	look::Look look = fixtures::read_look();
	float per_pixel = math::deg_to_rad(look.free_camera.look_degrees_per_pixel);
	assert(bound({ .mouse_motion = { 10.0f, -5.0f } }).look.x == 0.0f, "the mouse does not look round unless its button is held");
	float[<2>] turned = bound({ .looking = true, .mouse_motion = { 10.0f, -5.0f } }).look;
	assert(near(turned.x, -10.0f * per_pixel), "the mouse moved right turns right, a negative yaw");
	assert(near(turned.y, 5.0f * per_pixel), "the mouse moved up the screen looks up");
}

fn void the_look_stick_turns_at_its_rate_on_both_axes_outside_the_deadzone() @test
{
	look::Look look = fixtures::read_look();
	tuning::Tuning tuning = fixtures::read_tuning();
	float zone = tuning.input.stick_deadzone;
	float rate = math::deg_to_rad(look.free_camera.stick_look_degrees_per_second) * SECONDS;
	float[<2>] across = bound({ .look_stick = { 1.0f, 0.0f } }).look;
	assert(near(across.x, -rate) && across.y == 0.0f, "the stick pushed over turns right at its rate over the frame, a negative yaw");
	float[<2>] up = bound({ .look_stick = { 0.0f, -1.0f } }).look;
	assert(near(up.y, rate) && up.x == 0.0f, "the stick pushed away looks up at its rate");
	float[<2>] down = bound({ .look_stick = { 0.0f, 1.0f } }).look;
	assert(near(down.y, -rate), "and pulled back looks down");
	float[<2>] inside = bound({ .look_stick = { zone * 0.5f, zone * 0.5f } }).look;
	assert(inside.x == 0.0f && inside.y == 0.0f, "a stick inside the deadzone turns nothing");
	float partial = zone + (1.0f - zone) * 0.5f;
	assert(near(bound({ .look_stick = { partial, 0.0f } }).look.x, -rate * 0.5f), "past the deadzone it rescales from zero");
	float[<2>] both = bound({ .looking = true, .mouse_motion = { 10.0f, -5.0f }, .look_stick = { 1.0f, -1.0f } }).look;
	float per_pixel = math::deg_to_rad(look.free_camera.look_degrees_per_pixel);
	assert(near(both.x, -10.0f * per_pixel - rate) && near(both.y, 5.0f * per_pixel + rate), "the mouse and the stick turn it together");
}

fn void the_wheel_is_the_speed_steps_and_the_buttons_name_a_start_a_target_or_home() @test
{
	assert(bound({ .wheel = 2.0f }).speed_steps == 2.0f, "two wheel notches are two speed steps");
	assert(bound({ .wheel = -1.0f }).speed_steps == -1.0f, "and a notch back is one step slower");
	assert(bound({ .next_start = 1 }).next_start == 1, "next start asks for the next start");
	assert(bound({ .previous_start = 1 }).next_start == -1, "previous start asks for the previous one");
	assert(bound({ .next_start = 1, .previous_start = 1 }).next_start == 0, "both together go nowhere");
	assert(bound({ .next_start = 2 }).next_start == 2 && bound({ .previous_start = 3 }).next_start == -3, "each press goes a start");
	assert(bound({ .follow = 1 }).follow == 1, "follow asks for the next target");
	assert(bound({ .follow = 2 }).follow == 2, "two presses of follow ask for two targets along");
	assert(bound({ .home = true }).home, "home asks for home");
}
