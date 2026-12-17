// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The simulation driven by scripted commands alone: no window, no device, no frame clock, and no file. The tests reach
// the game's step through Sim.step, the one entry the game steps by, with the game's shipped tuning
// (fixtures::read_game_tuning) over the shipped course, and derive every count from its step_hz; only the test of the
// rate's configurability takes the fixture's other rate and the fixture course. The 4x4 is five bodies of the world, so
// it rests on the course at the start the tuning names, built from the classic 4x4 of the pinned sources (pinned_car.c3).
// How its wheels and drivetrain behave is the vehicle tests'; what is here is that the simulation places it, drives it by
// the command, and puts it back.
module darg::tests::sim_tests;

import darg::physics;
import darg::sim::command;
import darg::sim::course;
import darg::sim::frame;
import darg::sim::pose;
import darg::sim::sim;
import darg::sim::tuning;
import darg::tests::fixtures;
import darg::tests::sim_scene;
import std::math;

// The car stands on its springs from where it is placed; a few centimetres is still "put".
const float SETTLE_TOLERANCE = 0.05f;
// A push along one axis may bleed this fraction of its travel into the other.
const float CROSS_AXIS_SHARE = 0.05f;
// How far a reset leaves a body from where the start placed it, after the step the reset is taken in (the car is placed on
// its springs, so one step moves it a hair).
const float RESET_TOLERANCE = 0.002f;
// What a body at rest may still move at after that step.
const float RESET_LINEAR_SPEED = 0.1f;
const float RESET_ANGULAR_SPEED = 0.1f;

// A simulation of the shipped course, and the course it was built from.
struct Scene
{
	course::Course course;
	sim::Sim sim;
}

fn void Scene.open(&self, tuning::Tuning* tuning)
{
	sim_scene::load_shipped(&self.course);
	self.sim = sim_scene::make(tuning, &self.course);
}

fn void Scene.close(&self)
{
	self.sim.destroy();
	self.course.free();
}

// Where the tuning's start puts the car on the ground, from the course's own record of it.
fn frame::Vec3 start_of(Scene* scene, tuning::Tuning* tuning) => scene.course.starts[(sz)scene.course.start_named(tuning.vehicle.start.str())!!].position;

fn void run(sim::Sim* sim, command::Command command, int steps)
{
	for (int i = 0; i < steps; i++) sim.step(command);
}

// Whether every component has the same bits. Vector `==` compares values, so +0 equals -0 there, and comparing the
// vector's memory would compare its padding too.
fn bool same_bits(float[<4>] a, float[<4>] b)
{
	for (usz i = 0; i < 4; i++)
	{
		if (bitcast(a[i], uint) != bitcast(b[i], uint)) return false;
	}
	return true;
}

fn float[<4>] widened(frame::Vec3 v) => { v.x, v.y, v.z, 0.0f };

fn bool same_pose(pose::Transform a, pose::Transform b) => same_bits(widened(a.position), widened(b.position)) && same_bits(a.rotation.v, b.rotation.v);

fn void bit_comparison_tells_signed_zeros_apart() @test
{
	float[<4>] zero = { 0.0f, 0.0f, 0.0f, 0.0f };
	float[<4>] negative = { 0.0f, -0.0f, 0.0f, 0.0f };
	assert(zero == negative, "the values are equal, which is why `==` cannot prove bit identity");
	assert(!same_bits(zero, negative), "the bits are not");
	assert(same_bits(negative, negative));
}

fn void whole_steps_give_exact_elapsed_time() @test
{
	tuning::Tuning tuning = fixtures::read_game_tuning();
	Scene scene;
	scene.open(&tuning);
	defer scene.close();
	run(&scene.sim, command::IDLE, 2 * tuning.step_hz);
	assert(scene.sim.tick == (long)(2 * tuning.step_hz), "two seconds of steps are 2 * step_hz ticks");
	assert(scene.sim.elapsed() == 2.0, "two seconds of steps elapse exactly two seconds, got %g", scene.sim.elapsed());
}

