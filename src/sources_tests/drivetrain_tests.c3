// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// W2.4 on the 4x4 (Goose's drive_tests at d4e4fb3; D-YTRKL7I4OAIK6FAZ): its engine curve, its gearbox's changes up, reverse, and
// pulling away in first, each against numbers worked by hand from skelly's figures (classic_4x4_golden.json) and never from the
// drivetrain's own functions: idle 700 and redline 5200 rpm, the curve (700, 280), (1800, 360), (3000, 400), (4200, 370),
// (5200, 290) N m, gears 2.9, 1.9, 1.4, 1.0, 0.8, reverse 2.6, and a final drive of 3.5 on each axle's leg of half the drive.
// It runs in its own fixture, the 4x4 on a flat ground at 60 Hz in 4 sub-steps, built from the rig and the seam.
//
// The brakes, the steering and the controls' effect on the car are held here too, since they are the same module's.
module darg::sources_tests::drivetrain_tests;

import darg::physics;
import darg::sim::car;
import darg::sim::content;
import darg::sim::controls;
import darg::sim::drivetrain;
import darg::sim::maths;
import darg::sim::rig;
import darg::sim::wheel;
import darg::sim::world;
import darg::sources_tests::rig_tests;
import std::io;
import std::math;

const int HZ = 60;
const int SUB_STEPS = 4;
const float RUN_SECONDS = 9.0f;
// How long the engine stays at idle revs in first from a standstill, well inside the time it takes.
const float PULL_AWAY_SECONDS = 0.4f;
const float PULL_AWAY_LOW = 0.9f;
const float PULL_AWAY_HIGH = 1.05f;
const String GROUND_SURFACE = "asphalt_dry";

// Skelly's figures, worked by hand: the curve's torque at idle, first's and reverse's ratios, the final drive, each wheel's share
// of the drive, and the revs in rad/s that one rpm is.
const float IDLE_TORQUE = 280.0f;
const float FIRST_RATIO = 2.9f;
const float REVERSE_RATIO = 2.6f;
const float FINAL_DRIVE = 3.5f;
const float WHEEL_SHARE = 0.25f;
const float REDLINE = 5200.0f;
const float RAD_PER_RPM = 0.10471975512f;
const float REVERSE_TOLERANCE = 0.001f;
const float CURVE_TOLERANCE = 0.01f;

const controls::Controls FULL_THROTTLE = { .throttle = 1.0f };

// The friction of the surface a drive's ground has: the course's dry asphalt.
fn float ground_friction()
{
	content::Refusal refusal;
	content::Reader reader = { .document = "surfaces.json", .refusal = &refusal };
	@pool()
	{
		content::Node* root = reader.parse((String)$embed("../../content/course/surfaces.json"))!!;
		foreach (material : reader.array(root, "", "materials", 1, 64)!!.items)
		{
			if (reader.name(material, "materials.", "id")!! == GROUND_SURFACE) return reader.number(material, GROUND_SURFACE, "friction")!!;
		}
	};
	unreachable("the course's surfaces have no %s", GROUND_SURFACE);
}

// A ground long enough to drive nine seconds on, its top at y = 0.
fn void add_road(WorldId world, float friction)
{
	BodyDef ground_def = physics::default_body_def();
	ground_def.body_type = BodyType.STATIC;
	ground_def.position = { 0.0f, -1.0f, 0.0f };
	BodyId ground = physics::create_body(world, &ground_def);
	ShapeDef shape_def = physics::default_shape_def();
	shape_def.base_material.friction = friction;
	BoxHull hull = physics::make_box_hull(20.0f, 1.0f, 600.0f);
	physics::create_hull_shape(ground, &shape_def, &hull.base);
}

// The fixture's world: the game's tuning at 60 Hz in 4 sub-steps, one worker and no sleep.
fn world::Settings settings_of(rig_tests::Pinned* pinned)
{
	world::Settings settings = world::settings(&pinned.game);
	settings.step_hz = HZ;
	settings.sub_steps = SUB_STEPS;
	settings.workers = 1;
	settings.enable_sleep = false;
	return settings;
}

fn bool relative(float a, float b, float share) => math::abs(a - b) <= share * math::abs(b);

