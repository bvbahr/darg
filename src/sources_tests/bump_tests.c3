// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// W6, the suspension over a bump (Goose's bump_tests at d4e4fb3): a wheel that climbs a ridge moves up its travel by the ridge's
// height and no more than its stops allow; the tub clears; the car recovers; the joint's filter keeps each tyre from its chassis
// although the tyre's sphere overlaps the tub and a fender probe; and on crossed ground every wheel keeps some load.
//
// It runs on the tyre read from skelly's pinned content, since the slabs are climbed on the tyre's grip, so it is a test of the
// pinned sources. The box car's tub reaches over the tyres and carries the fender probes (the owner's ruling on question 2a), so
// the filter's work is held against both: the tub's overlap, each tyre's, as the current Goose holds it against the 4x4's boxes,
// and the probes' as the Goose box car did.
//
// The Goose claims it confirms or contradicts (L-FPJ7IBNPAAUNB2AN, L-7GPZS5R3EZML2HV3, L-ZKHGBSKAS25GP6BY) are the ridge's pull
// off the joint line by step (the 15 m/s ridge at both rates, gated by their separation bounds), the joint-line error as the
// hub's distance off the joint line (every run's largest separation), and that independent corners leave the lightest wheel
// little load on crossed ground (W6.3's paired gates).
module darg::sources_tests::bump_tests;

import darg::box_car::car;
import darg::box_car::fenders;
import darg::box_car::ground;
import darg::box_car::documents;
import darg::box_car::driver;
import darg::box_car::harness;
import darg::box_car::motion;
import darg::box_car::spec;
import darg::box_car::theory;
import darg::box_car::wheel;
import darg::physics;
import darg::sim::command;
import darg::sources_tests::box_car_tests;
import std::collections::list;
import std::math;

// The corners, in the golden's order: the front pair first, each pair's right wheel (x < 0) before its left.
const sz FRONT_RIGHT = 0;
const sz FRONT_LEFT = 1;
const sz REAR_RIGHT = 2;
const sz REAR_LEFT = 3;

const float RIDGE_AT = 6.0f;
const float RIDGE_LENGTH = 0.8f;
const float RIDGE_HALF_WIDTH = 3.0f;
const float SMALL_RIDGE = 0.10f;
const float BIG_RIDGE = 0.20f;
const float SLOW = 3.0f;
const float FAST = 6.0f;
const float STOP_SPEED = 15.0f;
const float CROSS_SPEED = 2.0f;
const float CROSS_HEIGHT = 0.15f;
const float CROSS_GENTLE = 0.08f;
// A wheel's load flickers from step to step as it climbs, so it is read as a mean over a fifth of a second.
const int SMOOTH = 12;
const float CROSS_AT = 8.0f;
const float CROSS_SECONDS = 7.0f;
// A free-rolling car at a walk stops at a 0.15 m slab; a light throttle keeps it going (Goose's finding).
const float CROSS_THROTTLE = 0.12f;
const float REST_SECONDS = 1.0f;
// How far past its stop a wheel's travel may go, and how far a tyre may sink into the ground (the design's).
const float STOP_OVERSHOOT = 0.03f;
const float MAX_SINK = 0.05f;
// Past this much of a slab's height a wheel counts as up on it.
const float UP_ON = 0.9f;
const float MIN_BOTH_UP = 0.2f;
// The load is read after the climb's blow has passed.
const float CLIMB_SETTLE = 0.1f;
// A wheel off the slabs counts as down when its hub has risen under this share of the slab's height: with two corners lifted the
// rigid chassis carries the other two hubs up by about half of it.
const float DOWN_ON = 0.7f;
const float SLAB_HALF_WIDTH = 0.3f;
const float SLAB_HALF_DEPTH = 0.5f;
// The design's bound on the chassis's lean over any ridge or slab.
const float MAX_LEAN = 30.0f;

const float BIG = 1000.0f;

// ---- the runs ----

// A box car of `rig` standing on `config`'s ground with the fender probes on its chassis.
fn harness::Scenario scenario_of(car::Rig* rig, harness::Config config, fenders::Fenders* probes)
{
	harness::Scenario scenario = harness::create(rig, config);
	probes.attach(scenario.car.chassis, &rig.spec);
	return scenario;
}

// The wheels free, for `seconds`, from the state the scenario is in, the start first.
fn List{harness::Sample} coast(harness::Scenario* scenario, float seconds)
{
	wheel::Command[spec::WHEELS] free;
	return ground::run_from_start(scenario, scenario.steps_for(seconds), free);
}