// The rate is configuration: the fixture's rate is not the game's, and the step follows whichever the tuning holds.
fn void the_step_takes_its_rate_from_the_tuning_alone() @test
{
	tuning::Tuning game = fixtures::read_game_tuning();
	tuning::Tuning other = fixtures::read_tuning();
	assert(other.step_hz != game.step_hz, "the fixture's rate differs from the game's, or this test proves nothing");
	course::Course shipped;
	defer shipped.free();
	sim_scene::load_shipped(&shipped);
	course::Course fixture;
	defer fixture.free();
	fixtures::read_course(fixtures::fixture_course_texts(), &fixture);
	foreach (i, tuning : (tuning::Tuning[]) { game, other })
	{
		sim::Sim sim = sim_scene::make(&tuning, i == 0 ? &shipped : &fixture);
		defer sim.destroy();
		run(&sim, command::IDLE, tuning.step_hz);
		assert(sim.elapsed() == 1.0, "step_hz steps at %d Hz are one second, got %g", tuning.step_hz, sim.elapsed());
		assert(sim.step_seconds() == 1.0 / tuning.step_hz);
	}
}

fn float distance(frame::Vec3 a, frame::Vec3 b)
{
	frame::Vec3 d = a - b;
	return math::sqrt(d.x * d.x + d.y * d.y + d.z * d.z);
}

// The speed of the body, in m/s, from the world.
fn float linear_speed(BodyId body)
{
	physics::Vec3 v = physics::body_get_linear_velocity(body);
	return math::sqrt(v.x * v.x + v.y * v.y + v.z * v.z);
}

fn float angular_speed(BodyId body)
{
	physics::Vec3 w = physics::body_get_angular_velocity(body);
	return math::sqrt(w.x * w.x + w.y * w.y + w.z * w.z);
}

fn void an_idle_car_settles_on_its_start_and_stays_put() @test
{
	tuning::Tuning tuning = fixtures::read_game_tuning();
	Scene scene;
	scene.open(&tuning);
	defer scene.close();
	frame::Vec3 start = start_of(&scene, &tuning);
	frame::Vec3 stands = start + frame::UP * scene.sim.car.rig.standing_height;
	run(&scene.sim, command::IDLE, 2 * tuning.step_hz);
	pose::Transform pose = scene.sim.body.current;
	assert(distance(pose.position, stands) < SETTLE_TOLERANCE, "an idle car does not leave its start: %g m from where it stands", distance(pose.position, stands));
	assert(scene.sim.speed() < SETTLE_TOLERANCE, "an idle car is still");
}

fn void throttle_drives_forward() @test
{
	tuning::Tuning tuning = fixtures::read_game_tuning();
	Scene scene;
	scene.open(&tuning);
	defer scene.close();
	frame::Vec3 start = start_of(&scene, &tuning);
	run(&scene.sim, { .throttle = 1.0f }, tuning.step_hz);
	frame::Vec3 moved = scene.sim.body.current.position - start;
	assert(moved.z > 0.1f, "full throttle moves the car forward, along +z: %g m", moved.z);
	assert(math::abs(moved.x) < CROSS_AXIS_SHARE * math::abs(moved.z), "full throttle does not move it sideways");
	assert(scene.sim.speed() > 0.0f);
}

fn void steer_turns_right() @test
{
	tuning::Tuning tuning = fixtures::read_game_tuning();
	Scene scene;
	scene.open(&tuning);
	defer scene.close();
	frame::Vec3 start = start_of(&scene, &tuning);
	run(&scene.sim, { .throttle = 1.0f, .steer = 1.0f }, 2 * tuning.step_hz);
	assert(scene.sim.body.current.position.x - start.x < -0.1f, "full steer moves the car right, along -x");
}

fn void the_brake_slows_a_moving_car() @test
{
	tuning::Tuning tuning = fixtures::read_game_tuning();
	Scene coasting;
	coasting.open(&tuning);
	defer coasting.close();
	Scene braking;
	braking.open(&tuning);
	defer braking.close();
	run(&coasting.sim, { .throttle = 1.0f }, tuning.step_hz);
	run(&braking.sim, { .throttle = 1.0f }, tuning.step_hz);
	run(&coasting.sim, command::IDLE, tuning.step_hz / 4);
	run(&braking.sim, { .brake = 1.0f }, tuning.step_hz / 4);
	assert(braking.sim.speed() < coasting.sim.speed(), "the brake slows it more than coasting");
}

// The one place a brake reverses is controls.c3's; the simulation passes the car's own speed to it, so a brake held at rest
// backs the car.
fn void a_brake_held_at_rest_backs_the_car() @test
{
	tuning::Tuning tuning = fixtures::read_game_tuning();
	Scene scene;
	scene.open(&tuning);
	defer scene.close();
	frame::Vec3 start = start_of(&scene, &tuning);
	run(&scene.sim, { .brake = 1.0f }, 2 * tuning.step_hz);
	assert(scene.sim.body.current.position.z < start.z - 0.1f, "a brake held at rest moved the car to z %g from %g", scene.sim.body.current.position.z, start.z);
}