fn void the_engines_torque_between_and_past_the_curves_points_is_skellys() @test
{
	@pool()
	{
		rig_tests::Pinned pinned;
		pinned.open();
		defer pinned.close();
		// Between points the curve is straight, and past its ends it holds.
		float[<2>][6] points = { { 500.0f, 280.0f }, { 1250.0f, 320.0f }, { 2400.0f, 380.0f }, { 3600.0f, 385.0f }, { 4700.0f, 330.0f }, { 6000.0f, 290.0f } };
		foreach (point : points)
		{
			float torque = drivetrain::engine_torque(&pinned.rig.drive, point.x);
			assert(math::abs(torque - point.y) < CURVE_TOLERANCE, "the torque at %g rpm is %g N m, by hand %g", point.x, torque, point.y);
		}
	};
}

fn void the_gearbox_changes_up_where_the_curve_says() @test
{
	@pool()
	{
		rig_tests::Pinned pinned;
		pinned.open();
		defer pinned.close();
		rig::Drive* drive = &pinned.rig.drive;
		// The gearbox takes the gear that gives the most torque at its output below the redline. First to fourth each hold to the
		// redline, as the next gear's torque there is less (for 2nd to 3rd, 290 x 1.9 = 551 against 379 x 1.4 = 531 N m); fourth
		// gives way to fifth at 5093.75 rpm, where 706 - 0.08 rpm in fourth meets 0.8 (380 - 0.016 rpm) in fifth. The gearbox's
		// output speed at each change, rpm:
		float[4] changes = { REDLINE / 2.9f, REDLINE / 1.9f, REDLINE / 1.4f, 5093.75f / 1.0f };
		foreach (gear, at : changes)
		{
			float shaft = at * RAD_PER_RPM;
			int below = drivetrain::best_gear(drive, shaft * 0.999f);
			int above = drivetrain::best_gear(drive, shaft * 1.001f);
			assert(below == (int)gear && above == (int)gear + 1, "around %g rpm the gearbox takes %d then %d, not %d then %d", at, below, above, (int)gear, (int)gear + 1);
		}
		// Past fifth's redline it holds fifth.
		int top = drivetrain::best_gear(drive, 2.0f * REDLINE / 0.8f * RAD_PER_RPM);
		assert(top == 4, "past fifth's redline the gearbox takes %d", top);
	};
}

fn void a_reversing_throttle_drives_every_wheel_back_towards_the_redline() @test
{
	@pool()
	{
		rig_tests::Pinned pinned;
		pinned.open();
		defer pinned.close();
		world::Settings settings = settings_of(&pinned);
		WorldId world = world::create(&settings);
		defer physics::destroy_world(world);
		car::Car built = car::build(world, &pinned.rig, &pinned.loaded.assembly, { 0.0f, pinned.rig.standing_height, 0.0f })!!;
		built.apply({ .throttle = -1.0f });
		assert(built.gear == drivetrain::REVERSE, "a reversing throttle puts the gearbox in gear %d", built.gear);
		// The wheels driven backwards towards the redline through reverse and the final drive, at idle torque from a standstill,
		// a quarter of it at each wheel.
		float spin = -REDLINE * RAD_PER_RPM / (REVERSE_RATIO * FINAL_DRIVE);
		float torque = IDLE_TORQUE * REVERSE_RATIO * FINAL_DRIVE * WHEEL_SHARE;
		foreach (corner, &held : built.wheels)
		{
			assert(relative(held.held.spin_speed, spin, REVERSE_TOLERANCE), "corner %d is driven to %g rad/s, by hand %g", corner, held.held.spin_speed, spin);
			assert(relative(held.held.spin_torque, torque, REVERSE_TOLERANCE), "corner %d drives with %g N m, by hand %g", corner, held.held.spin_torque, torque);
		}
		// Placed again, the gearbox is back in first.
		built.place({ 0.0f, pinned.rig.standing_height, 0.0f }, maths::NO_TURN);
		assert(built.gear == 0);
	};
}

// What a drive from rest records.
struct Pull
{
	float speed_at_pull_away;
	int gear_at_pull_away;
	int up;
	int down;
	int last_gear;
	float final_speed;
}

// The full-throttle run of nine seconds on the course's dry asphalt at 60 Hz in 4 sub-steps, the gearbox's changes counted: a
// change that skips a gear is one change.
fn Pull full_throttle_run(rig_tests::Pinned* pinned)
{
	world::Settings settings = settings_of(pinned);
	WorldId world = world::create(&settings);
	defer physics::destroy_world(world);
	add_road(world, ground_friction());
	car::Car built = car::build(world, &pinned.rig, &pinned.loaded.assembly, { 0.0f, pinned.rig.standing_height, 0.0f })!!;
	int pull_away = (int)math::round(PULL_AWAY_SECONDS * (float)HZ);
	int steps = (int)math::round(RUN_SECONDS * (float)HZ);
	Pull pull;
	for (int step = 1; step <= steps; step++)
	{
		built.apply(FULL_THROTTLE);
		world::step(world, &settings);
		if (step > 1 && built.gear > pull.last_gear) pull.up++;
		if (step > 1 && built.gear < pull.last_gear) pull.down++;
		pull.last_gear = built.gear;
		if (step == pull_away)
		{
			pull.speed_at_pull_away = built.speed();
			pull.gear_at_pull_away = built.gear;
		}
	}
	pull.final_speed = built.speed();
	return pull;
}

