// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// W3, braking from a roll (Goose's brake_tests at d4e4fb3): locked wheels slide at the friction the world mixes; the pedal's torque,
// short of it, slows the car as its torque says; the handbrake locks the rear alone; and a patch of lesser grip takes the
// friction the product rule makes of it. Every prediction is worked from the spec and the friction the world mixes for the pinned
// tyre on the course's asphalt, with no contact filter or pre-solve callback (D-PV3AU6XJN4FGTJT5).
//
// It runs among the sources' tests on the pinned tyre, since every gate depends on its friction. The default-mixing control of W3.4
// resets the rule on a world the constructor made, which this file and B's post-creation control alone may do (mise-tasks/world-routes).
//
// The wheels come front pair first and the right wheel first, so the lighter rear, the one on the car's left, is the last.
module darg::sources_tests::brake_tests;

import darg::physics;
import darg::scenario::fixture;
import darg::scenario::harness;
import darg::scenario::motion;
import darg::scenario::theory;
import darg::sim::command;
import darg::sim::maths;
import darg::sim::rig;
import darg::sim::wheel;
import darg::sources_tests::drive_tests;
import darg::sources_tests::rig_tests;
import std::collections::list;
import std::math;

const float ROLL_SPEED = 15.0f;
const float PATCH_SPEED = 10.0f;
const command::Command FULL_BRAKE = { .brake = 1.0f };
const command::Command HANDBRAKE = { .handbrake = 1.0f };
// The pedal's share at which the lighter rear's torque is well under its grip in the dive (W3.2).
const float UNDER_GRIP = 0.8f;
// A wheel whose spin falls within this share of the road's of nothing is locked; one that never falls under ROLLING rolls
// (Goose's, unchanged).
const float LOCKED = 0.05f;
const float ROLLING = 0.75f;
// A brake torque above what any tyre's grip holds: every wheel locks.
const float LOCKING_TORQUE = 3000.0f;
const float PATCH_FRICTION = 0.4f;
const float PATCH_START = -2.0f;
const float PATCH_LENGTH = 6.0f;
// The patch stands this far above the ground; a tyre may touch both, inside the solver's slop, so the occupancy of each window is
// printed beside its figure.
const float PATCH_RAISE = 0.002f;

// ---- the locked stop ----

// W3.1: with every wheel locked the car slides to a stop at the friction the world mixes, straight, diving on its springs, and
// stays stopped.
fn void a_locked_car_slides_to_a_stop() @test
{
	@pool()
	{
		rig_tests::Pinned pinned;
		pinned.open();
		defer pinned.close();
		fixture::Fixture fixture = pinned.fixture();
		fixture::Fixture locking = fixture.with_pedal(LOCKING_TORQUE);
		harness::Scenario scenario = harness::create_on(&locking, harness::defaults());
		defer scenario.destroy();
		scenario.roll_at(ROLL_SPEED);
		harness::Sample start = scenario.sample();
		float mixed = drive_tests::mixed_friction(&fixture.rig, &scenario.config);
		float a = theory::grip_acceleration(&fixture.rig, mixed);
		List{harness::Sample} trace = scenario.drive(FULL_BRAKE, scenario.steps_for(2.2f));
		// The distance to a stop, from where the car stops: the first sample at which it has.
		harness::Sample stopped;
		bool found;
		foreach (&sample : trace)
		{
			if (motion::speed(sample) < 0.05f)
			{
				stopped = *sample;
				found = true;
				break;
			}
		}
		harness::check("W3.1 the car is seen to stop: a sample with speed under 0.05 m/s", found);
		float distance = (maths::vector(stopped.chassis.p) - maths::vector(start.chassis.p)).length();
		harness::measure("W3.1 the friction the world mixes", mixed);
		harness::within("W3.1 stopping distance as a share of v^2 / 2 mu g", distance / (ROLL_SPEED * ROLL_SPEED / (2.0f * a)), 0.9f, 1.1f);
		harness::within("W3.1 heading change in degrees", math::abs(motion::degrees(motion::heading(&stopped))), 0.0f, 2.0f);
		harness::within("W3.1 lateral displacement", math::abs(stopped.chassis.p.x), 0.0f, 0.15f);
		float dive = -motion::degrees(theory::squat(&fixture.rig, a));
		float pitch = motion::degrees(motion::mean_pitch(&trace, 0.3f, 1.2f));
		harness::measure("W3.1 predicted dive pitch in degrees, the whole car's M h / L (ruling 3b)", dive);
		harness::within("W3.1 dive pitch in degrees", pitch, dive * 1.5f, dive * 0.5f);
		List{harness::Sample} held = scenario.drive(FULL_BRAKE, scenario.steps_for(2.0f));
		harness::Sample rest = held[held.len() - 1];
		harness::measure("W3.1 distance moved 2 s after the stop, as gated below", (maths::vector(rest.chassis.p) - maths::vector(stopped.chassis.p)).length());
		harness::within("W3.1 speed 2 s after the stop", motion::speed(&rest), 0.0f, 0.02f);
		harness::within("W3.1 distance moved 2 s after the stop", (maths::vector(rest.chassis.p) - maths::vector(stopped.chassis.p)).length(), 0.0f, 0.02f);
	};
}