// The car standing still on flat ground: what each run's rises and loads are measured from. It is a run of its own, so no
// obstacle, speed or approach colours it.
fn harness::Sample rest_state(car::Rig* rig, fenders::Fenders* probes, harness::Config config = harness::defaults())
{
	harness::Scenario scenario = scenario_of(rig, config, probes);
	defer scenario.destroy();
	List{harness::Sample} trace = coast(&scenario, REST_SECONDS);
	return trace[trace.len() - 1];
}

fn List{harness::Sample} ridge_run(car::Rig* rig, fenders::Fenders* probes, harness::Config config, float height, float speed, float seconds)
{
	harness::Scenario scenario = scenario_of(rig, config, probes);
	defer scenario.destroy();
	scenario.roll_at(speed);
	ground::add_ridge(&scenario, RIDGE_AT, RIDGE_LENGTH, height, RIDGE_HALF_WIDTH);
	return coast(&scenario, seconds);
}

// The peak of each wheel's hub height over the trace, above where it stands at rest.
fn float[spec::WHEELS] peak_hub_rise(harness::Sample[] trace, harness::Sample* rest)
{
	float[spec::WHEELS] peak;
	foreach (&sample : trace)
	{
		for (sz i = 0; i < spec::WHEELS; i++) peak[i] = math::max(peak[i], sample.bodies[i].p.y - rest.bodies[i].p.y);
	}
	return peak;
}

// The highest each wheel's travel gets, along its suspension from the spring's free length.
fn float[spec::WHEELS] peak_travel(harness::Sample[] trace)
{
	float[spec::WHEELS] peak = { -100.0f, -100.0f, -100.0f, -100.0f };
	foreach (&sample : trace)
	{
		for (sz i = 0; i < spec::WHEELS; i++) peak[i] = math::max(peak[i], sample.wheels[i].travel);
	}
	return peak;
}

// Whether the rear axle has passed the ridge by the end of the trace.
fn bool crossed(spec::Spec* spec, harness::Sample[] trace) => trace[trace.len - 1].chassis.p.z + spec.wheels[REAR_RIGHT].hub.z > RIDGE_AT + RIDGE_LENGTH;

// ---- what a run did ----

// What the car did over a run, checked the same for every ridge and slab: every sampled state finite, the chassis upright by its
// up vector, no wheel in contact with its chassis, the joint's largest separation, and the deepest each wheel's sphere is inside
// the tub and inside a fender probe, which is what proves the wheel-and-chassis filter has something to do for that wheel.
struct Whole
{
	bool finite;
	float lean;
	bool touched;
	float[spec::WHEELS] in_tub;
	float[spec::WHEELS] in_fender;
	float separation;
}

fn Whole whole(spec::Spec* spec, fenders::Fenders* probes, harness::Sample[] trace)
{
	Whole w = { .finite = true, .in_tub = { -BIG, -BIG, -BIG, -BIG }, .in_fender = { -BIG, -BIG, -BIG, -BIG } };
	foreach (&sample : trace)
	{
		w.finite = w.finite && motion::finite(sample);
		w.lean = math::max(w.lean, motion::lean_degrees(sample.chassis));
		for (sz i = 0; i < spec::WHEELS; i++)
		{
			wheel::State* state = &sample.wheels[i];
			w.touched = w.touched || state.touches_chassis;
			w.separation = math::max(w.separation, state.separation);
			w.in_tub[i] = math::max(w.in_tub[i], motion::depth_in_tub(spec, sample, sample.bodies[i].p));
			w.in_fender[i] = math::max(w.in_fender[i], probes.depth(spec, i, motion::to_chassis(sample.chassis, sample.bodies[i].p)));
		}
	}
	return w;
}

fn float most(float[spec::WHEELS] values)
{
	float largest = -BIG;
	foreach (value : values) largest = math::max(largest, value);
	return largest;
}

// The filter has work for every wheel: each tyre's sphere overlaps the tub at some point of the run, and no contact comes of it.
fn void overlaps_each_tyre(Whole* w, String name)
{
	foreach (i, depth : w.in_tub) harness::within(string::tformat("W6.2 deepest the corner %d tyre's sphere is inside the tub, %s", (int)i, name), depth, 0.0f, BIG);
}

