// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// W9, stability (Goose's stability_tests at d4e4fb3): the same fourteen-second drive, run across step lengths and sub-step
// counts. The car is stable when every state stays finite and bounded and it ends upright, and the answers that matter do not
// move with the step: the ride height, the acceleration, and, run to run and across worker threads, the bits.
//
// It runs on the tyre read from skelly's pinned content, as W2 does, since the acceleration gate depends on the tyre holding
// the torque. The drive is W2's constant torque, and the steering is a half lock to the left, which a command gives as a
// negative steer here (Goose's steer is positive to the left, the command's to the right).
//
// The Goose claims it confirms or contradicts (L-FPJ7IBNPAAUNB2AN): one sub-step is stable but rides off at 1/30 and 1/15 s
// (the 1-sub-step cells' ride heights, gated at the margins Goose set from what it measured), and 1 and 4 workers match bit
// for bit (the last test). What the drive of one car cannot show is the friction rule running on more than one thread, since
// Box3D hands a worker no fewer than 20 contacts; that is the 400-box probe's (physics_friction_tests.c3), and the pile's
// comparison beside it measures many contacts across the workers (src/tests/pile_tests.c3).
module darg::sources_tests::stability_tests;

import darg::physics;
import darg::scenario::fixture;
import darg::scenario::harness;
import darg::scenario::keyed;
import darg::scenario::motion;
import darg::scenario::theory;
import darg::sim::command;
import darg::sim::maths;
import darg::sim::rig;
import darg::sources_tests::rig_tests;
import std::collections::list;
import std::math;

// The step lengths of the grid, as rates: 1/15, 1/30, 1/60, 1/120 and 1/240 s.
const int[5] RATES = { 15, 30, 60, 120, 240 };
const int[3] SUB_STEPS = { 1, 4, 8 };
// The fine cell's step, 1 ms, in one sub-step.
const int FINE_RATE = 1000;
const int FINE_SUB_STEPS = 1;
// The fine reference every cell's ride height is held against: 1/240 s in the scenarios' 4 sub-steps.
const int REFERENCE_RATE = 240;

const float SETTLE = 2.0f;
const float THROTTLE_UNTIL = 5.0f;
const float STEER_UNTIL = 7.0f;
const float BRAKE_UNTIL = 11.0f;
const float DROP = 0.3f;
const float LANDING_SECONDS = 3.0f;
// The whole seconds of the drive as Goose has it, 11 of keys and 3 of fall, apart from the constants above that build it.
const int KEYED_SECONDS = 11;
const int WHOLE_SECONDS = 14;
const float REST_SECONDS = 2.0f;
const float STEER_HALF_LOCK = -0.5f; // to the left; a command's steer is positive to the right
const float TRAVEL_MARGIN = 0.1f;
// The one cell whose travel went past its upper stop by more, in Goose's own run (1/15 s, 1 sub-step): its lower side keeps
// TRAVEL_MARGIN.
const float COARSE_UPPER_MARGIN = 0.115f;
const float MAX_SPEED = 60.0f; // m/s
const float MAX_SPIN = 30.0f; // rad/s
const float MAX_LEAN = 30.0f; // degrees
const float STILL_SPEED = 0.005f; // m/s at rest after 2 s at 1 ms
// A drive's ride height off the reference, within 1/60 s and then by sub-steps (see `ride_margin`).
const float RIDE_FINE = 0.02f;
const float RIDE_SUBSTEPPED = 0.05f;
const float RIDE_ONE_SUB_STEP_FINER = 0.09f; // 1/30 s, 1 sub-step: Goose measured 0.074 m
const float RIDE_ONE_SUB_STEP_COARSEST = 0.36f; // 1/15 s, 1 sub-step: Goose measured 0.30 m
const int ACCELERATION_FROM_RATE = 60;
const float ACCELERATION_LOW = 0.9f;
const float ACCELERATION_HIGH = 1.1f;

// What a drive leaves behind to be judged: the state at the end of the settle and of the throttle, and every sample.
struct Drive
{
	harness::Sample settled;
	harness::Sample throttled;
	List{harness::Sample} trace;
}

fn keyed::Key[5] keys()
{
	return {
		{ 0.0f, { } },
		{ SETTLE, { .throttle = 1.0f } },
		{ THROTTLE_UNTIL, { .steer = STEER_HALF_LOCK } },
		{ STEER_UNTIL, { .brake = 1.0f } },
		{ BRAKE_UNTIL, { } },
	};
}