fn void the_handbrake_slows_a_rolling_car() @test
{
	tuning::Tuning tuning = fixtures::read_game_tuning();
	Scene free;
	free.open(&tuning);
	defer free.close();
	Scene held;
	held.open(&tuning);
	defer held.close();
	run(&free.sim, { .throttle = 1.0f }, tuning.step_hz);
	run(&held.sim, { .throttle = 1.0f }, tuning.step_hz);
	run(&free.sim, command::IDLE, tuning.step_hz / 2);
	run(&held.sim, { .handbrake = 1.0f }, tuning.step_hz / 2);
	assert(held.sim.speed() < free.sim.speed(), "a pulled handbrake slows a rolling car (%g against %g m/s)", held.sim.speed(), free.sim.speed());
}

// The boundary defends the simulation: a bound lies in the command's range, not in the caller.
fn void out_of_range_commands_are_clamped() @test
{
	tuning::Tuning tuning = fixtures::read_game_tuning();
	Scene full;
	full.open(&tuning);
	defer full.close();
	Scene over;
	over.open(&tuning);
	defer over.close();
	run(&full.sim, { .throttle = 1.0f, .steer = 1.0f }, tuning.step_hz);
	run(&over.sim, { .throttle = 50.0f, .brake = -3.0f, .steer = 9.0f }, tuning.step_hz);
	assert(same_pose(full.sim.body.current, over.sim.body.current), "a throttle of 50 is a throttle of 1");
}

fn void the_handbrake_is_a_lever_from_released_to_pulled() @test
{
	command::Command pulled = { .handbrake = 1.0f };
	assert(command::IDLE.handbrake == 0.0f, "the idle command leaves the handbrake released");
	assert((command::Command) { .throttle = 1.0f }.handbrake == 0.0f, "a command that leaves the handbrake out leaves it released");
	assert(pulled.clamped().handbrake == 1.0f, "a fully pulled lever is kept");
	assert((command::Command) { .handbrake = 0.4f }.clamped().handbrake == 0.4f, "a lever part way is kept");
	assert((command::Command) { .handbrake = 7.0f }.clamped().handbrake == 1.0f, "a lever beyond 1 is 1");
	assert((command::Command) { .handbrake = -2.0f }.clamped().handbrake == 0.0f, "a lever below 0 is 0");
}

fn void the_same_commands_give_a_bit_identical_pose() @test
{
	tuning::Tuning tuning = fixtures::read_game_tuning();
	Scene a;
	a.open(&tuning);
	defer a.close();
	Scene b;
	b.open(&tuning);
	defer b.close();
	for (int i = 0; i < tuning.step_hz; i++)
	{
		command::Command command = { .throttle = i % 7 < 3 ? 1.0f : 0.0f, .brake = i % 11 == 0 ? 0.5f : 0.0f, .steer = 0.5f };
		a.sim.step(command);
		b.sim.step(command);
	}
	assert(same_pose(a.sim.body.current, b.sim.body.current), "two runs of the same commands end at the same pose");
	assert(same_pose(a.sim.body.previous, b.sim.body.previous));
	foreach (i, &wheel : a.sim.wheels) assert(same_pose(wheel.current, b.sim.wheels[i].current), "wheel %d ends at another pose", i);
	frame::Vec3 velocity_a = solid_velocity(&a.sim);
	frame::Vec3 velocity_b = solid_velocity(&b.sim);
	assert(same_bits(widened(velocity_a), widened(velocity_b)));
}

fn frame::Vec3 solid_velocity(sim::Sim* sim)
{
	physics::Vec3 velocity = physics::body_get_linear_velocity(sim.car.chassis);
	return { velocity.x, velocity.y, velocity.z };
}