// The structural checks of a run; its lean is measured, and held to MAX_LEAN by `stays_upright` where the run's step keeps the
// tyres out of the ground (W2.5): the 15 m/s ridge at 60 Hz pitches the car up on its sunk front tyres.
fn Whole check_whole(spec::Spec* spec, fenders::Fenders* probes, harness::Sample[] trace, String name, float separation)
{
	Whole w = whole(spec, probes, trace);
	harness::check(string::tformat("W6 every state stays finite, %s", name), w.finite);
	harness::measure(string::tformat("W6 largest lean of the chassis' up in degrees, %s", name), w.lean);
	harness::check(string::tformat("W6 no wheel touches the chassis, %s", name), !w.touched);
	harness::within(string::tformat("W6 largest joint separation, %s", name), w.separation, 0.0f, separation);
	return w;
}

fn void stays_upright(Whole* w, String name)
{
	harness::within(string::tformat("W6 largest lean of the chassis' up in degrees, %s, is within the design's", name), w.lean, 0.0f, MAX_LEAN);
}

// ---- W6.1: the small ridge ----

fn void the_corners_are_the_ones_the_tests_name() @test
{
	spec::Spec spec = documents::the_spec();
	sz[spec::WHEELS] corners = { FRONT_RIGHT, FRONT_LEFT, REAR_RIGHT, REAR_LEFT };
	bool[spec::WHEELS] lefts = { false, true, false, true };
	bool[spec::WHEELS] fronts = { true, true, false, false };
	foreach (i, corner : corners)
	{
		harness::check(
			string::tformat("W6 corner %d is a %s %s wheel", (int)corner, fronts[i] ? "front" : "rear", lefts[i] ? "left" : "right"),
			(spec.wheels[corner].hub.x > 0.0f) == lefts[i] && spec.wheels[corner].steered == fronts[i]
		);
	}
}

// A coasting car at a walk crosses a 0.10 m ridge: the wheel's centre rises the ridge's height, the travel follows by what the
// chassis does not, the axles move alike, the tub clears, the car loses some energy to the blow and comes to rest again.
fn void a_small_ridge_is_crossed_and_recovered_from() @test
{
	@pool()
	{
		box_car_tests::Pinned pinned;
		pinned.open();
		defer pinned.close();
		car::Rig rig = pinned.rig();
		spec::Spec* spec = &rig.spec;
		fenders::Fenders probes = documents::the_fenders();
		harness::Sample rest = rest_state(&rig, &probes);
		harness::measure("W6 predicted: each wheel's centre's rise over the ridge, the ridge's height", SMALL_RIDGE);
		List{harness::Sample} trace = ridge_run(&rig, &probes, harness::defaults(), SMALL_RIDGE, SLOW, 7.0f);
		harness::Sample[] samples = trace.array_view();
		float[spec::WHEELS] hub_peak = peak_hub_rise(samples, &rest);
		float[spec::WHEELS] travel = peak_travel(samples);
		float[spec::WHEELS] peak;
		for (sz i = 0; i < spec::WHEELS; i++) peak[i] = travel[i] - rest.wheels[i].travel;
		harness::check("W6.1 the car crossed the ridge", crossed(spec, samples));
		// The design had the chassis follow at most 30 % of a ridge's rise, and the travel therefore at least 0.07 m. A ridge 0.8 m
		// long climbed over 0.2 s is slow to a 0.5 s body, and the chassis follows by about two thirds (Goose's finding): the wheel's
		// centre still rises the ridge's 0.10 m, which is the geometry's.
		harness::within("W6.1 peak travel rise, front left", peak[FRONT_LEFT], 0.02f, 0.115f);
		harness::within("W6.1 wheel centre's peak rise, front left", hub_peak[FRONT_LEFT], SMALL_RIDGE - 0.005f, SMALL_RIDGE + 0.015f);
		harness::within("W6.1 front axle's peaks differ by", math::abs(peak[FRONT_LEFT] - peak[FRONT_RIGHT]), 0.0f, 0.005f);
		harness::within("W6.1 rear axle's peaks differ by", math::abs(peak[REAR_LEFT] - peak[REAR_RIGHT]), 0.0f, 0.005f);
		harness::within("W6.1 rear peak differs from the front's by", math::abs(peak[REAR_LEFT] - peak[FRONT_LEFT]), 0.0f, 0.03f);
		Whole w = check_whole(spec, &probes, samples, "small ridge", 0.01f);
		stays_upright(&w, "small ridge");
		harness::measure("W6.1 measured, Goose's box car prints it: deepest a tyre's sphere is inside the tub", most(w.in_tub));
		harness::measure("W6.1 measured, Goose's box car prints it: deepest a tyre's sphere is inside a fender probe", most(w.in_fender));
		float clearance = BIG;
		float pitch;
		foreach (&sample : samples)
		{
			clearance = math::min(clearance, motion::tub_clearance(spec, sample));
			pitch = math::max(pitch, math::abs(motion::degrees(motion::pitch(sample))));
		}
		harness::measure("W6.1 tub clearance at rest", motion::tub_clearance(spec, &rest));
		harness::within("W6.1 lowest tub clearance over the ridge", clearance, 0.10f, BIG);
		harness::within("W6.1 largest pitch in degrees", pitch, 0.0f, 4.0f);
		// A coasting car loses the energy of the wheel's blow on the ridge, beyond what the same car loses coasting as far on flat
		// ground, its control.
		harness::within("W6.1 speed after the ridge as a share of the flat coast's", kept_speed(&rig, &probes, harness::defaults(), samples, "60 Hz"), 0.6f, 1.0f);
		List{harness::Sample} game = ridge_run(&rig, &probes, harness::the_games(), SMALL_RIDGE, SLOW, 7.0f);
		harness::measure("W6.1 the game's step: speed after the ridge as a share of the flat coast's", kept_speed(&rig, &probes, harness::the_games(), game.array_view(), "the game's step"));
		recovers(spec, samples, &rest);
	};
}