// ---- the pedal ----

// Whether `sample` is in the part of a stop where the wheels' spin is read: past the pedal's first blow and still moving.
fn bool braking(harness::Sample* sample) => sample.time >= 0.3f && motion::speed(sample) > 1.0f;

// The stop `trace` has samples to read the wheels' spin from, so a lag or ratio read from none of them, its starting value,
// cannot pass for a measure.
fn void reads_a_stop(List{harness::Sample}* trace, String name)
{
	int count;
	foreach (&sample : *trace)
	{
		if (braking(sample)) count++;
	}
	harness::check(string::tformat("%s: the stop has samples to read the spin from", name), count > 0);
}

// Wheel `i`'s spin as a share of the road's, signed: 1 rolling, 0 locked, below 0 turning backwards.
fn float spin_ratio(harness::Sample* sample, float radius, sz i) => sample.wheels[i].spin_speed * radius / motion::speed(sample);

// The largest lag of the spin of wheels `first` up to `end` behind the road's.
fn float spin_lag(List{harness::Sample}* trace, float radius, sz first, sz end)
{
	float worst;
	foreach (&sample : *trace)
	{
		if (!braking(sample)) continue;
		for (sz i = first; i < end; i++) worst = math::max(worst, math::abs(spin_ratio(sample, radius, i) - 1.0f));
	}
	return worst;
}

// The least and most of wheel `i`'s signed spin ratio while braking.
fn float[2] spin_ratios(List{harness::Sample}* trace, float radius, sz i)
{
	float[2] range = { 100.0f, -100.0f };
	foreach (&sample : *trace)
	{
		if (!braking(sample)) continue;
		float ratio = spin_ratio(sample, radius, i);
		range = { math::min(range[0], ratio), math::max(range[1], ratio) };
	}
	return range;
}

// The wheels come front pair first and the right wheel first (+x is the car's left).
const String[rig::CORNERS] CORNER_NAMES = { "front right", "front left", "rear right", "rear left" };

// W3.2 with the full pedal, at 60 Hz and at the game's step: the pedal outweighs the lighter rear's grip in the dive (skelly's
// 850 N m against the grip the predictions give), so that wheel locks, and it alone; the deceleration is the pedal's torque's.
fn void the_full_pedal_locks_the_lighter_rear_alone_at_60_hz() @test
{
	@pool()
	{
		rig_tests::Pinned pinned;
		pinned.open();
		defer pinned.close();
		fixture::Fixture fixture = pinned.fixture();
		full_pedal(&fixture, harness::defaults(), "60 Hz");
	};
}

