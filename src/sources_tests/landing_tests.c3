// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// W8, the box car dropped level onto flat ground with its wheels hanging free (Goose's landing_tests at d4e4fb3). A landing is
// where a joint's soft constraint and the solver's sub-steps fail first, so each of three heights is dropped at each of three
// constraint frequencies and each of three sub-step counts at 60 Hz: 27 landings. A landing adds no energy: the car never rises
// faster than it fell. The 2.0 m drop at the game's step is the structural check.
//
// It runs on the pinned tyre, with the rest of the drive scenarios, though nothing a landing gates reads the tyre's friction
// (the car lands level on flat ground): the car it drops is the car the others judge.
//
// The Goose claims it confirms or contradicts (L-FPJ7IBNPAAUNB2AN, L-7GPZS5R3EZML2HV3) are that the constraint's hertz from 30 to 120
// changes no landing and that the tyre's sink at 2.0 m follows the step (both measured in `the_hold_hertz_and_the_step_are_measured`,
// never asserted), and that the hub's distance off its joint line is the joint's error (gated as Goose gates the joint's separation).
module darg::sources_tests::landing_tests;

import darg::box_car::car;
import darg::box_car::harness;
import darg::box_car::maths;
import darg::box_car::motion;
import darg::box_car::spec;
import darg::box_car::theory;
import darg::physics;
import darg::sources_tests::box_car_tests;
import std::collections::list;
import std::math;

const float SECONDS = 4.0f;
const float[3] HEIGHTS = { 0.1f, 0.5f, 2.0f };
const float[3] HOLD_HERTZ = { 30.0f, 60.0f, 120.0f };
const int[3] SUB_STEPS = { 2, 4, 8 };
// A landing adds no energy: the car never rises faster than it fell, within this share.
const float ENERGY_SLACK = 1.05f;
// The design's bound on how far a tyre sinks into the ground.
const float MAX_SINK = 0.05f;
// The one cell the bound is relaxed in, which Goose measured: above this height, with more sub-steps than the scenarios' own.
const float TALL_DROP = 1.0f;
const float TALL_SINK = 0.1f;
// How far the chassis may lean over a landing, and how far from level it may rest at the end, in degrees.
const float MAX_LEAN = 30.0f;
const float MAX_TILT = 0.5f;
const float MAX_HEIGHT_ERROR = 0.01f;
const float MAX_SPEED = 0.02f;
const float MAX_SETTLED_SEPARATION = 0.005f;
// What a short drop must keep: the tub off the ground, the travel within its stop, the hub on its joint line.
const float MIN_CLEARANCE = 0.03f;
const float MAX_OVER_UPPER = 0.03f;
const float MAX_PEAK_SEPARATION = 0.03f;

// What a landing left, from the starting state through every step.
struct Landing
{
	int samples;
	int expected; // the starting state and every step
	bool finite;
	float fall; // the speed the car fell at
	float sink; // m the lowest hub stands under the tyre's radius
	float rise; // m/s the chassis's fastest climb
	float height_error; // m the chassis ends off its standing height
	float speed;
	float pitch; // degrees, the chassis's at the end
	float roll;
	float lean; // degrees, the most the chassis's up leaned from the world's
	float settled_separation; // m the hubs end off their joint lines, the worst
	float clearance; // m the tub's lowest corner came to the ground
	float over_upper; // m the wheels' travel went past their upper stop
	float peak_separation; // m the hubs went off their joint lines, the worst
	int chassis_contacts; // wheel-steps in which a tyre pressed its own chassis
}

// The trace of a run: the starting state first, as Goose pushes it before stepping, then each step's.
fn List{harness::Sample} run_from_the_start(harness::Scenario* scenario, int steps)
{
	List{harness::Sample} trace;
	trace.tinit();
	trace.push(scenario.sample());
	foreach (&sample : scenario.run(steps)) trace.push(*sample);
	return trace;
}