fn void poses_follow_steps() @test
{
	tuning::Tuning tuning = fixtures::read_game_tuning();
	Scene scene;
	scene.open(&tuning);
	defer scene.close();
	frame::Vec3 start = start_of(&scene, &tuning);
	sim::Sim* sim = &scene.sim;
	assert(same_pose(sim.body.previous, sim.body.current), "before any step the previous and current poses are the placement");
	assert(sim.body.current.position.y == start.y + sim.car.rig.standing_height, "the car is placed its standing height above the start");
	foreach (i, &wheel : sim.wheels) assert(same_pose(wheel.previous, wheel.current), "before any step wheel %d's poses are the placement", i);
	sim.step({ .throttle = 1.0f });
	float after_one = sim.body.current.position.z;
	float wheel_after_one = sim.wheels[0].current.position.z;
	sim.step({ .throttle = 1.0f });
	assert(sim.body.previous.position.z == after_one, "the previous pose is the pose before the latest step");
	assert(sim.wheels[0].previous.position.z == wheel_after_one, "a wheel's previous pose is its pose before the latest step");
}

// The fixture course's one start, turned 30 degrees to the left and launched at 6 m/s.
fn fixtures::CourseTexts turned_and_launched()
{
	return fixtures::fixture_course_texts().mutated("ground.json", "\"yaw_deg\": 0.0, \"speed\": 0.0", "\"yaw_deg\": 30.0, \"speed\": 6.0");
}

const float TURN = 30.0f * (float)math::PI / 180.0f;

// Placed at a start turned 30 degrees: the chassis stands its standing height above the start, turned about up, and each
// wheel at its site turned the same. The turn is worked by hand: forward (0, 0, 1) goes to (sin 30, 0, cos 30), and a site
// (x, y, z) to (x cos 30 + z sin 30, y, z cos 30 - x sin 30).
fn void the_car_is_placed_at_its_start_turned_by_its_yaw() @test
{
	course::Course course;
	defer course.free();
	fixtures::read_course(turned_and_launched(), &course);
	tuning::Tuning tuning = sim_scene::game_tuning_at("start");
	sim::Sim sim = sim_scene::make(&tuning, &course);
	defer sim.destroy();
	frame::Vec3 start = course.starts[0].position;
	frame::Vec3 origin = start + frame::UP * sim.car.rig.standing_height;
	assert(distance(sim.body.current.position, origin) < 0.0001f, "the chassis is placed at %g, %g, %g", sim.body.current.position.x, sim.body.current.position.y, sim.body.current.position.z);
	frame::Vec3 ahead = sim.body.current.rotation.rotate_vec3(frame::FORWARD);
	float sine = 0.5f;
	float cosine = 0.8660254f;
	assert(distance(ahead, { sine, 0.0f, cosine }) < 0.0001f, "the car faces %g, %g, %g, not 30 degrees to the left", ahead.x, ahead.y, ahead.z);
	foreach (i, &wheel : sim.wheels)
	{
		frame::Vec3 site = sim.car.rig.corners[i].wheel.site;
		frame::Vec3 hub = origin + (frame::Vec3) { site.x * cosine + site.z * sine, site.y, site.z * cosine - site.x * sine };
		assert(distance(wheel.current.position, hub) < 0.0001f, "wheel %d is not at its site turned by the yaw", i);
		assert(same_pose(wheel.previous, wheel.current), "wheel %d was placed with a previous pose elsewhere", i);
	}
}

// Launched: the chassis and each wheel go at the start's speed, along its heading, and each tyre turns at that speed over
// its radius in the way it rolls forward, which the wheel's own joint reads back as a positive spin.
fn void the_car_is_launched_at_the_starts_speed() @test
{
	course::Course course;
	defer course.free();
	fixtures::read_course(turned_and_launched(), &course);
	tuning::Tuning tuning = sim_scene::game_tuning_at("start");
	sim::Sim sim = sim_scene::make(&tuning, &course);
	defer sim.destroy();
	assert(math::abs(sim.speed() - 6.0f) < 0.001f, "the car is launched at %g m/s", sim.speed());
	physics::Vec3 v = physics::body_get_linear_velocity(sim.car.chassis);
	assert(math::abs(v.x - 3.0f) < 0.001f && math::abs(v.z - 6.0f * 0.8660254f) < 0.001f && math::abs(v.y) < 0.001f, "the car is launched along its heading, not %g, %g, %g", v.x, v.y, v.z);
	foreach (i, &tyre : sim.car.wheels)
	{
		float spin = tyre.spin();
		float rolling = 6.0f / sim.car.rig.corners[i].wheel.tyre.radius;
		assert(math::abs(spin - rolling) < 0.01f * rolling, "wheel %d spins at %g rad/s, not %g", i, spin, rolling);
	}
}

