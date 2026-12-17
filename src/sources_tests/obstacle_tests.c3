// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// W11, obstacles thinner than a step's travel (Goose's obstacle_tests at d4e4fb3): at 25 m/s a sub-step of 1/240 s carries the car
// 0.10 m, twice a 0.05 m wall's thickness, so the car stays on the near side only if continuous collision catches it. A 0.02 m
// strip is crossed at that speed, and a 0.25 m step met at 8 m/s ends in one of the bounded ways its checks name.
//
// It runs on the tyre read from skelly's pinned content: the strip and the step are crossed on its grip. The car is the box car,
// whose tub is the chassis (the owner's ruling on question 2a): its front face stands ahead of the front tyres, which Goose's
// 4x4's body does not, so a tyre's reach is read beside the tub's lead (`theory::tub_lead`).
//
// The Goose claim it confirms or contradicts (L-FPJ7IBNPAAUNB2AN): into a 0.05 m wall at 25 m/s with continuous collision on
// nothing passes the far face, with it off the chassis ends past it while the tyres stay inside, and on a 0.25 m step it keeps
// the deepest tyre at a few millimetres against several centimetres.
module darg::sources_tests::obstacle_tests;

import darg::box_car::car;
import darg::box_car::documents;
import darg::box_car::fenders;
import darg::box_car::obstacle;
import darg::box_car::spec;
import darg::physics;
import darg::scenario::harness;
import darg::scenario::motion;
import darg::scenario::theory;
import darg::sources_tests::box_car_tests;
import std::collections::list;
import std::math;

const float WALL_SPEED = 25.0f;
const float WALL_AT = 20.0f;
const float WALL_HALF = 0.025f;
const float STRIP_HEIGHT = 0.02f;
const float STRIP_HALF_DEPTH = 0.05f;
const float STEP_SPEED = 8.0f;
const float STEP_HEIGHT = 0.25f;
const float STEP_DEPTH = 20.0f;
const float SECONDS = 4.0f;
// A slow climb takes longer than a crossing, and a car thrown back off the step coasts for several seconds (about 6.4 s at
// MAX_REBOUND under rolling drag) before it rests: the run lasts long enough to see it settle.
const float STEP_SECONDS = 14.0f;
const float OBSTACLE_FRICTION = 1.0f;
const sz REAR_LEFT = 3;

fn String label(String name, String what) => string::tformat("%s%s", name, what);

// The Goose scenario's defaults, with continuous collision as asked.
fn harness::Config config_of(bool continuous, harness::Config base = harness::defaults())
{
	harness::Config config = base;
	config.world.enable_continuous = continuous;
	return config;
}

// A box car under `config` with the fender probes on its chassis, rolling at `speed`.
fn harness::Scenario rolling(car::Rig* rig, fenders::Fenders* probes, harness::Config config, float speed)
{
	harness::Scenario scenario = harness::create(rig, config);
	probes.attach(scenario.car.chassis, &rig.spec);
	scenario.roll_at(speed);
	return scenario;
}

// ---- W11.1: the wall ----