// The first sample at or after `seconds` (Goose's `at_time` tolerance), and whether the trace reaches it at all.
fn bool sample_from(List{harness::Sample}* trace, float seconds, harness::Sample* found)
{
	foreach (&sample : *trace)
	{
		if (sample.time >= seconds - 1.0e-4f)
		{
			*found = *sample;
			return true;
		}
	}
	return false;
}

// The drive under `config`: the keys until BRAKE_UNTIL, then the car lifted DROP metres and left to fall for
// LANDING_SECONDS. The landing's first sample is the lifted pose, as the reference's is.
fn Drive drive(fixture::Fixture* fixture, harness::Config config)
{
	harness::Scenario scenario = harness::create_on(fixture, config);
	defer scenario.destroy();
	harness::check("W9 the world keeps the workers it was asked for", physics::world_get_worker_count(scenario.world) == (CInt)config.world.workers);
	keyed::Key[5] script = keys();
	Drive run;
	run.trace = keyed::run(&scenario, &script, BRAKE_UNTIL);
	keyed::lift(&scenario, DROP);
	keyed::Key[1] coasting = { { 0.0f, { } } };
	List{harness::Sample} landing = keyed::run(&scenario, &coasting, LANDING_SECONDS);
	// The two segments are whole, by the whole seconds Goose's drive lasts and not by the constants that built them (a run
	// cut short or left empty would otherwise agree with itself): each holds its starting sample and one per step, the keys'
	// last at KEYED_SECONDS' step, the landing's first the lifted pose at that same tick and its last at WHOLE_SECONDS'.
	int rate = config.world.step_hz;
	int drive_steps = KEYED_SECONDS * rate;
	int whole_steps = WHOLE_SECONDS * rate;
	bool drive_whole = run.trace.len() == (sz)(drive_steps + 1) && run.trace[0].tick == 0 && run.trace[run.trace.len() - 1].tick == drive_steps;
	bool landing_whole = landing.len() == (sz)(whole_steps - drive_steps + 1) && landing[0].tick == drive_steps && landing[landing.len() - 1].tick == whole_steps;
	harness::check("W9 the drive's samples run from tick 0 to the end of the keys", drive_whole);
	harness::check("W9 the landing's samples run from the lift to the end of the fall", landing_whole);
	foreach (sample : landing) run.trace.push(sample);
	harness::check("W9 the drive and the landing make every sample, the lifted pose counted again", run.trace.len() == (sz)(whole_steps + 2));
	harness::check("W9 the drive reached the end of its settle", sample_from(&run.trace, SETTLE, &run.settled));
	harness::check("W9 the drive reached the end of its throttle", sample_from(&run.trace, THROTTLE_UNTIL, &run.throttled));
	return run;
}

fn void at_least(String name, float value, float bound)
{
	harness::measure(name, value);
	harness::check(string::tformat("%s is at least %g", name, bound), value >= bound);
}

fn void at_most(String name, float value, float bound)
{
	harness::measure(name, value);
	harness::check(string::tformat("%s is at most %g", name, bound), value <= bound);
}

// How far a wheel's travel may go past its upper stop: TRAVEL_MARGIN, but for the 1/15 s cell in one sub-step.
fn float upper_margin(int rate, int sub_steps) => rate < 20 && sub_steps == 1 ? COARSE_UPPER_MARGIN : TRAVEL_MARGIN;

// How far the ride height may sit from the fine reference. Within 1/60 s it is a few millimetres. Coarser it is the step's own
// doing: with 4 or 8 sub-steps it holds the wider bound, and with 1 sub-step the ride is off by Goose's 0.30 m at 1/15 s and
// 0.074 m at 1/30 s, each with the margin Goose gave it.
fn float ride_margin(int rate, int sub_steps)
{
	if (rate >= 60) return RIDE_FINE;
	if (sub_steps > 1) return RIDE_SUBSTEPPED;
	return rate < 20 ? RIDE_ONE_SUB_STEP_COARSEST : RIDE_ONE_SUB_STEP_FINER;
}

fn harness::Config cell(int rate, int sub_steps)
{
	harness::Config config = harness::defaults();
	config.world.step_hz = rate;
	config.world.sub_steps = sub_steps;
	return config;
}

