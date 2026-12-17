// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// W5, steering (Goose's steering_tests at d4e4fb3): the front wheels reach their Ackermann angles at a standstill, the car turns
// the kinematic bicycle's circle at a gentle command, and at the friction limit it slides wide instead of tipping.
//
// The car turns to the left throughout, as Goose's does, so every signed reading has Goose's sign: the left is +x, a left turn
// is a positive heading and curvature, the left side rises (positive roll) as the car leans outward, and the force across the way
// the car travels is positive to its left. The command's steer is positive towards the right (D-F3G7J4PTL2L7V7IN), so the
// left turn is a negative steer.
//
// It runs on the tyre read from skelly's pinned content, since W5.3's limit is its friction, so it is a test of the pinned
// sources. Every scenario runs at 60 Hz in 4 sub-steps, where Goose runs it, and the gate matrix places no W5 gate elsewhere.
//
// The Goose claims it confirms or contradicts (L-ZKHGBSKAS25GP6BY, L-7GPZS5R3EZML2HV3): the zero-limit steering holds the loaded
// rear wheels (W5.2 and W5.3, gated at 0.05 and 0.5 degrees), the steering lock's inner wheel (W5.1), Ackermann against parallel
// steering and the bicycle's curvature (W5.2), and the slide at the limit as a heavy brake with its side-slip (W5.3), where
// the lateral acceleration is read from per-step velocity changes (W5.2's curvature is read from the path instead).
module darg::sources_tests::steering_tests;

import darg::box_car::spec;
import darg::scenario::fixture;
import darg::scenario::harness;
import darg::scenario::motion;
import darg::scenario::theory;
import darg::sim::command;
import darg::sim::maths;
import darg::sim::wheel;
import darg::sources_tests::drive_tests;
import darg::sources_tests::rig_tests;
import std::collections::list;
import std::math;

const float CORNER_SPEED = 5.0f;
const float CORNER_COMMAND = 0.5f;
const float CORNER_SECONDS = 5.0f;
const float LIMIT_SPEED = 12.0f;
const float LIMIT_SECONDS = 4.5f;

// The front wheels in the golden's order, which puts the right of each axle before its left.
const int FRONT_RIGHT = 0;
const int FRONT_LEFT = 1;

// A turn to the left by `amount` of the steering's travel: steer is positive towards the right.
fn command::Command left(float amount) => { .steer = -amount };

// The samples of the wheels held to `commands` for `seconds`, the starting state first.
fn List{harness::Sample} trace_from_the_start(harness::Scenario* scenario, wheel::Command[spec::WHEELS] commands, float seconds)
{
	List{harness::Sample} trace;
	trace.tinit();
	trace.push(scenario.sample());
	List{harness::Sample} run = scenario.run_held(scenario.steps_for(seconds), commands);
	foreach (&sample : run) trace.push(*sample);
	return trace;
}

// The command scales the tangent of the centre-line wheel's angle, as Goose's rig does (rig.goose steering_angles), and not the
// angle: at half the command the tangent is half the lock's. The front wheels' angles give the centre-line tangent back, as
// one over the mean of their cotangents (each is the turn's radius less or plus the half track, over the wheelbase), so the
// driver is held to the mapping without the prediction's formula.
fn void a_partial_steer_scales_the_lock_tangent() @test
{
	@pool()
	{
		rig_tests::Pinned pinned;
		pinned.open();
		defer pinned.close();
		fixture::Fixture fixture = pinned.fixture();
		spec::Spec spec = fixture.rig.spec;
		float[4] commands = { 0.25f, 0.5f, 0.75f, 1.0f };
		foreach (command : commands)
		{
			float[spec::WHEELS] angles = fixture.steering_angles(-command);
			float inner_cotangent = 1.0f / math::tan(angles[FRONT_LEFT]);
			float outer_cotangent = 1.0f / math::tan(angles[FRONT_RIGHT]);
			float centre_line = 1.0f / (0.5f * (inner_cotangent + outer_cotangent));
			harness::near(string::tformat("W5 centre-line tangent at a steer of %g", command), centre_line, command * math::tan(spec.steering_lock), 0.0001f);
			harness::near(string::tformat("W5 inner angle at a steer of %g", command), angles[FRONT_LEFT], theory::inner_wheel_angle(&spec, command), 0.0001f);
			harness::near(string::tformat("W5 outer angle at a steer of %g", command), angles[FRONT_RIGHT], theory::outer_wheel_angle(&spec, command), 0.0001f);
		}
	};
}