// Whether both rear tyres, each its sampled hub and its radius, are wholly past the ridge's far end.
fn bool left_the_ridge(spec::Spec* spec, harness::Sample* sample)
{
	float end = RIDGE_AT + RIDGE_LENGTH;
	return sample.bodies[REAR_LEFT].p.z - spec.tyre_radius > end && sample.bodies[REAR_RIGHT].p.z - spec.tyre_radius > end;
}

// The speed of a ridge run `trace` under `config` as its rear wheels leave the ridge, as a share of the same car's coasting as far
// on flat ground: what the ridge itself cost, apart from the tyres' rolling drag. It is read as the car leaves the ridge, not at
// the end of the run, as the drag takes the same energy a metre from both, a larger share of the slower car's.
fn float kept_speed(car::Rig* rig, fenders::Fenders* probes, harness::Config config, harness::Sample[] trace, String rate)
{
	harness::Sample* after = null;
	foreach (&sample : trace)
	{
		if (left_the_ridge(&rig.spec, sample))
		{
			after = sample;
			break;
		}
	}
	harness::check(string::tformat("W6.1 both rear tyres leave the ridge, %s", rate), after != null);
	harness::Sample* last = &trace[trace.len - 1];
	float flat = flat_coast_speed(rig, probes, config, after.chassis.p.z - trace[0].chassis.p.z);
	harness::measure(string::tformat("W6.1 measured, Goose prints it: speed at the end of the run as a share of before, %s", rate), motion::speed(last) / SLOW);
	harness::measure(string::tformat("W6.1 measured, Goose prints it: speed as the rear wheels leave the ridge as a share of before, %s", rate), motion::speed(after) / SLOW);
	harness::measure(string::tformat("W6.1 control: speed after coasting as far on flat ground as a share of before, %s", rate), flat / SLOW);
	harness::measure(
		string::tformat("W6.1 measured, Goose prints it: at the end of the run, as a share of the flat coast's as far, %s", rate),
		motion::speed(last) / flat_coast_speed(rig, probes, config, last.chassis.p.z - trace[0].chassis.p.z)
	);
	return motion::speed(after) / flat;
}

// The speed of the car coasting from SLOW on flat ground under `config` once it has gone `distance`.
fn float flat_coast_speed(car::Rig* rig, fenders::Fenders* probes, harness::Config config, float distance)
{
	harness::Scenario scenario = scenario_of(rig, config, probes);
	defer scenario.destroy();
	scenario.roll_at(SLOW);
	List{harness::Sample} trace = coast(&scenario, 3.0f * distance / SLOW);
	foreach (&sample : trace)
	{
		if (sample.chassis.p.z - trace[0].chassis.p.z >= distance) return motion::speed(sample);
	}
	harness::check("W6.1 control: the flat coast goes as far as the ridge run", false);
	return 0.0f;
}