// One cell of the grid: every state of the drive finite and bounded, the travel inside its stops, the car upright, its ride
// height off the fine reference by no more than the cell's margin, and from 1/60 s on its acceleration as the torque says.
fn void check_cell(fixture::Fixture* fixture, harness::Config config, Drive* reference)
{
	@pool()
	{
		int rate = config.world.step_hz;
		int sub_steps = config.world.sub_steps;
		String name = string::tformat("W9 step 1/%d, %d sub-steps: ", rate, sub_steps);
		Drive run = drive(fixture, config);
		harness::check(string::tformat("%sthe drive took samples", name), run.trace.len() > 0);
		rig::Rig* rg = &fixture.rig;
		// The spring's travel limits, the same at every corner: the front left's, as Goose reads them.
		float lower = theory::rest(rg) - theory::droop(rg);
		float upper = theory::upper_travel(rg);
		bool all_finite = true;
		float fastest;
		float fastest_spin;
		float lean;
		float low = run.trace[0].wheels[0].travel;
		float high = low;
		foreach (&sample : run.trace)
		{
			all_finite = all_finite && motion::finite(sample);
			fastest = math::max(fastest, maths::vector(sample.velocity).length());
			fastest_spin = math::max(fastest_spin, maths::vector(sample.angular_velocity).length());
			lean = math::max(lean, motion::lean_degrees(sample.chassis));
			foreach (state : sample.wheels)
			{
				low = math::min(low, state.travel);
				high = math::max(high, state.travel);
			}
		}
		harness::Sample* last = &run.trace[run.trace.len() - 1];
		harness::check(string::tformat("%severy state stays finite", name), all_finite);
		harness::within(string::tformat("%sfastest chassis speed", name), fastest, 0.0f, MAX_SPEED);
		harness::within(string::tformat("%sfastest chassis rotation", name), fastest_spin, 0.0f, MAX_SPIN);
		at_least(string::tformat("%stravel against its limits, below", name), low, lower - TRAVEL_MARGIN);
		at_most(string::tformat("%stravel against its limits, above", name), high, upper + upper_margin(rate, sub_steps));
		harness::within(string::tformat("%slargest lean of the chassis' up, degrees", name), lean, 0.0f, MAX_LEAN);
		harness::within(string::tformat("%slean of the chassis' up at the end, degrees", name), motion::lean_degrees(last.chassis), 0.0f, MAX_LEAN);
		harness::within(
			string::tformat("%sride height after the first settle, from the fine reference", name),
			math::abs(run.settled.chassis.p.y - reference.settled.chassis.p.y),
			0.0f,
			ride_margin(rate, sub_steps)
		);
		if (rate >= ACCELERATION_FROM_RATE)
		{
			float a = theory::drive_acceleration(rg, fixture::STEADY_TORQUE);
			harness::within(string::tformat("%sspeed after the throttle, against a t", name), motion::speed(&run.throttled) / (a * (THROTTLE_UNTIL - SETTLE)), ACCELERATION_LOW, ACCELERATION_HIGH);
		}
	};
}

fn void the_drive_is_stable_across_steps_and_sub_steps() @test
{
	@pool()
	{
		rig_tests::Pinned pinned;
		pinned.open();
		defer pinned.close();
		fixture::Fixture fixture = pinned.fixture();
		Drive reference = drive(&fixture, cell(REFERENCE_RATE, harness::SCENARIO_SUB_STEPS));
		foreach (rate : RATES)
		{
			foreach (sub_steps : SUB_STEPS) check_cell(&fixture, cell(rate, sub_steps), &reference);
		}
		check_cell(&fixture, cell(FINE_RATE, FINE_SUB_STEPS), &reference);
	};
}

// Shrinking the step does not wake a creep: at 1 ms the car at rest stays still.
fn void the_car_stands_still_at_a_fine_step() @test
{
	@pool()
	{
		rig_tests::Pinned pinned;
		pinned.open();
		defer pinned.close();
		fixture::Fixture fixture = pinned.fixture();
		harness::Scenario scenario = harness::create_on(&fixture, cell(FINE_RATE, FINE_SUB_STEPS));
		defer scenario.destroy();
		List{harness::Sample} trace = scenario.run(scenario.steps_for(REST_SECONDS));
		harness::check("W9 the rest run took steps", trace.len() > 0);
		harness::Sample* last = &trace[trace.len() - 1];
		harness::within("W9 speed at rest after 2 s at a step of 1 ms", maths::vector(last.velocity).length(), 0.0f, STILL_SPEED);
	};
}

// ---- the bits ----

// Whether two floats are the same bit for bit: `==` takes +0 and -0 for one number and a NaN for none.
fn bool same_bits(float a, float b) => bitcast(a, uint) == bitcast(b, uint);

fn bool same_transform(Transform a, Transform b)
{
	return same_bits(
		a.p.x,
		b.p.x
	) && same_bits(a.p.y, b.p.y) && same_bits(a.p.z, b.p.z) && same_bits(a.q.v.x, b.q.v.x) && same_bits(a.q.v.y, b.q.v.y) && same_bits(a.q.v.z, b.q.v.z) && same_bits(a.q.s, b.q.s);
}

