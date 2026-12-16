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
	free_camera::Camera camera = level(&look.free_camera, &course);
	camera.advance(moving({ 1.0f, 1.0f, 1.0f }), SECONDS, &course, { });
	assert(near(camera.position.length(), look.free_camera.move_speed * SECONDS), "forward, right and up together fly no faster than one");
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

fn void the_view_is_well_formed_at_the_pitch_limit() @test
{
	look::Look look = fixtures::read_look();
	look::FreeCameraTuning* tuning = &look.free_camera;
	course::Course course;
	test_course(&course);
	defer course.free();
	free_camera::Camera camera = level(tuning, &course);
	camera.advance({ .look = { 0.0f, 10.0f } }, SECONDS, &course, { });
	assert(near(camera.pitch, math::deg_to_rad(tuning.pitch_limit_degrees)), "the camera looks up as far as it may");
	frame::Vec3 ahead = camera.position + camera.forward() * 10.0f;
	assert(near(camera.forward().length(), 1.0f), "and still looks along a unit direction");
	assert(in_view(&camera, ahead), "so what is straight ahead is in view, not lost to a view along up");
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

// The shipped course seen from the shipped free camera's home (the owner's ruling on the home pose): the base's four
// top corners are all inside the view of a wide screen, so the whole course is seen at once.
fn void home_shows_the_whole_base() @test
{
	look::Look look;
	content::Refusal refusal;
	assert(look::load(fixtures::shipped_look_text(), &look, &refusal), "the shipped look: %s", refusal.message());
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
	assert(close(
		command.move,
		{ }
	) && command.look.x
		== 0.0f && command.look.y
			== 0.0f && !command.fast && command.speed_steps == 0.0f && !command.home && command.next_start == 0 && command.follow == 0, "no input is the idle free camera command");
}

fn void keys_and_sticks_fly_the_camera() @test
{
	tuning::Tuning tuning = fixtures::read_tuning();
	assert(close(bound({ .forward = true, .right = true, .up = true }).move, { 1.0f, 1.0f, 1.0f }), "W, D and E fly forward, right and up");
	assert(close(bound({ .back = true, .left = true, .down = true }).move, { -1.0f, -1.0f, -1.0f }), "and S, A and Q back, left and down");
	assert(close(bound({ .move_stick = { 0.0f, -1.0f }, .raise = 1.0f }).move, { 0.0f, 1.0f, 1.0f }), "the left stick pushed away and the right trigger fly forward and up");
	assert(close(bound({ .move_stick = { tuning.input.stick_deadzone * 0.5f, 0.0f } }).move, { }), "a stick inside the deadzone flies nowhere");
	assert(close(bound({ .forward = true, .right = true, .up = true, .move_stick = { 1.0f, -1.0f } }).move, { 1.0f, 1.0f, 1.0f }), "keys and stick together stay within the command's range");
	assert(bound({ .fast = true }).fast, "fast is passed on");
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

fn void the_right_stick_looks_round_at_its_rate() @test
{
	look::Look look = fixtures::read_look();
	float turned = bound({ .look_stick = { 1.0f, 0.0f } }).look.x;
	assert(near(turned, -math::deg_to_rad(look.free_camera.stick_look_degrees_per_second) * SECONDS), "the right stick turns at its rate over the frame");
}

fn void buttons_pick_the_starts_and_targets() @test
{
	free_camera::Command command = bound({ .wheel = 2.0f, .next_start = true, .follow = true, .home = true });
	assert(command.speed_steps == 2.0f, "two wheel notches are two speed steps");
	assert(command.next_start == 1 && command.follow == 1 && command.home, "] is the next start, T the next target and H home");
	assert(bound({ .previous_start = true }).next_start == -1, "[ is the previous start");
	assert(bound({ .next_start = true, .previous_start = true }).next_start == 0, "[ and ] together go nowhere");
}