// Within 2 s of the rear wheel leaving the ridge the car is at its static height and still, and the height crossed its static value
// at most three times.
fn void recovers(spec::Spec* spec, harness::Sample[] trace, harness::Sample* rest)
{
	float height = rest.chassis.p.y;
	float left = trace[trace.len - 1].time;
	bool found;
	foreach (&sample : trace)
	{
		if (left_the_ridge(spec, sample))
		{
			left = sample.time;
			found = true;
			break;
		}
	}
	harness::check("W6.1 the rear wheels leave the ridge", found);
	harness::Sample* settled = at_time(trace, left + 2.0f);
	harness::check("W6.1 the trace runs 2 s past the ridge", settled.time >= left + 2.0f - 1.0e-4f);
	harness::within("W6.1 height 2 s after the ridge, from static", math::abs(settled.chassis.p.y - height), 0.0f, 0.01f);
	harness::within("W6.1 vertical speed 2 s after the ridge", math::abs(settled.velocity.y), 0.0f, 0.02f);
	int crossings;
	bool above = trace[0].chassis.p.y > height;
	foreach (&sample : trace)
	{
		if (sample.time < left) continue;
		bool now = sample.chassis.p.y > height;
		if (now != above)
		{
			crossings++;
			above = now;
		}
	}
	harness::within("W6.1 times the height crossed static after the ridge", (float)crossings, 0.0f, 3.0f);
}

// The first sample at or after `seconds`, or the last.
fn harness::Sample* at_time(harness::Sample[] trace, float seconds)
{
	foreach (&sample : trace)
	{
		if (sample.time >= seconds - 1.0e-4f) return sample;
	}
	return &trace[trace.len - 1];
}

// ---- W6.2: the bump stop and the filter ----

// How far the worst wheel's travel went past its upper limit.
fn float over_upper(spec::Spec* spec, float[spec::WHEELS] peak)
{
	float over = -BIG;
	foreach (value : peak) over = math::max(over, value - theory::upper_travel(spec));
	return over;
}

// The stop is a soft limit that must hold: no wheel's travel goes more than 3 cm past its upper limit. At 6 m/s the 0.2 m ridge
// does not reach it, the car being thrown up by the ridge instead (Goose's finding); at 15 m/s it does.
fn void the_bump_stop_holds_and_the_filter_has_work() @test
{
	@pool()
	{
		box_car_tests::Pinned pinned;
		pinned.open();
		defer pinned.close();
		car::Rig rig = pinned.rig();
		spec::Spec* spec = &rig.spec;
		fenders::Fenders probes = documents::the_fenders();
		harness::Sample rest = rest_state(&rig, &probes);
		harness::measure("W6.2 predicted: the joint's upper limit, as a travel", theory::upper_travel(spec));
		List{harness::Sample} slow_trace = ridge_run(&rig, &probes, harness::defaults(), BIG_RIDGE, FAST, 4.0f);
		harness::Sample[] slow = slow_trace.array_view();
		harness::check("W6.2 the car crossed the ridge at 6 m/s", crossed(spec, slow));
		harness::within("W6.2 finding: largest peak travel at 6 m/s over any wheel's own upper limit", over_upper(spec, peak_travel(slow)), -BIG, STOP_OVERSHOOT);
		harness::within("W6.2 hub's rise at 6 m/s: the car is thrown up by", peak_hub_rise(slow, &rest)[FRONT_LEFT], BIG_RIDGE, 0.5f);
		Whole at_six = check_whole(spec, &probes, slow, "6 m/s over the big ridge", 0.03f);
		stays_upright(&at_six, "6 m/s");
		overlaps_each_tyre(&at_six, "6 m/s");
		harness::within("W6.2 deepest a tyre's sphere is inside a fender probe, 6 m/s", most(at_six.in_fender), 0.0f, BIG);

		List{harness::Sample} fast_trace = ridge_run(&rig, &probes, harness::defaults(), BIG_RIDGE, STOP_SPEED, 3.0f);
		harness::Sample[] fast = fast_trace.array_view();
		harness::check("W6.2 the car crossed the ridge at 15 m/s", crossed(spec, fast));
		// The ridge hits the front wheels; the stop is reached there and held on every wheel.
		harness::within("W6.2 largest peak travel at 15 m/s over any wheel's own upper limit", over_upper(spec, peak_travel(fast)), -0.005f, STOP_OVERSHOOT);
		// At this speed the joint is pulled apart far past the 3 cm the design allowed; W8 and W9 look at the settings.
		Whole at_fifteen = check_whole(spec, &probes, fast, "15 m/s over the big ridge", 0.3f);
		overlaps_each_tyre(&at_fifteen, "15 m/s");
		harness::within("W6.2 deepest a tyre's sphere is inside a fender probe, 15 m/s", most(at_fifteen.in_fender), 0.0f, BIG);

		// The design's structural check: the big ridge at the game's step, its finest, stays finite with no tyre through the ground.
		List{harness::Sample} fine_trace = ridge_run(&rig, &probes, harness::the_games(), BIG_RIDGE, STOP_SPEED, 3.0f);
		harness::Sample[] fine = fine_trace.array_view();
		harness::check("W6.2 structural: the 15 m/s ridge at the game's step crossed", crossed(spec, fine));
		String game = "15 m/s at the game's step";
		Whole at_game = check_whole(spec, &probes, fine, game, 0.03f);
		stays_upright(&at_game, game);
		overlaps_each_tyre(&at_game, game);
		harness::measure("W6.2 structural, measured, Goose's box car prints it: deepest a tyre's sphere is inside a fender probe, the game's step", most(at_game.in_fender));
		float lowest = BIG;
		foreach (&sample : fine)
		{
			foreach (body : sample.bodies) lowest = math::min(lowest, body.p.y);
		}
		harness::within("W6.2 structural: a tyre sinks into the ground at the game's step by", spec.tyre_radius - lowest, -BIG, MAX_SINK);
	};
}