// The car of `rig` dropped from `height` under `config`: its wheels hang at the spring's free length, `free_hang` below where
// the loaded car presses them, and the car is released `height` above where its tyres touch.
fn Landing land(car::Rig* rig, harness::Config config, float height)
{
	float hang = theory::free_hang(&rig.spec);
	harness::Scenario scenario = harness::create(rig, config, height + hang, hang);
	defer scenario.destroy();
	spec::Spec* spec = &scenario.rig.spec;
	int steps = scenario.steps_for(SECONDS);
	List{harness::Sample} trace = run_from_the_start(&scenario, steps);

	float upper;
	foreach (&wheel : scenario.car.wheels) upper = math::max(upper, physics::wheel_joint_get_upper_suspension_limit(wheel.joint));

	Landing landing = { .samples = (int)trace.len(), .expected = steps + 1, .finite = true, .fall = theory::fall_speed(spec, height) };
	float lowest_hub = math::FLOAT_MAX;
	float clearance = math::FLOAT_MAX;
	float travel;
	foreach (&sample : trace)
	{
		landing.finite = landing.finite && motion::finite(sample);
		landing.lean = math::max(landing.lean, motion::lean_degrees(sample));
		landing.rise = math::max(landing.rise, sample.velocity.y);
		clearance = math::min(clearance, motion::tub_clearance(spec, sample));
		foreach (i, &state : sample.wheels)
		{
			lowest_hub = math::min(lowest_hub, sample.bodies[i].p.y);
			landing.peak_separation = math::max(landing.peak_separation, state.separation);
			travel = math::max(travel, state.travel);
			if (state.touches_chassis) landing.chassis_contacts++;
		}
	}
	harness::Sample* last = &trace[trace.len() - 1];
	landing.sink = spec.tyre_radius - lowest_hub;
	landing.clearance = clearance;
	landing.over_upper = travel - upper;
	landing.height_error = math::abs(last.chassis.p.y - spec.lift());
	landing.speed = maths::vector(last.velocity).length();
	landing.pitch = math::abs(motion::degrees(motion::pitch(last)));
	landing.roll = math::abs(motion::degrees(motion::roll(last)));
	foreach (&state : last.wheels) landing.settled_separation = math::max(landing.settled_separation, state.separation);
	return landing;
}

// A bound with one end: the quantity measured, and gated not to pass `high`. Never a sentinel standing for the other end.
fn void at_most(String name, float value, float high)
{
	harness::measure(name, value);
	harness::check(string::tformat("%s is at most %g", name, high), value <= high);
}

fn void at_least(String name, float value, float low)
{
	harness::measure(name, value);
	harness::check(string::tformat("%s is at least %g", name, low), value >= low);
}

// A trace that is empty or short of a sample would pass every gate of a maximum taken over it.
fn void the_trace_is_whole(String name, Landing* landing)
{
	harness::check(string::tformat("%sthe trace holds the starting state and every step (%d of %d)", name, landing.samples, landing.expected), landing.samples == landing.expected);
}