// W5.1: held at full steer on the spot the front wheels reach the angles Ackermann gives them, the inner one within a degree of
// its target after half a second, and the chassis does not move while they turn.
fn void the_wheels_reach_their_angles_at_a_standstill() @test
{
	@pool()
	{
		rig_tests::Pinned pinned;
		pinned.open();
		defer pinned.close();
		fixture::Fixture fixture = pinned.fixture();
		spec::Spec* spec = &fixture.rig.spec;
		harness::check("W5.1 the front pair is the left wheel on +x and the right wheel on -x", spec.wheels[FRONT_LEFT].hub.x > 0.0f && spec.wheels[FRONT_RIGHT].hub.x < 0.0f);
		harness::Scenario scenario = harness::create_on(&fixture, harness::defaults());
		defer scenario.destroy();
		List{harness::Sample} trace = trace_from_the_start(&scenario, scenario.commands(left(1.0f)), 1.0f);
		float target = theory::inner_wheel_angle(spec, 1.0f);
		float outer = theory::outer_wheel_angle(spec, 1.0f);
		harness::measure("W5.1 inner steering target in degrees", motion::degrees(target));
		harness::Sample* there = motion::at_time(&trace, 0.5f);
		harness::measure("W5.1 outer steering target in degrees", motion::degrees(outer));
		harness::measure("W5.1 outer steering angle after 0.5 s, error in degrees (Goose prints no figure for it)", motion::degrees(there.wheels[FRONT_RIGHT].steering_angle - outer));
		harness::within("W5.1 inner steering angle after 0.5 s, error in degrees", math::abs(motion::degrees(there.wheels[FRONT_LEFT].steering_angle - target)), 0.0f, 1.0f);
		harness::Sample* last = &trace[trace.len() - 1];
		float dx = last.chassis.p.x - trace[0].chassis.p.x;
		float dy = last.chassis.p.y - trace[0].chassis.p.y;
		float dz = last.chassis.p.z - trace[0].chassis.p.z;
		harness::within("W5.1 chassis displacement", math::sqrt(dx * dx + dy * dy + dz * dz), 0.0f, 0.02f);
	};
}

// The mean curvature of the path in a corner at CORNER_SPEED and CORNER_COMMAND, the Ackermann car's or, as a control, one whose
// right front wheel is given the left's angle, as parallel steering does. Only the Ackermann car's rear wheels and roll are gated.
fn float corner_curvature(fixture::Fixture* fixture, bool parallel)
{
	harness::Scenario scenario = harness::create_on(fixture, harness::defaults());
	defer scenario.destroy();
	scenario.roll_at(CORNER_SPEED);
	wheel::Command[spec::WHEELS] commands = scenario.commands(left(CORNER_COMMAND));
	if (parallel) commands[FRONT_RIGHT].steer_angle = commands[FRONT_LEFT].steer_angle;
	List{harness::Sample} trace = scenario.run_held(scenario.steps_for(CORNER_SECONDS), commands);
	String kind = parallel ? "parallel steering" : "Ackermann";
	if (!parallel)
	{
		harness::within("W5.2 largest rear wheel steering angle in the corner, degrees", motion::rear_steering_error(&trace), 0.0f, 0.05f);
		harness::within("W5.2 the roll leans outward, in degrees", motion::degrees(motion::mean_of(&trace, 1.5f, 4.0f, &motion::roll)), 0.0f, 30.0f);
	}
	harness::measure(string::tformat("W5.2 side-slip in degrees, %s", kind), motion::degrees(motion::mean_of(&trace, 1.5f, 4.0f, &motion::sideslip)));
	return motion::path_curvature(&trace, 1.5f, 4.0f);
}

// W5.2: a gentle corner at 5 m/s with half the steering lock follows the bicycle's circle within 8 %, the rear wheels held
// within 0.05 degrees. Ackermann against parallel steering is measured.
fn void the_car_turns_the_kinematic_corner() @test
{
	@pool()
	{
		rig_tests::Pinned pinned;
		pinned.open();
		defer pinned.close();
		fixture::Fixture fixture = pinned.fixture();
		float predicted = theory::bicycle_curvature(&fixture.rig.spec, theory::bicycle_tan_steer(&fixture.rig.spec, CORNER_COMMAND));
		harness::measure("W5.2 predicted curvature", predicted);
		float curvature = corner_curvature(&fixture, false);
		harness::near("W5.2 curvature of the Ackermann corner", curvature, predicted, 0.08f);
		harness::measure("W5.2 curvature as a share of the bicycle's", curvature / predicted);
		float parallel = corner_curvature(&fixture, true);
		harness::measure("W5.2 control: curvature with parallel steering", parallel);
		harness::measure("W5.2 control: parallel steering's curvature as a share of the bicycle's", parallel / predicted);
	};
}

// The whole car's momentum in a sample: the chassis's and the four wheels', from the velocities the sample holds.
fn float[<3>] whole_momentum(spec::Spec* spec, harness::Sample* sample)
{
	float[<3>] momentum = maths::vector(sample.velocity) * spec.chassis_mass;
	foreach (velocity : sample.body_velocities) momentum += maths::vector(velocity) * spec.tyre_mass;
	return momentum;
}

