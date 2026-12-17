// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// W7, the grip changing under a car in a corner (Goose's grip_tests at d4e4fb3): a patch of lesser grip takes the car wide by what
// the patch can give, the car does not spin, and grip returns when it leaves; switching the friction of the ground's own shape in
// the middle of the corner is a different thing, and is gated beside it. Both use a friction of 0.35, and the world mixes it with
// the tyre's by the product (D-G56RCNKVLOCELJNC), so the limit every prediction is worked from is the tyre's friction times 0.35,
// over g, with no contact filter or pre-solve callback (D-PV3AU6XJN4FGTJT5).
//
// The car turns to the left throughout, as W5's does, so every signed reading has Goose's sign (steering_tests.c3). It runs on the
// tyre read from skelly's pinned content, since every gate is a share of that tyre's friction, so it is a test of the pinned
// sources. Every scenario runs at 60 Hz in 4 sub-steps, where Goose runs it, and the gate matrix places no W7 gate elsewhere.
//
// The windows are set by the wheels' hubs and not by the chassis's position: all four wheel centres over the patch, and any wheel
// within a tyre's radius of it (W7.1), as Goose's `presence` has them.
//
// The Goose claims it confirms or contradicts (the comments of grip_tests.goose, and the learning that a shape's friction change
// applies on the next step, L-7GPZS5R3EZML2HV3): the patch takes the car wide by its limit and not more (W7.1), the car does not
// spin, tip or stay out of grip after the patch (W7.1), the car corners at 0.64 of the bicycle's acceleration at 6.5 m/s before
// it (W7.1, L-ZKHGBSKAS25GP6BY), a corner on the plain ground asks more than the patch's limit (W7.1, the
// control), the switch is the only difference between its run and the held one (W7.2), and a shape's friction change applies on
// the next step (W7.2).
module darg::sources_tests::grip_tests;

import darg::physics;
import darg::scenario::fixture;
import darg::scenario::ground;
import darg::scenario::harness;
import darg::scenario::motion;
import darg::scenario::theory;
import darg::sim::maths;
import darg::sim::rig;
import darg::sim::wheel;
import darg::sources_tests::rig_tests;
import darg::sources_tests::steering_tests;
import std::collections::list;
import std::math;

const float SPEED = 6.5f;
const float COMMAND = 0.5f;
const float PATCH_FRICTION = 0.35f;
const float PATCH_Z = 6.0f;
const float PATCH_LENGTH = 14.0f;
const float PATCH_X_START = -4.0f;
const float PATCH_X_END = 8.0f;
// The patch stands this far above the ground; a tyre may touch both, inside the solver's slop (W3.4's raise).
const float PATCH_RAISE = 0.002f;
const float SWITCH_AT = 1.0f;
const float SECONDS = 5.0f;
// The tyres take this long to find a new slip after the grip changes.
const float SETTLING = 0.3f;
const float MIN_ON_PATCH = 0.5f;
const float BEFORE_FROM = 0.4f;
const float BEFORE_TO = 0.65f;

// The step the ground's friction is switched at, by Goose's arithmetic: the switch's time over the step's length, rounded.
fn int switch_tick() => (int)(SWITCH_AT / harness::time_of(1, harness::SCENARIO_HZ) + 0.5f);

// The steps of the whole run, by the same arithmetic.
fn int run_ticks() => (int)(SECONDS / harness::time_of(1, harness::SCENARIO_HZ) + 0.5f);

// The patch's slab in `scenario`'s world, a little above the ground.
fn BodyId add_patch(harness::Scenario* scenario)
{
	float[<3>] centre = { 0.5f * (PATCH_X_END + PATCH_X_START), -0.5f + PATCH_RAISE, PATCH_Z + 0.5f * PATCH_LENGTH };
	float[<3>] half = { 0.5f * (PATCH_X_END - PATCH_X_START), 0.5f, 0.5f * PATCH_LENGTH };
	return scenario.add_slab(centre, half, PATCH_FRICTION);
}

// A run of the corner on the plain ground, over the patch, or with the ground's own friction switched to the patch's at
// SWITCH_AT. The samples are in the temporary allocator, the starting state first.
fn List{harness::Sample} cornering(fixture::Fixture* fixture, bool patch, bool switch_ground)
{
	harness::Scenario scenario = harness::create_on(fixture, harness::defaults());
	defer scenario.destroy();
	scenario.roll_at(SPEED);
	if (patch) add_patch(&scenario);
	wheel::Command[rig::CORNERS] commands = scenario.commands(steering_tests::left(COMMAND));
	if (!switch_ground) return ground::run_from_start(&scenario, run_ticks(), commands);
	List{harness::Sample} trace = ground::run_from_start(&scenario, switch_tick(), commands);
	set_ground_friction(&scenario, PATCH_FRICTION);
	foreach (&sample : scenario.run_held(run_ticks() - switch_tick(), commands)) trace.push(*sample);
	return trace;
}