fn void the_full_pedal_locks_the_lighter_rear_alone_at_the_games_step() @test
{
	@pool()
	{
		rig_tests::Pinned pinned;
		pinned.open();
		defer pinned.close();
		fixture::Fixture fixture = pinned.fixture();
		full_pedal(&fixture, harness::the_games(), "the game's step");
	};
}

fn void full_pedal(fixture::Fixture* fixture, harness::Config config, String name)
{
	rig::Rig* rg = &fixture.rig;
	float radius = theory::tyre_radius(rg);
	sz lighter = theory::lighter_rear(rg);
	float lighter_pedal = theory::corner_at(rg, lighter).brake.pedal;
	harness::Scenario scenario = harness::create_on(fixture, config);
	defer scenario.destroy();
	scenario.roll_at(ROLL_SPEED);
	float mixed = drive_tests::mixed_friction(&fixture.rig, &scenario.config);
	float a = theory::brake_deceleration(rg, theory::pedal_torque(rg));
	float grip = theory::rear_grip_torque(rg, a, mixed);
	List{harness::Sample} trace = scenario.drive(FULL_BRAKE, scenario.steps_for(2.5f));
	harness::measure(string::tformat("W3.2 full pedal, %s: predicted deceleration", name), a);
	harness::measure(string::tformat("W3.2 full pedal, %s: the lighter rear wheel's grip torque in the dive", name), grip);
	harness::measure(string::tformat("W3.2 full pedal, %s: the pedal's torque at the lighter rear wheel", name), lighter_pedal);
	harness::measure(string::tformat("W3.2 full pedal, %s: that torque as a share of the grip torque (Goose's form)", name), lighter_pedal / grip);
	harness::measure(
		string::tformat("W3.2 full pedal, %s: that torque less the wheel's spin-down torque, as a share of the grip torque (ruling 4a)", name),
		(lighter_pedal - theory::spin_down_torque(rg, a)) / grip
	);
	harness::Sample* from = motion::at_time(&trace, 0.3f);
	harness::Sample* to = motion::at_time(&trace, 2.5f);
	float measured = (motion::speed(from) - motion::speed(to)) / (to.time - from.time);
	if (name == "60 Hz")
	{
		harness::near("W3.2 full pedal, 60 Hz: deceleration", measured, a, 0.08f);
	}
	else
	{
		harness::measure(string::tformat("W3.2 full pedal, %s: deceleration, measured only", name), measured);
	}
	reads_a_stop(&trace, string::tformat("W3.2 full pedal, %s", name));
	// Every wheel's figures are printed before the first gate that may stop the run.
	for (sz i = 0; i < rig::CORNERS; i++)
	{
		float[2] range = spin_ratios(&trace, radius, i);
		harness::measure(string::tformat("W3.2 full pedal, %s: the %s wheel's most spin as a share of v / R", name, CORNER_NAMES[i]), range[1]);
		harness::measure(string::tformat("W3.2 full pedal, %s: the %s wheel's least spin as a share of v / R", name, CORNER_NAMES[i]), range[0]);
	}
	for (sz i = 0; i < rig::CORNERS; i++)
	{
		float[2] range = spin_ratios(&trace, radius, i);
		if (i == lighter)
		{
			harness::within(string::tformat("W3.2 full pedal, %s: the lighter rear, the %s, locks: its least spin as a share of v / R", name, CORNER_NAMES[i]), range[0], -LOCKED, LOCKED);
		}
		else
		{
			harness::within(string::tformat("W3.2 full pedal, %s: the %s wheel rolls: its least spin as a share of v / R", name, CORNER_NAMES[i]), range[0], ROLLING, 1.1f);
		}
	}
}