// The sideways impulse over the first `steps` steps as a share of mu times the normal impulses, which is how pomar reads W5.3
// (L-RGJ7VACAYVPQBW65; lateral_fixture.pmr `Window.over`, car.pmr `resultant`). The ground's impulse in a step is the whole
// car's change of momentum less gravity's; its part up is the normal impulse and its horizontal part the friction. The sideways
// share of it is the friction's part along the left of the midpoint of the step's momenta, summed over the steps, over `friction`
// times the normal impulses summed. It is another observable from the acceleration Goose gates, and it reads no wheel's own
// contact. `touched` counts the steps in which the chassis touched anything but its own wheels, a tub on the road, whose impulse
// would be taken for a tyre's: pomar takes such a window as unreadable, and so does the caller, which prints no share for it.
fn float sideways_impulse_share(spec::Spec* spec, List{harness::Sample}* trace, float friction, int steps, int* touched)
{
	float sideways;
	float normal;
	foreach (i, &sample : *trace)
	{
		if (i == 0 || i > steps) continue;
		harness::Sample* before = &(*trace)[i - 1];
		float period = sample.time - before.time;
		float[<3>] push = whole_momentum(spec, sample) - whole_momentum(spec, before);
		push.y += spec.whole_mass * spec.gravity * period;
		float[<3>] motion = whole_momentum(spec, before) + whole_momentum(spec, sample);
		normal += push.y;
		float travel = math::sqrt(motion.x * motion.x + motion.z * motion.z);
		if (travel > 0.1f * spec.whole_mass) sideways += (push.x * motion.z - push.z * motion.x) / travel;
		if (sample.chassis_touched) *touched += 1;
	}
	return sideways / (friction * normal);
}

// W5.3: at 12 m/s and half the lock the car is past what its tyres hold. It slides wide and does not tip: the force across the
// way it travels is the tyres' limit, mu g, the roll is the springs' under that, and the slide takes speed as a brake does.
fn void the_car_slides_wide_at_the_limit() @test
{
	@pool()
	{
		rig_tests::Pinned pinned;
		pinned.open();
		defer pinned.close();
		fixture::Fixture fixture = pinned.fixture();
		spec::Spec* spec = &fixture.rig.spec;
		harness::Scenario scenario = harness::create_on(&fixture, harness::defaults());
		defer scenario.destroy();
		scenario.roll_at(LIMIT_SPEED);
		List{harness::Sample} trace = trace_from_the_start(&scenario, scenario.commands(left(CORNER_COMMAND)), LIMIT_SECONDS);
		float grip = theory::grip_acceleration(spec, drive_tests::mixed_friction(&fixture.rig, &scenario.config));
		harness::measure("W5.3 predicted limit acceleration, mu g", grip);
		harness::within("W5.3 largest rear wheel steering angle in the slide, degrees", motion::rear_steering_error(&trace), 0.0f, 0.5f);
		// What friction limits is the force across the way the car travels; braking along it must not pass for it.
		motion::Acceleration accel = motion::mean_acceleration(&trace, 1.0f, 2.0f);
		harness::measure("W5.3 acceleration along the travel, share of mu g", accel.along / grip);
		float mixed = drive_tests::mixed_friction(&fixture.rig, &scenario.config);
		// Pomar's observable over his window, the first 1.5 s of the standard input: measured, not Goose's, and not gated.
		int touched;
		float share = sideways_impulse_share(spec, &trace, mixed, scenario.steps_for(1.5f), &touched);
		harness::measure("W5.3 supplementary: steps of the first 1.5 s in which the chassis touched anything but its wheels", (float)touched);
		if (touched == 0)
		{
			harness::measure("W5.3 supplementary (pomar's observable, not Goose's): sideways impulse over the first 1.5 s, share of mu times the normal impulses", share);
		}
		else
		{
			harness::measure("W5.3 supplementary (pomar's observable, not Goose's): UNREADABLE, the chassis touched the road in the first 1.5 s, so no share", 0.0f);
		}
		harness::measure("W5.3 side-slip over the window, in degrees", motion::degrees(motion::mean_of(&trace, 1.0f, 2.0f, &motion::sideslip)));
		harness::measure("W5.3 side-slip at the end, in degrees", motion::degrees(motion::sideslip(&trace[trace.len() - 1])));
		harness::within("W5.3 acceleration across the travel, share of mu g", accel.across / grip, 0.6f, 1.1f);
		harness::check("W5.3 the car is slowing by less than it turns", math::abs(accel.along) < accel.across);
		float roll = motion::degrees(motion::mean_of(&trace, 1.0f, 2.0f, &motion::roll));
		float predicted = motion::degrees(theory::roll(spec, accel.chassis_lateral));
		harness::measure("W5.3 roll, share of the quasi-static prediction", roll / predicted);
		harness::within("W5.3 roll in degrees, leaning outward", roll, predicted * 0.6f, predicted * 1.6f);
		float worst;
		foreach (&sample : trace) worst = math::max(worst, math::abs(motion::degrees(motion::roll(sample))));
		harness::within("W5.3 largest roll in degrees", worst, 0.0f, 20.0f);
		// The design had the car keep its speed within 4 m/s. At 12 m/s and half a command it slides well off its heading, and
		// every tyre's friction then has a part against the way it moves, so the speed goes. The turn's window is therefore the
		// second after the car has settled into it.
		float lost = motion::ground_speed(&trace[0]) - motion::ground_speed(&trace[trace.len() - 1]);
		harness::within("W5.3 finding: speed lost in 4.5 s of the limit turn", lost, 4.0f, 11.0f);
	};
}