// Where the tyres stood after a step: wheels touching the patch and wheels touching the ground. The start has no step before
// it and no contacts to count.
struct Occupancy
{
	int on_patch;
	int on_ground;
}

// The occupancy at each sample of the corner over the patch, the start first, from a run of its own that is the same run: the
// samples of `cornering` cannot carry contacts, which are read between steps.
fn List{Occupancy} patch_occupancy(fixture::Fixture* fixture)
{
	harness::Scenario scenario = harness::create_on(fixture, harness::defaults());
	defer scenario.destroy();
	scenario.roll_at(SPEED);
	BodyId patch = add_patch(&scenario);
	wheel::Command[rig::CORNERS] commands = scenario.commands(steering_tests::left(COMMAND));
	List{Occupancy} seen;
	seen.tinit();
	seen.push({ });
	for (int i = 0; i < run_ticks(); i++)
	{
		scenario.step(commands);
		Occupancy here;
		foreach (&wheel : scenario.car.wheels)
		{
			if (scenario.touches(wheel.body, patch)) here.on_patch++;
			if (scenario.touches(wheel.body, scenario.ground)) here.on_ground++;
		}
		seen.push(here);
	}
	return seen;
}

// Prints what the tyres stood on over the steps between the samples from `from` to `to` seconds, as W3.4 does: a 2 mm raise is
// inside the solver's slop, so a wheel off the patch may touch it. Measured, never gated.
fn void print_occupancy(List{harness::Sample}* trace, List{Occupancy}* seen, String name, float from, float to)
{
	int steps;
	int on_patch;
	int on_ground;
	foreach (i, &sample : *trace)
	{
		// The step that ends at the window's first sample lies before it.
		if (i == 0 || (*trace)[i - 1].time < from - 1.0e-4f || sample.time > to + 1.0e-4f) continue;
		steps++;
		on_patch += (*seen)[i].on_patch;
		on_ground += (*seen)[i].on_ground;
	}
	harness::measure(string::tformat("W7.1 %s window: wheel-steps touching the patch, of %d between its samples", name, steps * rig::CORNERS), (float)on_patch);
	harness::measure(string::tformat("W7.1 %s window: wheel-steps touching the ground", name), (float)on_ground);
}

// Gives every shape of the ground the friction `friction`, which the next step's contacts read.
fn void set_ground_friction(harness::Scenario* scenario, float friction)
{
	CInt count = physics::body_get_shape_count(scenario.ground);
	ShapeId[] shapes = mem::talloc_array(ShapeId, (usz)count);
	physics::body_get_shapes(scenario.ground, shapes.ptr, count);
	foreach (shape : shapes) physics::shape_set_friction(shape, friction);
}

// A run reads only if it lasts to its end: a gate on a short or empty trace names itself and fails.
fn void lasts(List{harness::Sample}* trace, String name)
{
	harness::check(string::tformat("%s: the run lasts its %g s", name, SECONDS), trace.len() > 1 && (*trace)[trace.len() - 1].time >= SECONDS - 1.0e-4f);
}

// The acceleration across the travel, to its left, averaged over the steps of the window, which must hold some.
fn float across(List{harness::Sample}* trace, String name, float from, float to)
{
	motion::Acceleration mean = motion::mean_acceleration(trace, from, to);
	harness::check(string::tformat("%s: the window from %g s to %g s holds steps", name, from, to), mean.steps > 0);
	return mean.across;
}

// Whether a wheel's centre is over the patch, widened by `reach` all round: the tyre's radius for a wheel that touches it, nothing
// for one that is wholly on it.
fn bool over_patch(physics::Vec3 hub, float reach)
{
	return hub.x >= PATCH_X_START - reach && hub.x <= PATCH_X_END + reach && hub.z >= PATCH_Z - reach && hub.z <= PATCH_Z + PATCH_LENGTH + reach;
}

// The seconds, first and last, at which the wheels' centres were over the patch: every wheel at once, and any wheel within a
// tyre's radius of it. `seen` is whether any wheel ever was; `all_seen` whether all four ever were.
struct Presence
{
	float all_from;
	float all_to;
	float any_from;
	float any_to;
	bool seen;
	bool all_seen;
}