// W3.2 at 0.8 of the pedal, under every wheel's grip: the lighter rear's torque is under its grip in the dive, and a wheel's spin
// falls behind the road's by an amount that follows the step, as it runs ahead under the throttle (W2.1): within the design's 20 %
// at 60 Hz and 10 % at the game's step.
fn void a_pedal_under_the_grip_lags_by_a_bounded_share() @test
{
	@pool()
	{
		rig_tests::Pinned pinned;
		pinned.open();
		defer pinned.close();
		fixture::Fixture fixture = pinned.fixture();
		lags_under_the_grip(&fixture, harness::defaults(), "60 Hz", 0.2f);
		lags_under_the_grip(&fixture, harness::the_games(), "the game's step", 0.1f);
	};
}

fn void lags_under_the_grip(fixture::Fixture* fixture, harness::Config config, String name, float bound)
{
	rig::Rig* rg = &fixture.rig;
	float radius = theory::tyre_radius(rg);
	harness::Scenario scenario = harness::create_on(fixture, config);
	defer scenario.destroy();
	scenario.roll_at(ROLL_SPEED);
	sz lighter = theory::lighter_rear(rg);
	float lighter_pedal = theory::corner_at(rg, lighter).brake.pedal;
	float mixed = drive_tests::mixed_friction(&fixture.rig, &scenario.config);
	float a = theory::brake_deceleration(rg, UNDER_GRIP * theory::pedal_torque(rg));
	harness::measure(string::tformat("W3.2 under the grip, %s: predicted deceleration", name), a);
	harness::measure(string::tformat("W3.2 under the grip, %s: the lighter rear's pedal torque", name), UNDER_GRIP * lighter_pedal);
	harness::measure(string::tformat("W3.2 under the grip, %s: the lighter rear wheel's grip torque in the dive", name), theory::rear_grip_torque(rg, a, mixed));
	harness::check(
		string::tformat("W3.2 under the grip: the lighter rear's pedal torque is under its grip in the dive, %s", name),
		UNDER_GRIP * lighter_pedal < theory::rear_grip_torque(rg, a, mixed)
	);
	command::Command pedal = { .brake = UNDER_GRIP };
	List{harness::Sample} trace = scenario.drive(pedal, scenario.steps_for(2.5f));
	reads_a_stop(&trace, string::tformat("W3.2 under the grip, %s", name));
	harness::within(string::tformat("W3.2 under the grip: largest front wheel spin lag behind v / R, as a share, %s", name), spin_lag(&trace, radius, 0, 2), 0.0f, bound);
	harness::within(string::tformat("W3.2 under the grip: largest rear wheel spin lag behind v / R, as a share, %s", name), spin_lag(&trace, radius, 2, rig::CORNERS), 0.0f, bound);
}

// ---- the handbrake ----

// W3.3: the handbrake locks the rear wheels alone, and the car slows as the rear axle's grip says with load moving off it.
fn void the_handbrake_locks_the_rear_alone() @test
{
	@pool()
	{
		rig_tests::Pinned pinned;
		pinned.open();
		defer pinned.close();
		fixture::Fixture fixture = pinned.fixture();
		harness::Scenario scenario = harness::create_on(&fixture, harness::defaults());
		defer scenario.destroy();
		scenario.roll_at(ROLL_SPEED);
		float mixed = drive_tests::mixed_friction(&fixture.rig, &scenario.config);
		float a = theory::rear_lock_deceleration(&fixture.rig, mixed);
		List{harness::Sample} trace = scenario.drive(HANDBRAKE, scenario.steps_for(1.5f));
		harness::Sample* from = motion::at_time(&trace, 0.3f);
		harness::Sample* to = motion::at_time(&trace, 1.5f);
		harness::measure("W3.3 predicted deceleration", a);
		harness::near("W3.3 deceleration", (motion::speed(from) - motion::speed(to)) / (to.time - from.time), a, 0.12f);
		float swing;
		foreach (&sample : trace) swing = math::max(swing, math::abs(motion::degrees(motion::heading(sample))));
		harness::within("W3.3 largest heading change in degrees", swing, 0.0f, 15.0f);
	};
}

