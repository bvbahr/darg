// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// W12, the tilt table (Goose's tilt_tests at d4e4fb3): the ground is banked in steps, its left side rising, until the car goes over.
// With the tyres unable to slide, the angle at which it tips is the centre of mass's and the track's, with no tyre model in it, and
// the first stepped angle at which the car is over, as a share of that angle, is gated.
//
// It runs among the sources' tests on the pinned tyre: the tyre cannot slide only because the world mixes its friction with a
// ground's of GRIP, by the product rule, so the figure that matters is the tyre's. The run is at 60 Hz in 4 sub-steps, where Goose
// runs it and the gate matrix places no W12 gate elsewhere.
//
// The claims it confirms or contradicts are the ones in Goose's file, as no learning names W12: that the angle is the mass's, the
// centre's and the track's with no tyre in it (the first angle over against the static angle worked from the rig, and the
// stable angles' drift), that a ground of GRIP leaves the tyres no room to slide, and that a lean past OVER is a car that is over
// for good.
module darg::sources_tests::tilt_tests;

import darg::scenario::fixture;
import darg::scenario::ground;
import darg::scenario::harness;
import darg::scenario::motion;
import darg::scenario::theory;
import darg::scenario::tilt;
import darg::sim::command;
import darg::sim::maths;
import darg::sources_tests::drive_tests;
import darg::sources_tests::rig_tests;
import std::collections::list;
import std::math;

const int STEP_DEGREES = 5;
const int TOP_DEGREES = 55;
const int STABLE_AT = 30;
const float SETTLE = 1.0f;
const float SECONDS = 3.0f;
// Past this the car's up has left the ground's normal: Goose reads it as over for good, which the end lean alone does not show
// (the 50 degree run rolls right over and ends upright, W12's evidence), so the first angle over is the first at which the end
// lean is past it.
const float OVER = 60.0f;
// A ground this grippy cannot slide the tyres: the mixed friction is the tyre's times the ground's.
const float GRIP = 10.0f;
// How finely the supplementary bisection narrows the stepped angle, in degrees (pomar's finer figure, measured and never gated).
const float BISECTED = 0.2f;

const command::Command HANDBRAKE = { .handbrake = 1.0f };

// The car held by its handbrake on ground banked by `degrees`, for SECONDS, the starting state first.
fn tilt::Reading run_bank(fixture::Fixture* fixture, float degrees)
{
	harness::Config config = harness::defaults();
	config.bank = degrees * (float)math::PI / 180.0f;
	config.ground_friction = GRIP;
	harness::Scenario scenario = harness::create_on(fixture, config);
	defer scenario.destroy();
	float[<3>] normal = maths::rotate(harness::ground_frame(&config), motion::UP);
	List{harness::Sample} trace = ground::run_from_start(&scenario, scenario.steps_for(SECONDS), scenario.commands(HANDBRAKE));
	return tilt::read(&trace, normal, config.world.step_hz, SECONDS, SETTLE);
}

// The same, gated: the run must reach its end and stay finite, and what it read is printed.
fn tilt::Reading bank(fixture::Fixture* fixture, float degrees, String name)
{
	tilt::Reading reading = run_bank(fixture, degrees);
	harness::check(string::tformat("%s: the run reaches its %g s", name, SECONDS), reading.complete);
	harness::check(string::tformat("%s: every state stays finite", name), reading.finite);
	harness::measure(string::tformat("%s: lean in degrees", name), reading.lean);
	harness::measure(string::tformat("%s: largest lean of the run in degrees", name), reading.peak);
	harness::measure(string::tformat("%s: drift", name), reading.drift);
	return reading;
}

fn String named(float degrees) => string::tformat("W12 bank %g degrees", degrees);

// W12: stable at 30 degrees with drift under 0.05 m, over by 55, and the first angle over, as a share of the static angle, from
// 0.8 to 1.0.
fn void the_car_tips_over_at_the_geometrys_angle() @test
{
	@pool()
	{
		rig_tests::Pinned pinned;
		pinned.open();
		defer pinned.close();
		fixture::Fixture fixture = pinned.fixture();
		harness::Config config = harness::defaults();
		config.ground_friction = GRIP;
		harness::measure("W12 the tyre's friction", theory::tyre_of(&fixture.rig).friction);
		harness::measure("W12 the friction the world mixes", drive_tests::mixed_friction(&fixture.rig, &config));
		float[TOP_DEGREES / STEP_DEGREES + 1] leans;
		for (int step = 0; step < leans.len; step++)
		{
			int degrees = step * STEP_DEGREES;
			tilt::Reading reading = bank(&fixture, (float)degrees, named((float)degrees));
			leans[step] = reading.lean;
			if (degrees == STABLE_AT)
			{
				harness::check(string::tformat("W12 stable at %d degrees", degrees), reading.lean < OVER);
				harness::within(string::tformat("W12 drift at %d degrees", degrees), reading.drift, 0.0f, 0.05f);
			}
		}
		int step_over = tilt::first_over(&leans, OVER);
		int first_over = step_over == tilt::NONE ? tilt::NONE : step_over * STEP_DEGREES;
		float predicted = motion::degrees(theory::tipping_bank(&fixture.rig));
		harness::measure("W12 static tipping angle in degrees", predicted);
		harness::within("W12 the car tips over by 55 degrees, first angle over in degrees", (float)first_over, 1.0f, (float)TOP_DEGREES);
		harness::within("W12 first angle over, as a share of the static angle", (float)first_over / predicted, 0.8f, 1.0f);
	};
}

// Supplementary, measured and never asserted (pomar's step-then-bisect): the angle the car goes over at, narrowed below the 5
// degree step by halving the bracket from the last stable stepped angle to the first over.
fn void the_tipping_angle_narrowed_below_the_step() @test
{
	@pool()
	{
		rig_tests::Pinned pinned;
		pinned.open();
		defer pinned.close();
		fixture::Fixture fixture = pinned.fixture();
		float stable;
		float over = (float)STEP_DEGREES;
		// The bracket's stable end is measured and not assumed: level ground must itself leave the car stable.
		tilt::Reading level = run_bank(&fixture, 0.0f);
		bool available = level.complete && level.finite && level.lean <= OVER;
		// A run that is short or not finite gives no bracket: what is measured says so and nothing is asserted.
		while (available && over <= (float)TOP_DEGREES)
		{
			tilt::Reading reading = run_bank(&fixture, over);
			available = reading.complete && reading.finite;
			if (!available || reading.lean > OVER) break;
			stable = over;
			over += (float)STEP_DEGREES;
		}
		available = available && over <= (float)TOP_DEGREES;
		while (available && over - stable > BISECTED)
		{
			float middle = 0.5f * (stable + over);
			tilt::Reading reading = run_bank(&fixture, middle);
			available = reading.complete && reading.finite;
			if (!available) break;
			if (reading.lean > OVER)
			{
				over = middle;
			}
			else
			{
				stable = middle;
			}
		}
		if (!available)
		{
			harness::measure("W12 measured, pomar's bisection: bracket unavailable (a run was short, not finite, or no angle was over), 1 for true", 1.0f);
			return;
		}
		harness::measure("W12 measured, pomar's bisection: the car is stable at, degrees", stable);
		harness::measure("W12 measured, pomar's bisection: the car is over at, degrees", over);
		harness::measure("W12 measured, pomar's bisection: the angle over as a share of the static angle", over / motion::degrees(theory::tipping_bank(&fixture.rig)));
	};
}