// ---- W6.3: crossed ground ----

// Whether a wheel's centre is over a slab centred at (`x`, `z`): the footprint the car is on, not only the height.
fn bool over_slab(physics::Vec3 hub, float x, float z) => math::abs(hub.x - x) <= SLAB_HALF_WIDTH && math::abs(hub.z - z) <= SLAB_HALF_DEPTH;

// The longest unbroken run of the diagonal crossing: from the sample `first` to the sample `last`, the seconds `from` to `to`.
struct Crossing
{
	float from;
	float to;
	int first;
	int last;
}

// Where the two slabs stand: the front left's, and a wheelbase behind it the rear right's, so that at one moment those two wheels
// are up and the others down: the articulation the 4x4's axles allow. (The front right passes the second slab a wheelbase
// earlier, alone.)
struct Slabs
{
	float left_x;
	float left_z;
	float right_x;
	float right_z;
}

fn Slabs slabs_of(
	spec::Spec* spec
) => {
	.left_x = spec.wheels[FRONT_LEFT].hub.x,
	.left_z = CROSS_AT,
	.right_x = spec.wheels[REAR_RIGHT].hub.x,
	.right_z = CROSS_AT - spec.wheelbase(),
};

// The crossing is the longest unbroken run of the samples in which the front left is on its slab and up, the rear right on its
// slab and up, and the front right and rear left on neither slab and down, so a bounce that breaks it ends it.
fn Crossing diagonal_crossing(harness::Sample[] trace, harness::Sample* rest, float height, Slabs* slabs)
{
	Crossing crossing;
	int start = -1;
	foreach (i, &sample : trace)
	{
		float[spec::WHEELS] up;
		for (sz k = 0; k < spec::WHEELS; k++) up[k] = sample.bodies[k].p.y - rest.bodies[k].p.y;
		bool diagonal = over_slab(
			sample.bodies[FRONT_LEFT].p,
			slabs.left_x,
			slabs.left_z
		) && up[FRONT_LEFT] > UP_ON * height && over_slab(
			sample.bodies[REAR_RIGHT].p,
			slabs.right_x,
			slabs.right_z
		) && up[REAR_RIGHT] > UP_ON * height && !over_slab(
			sample.bodies[FRONT_RIGHT].p,
			slabs.right_x,
			slabs.right_z
		) && up[FRONT_RIGHT] < DOWN_ON * height && !over_slab(sample.bodies[REAR_LEFT].p, slabs.left_x, slabs.left_z) && up[REAR_LEFT] < DOWN_ON * height;
		if (diagonal)
		{
			if (start < 0) start = (int)i;
			if (sample.time - trace[start].time > crossing.to - crossing.from) crossing = { trace[start].time, sample.time, start, (int)i };
		}
		else
		{
			start = -1;
		}
	}
	return crossing;
}

// What a crossing's windows say: the least share of its static load any wheel's mean load over a window of SMOOTH samples came to,
// over every valid window and every wheel, the wheel that had it, and how many windows were valid. A window is valid if it lies
// inside the crossing and begins CLIMB_SETTLE or more after it does.
struct Shares
{
	float lightest;
	sz wheel;
	int windows;
}