// ---- the patch ----

// Where the tyres stood at one sample: wheels touching the patch and wheels touching the ground. The first sample of a run is
// the start, before any step has completed, and has no contacts to count: `stepped` is false for it and its counts are not
// added into a window's occupancy.
struct Occupancy
{
	int on_patch;
	int on_ground;
	bool stepped;
}

// What a window of a run holds: its samples (the start among them when it falls inside), the completed steps among those and
// the wheel-steps of them on the patch and on the ground, and the mean deceleration from its first sample to its last. The steps
// counted are the ones between its samples: the step that ends at its first sample lies before it and is left out.
struct Window
{
	int samples;
	int steps;
	int on_patch;
	int on_ground;
	float deceleration;
}

// The window of `trace` of the samples from `from` to `to`, by chassis z or by time. A window of fewer than two samples at
// different times has no deceleration to read: that fails by name and never reads a missing sample.
fn Window window_over(List{harness::Sample}* trace, List{Occupancy}* seen, String name, float from, float to, bool by_time)
{
	Window window;
	harness::Sample* first;
	harness::Sample* last;
	foreach (i, &sample : *trace)
	{
		float where = by_time ? sample.time : sample.chassis.p.z;
		if (where < from - 1.0e-4f || where > to + 1.0e-4f) continue;
		bool opens = first == null;
		if (opens) first = sample;
		last = sample;
		window.samples++;
		if (opens || !(*seen)[i].stepped) continue;
		window.steps++;
		window.on_patch += (*seen)[i].on_patch;
		window.on_ground += (*seen)[i].on_ground;
	}
	harness::check(string::tformat("W3.4 %s: the window has two samples at different times to read a deceleration from", name), first != null && last.time > first.time);
	window.deceleration = (motion::speed(first) - motion::speed(last)) / (last.time - first.time);
	return window;
}

// Prints what the tyres stood on over `window`.
fn void print_occupancy(Window* window, String name, String which)
{
	harness::measure(string::tformat("W3.4 %s, %s window: samples, the start included when inside it", name, which), (float)window.samples);
	harness::measure(string::tformat("W3.4 %s, %s window: wheel-steps touching the patch, of %d between its samples", name, which, window.steps * rig::CORNERS), (float)window.on_patch);
	harness::measure(string::tformat("W3.4 %s, %s window: wheel-steps touching the ground", name, which), (float)window.on_ground);
}