fn void hits_a_wall(car::Rig* rig, fenders::Fenders* probes, bool continuous)
{
	spec::Spec* spec = &rig.spec;
	String name = string::tformat("W11.1 wall %g m thick at %g m/s, continuous %s: ", 2.0f * WALL_HALF, WALL_SPEED, continuous ? "on" : "off");
	harness::Scenario scenario = rolling(rig, probes, config_of(continuous), WALL_SPEED);
	defer scenario.destroy();
	BodyId wall = scenario.add_slab({ 0.0f, 1.5f, WALL_AT }, { 5.0f, 1.5f, WALL_HALF }, OBSTACLE_FRICTION);
	float travel = theory::sub_step_travel(WALL_SPEED, scenario.config.world.step_hz, scenario.config.world.sub_steps);
	harness::measure(label(name, "predicted: the car's travel in one sub-step"), travel);
	harness::check(label(name, "the wall is thinner than a sub-step's travel, so only continuous collision can stop the car"), travel > 2.0f * WALL_HALF);
	harness::measure(label(name, "predicted: the tub's front ahead of the front tyres'"), theory::tub_lead(spec));
	obstacle::Run run = obstacle::drive(&scenario, wall, SECONDS);
	harness::Sample[] trace = run.trace.array_view();
	harness::check(label(name, "the run is whole and lasts its seconds"), motion::contiguous(trace, scenario.config.world.step_hz, SECONDS));
	harness::Sample* last = &trace[trace.len - 1];
	obstacle::Reach reach = obstacle::reach_of(spec, probes, trace);
	float near = WALL_AT - WALL_HALF;
	float far = WALL_AT + WALL_HALF;
	harness::check(label(name, "every state stays finite"), obstacle::all_finite(trace));
	harness::check(label(name, "the car reaches the wall and presses on it"), run.pressed);
	harness::measure(label(name, "chassis' furthest reach past the wall's near face"), reach.chassis_max - near);
	harness::measure(label(name, "tyres' furthest reach past the wall's near face"), reach.tyre_max - near);
	harness::measure(label(name, "chassis' reach past the near face at the end"), reach.chassis_end - near);
	harness::measure(label(name, "tyres' reach past the near face at the end"), reach.tyre_end - near);
	harness::measure(label(name, "forward speed after"), last.velocity.z);
	harness::measure(label(name, "finding: furthest forward a wheel gets of the tub from where it started, m"), obstacle::largest_slide_forward(trace));
	harness::measure(label(name, "finding: largest joint separation, an unsigned magnitude, m"), obstacle::largest_separation(trace));
	if (continuous)
	{
		// Stopped by the wall: neither the chassis nor a tyre gets past its far face, both did reach it, and they rest short of
		// it, slow over the ground.
		harness::measure(label(name, "predicted: chassis' furthest reach past the far face, stopped at the near face"), near - far);
		harness::measure(label(name, "predicted: tyres' furthest reach past the near face, if the wheels held to the stopped tub"), -theory::tub_lead(spec));
		harness::within(label(name, "chassis' furthest reach past the far face"), reach.chassis_max - far, -100.0f, 0.0f);
		harness::within(label(name, "tyres' furthest reach past the far face"), reach.tyre_max - far, -100.0f, 0.0f);
		harness::within(label(name, "tyres' furthest reach, short of the near face"), reach.tyre_max - near, -0.1f, 0.05f);
		harness::within(label(name, "tyres' reach past the near face at the end"), reach.tyre_end - near, -1.0f, 0.05f);
		harness::within(label(name, "chassis' reach past the near face at the end"), reach.chassis_end - near, -1.0f, 0.05f);
		harness::within(label(name, "ground speed at the end"), motion::ground_speed(last), 0.0f, 5.0f);
	}
	else
	{
		// The control: without continuous collision the chassis goes through the wall at 60 Hz, by more than TUNNELLED, while
		// the tyres still do not get through.
		float past = reach.chassis_max - far;
		harness::measure(label(name, "control: chassis' furthest reach past the far face"), past);
		harness::check(string::tformat("%scontrol: the chassis passes the far face by more than %g m", name, obstacle::TUNNELLED), past > obstacle::TUNNELLED);
		harness::within(label(name, "control: chassis' furthest reach past the far face, within reason"), past, obstacle::TUNNELLED, 100.0f);
		harness::within(label(name, "tyres' furthest reach past the far face"), reach.tyre_max - far, -100.0f, 0.0f);
	}
}

fn void a_wall_stops_the_car_with_continuous_collision() @test
{
	@pool()
	{
		box_car_tests::Pinned pinned;
		pinned.open();
		defer pinned.close();
		car::Rig rig = pinned.rig();
		fenders::Fenders probes = documents::the_fenders();
		hits_a_wall(&rig, &probes, true);
	};
}