// A reset puts the car back as the start placed it, at rest, whatever it was doing: five seconds of throttle and steer from
// the launch, then one step with a reset leaves every body within 2 mm of where it was placed, and nothing moving.
fn void a_reset_puts_the_car_back_at_rest() @test
{
	course::Course course;
	defer course.free();
	fixtures::read_course(turned_and_launched(), &course);
	tuning::Tuning tuning = sim_scene::game_tuning_at("start");
	sim::Sim sim = sim_scene::make(&tuning, &course);
	defer sim.destroy();
	pose::Transform placed_body = sim.body.current;
	pose::Transform[4] placed_wheels;
	foreach (i, &wheel : sim.wheels) placed_wheels[i] = wheel.current;
	run(&sim, { .throttle = 1.0f, .steer = 0.7f }, 5 * tuning.step_hz);
	assert(distance(sim.body.current.position, placed_body.position) > 5.0f, "the car did not drive away, so the reset proves nothing");
	sim.step({ .throttle = 1.0f, .steer = 0.7f, .reset = true });
	assert(distance(sim.body.current.position, placed_body.position) < RESET_TOLERANCE, "the chassis is %g m from its placement", distance(sim.body.current.position, placed_body.position));
	assert(sim_scene::angle_between(sim.body.current.rotation, placed_body.rotation) < 0.002f, "the chassis is turned from its placement");
	foreach (i, &wheel : sim.wheels)
	{
		assert(distance(wheel.current.position, placed_wheels[i].position) < RESET_TOLERANCE, "wheel %d is %g m from its placement", i, distance(wheel.current.position, placed_wheels[i].position));
		assert(angular_speed(sim.car.wheels[i].body) < RESET_ANGULAR_SPEED, "wheel %d still turns at %g rad/s", i, angular_speed(sim.car.wheels[i].body));
		assert(linear_speed(sim.car.wheels[i].body) < RESET_LINEAR_SPEED, "wheel %d still moves at %g m/s", i, linear_speed(sim.car.wheels[i].body));
	}
	assert(linear_speed(sim.car.chassis) < RESET_LINEAR_SPEED, "the chassis still moves at %g m/s", linear_speed(sim.car.chassis));
	assert(angular_speed(sim.car.chassis) < RESET_ANGULAR_SPEED, "the chassis still turns at %g rad/s", angular_speed(sim.car.chassis));
	assert(sim.body.previous.position == placed_body.position, "the reset left the chassis's previous pose where it was driving, so it would be drawn sliding");
}

// A command without a reset leaves the car where it drives: the press is the command's alone.
fn void no_reset_leaves_the_car_driving() @test
{
	tuning::Tuning tuning = fixtures::read_game_tuning();
	Scene scene;
	scene.open(&tuning);
	defer scene.close();
	frame::Vec3 start = start_of(&scene, &tuning);
	run(&scene.sim, { .throttle = 1.0f }, 2 * tuning.step_hz);
	assert(scene.sim.body.current.position.z - start.z > 0.5f, "the car did not drive away");
}

// The fixture course with its mover sent along the car's own lane, from 40 m behind the start through it and on at 10 m/s: it
// is on the start (z = -10, as the car's nose is 2 m ahead of it, 12 m behind the mover's nose at 2 s) in the third second.
fn fixtures::CourseTexts mover_through_the_start()
{
	return fixtures::fixture_course_texts().mutated("ground.json", "{ \"position\": [-12.0, 0.52, -10.0], \"speed\": 5.0 }", "{ \"position\": [0.0, 0.52, -40.0], \"speed\": 10.0 }")
		.mutated("ground.json", "{ \"position\": [-12.0, 0.52, 10.0], \"speed\": 2.0 }", "{ \"position\": [0.0, 0.52, 20.0], \"speed\": 10.0 }");
}