// The 4x4's engine from a standstill: first gear, the clutch holding the engine at idle, so each wheel gets idle torque through
// first and its leg; then, as the revs rise, the gearbox changes up and never down while the throttle is held.
fn void pulling_away_in_first_holds_the_idle_torques_acceleration_and_the_gearbox_only_changes_up() @test
{
	@pool()
	{
		rig_tests::Pinned pinned;
		pinned.open();
		defer pinned.close();
		rig::Rig* rig = &pinned.rig;
		Pull pull = full_throttle_run(&pinned);

		// A push along the road, worked by hand: four wheels of idle torque through first and the final drive, less the tyres'
		// rolling drag, over the car's mass and what the four wheels' spin takes as inertia.
		wheel::Tyre* tyre = &rig.corners[0].wheel.tyre;
		float torque = IDLE_TORQUE * FIRST_RATIO * FINAL_DRIVE * WHEEL_SHARE;
		float mass = 1687.0f;
		float inertia;
		foreach (&corner : rig.corners) inertia += corner.wheel.tyre.axle_inertia / (corner.wheel.tyre.radius * corner.wheel.tyre.radius);
		float drag = tyre.rolling_resistance * mass * -pinned.game.gravity.y;
		float predicted = (4.0f * torque / tyre.radius - drag) / (mass + inertia);
		float measured = pull.speed_at_pull_away / PULL_AWAY_SECONDS;
		float share = measured / predicted;
		io::printfn("W2.4 predicted acceleration in first at idle torque: %g m/s^2", predicted);
		io::printfn("W2.4 measured acceleration at %g s: %g m/s^2, %g of the prediction (band %g to %g)", PULL_AWAY_SECONDS, measured, share, PULL_AWAY_LOW, PULL_AWAY_HIGH);
		io::printfn("W2.4 speed after %g s at full throttle: %g m/s; changes up %d, down %d, gear at the end %d", RUN_SECONDS, pull.final_speed, pull.up, pull.down, pull.last_gear);
		assert(share >= PULL_AWAY_LOW && share <= PULL_AWAY_HIGH, "pulling away gives %g of the idle-torque prediction, which is %g m/s^2", share, predicted);
		assert(pull.gear_at_pull_away == 0, "at %g s the gearbox is in gear %d", PULL_AWAY_SECONDS, pull.gear_at_pull_away);
		assert(pull.up >= 2 && pull.up <= 4, "the gearbox changed up %d times in %g s", pull.up, RUN_SECONDS);
		assert(pull.down == 0, "the gearbox changed down %d times under a held throttle", pull.down);
	};
}