fn Presence presence(List{harness::Sample}* trace, float radius)
{
	Presence p;
	foreach (&sample : *trace)
	{
		int on;
		int touching;
		foreach (&body : sample.bodies)
		{
			if (over_patch(body.p, 0.0f)) on++;
			if (over_patch(body.p, radius)) touching++;
		}
		if (touching > 0)
		{
			if (!p.seen)
			{
				p.any_from = sample.time;
				p.seen = true;
			}
			p.any_to = sample.time;
		}
		if (on == rig::CORNERS)
		{
			if (!p.all_seen)
			{
				p.all_from = sample.time;
				p.all_seen = true;
			}
			p.all_to = sample.time;
		}
	}
	return p;
}

// The friction the patch makes with the pinned tyre, by the product rule, as the acceleration it limits the car to.
fn float patch_limit(rig::Rig* rg) => theory::grip_acceleration(rg, physics::product_friction(theory::tyre_of(rg).friction, 0, PATCH_FRICTION, 0));

// W7.1: a car cornering at 6.5 m/s over a patch of 0.35 is held to the patch's limit while all four wheels are on it, and not to
// the plain ground's, which would give it more; it does not spin, tip or slide on after the patch.
fn void a_patch_holds_the_corner_to_its_limit() @test
{
	@pool()
	{
		rig_tests::Pinned pinned;
		pinned.open();
		defer pinned.close();
		fixture::Fixture fixture = pinned.fixture();
		rig::Rig* rg = &fixture.rig;
		List{harness::Sample} clear = cornering(&fixture, false, false);
		List{harness::Sample} trace = cornering(&fixture, true, false);
		lasts(&clear, "W7.1 plain ground");
		lasts(&trace, "W7.1 patch");
		float limit = patch_limit(rg);
		float curvature = theory::bicycle_curvature(rg, theory::bicycle_tan_steer(rg, COMMAND));
		harness::measure("W7.1 the patch's limit, tyre x patch x g", limit);
		Presence there = presence(&trace, theory::tyre_radius(rg));
		// Before the patch: the lateral acceleration the bicycle's curvature asks at the speed the car then has.
		harness::check("W7.1 the pre-patch window ends before any wheel is on the patch", there.seen && there.any_from > BEFORE_TO);
		float before = across(&trace, "W7.1 before the patch", BEFORE_FROM, BEFORE_TO);
		float speed = motion::ground_speed(motion::at_time(&trace, 0.5f * (BEFORE_FROM + BEFORE_TO)));
		harness::measure("W7.1 predicted lateral acceleration at the speed then", curvature * speed * speed);
		harness::within("W7.1 lateral acceleration before the patch, as a share of the bicycle's", before / (curvature * speed * speed), 0.6f, 1.1f);
		harness::measure("W7.1 any wheel first on the patch", there.any_from);
		harness::measure("W7.1 all four wheels first on the patch", there.all_from);
		harness::measure("W7.1 all four wheels last on the patch", there.all_to);
		harness::measure("W7.1 any wheel last on the patch", there.any_to);
		harness::check("W7.1 the wheels meet the patch and leave it", there.seen && there.any_to < SECONDS - 1.0f);
		harness::check("W7.1 all four wheels are on the patch at once", there.all_seen);
		float seconds_on = there.all_to - there.all_from;
		harness::measure("W7.1 seconds with all four wheels on the patch", seconds_on);
		harness::check(string::tformat("W7.1 seconds with all four wheels on the patch is at least %g", MIN_ON_PATCH), seconds_on >= MIN_ON_PATCH);
		float from = there.all_from + SETTLING;
		// What the tyres touched in the windows, from the same run read between its steps: measured beside the figures, since the
		// patch is raised only 2 mm and a wheel off it may touch it.
		List{Occupancy} seen = patch_occupancy(&fixture);
		harness::check("W7.1 the contacts are read over the same run as the samples", seen.len() == trace.len());
		print_occupancy(&trace, &seen, "on-patch", from, there.all_to);
		print_occupancy(&trace, &seen, "approach", BEFORE_FROM, BEFORE_TO);
		float on = across(&trace, "W7.1 on the patch", from, there.all_to);
		float control = across(&clear, "W7.1 control on plain ground", from, there.all_to);
		harness::measure("W7.1 control: lateral acceleration on plain ground, same window", control);
		harness::within("W7.1 lateral acceleration on the patch as a share of its limit", on / limit, 0.8f, 1.2f);
		// The plain ground would give the car more than the patch's limit; the patch must take that away.
		harness::within("W7.1 lateral acceleration on the patch as a share of the plain ground's", on / control, 0.5f, 0.88f);
		harness::measure("W7.1 side-slip on the patch in degrees", motion::degrees(motion::sideslip(motion::at_time(&trace, there.all_to))));
		float yaw;
		float roll;
		float spin;
		float lean;
		bool all_finite = true;
		foreach (&sample : trace)
		{
			yaw = math::max(yaw, math::abs(sample.angular_velocity.y));
			roll = math::max(roll, math::abs(motion::degrees(motion::roll(sample))));
			spin = math::max(spin, maths::vector(sample.angular_velocity).length());
			lean = math::max(lean, motion::lean_degrees(sample.chassis));
			all_finite = all_finite && motion::finite(sample);
		}
		float steady = math::abs(motion::at_time(&trace, BEFORE_TO).angular_velocity.y);
		harness::check("W7.1: every state stays finite", all_finite);
		harness::within("W7.1 peak yaw rate as a share of the steady rate", yaw / steady, 0.0f, 1.5f);
		harness::within("W7.1 largest roll in degrees", roll, 0.0f, 12.0f);
		harness::within("W7.1 largest lean of the chassis' up in degrees", lean, 0.0f, 12.0f);
		harness::within("W7.1 peak chassis angular velocity", spin, 0.0f, 3.0f);
		float after = math::min(there.any_to + 1.0f, SECONDS);
		harness::within("W7.1 side-slip 1 s after the patch, in degrees", math::abs(motion::degrees(motion::sideslip(motion::at_time(&trace, after)))), 0.0f, 5.0f);
	};
}