// Whether two drives agree at every step, in every component of the chassis's and each wheel body's transform.
fn bool same_drive(Drive* a, Drive* b)
{
	if (a.trace.len() != b.trace.len()) return false;
	for (sz i = 0; i < a.trace.len(); i++)
	{
		if (!same_transform(a.trace[i].chassis, b.trace[i].chassis)) return false;
		foreach (k, body : a.trace[i].bodies)
		{
			if (!same_transform(body, b.trace[i].bodies[k])) return false;
		}
	}
	return true;
}

// The float with its lowest bit flipped: a change `==` and a tolerance would not see.
fn float one_bit_off(float value) => bitcast(bitcast(value, uint) ^ 1, float);

// A mutation of the comparison: it must see what `==` does not.
fn void the_comparison_tells_signed_zeros_apart() @test
{
	float zero = 0.0f;
	float negative = -zero;
	harness::check("W9 the comparison sees +0 and -0 as different", !same_bits(zero, negative) && zero == negative && same_bits(1.5f, 1.5f));
}

// Added here, not in Goose's W9: the drive's comparison sees a change of one bit in each component it claims to compare, and a
// signed zero in place of an unsigned one, in the chassis and in a wheel, so a component it left out would fail.
fn void the_drive_comparison_sees_each_component() @test
{
	@pool()
	{
		Drive base;
		base.trace.tinit();
		harness::Sample sample;
		sample.chassis = { { 1.0f, 2.0f, 3.0f }, { { 0.1f, 0.2f, 0.3f }, 0.9f } };
		foreach (i, &body : sample.bodies) *body = { { 1.0f + i, 0.0f, 3.0f }, { { 0.1f, 0.2f, 0.3f }, 0.9f } };
		base.trace.push(sample);
		base.trace.push(sample);
		Drive same;
		same.trace.tinit();
		foreach (s : base.trace) same.trace.push(s);
		harness::check("W9 comparison: a copy of a drive is the same drive", same_drive(&base, &same));
		for (int component = 0; component < 7; component++)
		{
			for (int where = 0; where < 1 + rig::CORNERS; where++)
			{
				Drive other;
				other.trace.tinit();
				foreach (s : base.trace) other.trace.push(s);
				Transform* at = where == 0 ? &other.trace[1].chassis : &other.trace[1].bodies[where - 1];
				float*[7] parts = { &at.p.x, &at.p.y, &at.p.z, &at.q.v.x, &at.q.v.y, &at.q.v.z, &at.q.s };
				*parts[component] = one_bit_off(*parts[component]);
				harness::check(string::tformat("W9 comparison: one bit of component %d of transform %d is seen", component, where), !same_drive(&base, &other));
			}
		}
		Drive signed;
		signed.trace.tinit();
		foreach (s : base.trace) signed.trace.push(s);
		harness::check("W9 comparison: the base holds a +0 to turn over", same_bits(signed.trace[0].bodies[2].p.y, 0.0f));
		signed.trace[0].bodies[2].p.y = -0.0f;
		harness::check("W9 comparison: -0 in a wheel's transform is seen", !same_drive(&base, &signed));
		Drive shorter;
		shorter.trace.tinit();
		shorter.trace.push(base.trace[0]);
		harness::check("W9 comparison: a drive of fewer steps is another drive", !same_drive(&base, &shorter));
	};
}

// The drive twice at 1/60 s in 4 sub-steps agrees in every component of every transform, and so does the same drive with
// 4 workers against 1.
fn void the_drive_repeats_to_the_bit() @test
{
	@pool()
	{
		rig_tests::Pinned pinned;
		pinned.open();
		defer pinned.close();
		fixture::Fixture fixture = pinned.fixture();
		harness::Config config = harness::defaults();
		Drive once = drive(&fixture, config);
		Drive twice = drive(&fixture, config);
		// The 660 steps of the keys and the 180 of the fall, each segment with its starting sample.
		harness::check("W9 the drive at 1/60 s has 842 samples to compare", once.trace.len() == 842);
		harness::check("W9 the same drive twice agrees in every component of every transform", same_drive(&once, &twice));
		harness::Config workers = config;
		workers.world.workers = 4;
		Drive threaded = drive(&fixture, workers);
		harness::check("W9 finding: this drive at 1/60 s with 4 sub-steps agrees between 1 worker and 4", same_drive(&once, &threaded));
	};
}