// The pedal from 10 m/s over a patch of lesser grip laid in `scenario`'s world, and either the deceleration while all four
// wheels stand on the patch or the one past it. The window is set by the chassis's position, as Goose's is; how many wheel-steps
// of it the tyres spent on the patch and on the ground is printed beside, since a 2 mm raise is inside the solver's slop.
fn float patch_deceleration(harness::Scenario* scenario, bool on_patch, String name, bool default_mixing = false)
{
	rig::Rig* rg = &scenario.rig;
	// The control gives the world back Box3D's own mixing, the square root of the product, which the constructor never leaves.
	if (default_mixing) physics::world_set_friction_callback(scenario.world, null);
	float end = PATCH_START + PATCH_LENGTH;
	BodyId patch = scenario.add_slab({ 0.0f, -0.5f + PATCH_RAISE, 0.5f * (PATCH_START + end) }, { 20.0f, 0.5f, 0.5f * PATCH_LENGTH }, PATCH_FRICTION);
	scenario.roll_at(PATCH_SPEED);
	wheel::Command[rig::CORNERS] commands = scenario.commands(FULL_BRAKE);
	// The run starts with the start itself, as Goose's does: the car is rolling and its first window position may be 0.
	List{harness::Sample} trace;
	trace.tinit();
	List{Occupancy} seen;
	seen.tinit();
	trace.push(scenario.sample());
	seen.push({ });
	int steps = scenario.steps_for(1.5f);
	for (int i = 0; i < steps; i++)
	{
		trace.push(scenario.step(commands));
		Occupancy here = { .stepped = true };
		foreach (&wheel : scenario.car.wheels)
		{
			if (scenario.touches(wheel.body, patch)) here.on_patch++;
			if (scenario.touches(wheel.body, scenario.ground)) here.on_ground++;
		}
		seen.push(here);
	}
	float rear_z = theory::corner_at(rg, 2).wheel.site.z;
	float front_z = theory::corner_at(rg, 0).wheel.site.z;
	if (on_patch)
	{
		// The chassis z from which all four wheels stand on the patch, the rear 0.3 m in and the front 0.2 m short of its end. The
		// start, at z = 0, lies inside it, so the window opens with the start sample and holds the whole braking up to there.
		Window window = window_over(&trace, &seen, name, PATCH_START - rear_z + 0.3f, end - front_z - 0.2f, false);
		print_occupancy(&window, name, "on-patch");
		return window.deceleration;
	}
	// Past the patch: the last wheel has left it, and the locked wheels have 0.3 s to spin up. Goose finds the exit the same
	// way, and if no sample shows one it reads at 0.3 s and 0.8 s from the start, so a car that never left would pass there on
	// the figures of its first moments (a blind spot this carries as far as its own figure goes); this requires the exit and
	// the whole window after it.
	float left;
	foreach (&sample : trace)
	{
		if (sample.chassis.p.z + rear_z > end && left == 0.0f) left = sample.time;
	}
	harness::check(string::tformat("W3.4 %s: the car is seen to leave the patch", name), left > 0.0f);
	harness::check(string::tformat("W3.4 %s: the run lasts to the end of the window after the exit", name), trace[trace.len() - 1].time >= left + 0.8f - 1.0e-4f);
	Window window = window_over(&trace, &seen, name, left + 0.3f, left + 0.8f, true);
	print_occupancy(&window, name, "after-patch");
	harness::measure(string::tformat("W3.4 %s: the time the last wheel left the patch", name), left);
	return window.deceleration;
}

// W3.4: the pedal over a patch of 0.4 slows the car at the friction the product rule makes of it, 0.775 x 0.4, and past it at
// the pedal's own deceleration.
fn void a_patch_takes_the_product_of_the_frictions() @test
{
	@pool()
	{
		rig_tests::Pinned pinned;
		pinned.open();
		defer pinned.close();
		fixture::Fixture fixture = pinned.fixture();
		float tyre_friction = theory::tyre_of(&fixture.rig).friction;
		float mu = physics::product_friction(tyre_friction, 0, PATCH_FRICTION, 0);
		float g = fixture.rig.gravity;
		float pedal = theory::brake_deceleration(&fixture.rig, theory::pedal_torque(&fixture.rig));
		harness::measure("W3.4 the friction the product rule makes of the patch", mu);
		harness::Scenario on = harness::create_on(&fixture, harness::defaults());
		defer on.destroy();
		harness::near("W3.4 deceleration on the patch", patch_deceleration(&on, true, "product rule"), mu * g, 0.12f);
		harness::Scenario after = harness::create_on(&fixture, harness::defaults());
		defer after.destroy();
		harness::near("W3.4 deceleration after the patch", patch_deceleration(&after, false, "product rule"), pedal, 0.12f);
		// The control: the same patch under Box3D's own mixing. Measured only, as Goose prints it.
		harness::Scenario control = harness::create_on(&fixture, harness::defaults());
		defer control.destroy();
		float geometric = math::sqrt(tyre_friction * PATCH_FRICTION) * g;
		harness::measure("W3.4 control: predicted deceleration on the patch under the default mixing, sqrt(tyre x patch) g", geometric);
		harness::measure("W3.4 control: measured deceleration on the patch under the default mixing", patch_deceleration(&control, true, "default mixing", true));
		harness::measure("W3.4 product rule: predicted deceleration on the patch, tyre x patch x g", mu * g);
	};
}