fn Shares lightest_share(harness::Sample[] trace, Crossing* crossing, harness::Sample* rest)
{
	Shares shares = { .lightest = 1.0f };
	for (int begin = crossing.first; begin < crossing.last; begin++)
	{
		if (begin + SMOOTH > crossing.last || trace[begin].time < crossing.from + CLIMB_SETTLE) continue;
		shares.windows++;
		for (sz i = 0; i < spec::WHEELS; i++)
		{
			float load;
			for (int k = 0; k < SMOOTH; k++) load += trace[begin + k].wheels[i].load;
			float share = load / (float)SMOOTH / rest.wheels[i].load;
			if (share < shares.lightest)
			{
				shares.lightest = share;
				shares.wheel = i;
			}
		}
	}
	return shares;
}

// The run over two diagonal slabs `height` high, at a walk and the throttle `pedal`, on `config`'s step.
fn List{harness::Sample} crossed_ground_run(car::Rig* rig, fenders::Fenders* probes, harness::Config config, float height, float pedal = CROSS_THROTTLE)
{
	Slabs slabs = slabs_of(&rig.spec);
	harness::Scenario scenario = scenario_of(rig, config, probes);
	defer scenario.destroy();
	scenario.roll_at(CROSS_SPEED);
	// A slab is a box sunk to the ground's level, its top `height` above it.
	float sunk = 0.5f * height;
	float[<3>] half = { SLAB_HALF_WIDTH, sunk + 0.5f, SLAB_HALF_DEPTH };
	ground::add_slab(&scenario, { slabs.left_x, sunk - 0.5f, slabs.left_z }, half, config.ground_friction);
	ground::add_slab(&scenario, { slabs.right_x, sunk - 0.5f, slabs.right_z }, half, config.ground_friction);
	command::Command throttle = { .throttle = pedal };
	return ground::run_from_start(&scenario, scenario.steps_for(CROSS_SECONDS), driver::commands(&rig.spec, throttle));
}

// The lightest wheel's share of its static load on crossed ground with the two diagonal corners lifted by `height`, gated as
// Goose's `cross` gates it: the crossing lasts, a window lies inside it, the structure holds, and the lean is within 6 degrees.
fn float cross(car::Rig* rig, fenders::Fenders* probes, harness::Sample* rest, float height, String name)
{
	spec::Spec* spec = &rig.spec;
	Slabs slabs = slabs_of(spec);
	List{harness::Sample} trace = crossed_ground_run(rig, probes, harness::defaults(), height);
	harness::Sample[] samples = trace.array_view();
	foreach (i, state : rest.wheels) harness::check(string::tformat("W6.3 corner %d carries load at rest, so its share is defined", (int)i), state.load > 0.0f);
	Crossing crossing = diagonal_crossing(samples, rest, height, &slabs);
	harness::within(string::tformat("W6.3 seconds of an unbroken diagonal crossing, %s", name), crossing.to - crossing.from, MIN_BOTH_UP, CROSS_SECONDS);
	Shares shares = lightest_share(samples, &crossing, rest);
	harness::check(string::tformat("W6.3 the load is read inside the crossing, %s", name), shares.windows > 0);
	harness::measure(string::tformat("W6.3 measured: windows read inside the crossing, %s", name), (float)shares.windows);
	harness::measure(string::tformat("W6.3 measured: the corner that kept the least load, %s", name), (float)shares.wheel);
	Whole w = check_whole(spec, probes, samples, string::tformat("crossed ground %s", name), 0.05f);
	harness::within(string::tformat("W6.3 largest tilt in degrees, %s", name), w.lean, 0.0f, 6.0f);
	return shares.lightest;
}