fn void a_wall_lets_the_chassis_through_without_it() @test
{
	@pool()
	{
		box_car_tests::Pinned pinned;
		pinned.open();
		defer pinned.close();
		car::Rig rig = pinned.rig();
		fenders::Fenders probes = documents::the_fenders();
		hits_a_wall(&rig, &probes, false);
	};
}

// ---- W11.2: the strip ----

// The strip crossed under `config`, and the forward speed after it as a share of before.
fn float crosses_a_strip(car::Rig* rig, fenders::Fenders* probes, harness::Config config, String rate)
{
	spec::Spec* spec = &rig.spec;
	String name = string::tformat("W11.2 strip %g m high at %g m/s, %s: ", STRIP_HEIGHT, WALL_SPEED, rate);
	harness::Scenario scenario = rolling(rig, probes, config_of(true, config), WALL_SPEED);
	defer scenario.destroy();
	BodyId strip = scenario.add_slab({ 0.0f, 0.5f * STRIP_HEIGHT, WALL_AT }, { 5.0f, 0.5f * STRIP_HEIGHT, STRIP_HALF_DEPTH }, OBSTACLE_FRICTION);
	obstacle::Run run = obstacle::drive(&scenario, strip, SECONDS);
	harness::Sample[] trace = run.trace.array_view();
	harness::check(label(name, "the run is whole and lasts its seconds"), motion::contiguous(trace, scenario.config.world.step_hz, SECONDS));
	harness::Sample* last = &trace[trace.len - 1];
	harness::check(label(name, "every state stays finite"), obstacle::all_finite(trace));
	harness::check(label(name, "the tyres press on the strip"), run.pressed);
	harness::within(label(name, "the rear wheels are past the strip"), last.bodies[REAR_LEFT].p.z, WALL_AT + 1.0f, 1000.0f);
	// How much of what is lost the tyres' rolling drag would take over the run on flat ground (finding).
	float rolled = last.velocity.z + theory::coast_deceleration(spec) * last.time;
	harness::measure(label(name, "predicted: forward speed after, flat ground, as a share"), theory::coast_share(spec, WALL_SPEED, last.time));
	harness::measure(label(name, "finding: forward speed after, rolling drag put back, as a share"), rolled / WALL_SPEED);
	harness::within(label(name, "lean of the chassis' up at the end, degrees"), motion::lean_degrees(last.chassis), 0.0f, 10.0f);
	return last.velocity.z / WALL_SPEED;
}

fn void a_strip_is_crossed_with_its_speed_kept_at_the_games_step() @test
{
	@pool()
	{
		box_car_tests::Pinned pinned;
		pinned.open();
		defer pinned.close();
		car::Rig rig = pinned.rig();
		fenders::Fenders probes = documents::the_fenders();
		// The strip's speed is held at the game's step; at 60 Hz the tyres' sink costs more of it (W2.5), measured.
		harness::measure("W11.2 strip at 60 Hz: forward speed after, as a share", crosses_a_strip(&rig, &probes, harness::defaults(), "60 Hz"));
		harness::within("W11.2 strip at the game's step: forward speed after, as a share", crosses_a_strip(&rig, &probes, harness::the_games(), "the game's step"), 0.8f, 1.05f);
	};
}

// ---- W11.3: the step ----