// A target keeps no timeline across a reset: the course is put back as it was made, so the car returns to a start no target
// is across. The mover is 3 s along its path from 40 m behind the start, so its box (1 m deep each way) lies on the start
// (z = -40 + 10 * 3 = -10) at 3 s, which is 3 * step_hz steps; a reset taken there puts the mover back at -40 and the car at
// the start, clear of it, where a mover that went on would have been inside the car's chassis (z -12.5 to -7.9).
fn void a_reset_at_the_moment_a_target_crosses_the_start_puts_the_course_back() @test
{
	course::Course course;
	defer course.free();
	fixtures::read_course(mover_through_the_start(), &course);
	tuning::Tuning tuning = sim_scene::game_tuning_at("start");
	sim::Sim sim = sim_scene::make(&tuning, &course);
	defer sim.destroy();
	pose::Transform placed = sim.body.current;
	run(&sim, command::IDLE, 3 * tuning.step_hz);
	float crossing = sim.course.targets[0].pose.current.position.z;
	assert(math::abs(crossing - -10.0f) < 0.1f, "the mover is at z %g at 3 s, not on the start", crossing);
	sim.step({ .reset = true });
	// One step on its path from -40: 10 m/s over a step (1/step_hz s).
	float back = sim.course.targets[0].pose.current.position.z;
	float one_step = (float)(10.0 * sim.step_seconds());
	assert(math::abs(back - (-40.0f + one_step)) < 0.001f, "the mover is at z %g after the reset, not one step (%g m) from -40", back, one_step);
	assert(sim.course.targets[0].pose.previous.position.z < -40.0f + 0.5f * one_step, "the mover's previous pose was not put back with it");
	assert(math::abs(sim.elapsed() - sim.step_seconds()) < 1e-9, "the clock reads %g s after the reset step, not one step", sim.elapsed());
	assert(distance(
		sim.body.current.position,
		placed.position
	) < RESET_TOLERANCE, "the chassis is %g m from its placement: the mover was in the way", distance(sim.body.current.position, placed.position));
	assert(linear_speed(sim.car.chassis) < RESET_LINEAR_SPEED, "the chassis was struck at %g m/s", linear_speed(sim.car.chassis));
}

// Putting the car back leaves no impulse of the drive before it in a joint: the solver starts a step from what a joint last
// applied (wheel_joint.c), Box3D has no call to clear it, and the spin impulse of a wheel driven at full throttle is read back
// as the joint's spin torque. It is large when the car is put back (the test proves it was) and none in the joints made anew.
fn void a_car_put_back_carries_no_joint_impulse_of_the_drive_before() @test
{
	tuning::Tuning tuning = fixtures::read_game_tuning();
	Scene scene;
	scene.open(&tuning);
	defer scene.close();
	run(&scene.sim, { .throttle = 1.0f }, tuning.step_hz);
	foreach (i, &wheel : scene.sim.car.wheels) assert(math::abs(
		physics::wheel_joint_get_spin_torque(wheel.joint)
	) > 10.0f, "wheel %d's joint has no spin torque to clear, so the test proves nothing", i);
	// What recover does of the joints, outside a step, which would give them a new impulse of their own.
	scene.sim.recover();
	foreach (i, &wheel : scene.sim.car.wheels) assert(physics::wheel_joint_get_spin_torque(
		wheel.joint
	) == 0.0f, "wheel %d's joint holds %g N m of the drive before", i, physics::wheel_joint_get_spin_torque(wheel.joint));
}

// A car put back after a hard drive steps within a millimetre of one just made: the contacts it stood in are warm-started
// too, and leave 0.019 mm at the chassis and 0.27 mm at the worst wheel (the rear left) after a second (measured), which Box3D's contact tolerances
// are far over. This is the whole car's closeness; that the joints are clear is the test before it.
fn void a_car_put_back_steps_as_one_just_made_does() @test
{
	course::Course course;
	defer course.free();
	fixtures::read_course(fixtures::fixture_course_texts(), &course);
	tuning::Tuning tuning = sim_scene::game_tuning_at("start");
	sim::Sim fresh = sim_scene::make(&tuning, &course);
	defer fresh.destroy();
	sim::Sim driven = sim_scene::make(&tuning, &course);
	defer driven.destroy();
	run(&driven, { .throttle = 1.0f, .steer = 0.7f }, 3 * tuning.step_hz);
	driven.step({ .reset = true });
	// A second of steps in all, the reset step being the driven car's first.
	run(&fresh, command::IDLE, tuning.step_hz);
	run(&driven, command::IDLE, tuning.step_hz - 1);
	float apart = distance(fresh.body.current.position, driven.body.current.position);
	assert(apart < 0.001f, "the chassis is %g m from where a car just made is after the same steps", apart);
	foreach (i, &wheel : fresh.wheels) assert(distance(
		wheel.current.position,
		driven.wheels[i].current.position
	) < 0.001f, "wheel %d is %g m from one just made", i, distance(wheel.current.position, driven.wheels[i].current.position));
}