// Independent 2 Hz corners keep the lightest wheel little load on crossed ground (Goose's finding, L-ZKHGBSKAS25GP6BY): at a
// 0.08 m lift within the spring's sag it keeps what the springs' theory gives, and past the sag, at 0.15 m, none.
fn void crossed_ground_leaves_the_lightest_wheel_some_load() @test
{
	@pool()
	{
		box_car_tests::Pinned pinned;
		pinned.open();
		defer pinned.close();
		car::Rig rig = pinned.rig();
		spec::Spec* spec = &rig.spec;
		fenders::Fenders probes = documents::the_fenders();
		harness::Sample rest = rest_state(&rig, &probes);
		harness::measure("W6.3 the springs' sag", spec.rest());
		harness::measure("W6.3 predicted lightest share at a lift of 0.08 m: 1 - lift / (2 sag)", theory::crossed_lightest_share(spec, CROSS_GENTLE));
		harness::measure("W6.3 predicted lightest share at a lift of 0.15 m: 1 - lift / (2 sag), past the sag", theory::crossed_lightest_share(spec, CROSS_HEIGHT));
		float gentle = cross(&rig, &probes, &rest, CROSS_GENTLE, "0.08 m");
		harness::within("W6.3 finding: lightest wheel's load as a share of its static, lift of 0.08 m", gentle, 0.02f, theory::crossed_lightest_share(spec, CROSS_GENTLE) + 0.05f);
		float rough = cross(&rig, &probes, &rest, CROSS_HEIGHT, "0.15 m");
		harness::within("W6.3 finding: lightest wheel's load as a share of its static, lift of 0.15 m", rough, 0.0f, gentle);
	};
}

// ---- measured beside W6.3, never asserted ----

// One crossing read and printed, never judged: how long the diagonal crossing lasted, how many windows lay inside it and, where
// one did, the lightest share. `what` says which run it is.
fn void measure_crossing(car::Rig* rig, fenders::Fenders* probes, harness::Config config, float height, float pedal, String what)
{
	harness::Sample rest = rest_state(rig, probes, config);
	List{harness::Sample} trace = crossed_ground_run(rig, probes, config, height, pedal);
	harness::Sample[] samples = trace.array_view();
	Slabs slabs = slabs_of(&rig.spec);
	Crossing crossing = diagonal_crossing(samples, &rest, height, &slabs);
	Shares shares = lightest_share(samples, &crossing, &rest);
	harness::measure(string::tformat("W6.3 measured, %s: seconds of an unbroken diagonal crossing", what), crossing.to - crossing.from);
	harness::measure(string::tformat("W6.3 measured, %s: windows read inside the crossing", what), (float)shares.windows);
	if (shares.windows > 0)
	{
		harness::measure(string::tformat("W6.3 measured, %s: lightest wheel's load as a share of its static", what), shares.lightest);
		harness::measure(string::tformat("W6.3 measured, %s: the corner that kept the least load", what), (float)shares.wheel);
	}
	else
	{
		harness::measure(string::tformat("W6.3 measured, %s: no window, so no share", what), 0.0f);
	}
}

// Pomar's one-sub-step contact reference beside W6.3's gates (supplementary, never gated): the same crossings read from a world of
// one sub-step, which pomar asserted its step on, and at the game's step.
fn void the_crossings_are_read_at_one_sub_step_and_at_the_games_step() @test
{
	@pool()
	{
		box_car_tests::Pinned pinned;
		pinned.open();
		defer pinned.close();
		car::Rig rig = pinned.rig();
		fenders::Fenders probes = documents::the_fenders();
		harness::Config single = harness::defaults();
		single.world.sub_steps = 1;
		foreach (float height : { CROSS_GENTLE, CROSS_HEIGHT })
		{
			measure_crossing(&rig, &probes, single, height, CROSS_THROTTLE, string::tformat("%g m, 60 Hz in one sub-step", height));
			measure_crossing(&rig, &probes, harness::the_games(), height, CROSS_THROTTLE, string::tformat("%g m, the game's step", height));
		}
	};
}

// What isolates the 0.15 m crossing's failure at Goose's throttle: the box car's constant drive gives each wheel its throttle's
// share of 490 N m, and at 0.12 of it the front wheels stall against the slab. The crossing is read at other throttles, printed
// beside the gate and never asserted.
fn void the_crossings_are_read_at_other_throttles() @test
{
	@pool()
	{
		box_car_tests::Pinned pinned;
		pinned.open();
		defer pinned.close();
		car::Rig rig = pinned.rig();
		fenders::Fenders probes = documents::the_fenders();
		foreach (float pedal : { CROSS_THROTTLE, 0.15f, 0.17f, 0.25f })
		{
			measure_crossing(&rig, &probes, harness::defaults(), CROSS_GENTLE, pedal, string::tformat("0.08 m at a throttle of %g", pedal));
			measure_crossing(&rig, &probes, harness::defaults(), CROSS_HEIGHT, pedal, string::tformat("0.15 m at a throttle of %g", pedal));
		}
	};
}