// At half throttle, with the wheels turning unequally and the revs well off idle, the drivetrain is worked by hand: the driven
// wheels turn at 40, 50, 60 and 70 rad/s through a final drive of 3.5, so the shaft turns at 55 x 3.5 = 192.5 rad/s, which is
// 192.5 x 60 / 2 pi = 1838.2 rpm a unit of ratio. First would be 5330 rpm, over the redline; second is 3492.6 rpm, where the
// curve (3000, 400) to (4200, 370) gives 387.7 N m for 736.6 N m at the output; third is 2573.6 rpm, 385.8 N m for 540 N m. So
// second it is, and each wheel is driven towards the redline through 1.9 x 3.5 with half the throttle's share of 387.7 N m,
// times its gearing and a quarter.
fn void partial_throttle_off_idle_drives_each_wheel_by_the_curve_at_the_present_revs() @test
{
	@pool()
	{
		rig_tests::Pinned pinned;
		pinned.open();
		defer pinned.close();
		rig::Rig* rig = &pinned.rig;
		float[rig::CORNERS] spins = { 40.0f, 50.0f, 60.0f, 70.0f };
		float shaft = 55.0f * FINAL_DRIVE;
		assert(relative(drivetrain::shaft_speed(rig, spins), shaft, 0.00001f), "the shaft turns at %g rad/s", drivetrain::shaft_speed(rig, spins));
		float rpm = shaft * 60.0f / (2.0f * 3.14159265f) * 1.9f;
		float curve = 400.0f - 30.0f * (rpm - 3000.0f) / 1200.0f;
		drivetrain::Answer answer = drivetrain::answer(rig, { .throttle = 0.5f }, spins);
		assert(answer.gear == 1, "the gearbox takes gear %d, by hand second", answer.gear);
		float target = REDLINE * RAD_PER_RPM / (1.9f * FINAL_DRIVE);
		float torque = 0.5f * curve * 1.9f * FINAL_DRIVE * WHEEL_SHARE;
		foreach (corner, command : answer.commands)
		{
			assert(relative(command.spin_speed, target, REVERSE_TOLERANCE), "corner %d is driven to %g rad/s, by hand %g", corner, command.spin_speed, target);
			assert(relative(command.spin_torque, torque, REVERSE_TOLERANCE), "corner %d drives with %g N m, by hand %g", corner, command.spin_torque, torque);
		}
		// A quarter of the throttle gives a quarter of that torque, a third of it a third: the torque follows the pedal.
		drivetrain::Answer light = drivetrain::answer(rig, { .throttle = 0.25f }, spins);
		assert(relative(light.commands[rig::REAR_RIGHT].spin_torque, 0.5f * torque, REVERSE_TOLERANCE), "a quarter throttle drives with %g N m", light.commands[rig::REAR_RIGHT].spin_torque);
	};
}

// A car whose corners differ in everything the drivetrain tells them by (their drive shares, final drives and brakes), driven
// through `Car.apply`, holds each wheel to its own command: a corner given another's would be told the wrong torque.
fn void each_wheel_of_an_uneven_car_holds_its_own_command_through_apply() @test
{
	@pool()
	{
		rig_tests::Pinned pinned;
		pinned.open();
		defer pinned.close();
		rig::Rig uneven = pinned.rig;
		float[rig::CORNERS] shares = { 0.1f, 0.2f, 0.3f, 0.4f };
		float[rig::CORNERS] finals = { 3.0f, 3.5f, 4.0f, 4.5f };
		float[rig::CORNERS] pedals = { 100.0f, 200.0f, 300.0f, 400.0f };
		float[rig::CORNERS] levers = { 0.0f, 50.0f, 0.0f, 150.0f };
		foreach (corner, &held : uneven.corners)
		{
			held.drive_share = shares[corner];
			held.final_drive = finals[corner];
			held.brake = { .pedal = pedals[corner], .handbrake = levers[corner] };
		}
		world::Settings settings = settings_of(&pinned);
		WorldId world = world::create(&settings);
		defer physics::destroy_world(world);
		car::Car built = car::build(world, &uneven, &pinned.loaded.assembly, { 0.0f, uneven.standing_height, 0.0f })!!;

		// From a standstill in first, at three quarters of the throttle: idle torque 280 N m through 2.9 and the corner's own leg.
		built.apply({ .throttle = 0.75f, .steer = 0.4f });
		assert(built.gear == 0);
		rig::Angles angles = uneven.steering_angles(0.4f);
		float[rig::CORNERS] steered = { angles.left, angles.right, 0.0f, 0.0f };
		foreach (corner, &held : built.wheels)
		{
			float gearing = FIRST_RATIO * finals[corner];
			float target = REDLINE * RAD_PER_RPM / gearing;
			float expected = 0.75f * IDLE_TORQUE * gearing * shares[corner];
			assert(relative(held.held.spin_speed, target, REVERSE_TOLERANCE), "corner %d is driven to %g rad/s, by hand %g", corner, held.held.spin_speed, target);
			assert(relative(held.held.spin_torque, expected, REVERSE_TOLERANCE), "corner %d drives with %g N m, by hand %g", corner, held.held.spin_torque, expected);
			assert(relative(
				held.held.steer_angle,
				steered[corner],
				REVERSE_TOLERANCE
			) || (steered[corner] == 0.0f && held.held.steer_angle == 0.0f), "corner %d steers to %g rad", corner, held.held.steer_angle);
		}

		// Braking, a half pedal and a quarter of the lever: each wheel is held at a stop by its own torque.
		built.apply({ .throttle = 1.0f, .brake = 0.5f, .handbrake = 0.25f });
		foreach (corner, &held : built.wheels)
		{
			float expected = 0.5f * pedals[corner] + 0.25f * levers[corner];
			assert(held.held.spin_speed == 0.0f && relative(
				held.held.spin_torque,
				expected,
				REVERSE_TOLERANCE
			), "corner %d is held with %g N m at %g rad/s, by hand %g", corner, held.held.spin_torque, held.held.spin_speed, expected);
		}
	};
}