// Goose's gates of one landing of the matrix, at the height and sub-steps it ran at.
fn void gate_landing(String name, Landing* landing, float height, int sub_steps)
{
	the_trace_is_whole(name, landing);
	harness::measure(string::tformat("%spredicted speed fallen at", name), landing.fall);
	harness::check(string::tformat("%severy state stays finite", name), landing.finite);
	// The design allowed 5 cm. From 6 m/s, 8 sub-steps at 1/60 s sink the tyre past it, against under a centimetre at 4: more
	// sub-steps are worse here, which is the one tolerated cell (a finding, measured by Goose and here).
	if (height > TALL_DROP && sub_steps > harness::SCENARIO_SUB_STEPS)
	{
		harness::within(string::tformat("%sfinding, design's 5 cm not met: tyre sinks into the ground by", name), landing.sink, 0.0f, TALL_SINK);
	}
	else
	{
		harness::within(string::tformat("%styre sinks into the ground by", name), landing.sink, 0.0f, MAX_SINK);
	}
	harness::within(string::tformat("%sfastest rise as a share of the fall's speed", name), landing.rise / landing.fall, 0.0f, ENERGY_SLACK);
	harness::within(string::tformat("%sheight 4 s on", name), landing.height_error, 0.0f, MAX_HEIGHT_ERROR);
	harness::within(string::tformat("%sspeed 4 s on", name), landing.speed, 0.0f, MAX_SPEED);
	harness::within(string::tformat("%spitch 4 s on, degrees", name), landing.pitch, 0.0f, MAX_TILT);
	harness::within(string::tformat("%sroll 4 s on, degrees", name), landing.roll, 0.0f, MAX_TILT);
	harness::within(string::tformat("%slargest lean of the chassis' up, degrees", name), landing.lean, 0.0f, MAX_LEAN);
	harness::within(string::tformat("%sjoint separation 4 s on", name), landing.settled_separation, 0.0f, MAX_SETTLED_SEPARATION);
	if (height < TALL_DROP)
	{
		at_least(string::tformat("%schassis clearance", name), landing.clearance, MIN_CLEARANCE);
		at_most(string::tformat("%speak travel over the upper limit", name), landing.over_upper, MAX_OVER_UPPER);
		at_most(string::tformat("%speak joint separation", name), landing.peak_separation, MAX_PEAK_SEPARATION);
	}
	else
	{
		harness::measure(string::tformat("%schassis clearance", name), landing.clearance);
		harness::measure(string::tformat("%speak travel over the upper limit", name), landing.over_upper);
		harness::measure(string::tformat("%speak joint separation", name), landing.peak_separation);
	}
	harness::measure(string::tformat("%swheel-steps with a tyre pressing its own chassis", name), (float)landing.chassis_contacts);
}

// One height at every constraint frequency and every sub-step count.
fn void land_from(float height)
{
	@pool()
	{
		box_car_tests::Pinned pinned;
		pinned.open();
		defer pinned.close();
		car::Rig rig = pinned.rig();
		foreach (hertz : HOLD_HERTZ)
		{
			foreach (sub_steps : SUB_STEPS)
			{
				car::Rig soft = rig;
				soft.spec.hold.hertz = hertz;
				harness::Config config = harness::defaults();
				config.world.sub_steps = sub_steps;
				Landing landing = land(&soft, config, height);
				gate_landing(string::tformat("W8 drop %g m, constraint %g Hz, %d sub-steps: ", height, hertz, sub_steps), &landing, height, sub_steps);
			}
		}
	};
}

fn void a_drop_of_a_tenth_of_a_metre_lands_without_gaining_energy() @test => land_from(HEIGHTS[0]);

fn void a_drop_of_half_a_metre_lands_without_gaining_energy() @test => land_from(HEIGHTS[1]);

fn void a_drop_of_two_metres_lands_without_gaining_energy() @test => land_from(HEIGHTS[2]);

// The design's structural check: the 2.0 m drop at the game's step stays finite and upright, no tyre goes through the ground and
// the car stands where it should. The relaxed cell of the matrix does not apply at the finest step.
fn void the_finest_step_survives_the_tallest_drop() @test
{
	@pool()
	{
		box_car_tests::Pinned pinned;
		pinned.open();
		defer pinned.close();
		car::Rig rig = pinned.rig();
		harness::Config config = harness::the_games();
		Landing landing = land(&rig, config, HEIGHTS[2]);
		String name = string::tformat("W8 structural: %g m at the game's step (%d Hz, %d sub-steps): ", HEIGHTS[2], config.world.step_hz, config.world.sub_steps);
		the_trace_is_whole(name, &landing);
		harness::check(string::tformat("%severy state stays finite", name), landing.finite);
		at_most(string::tformat("%sthe tyre sinks into the ground by", name), landing.sink, MAX_SINK);
		harness::within(string::tformat("%slargest lean in degrees", name), landing.lean, 0.0f, MAX_LEAN);
		harness::within(string::tformat("%sheight 4 s on", name), landing.height_error, 0.0f, MAX_HEIGHT_ERROR);
		harness::measure(string::tformat("%srise as a share of the fall's speed", name), landing.rise / landing.fall);
		harness::measure(string::tformat("%speak joint separation", name), landing.peak_separation);
		harness::measure(string::tformat("%schassis clearance", name), landing.clearance);
		harness::measure(string::tformat("%swheel-steps with a tyre pressing its own chassis", name), (float)landing.chassis_contacts);
	};
}