fn void meets_a_step(car::Rig* rig, fenders::Fenders* probes, bool continuous)
{
	spec::Spec* spec = &rig.spec;
	String name = string::tformat("W11.3 step %g m at %g m/s, continuous %s: ", STEP_HEIGHT, STEP_SPEED, continuous ? "on" : "off");
	harness::Scenario scenario = rolling(rig, probes, config_of(continuous), STEP_SPEED);
	defer scenario.destroy();
	obstacle::Step step = { .centre = { 0.0f, 0.5f * STEP_HEIGHT, WALL_AT + STEP_DEPTH }, .half = { 5.0f, 0.5f * STEP_HEIGHT, STEP_DEPTH } };
	BodyId slab = scenario.add_slab(step.centre, step.half, OBSTACLE_FRICTION);
	harness::measure(label(name, "predicted: the step's share of the car's kinetic energy to lift the car over it"), theory::climb_energy_share(STEP_HEIGHT, STEP_SPEED, spec.gravity));
	harness::measure(label(name, "predicted: the tub's underside over level ground, against the step's height"), theory::tub_height(spec));
	obstacle::Run run = obstacle::drive(&scenario, slab, STEP_SECONDS);
	harness::Sample[] trace = run.trace.array_view();
	int step_hz = scenario.config.world.step_hz;
	harness::check(label(name, "the run is whole and lasts long enough to settle"), motion::contiguous(trace, step_hz, STEP_SECONDS));
	harness::Sample* last = &trace[trace.len - 1];
	float inside = obstacle::deepest_in_box(spec, trace, step.centre, step.half);
	obstacle::Ending end = obstacle::ending(spec, probes, trace, step_hz, &step, STEP_SPEED);
	harness::check(label(name, "every state stays finite"), obstacle::all_finite(trace));
	harness::check(label(name, "the car reaches the step and presses on it"), run.pressed);
	harness::check(label(name, "the car climbs it, hangs on it, stands against it or rebounds within bounds"), end.climbed || end.hung || end.arrested || end.rebounded);
	harness::measure(label(name, "climbed, hung, arrested, rebounded"), (end.climbed ? 1000.0f : 0.0f) + (end.hung ? 100.0f : 0.0f) + (end.arrested ? 10.0f : 0.0f) + (end.rebounded ? 1.0f : 0.0f));
	harness::measure(label(name, "settled, facing the way it came, thrown back within bounds"), end.standing ? 1.0f : 0.0f);
	harness::measure(label(name, "fastest back off the step, as a share of the speed it came at"), end.rebound / STEP_SPEED);
	harness::measure(string::tformat("%sfastest over the ground in the last %g s", name, obstacle::SETTLE_SECONDS), end.settle);
	harness::measure(label(name, "furthest rolled back from its furthest forward, m"), end.rolled_back);
	harness::measure(label(name, "the furthest a rebound may roll back, m"), end.rollback);
	harness::measure(label(name, "ground speed at the end"), motion::ground_speed(last));
	harness::measure(label(name, "tyres' furthest reach past the step's face"), obstacle::reach_of(spec, probes, trace).tyre_max - step.face());
	harness::measure(label(name, "front of the car past the step's face at the end"), end.front);
	harness::within(label(name, "lean of the chassis' up at the end, degrees"), motion::lean_degrees(last.chassis), 0.0f, 30.0f);
	if (continuous)
	{
		harness::within(label(name, "deepest a tyre sinks into the step"), inside, -100.0f, 0.05f);
	}
	else
	{
		// Finding: the design's 0.05 m is not met without continuous collision.
		harness::within(label(name, "finding, design's 0.05 m not met: deepest a tyre sinks into the step"), inside, -100.0f, 0.12f);
	}
}

fn void a_step_is_met_with_continuous_collision() @test
{
	@pool()
	{
		box_car_tests::Pinned pinned;
		pinned.open();
		defer pinned.close();
		car::Rig rig = pinned.rig();
		fenders::Fenders probes = documents::the_fenders();
		meets_a_step(&rig, &probes, true);
	};
}

fn void a_step_is_met_without_it() @test
{
	@pool()
	{
		box_car_tests::Pinned pinned;
		pinned.open();
		defer pinned.close();
		car::Rig rig = pinned.rig();
		fenders::Fenders probes = documents::the_fenders();
		meets_a_step(&rig, &probes, false);
	};
}