// Whether two samples hold equal chassis velocities.
fn bool same_velocity(harness::Sample* a, harness::Sample* b) => maths::vector(a.velocity) == maths::vector(b.velocity);

// Whether two samples hold equal chassis positions and velocities.
fn bool same_state(harness::Sample* a, harness::Sample* b) => same_velocity(a, b) && maths::vector(a.chassis.p) == maths::vector(b.chassis.p);

// W7.2: the friction of the ground's own shape changed in the middle of the corner. The chassis's positions and velocities are
// equal to those of a run with no switch up to the switch, so the difference after it is the switch's, and it shows in the
// velocity from the next step.
fn void switching_the_ground_takes_the_corner_to_the_new_limit() @test
{
	@pool()
	{
		rig_tests::Pinned pinned;
		pinned.open();
		defer pinned.close();
		fixture::Fixture fixture = pinned.fixture();
		List{harness::Sample} held = cornering(&fixture, false, false);
		List{harness::Sample} switched = cornering(&fixture, false, true);
		lasts(&held, "W7.2 held");
		lasts(&switched, "W7.2 switched");
		float limit = patch_limit(&fixture.rig);
		sz at = (sz)switch_tick();
		harness::measure("W7.2 the new friction's limit", limit);
		// Sample `at` is the state the switch is applied to, so the two agree through it, and the velocity parts at the next.
		bool same = true;
		for (sz i = 0; i <= at; i++) same = same && same_state(&held[i], &switched[i]);
		harness::check("W7.2 the two runs have equal chassis positions and velocities up to and including the switch's sample", same);
		float first = across(&switched, "W7.2 switched, just after the switch", SWITCH_AT, SWITCH_AT + 0.1f);
		float first_held = across(&held, "W7.2 held, just after the switch", SWITCH_AT, SWITCH_AT + 0.1f);
		harness::measure("W7.2 lateral acceleration in the 0.1 s after the switch", first);
		harness::measure("W7.2 control: the same with no switch", first_held);
		harness::check("W7.2 the next step's chassis velocity already differs from the control's", !same_velocity(&held[at + 1], &switched[at + 1]));
		harness::within("W7.2 lateral acceleration in the 0.1 s after the switch, as a share of the control's", first / first_held, 0.4f, 0.85f);
		float held_later = across(&held, "W7.2 held, once settled", SWITCH_AT + SETTLING, SWITCH_AT + 1.5f);
		harness::measure("W7.2 control: lateral acceleration once settled, as a share of the new limit", held_later / limit);
		harness::check("W7.2 the control stays over the new limit", held_later > 1.1f * limit);
		float settled = across(&switched, "W7.2 switched, once settled", SWITCH_AT + SETTLING, SWITCH_AT + 1.5f);
		harness::within("W7.2 lateral acceleration once settled, as a share of the new limit", settled / limit, 0.8f, 1.2f);
		harness::within("W7.2 lateral acceleration once settled, as a share of the control's", settled / held_later, 0.5f, 0.88f);
	};
}