fn void a_brake_beats_the_throttle_and_the_handbrake_adds_its_torque() @test
{
	@pool()
	{
		rig_tests::Pinned pinned;
		pinned.open();
		defer pinned.close();
		rig::Rig* rig = &pinned.rig;
		float[rig::CORNERS] standing;
		float[rig::CORNERS] pedal = { 900.0f, 900.0f, 850.0f, 850.0f };
		float[rig::CORNERS] lever = { 0.0f, 0.0f, 1700.0f, 1700.0f };
		// Throttle and brake together: every wheel is held at a stop by half the pedal's torque, none is driven.
		drivetrain::Answer braked = drivetrain::answer(rig, { .throttle = 1.0f, .brake = 0.5f }, standing);
		foreach (corner, command : braked.commands)
		{
			assert(command.spin_speed == 0.0f && command.spin_torque == 0.5f * pedal[corner], "corner %d is held with %g N m at %g rad/s", corner, command.spin_torque, command.spin_speed);
		}
		// The handbrake's torque is added to the pedal's, on the wheels that have one.
		drivetrain::Answer both = drivetrain::answer(rig, { .brake = 1.0f, .handbrake = 0.5f }, standing);
		foreach (corner, command : both.commands)
		{
			assert(command.spin_torque == pedal[corner] + 0.5f * lever[corner], "corner %d is held with %g N m", corner, command.spin_torque);
		}
		// With neither pedal, a coasting car turns free.
		drivetrain::Answer coasting = drivetrain::answer(rig, controls::COASTING, standing);
		foreach (corner, command : coasting.commands)
		{
			assert(command.spin_speed == 0.0f && command.spin_torque == 0.0f, "corner %d coasts with %g N m", corner, command.spin_torque);
		}
	};
}

fn void steering_turns_the_front_wheels_by_ackermann_the_left_positive_and_the_rear_not() @test
{
	@pool()
	{
		rig_tests::Pinned pinned;
		pinned.open();
		defer pinned.close();
		rig::Rig* rig = &pinned.rig;
		float[rig::CORNERS] standing;
		drivetrain::Answer left = drivetrain::answer(rig, { .steer = 1.0f }, standing);
		rig::Angles angles = rig.steering_angles(1.0f);
		assert(left.commands[rig::FRONT_LEFT].steer_angle == angles.left && left.commands[rig::FRONT_RIGHT].steer_angle == angles.right);
		// A left lock turns the left wheel, the inner one, the more.
		assert(angles.left > angles.right && angles.right > 0.0f, "a left lock turns the wheels %g and %g rad", angles.left, angles.right);
		assert(left.commands[rig::REAR_LEFT].steer_angle == 0.0f && left.commands[rig::REAR_RIGHT].steer_angle == 0.0f);
		drivetrain::Answer right = drivetrain::answer(rig, { .steer = -1.0f }, standing);
		assert(right.commands[rig::FRONT_LEFT].steer_angle == -angles.right && right.commands[rig::FRONT_RIGHT].steer_angle == -angles.left);
	};
}

fn void the_car_reads_its_speed_along_its_own_nose() @test
{
	@pool()
	{
		rig_tests::Pinned pinned;
		pinned.open();
		defer pinned.close();
		world::Settings settings = settings_of(&pinned);
		WorldId world = world::create(&settings);
		defer physics::destroy_world(world);
		physics::Quat turned = { { 0.0f, math::sin(0.5f * 1.0f), 0.0f }, math::cos(0.5f * 1.0f) };
		car::Car built = car::build(world, &pinned.rig, &pinned.loaded.assembly, { }, turned)!!;
		// Along the nose, which a turn of one radian about up puts at (sin 1, 0, cos 1).
		float[<3>] nose = { math::sin(1.0f), 0.0f, math::cos(1.0f) };
		physics::body_set_linear_velocity(built.chassis, maths::plain(4.0f * nose));
		assert(relative(built.speed(), 4.0f, 0.0001f), "going forward the speed is %g", built.speed());
		physics::body_set_linear_velocity(built.chassis, maths::plain(-2.5f * nose));
		assert(relative(built.speed(), -2.5f, 0.0001f), "reversing the speed is %g", built.speed());
	};
}