// Goose's claims about the matrix, measured and never asserted: the constraint's hertz from 30 to 120 changes no landing, and the
// tyre's sink at 2.0 m follows the step, more sub-steps sinking it further at 1/60 s and a finer step far less. The spread of each
// figure across the three hertz, for each height and sub-step count, is the most it moved by.
fn void the_hold_hertz_and_the_step_are_measured() @test
{
	@pool()
	{
		box_car_tests::Pinned pinned;
		pinned.open();
		defer pinned.close();
		car::Rig rig = pinned.rig();
		float widest_sink;
		float widest_rise;
		float widest_separation;
		float widest_height;
		foreach (height : HEIGHTS)
		{
			foreach (sub_steps : SUB_STEPS)
			{
				float[2] sink = { math::FLOAT_MAX, 0.0f };
				float[2] rise = { math::FLOAT_MAX, 0.0f };
				float[2] separation = { math::FLOAT_MAX, 0.0f };
				float[2] settled = { math::FLOAT_MAX, 0.0f };
				foreach (hertz : HOLD_HERTZ)
				{
					car::Rig soft = rig;
					soft.spec.hold.hertz = hertz;
					harness::Config config = harness::defaults();
					config.world.sub_steps = sub_steps;
					Landing landing = land(&soft, config, height);
					the_trace_is_whole(string::tformat("W8 claim, %g m, %g Hz, %d sub-steps: ", height, hertz, sub_steps), &landing);
					harness::check(string::tformat("W8 claim, %g m, %g Hz, %d sub-steps: every state stays finite", height, hertz, sub_steps), landing.finite);
					spread(&sink, landing.sink);
					spread(&rise, landing.rise);
					spread(&separation, landing.peak_separation);
					spread(&settled, landing.height_error);
				}
				harness::measure(string::tformat("W8 claim, %g m, %d sub-steps: sink across 30 to 120 Hz, lowest, m", height, sub_steps), sink[0]);
				harness::measure(string::tformat("W8 claim, %g m, %d sub-steps: sink across 30 to 120 Hz, highest, m", height, sub_steps), sink[1]);
				widest_sink = math::max(widest_sink, sink[1] - sink[0]);
				widest_rise = math::max(widest_rise, rise[1] - rise[0]);
				widest_separation = math::max(widest_separation, separation[1] - separation[0]);
				widest_height = math::max(widest_height, settled[1] - settled[0]);
			}
		}
		harness::measure("W8 claim: the most the sink moved across 30 to 120 Hz in any of the 9 height and sub-step cells, m", widest_sink);
		harness::measure("W8 claim: the most the fastest rise moved, m/s", widest_rise);
		harness::measure("W8 claim: the most the peak joint separation moved, m", widest_separation);
		harness::measure("W8 claim: the most the end height's error moved, m", widest_height);

		// The sink at 2.0 m by the step, at the scenarios' own constraint: the sub-steps at 1/60 s, and the game's step.
		foreach (sub_steps : SUB_STEPS)
		{
			harness::Config config = harness::defaults();
			config.world.sub_steps = sub_steps;
			Landing landing = land(&rig, config, HEIGHTS[2]);
			harness::measure(string::tformat("W8 claim: the tyre's sink from %g m at 1/60 s in %d sub-steps, m", HEIGHTS[2], sub_steps), landing.sink);
		}
		harness::Config games = harness::the_games();
		Landing fine = land(&rig, games, HEIGHTS[2]);
		harness::measure(string::tformat("W8 claim: the tyre's sink from %g m at the game's step (1/%d s in %d sub-steps), m", HEIGHTS[2], games.world.step_hz, games.world.sub_steps), fine.sink);
	};
}

// Folds `value` into the lowest and highest seen, `range[0]` and `range[1]`.
fn void spread(float[2]* range, float value)
{
	(*range)[0] = math::min((*range)[0], value);
	(*range)[1] = math::max((*range)[1], value);
}
