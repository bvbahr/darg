// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// W1, the box car at rest on its wheel joints: that it stands where the spring theory says, in the loads the lever rule gives,
// rings down at the ride it was given, sleeps and wakes, and holds or rolls on a slope. It runs with the tyre read from skelly's
// pinned content, which the slope's hold depends on, so it is a test of the pinned sources.
//
// The Goose claims it confirms or contradicts (L-7GPZS5R3EZML2HV3) are the spring on the joint's reduced mass with the ring
// at the asked ride, the manifolds' load against the weight, and the total normal impulse over a step against the weight. The
// first two are gated; the last is measured beside the load and never asserted. The joint's own constraint force is not read:
// Box3D's getter for it is faulty at the pin (STATE.md).
module darg::sources_tests::rest_tests;

import darg::physics;
import darg::scenario::fixture;
import darg::scenario::harness;
import darg::scenario::theory;
import darg::sim::command;
import darg::sim::maths;
import darg::sim::rig;
import darg::sim::world;
import darg::sources_tests::rig_tests;
import std::collections::list;
import std::math;

const float SETTLE_SECONDS = 5.0f;
// How far the ring-down starts above rest.
const float RING_OFFSET = 0.05f;
const float RING_SECONDS = 3.0f;
const float SLEEP_SECONDS = 3.0f;
const float WAKE_SECONDS = 0.5f;
const float SLOPE = 0.2617994f; // 15 degrees
const float HOLD_SECONDS = 5.0f;
const float ROLL_SECONDS = 3.0f;

const float[<3>] UP = { 0.0f, 1.0f, 0.0f };

// The chassis's tilt from level, in degrees.
fn float lean_degrees(physics::Quat q)
{
	float[<3>] up = maths::rotate(q, UP);
	return math::asin(math::min(math::sqrt(up.x * up.x + up.z * up.z), 1.0f)) * 180.0f / (float)math::PI;
}

// ---- the car stands on its springs ----

// Goose's W1.1 at 60 Hz, which the Gate matrix does not move: the chassis stands at its height, level, every spring at its sag,
// the loads sum to the weight and are each the lever rule's, and the joints hold.
fn void the_car_stands_on_its_springs() @test
{
	@pool()
	{
		rig_tests::Pinned pinned;
		pinned.open();
		defer pinned.close();
		fixture::Fixture fixture = pinned.fixture();
		rig::Rig* rg = &fixture.rig;
		harness::Scenario scenario = harness::create_on(&fixture, harness::defaults());
		defer scenario.destroy();
		List{harness::Sample} trace = scenario.run(scenario.steps_for(SETTLE_SECONDS));
		harness::Sample last = trace[trace.len() - 1];

		harness::within("W1.1 chassis height drift", math::abs(last.chassis.p.y - rg.standing_height), 0.0f, 0.005f);
		harness::within("W1.1 settled lean from the showroom's level pose, degrees", lean_degrees(last.chassis.q), 0.0f, 0.02f);

		float[rig::CORNERS] static_loads = theory::static_loads(rg);
		float rest = theory::rest(rg);
		float radius = theory::tyre_radius(rg);
		float load;
		float front;
		float worst_separation;
		float worst_angle;
		float worst_penetration;
		float worst_travel;
		float worst_share;
		foreach (i, state : last.wheels)
		{
			load += state.load;
			if (i < 2) front += state.load;
			worst_separation = math::max(worst_separation, state.separation);
			worst_angle = math::max(worst_angle, state.angular_separation);
			worst_travel = math::max(worst_travel, math::abs(state.travel - rest) / rest);
			worst_penetration = math::max(worst_penetration, math::abs(last.bodies[i].p.y - radius));
			worst_share = math::max(worst_share, math::abs(state.load / static_loads[i] - 1.0f));
		}
		float weight = theory::weight(rg);
		float front_share = 1.0f - theory::rear_share(rg);
		harness::within("W1.1 largest travel error against the spring theory, as a share", worst_travel, 0.0f, 0.2f);
		harness::within("W1.1 largest tyre penetration", worst_penetration, 0.0f, 0.005f);
		harness::near("W1.1 wheel loads sum to the car's weight", load, weight, 0.02f);
		harness::within("W1.1 front share of the load", front / load, front_share - 0.01f, front_share + 0.01f);
		harness::within("W1.1 largest wheel load off its static share, as a share", worst_share, 0.0f, 0.05f);
		harness::within("W1.1 largest joint linear separation", worst_separation, 0.0f, 0.001f);
		harness::within("W1.1 largest joint angular separation", worst_angle, 0.0f, 0.005f);
		bool touched;
		foreach (&sample : trace) foreach (state : sample.wheels) touched = touched || state.touches_chassis;
		harness::check("W1.1: no wheel touches the chassis", !touched);

		the_step_impulse(&scenario, &last, weight);
	};
}

// The total normal impulse over the step against the weight, measured beside the load and never asserted: Goose found it about
// twice over, as the relax pass counts.
fn void the_step_impulse(harness::Scenario* scenario, harness::Sample* last, float weight)
{
	float impulse;
	foreach (state : last.wheels) impulse += state.step_impulse;
	float step = 1.0f / (float)scenario.config.world.step_hz;
	harness::measure("W1.1 weight, N", weight);
	harness::measure("W1.1 the manifolds' total normal impulse over the step, as a force, as a share of the weight", impulse / step / weight);
}

// The same car at the game's step, measured beside and never gated: the load reading at 8 sub-steps.
fn void the_car_at_the_games_step_is_measured() @test
{
	@pool()
	{
		rig_tests::Pinned pinned;
		pinned.open();
		defer pinned.close();
		fixture::Fixture fixture = pinned.fixture();
		rig::Rig* rg = &fixture.rig;
		harness::Scenario scenario = harness::create_on(&fixture, harness::the_games());
		defer scenario.destroy();
		List{harness::Sample} trace = scenario.run(scenario.steps_for(SETTLE_SECONDS));
		harness::Sample last = trace[trace.len() - 1];
		float load;
		float worst_travel;
		foreach (state : last.wheels)
		{
			load += state.load;
			worst_travel = math::max(worst_travel, math::abs(state.travel - theory::rest(rg)) / theory::rest(rg));
		}
		harness::measure("W1.1 at the game's step: wheel loads as a share of the weight", load / theory::weight(rg));
		harness::measure("W1.1 at the game's step: chassis height drift", math::abs(last.chassis.p.y - rg.standing_height));
		harness::measure("W1.1 at the game's step: largest travel error as a share", worst_travel);
		the_step_impulse(&scenario, &last, theory::weight(rg));
	};
}

// ---- the ring-down ----

// The ride a car is given is the ride it has: released 5 cm too high, the chassis's first undershoot and the time it takes say
// its damping ratio and body frequency. A ratio of 0.7 leaves a second peak a thousandth of the first, so the first undershoot
// is what there is to measure (a log decrement over two peaks is not). The ride's own undershoot and time, worked from its
// frequency and ratio, are printed beside.
fn void the_car_rings_down_at_its_ride() @test
{
	@pool()
	{
		rig_tests::Pinned pinned;
		pinned.open();
		defer pinned.close();
		fixture::Fixture fixture = pinned.fixture();
		rig::Rig* rg = &fixture.rig;
		float body_hertz = rg.ride_hertz;
		float body_damping_ratio = rg.ride_damping_ratio;
		harness::Scenario scenario = harness::create_on(&fixture, harness::defaults(), RING_OFFSET, RING_OFFSET);
		defer scenario.destroy();
		List{harness::Sample} trace = scenario.run(scenario.steps_for(RING_SECONDS));
		float low;
		float low_time;
		foreach (&sample : trace)
		{
			float height = sample.chassis.p.y - rg.standing_height;
			if (height < low)
			{
				low = height;
				low_time = sample.time;
			}
		}
		float undershoot = -low / RING_OFFSET;
		float decrement = math::ln(1.0f / math::max(undershoot, 0.0001f));
		float damping = decrement / math::sqrt((float)(math::PI * math::PI) + decrement * decrement);
		float hertz = 1.0f / (2.0f * low_time * math::sqrt(1.0f - damping * damping));
		harness::measure("W1.2 asked ride, hertz", body_hertz);
		harness::measure("W1.2 asked ride, damping ratio", body_damping_ratio);
		harness::measure("W1.2 predicted first undershoot as a share of the release height", theory::undershoot(body_damping_ratio));
		harness::measure("W1.2 first undershoot as a share of the release height", undershoot);
		harness::measure("W1.2 predicted time of the first minimum", theory::first_minimum_time(body_hertz, body_damping_ratio));
		harness::measure("W1.2 time of the first minimum", low_time);
		harness::near("W1.2 body damping ratio", damping, body_damping_ratio, 0.15f / body_damping_ratio);
		harness::near("W1.2 body frequency", hertz, body_hertz, 0.2f);
		harness::within("W1.2 height 3 s after release", trace[trace.len() - 1].chassis.p.y - rg.standing_height, -0.005f, 0.005f);
	};
}

// ---- sleep and wake ----

fn void the_car_sleeps_and_wakes() @test
{
	@pool()
	{
		rig_tests::Pinned pinned;
		pinned.open();
		defer pinned.close();
		fixture::Fixture fixture = pinned.fixture();
		harness::Config config = harness::defaults();
		config.world.enable_sleep = true;
		harness::Scenario scenario = harness::create_on(&fixture, config);
		defer scenario.destroy();
		scenario.run(scenario.steps_for(SLEEP_SECONDS));
		harness::check("W1.3: a car left alone falls asleep within 3 s", !physics::body_is_awake(scenario.car.chassis));

		// Box3D's own setters change the joint and nothing wakes: the seam wakes the island itself.
		foreach (&wheel : scenario.car.wheels)
		{
			physics::wheel_joint_set_max_spin_torque(wheel.joint, 500.0f);
			physics::wheel_joint_set_spin_motor_speed(wheel.joint, 100.0f);
		}
		for (int i = 0; i < 30; i++) world_step(&scenario);
		harness::check("W1.3: finding, a motor set through the joint's setters does not wake a sleeping car", !physics::body_is_awake(scenario.car.chassis));

		command::Command throttle = { .throttle = 1.0f };
		List{harness::Sample} pushed = scenario.drive(throttle, scenario.steps_for(WAKE_SECONDS));
		// Signed along the chassis's forward axis: a car pushed backwards is not woken forwards.
		harness::Sample woken = pushed[pushed.len() - 1];
		float forward = maths::dot(maths::vector(woken.velocity), maths::rotate(woken.chassis.q, { 0.0f, 0.0f, 1.0f }));
		harness::within("W1.3 forward speed 0.5 s after a throttle to a sleeping car", forward, 0.5f, 100.0f);
	};
}

// A step of the world with no command given, as the setters' finding needs: the seam would set the motors back.
fn void world_step(harness::Scenario* scenario) => world::step(scenario.world, &scenario.config.world);

// ---- the slope ----

// The car on a 15 degree slope with the handbrake pulled, which holds the rear wheels only: the whole car's pull along the slope
// against the torque the handbrake holds, both printed beside the distance moved.
fn void the_handbrake_holds_the_car_on_a_slope() @test
{
	@pool()
	{
		rig_tests::Pinned pinned;
		pinned.open();
		defer pinned.close();
		fixture::Fixture fixture = pinned.fixture();
		rig::Rig* rg = &fixture.rig;
		harness::Config config = harness::defaults();
		config.tilt = SLOPE;
		harness::Scenario scenario = harness::create_on(&fixture, config);
		defer scenario.destroy();
		harness::Sample start = scenario.sample();
		command::Command pulled = { .handbrake = 1.0f };
		List{harness::Sample} trace = scenario.drive(pulled, scenario.steps_for(HOLD_SECONDS));
		float moved = (maths::vector(trace[trace.len() - 1].chassis.p) - maths::vector(start.chassis.p)).length();
		harness::measure("W1.4 torque the slope pulls the wheels with, N m", theory::slope_torque(rg, SLOPE));
		harness::measure("W1.4 torque the handbrake holds with, N m", theory::handbrake_torque(rg));
		harness::within("W1.4 distance moved on a 15 degree slope with the handbrake", moved, 0.0f, 0.05f);
	};
}

// The roll down a slope that a wheel joint's free wheels give: gravity along the slope, less the tyres' rolling drag, over the
// car's mass and what the wheels' spin takes as inertia. A 32-sided tyre does not roll so freely: every facet that lands takes
// a share of the roll's energy, so it keeps 0.6 to 0.9 of the free roll (Goose's finding, a gate here as there).
fn void the_free_wheels_roll_down_a_slope() @test
{
	@pool()
	{
		rig_tests::Pinned pinned;
		pinned.open();
		defer pinned.close();
		fixture::Fixture fixture = pinned.fixture();
		float free = theory::free_roll_distance(&fixture.rig, SLOPE, ROLL_SECONDS);
		harness::near("W1.4 distance rolled down a 15 degree slope", rolled_down_a_slope(&fixture), free, 0.05f);
		fixture::Fixture faceted = fixture.with_tyre_sides(32);
		harness::within("W1.4 finding: share of the free roll a 32-sided tyre keeps", rolled_down_a_slope(&faceted) / free, 0.6f, 0.9f);
	};
}

fn float rolled_down_a_slope(fixture::Fixture* fixture)
{
	harness::Config config = harness::defaults();
	config.tilt = SLOPE;
	harness::Scenario scenario = harness::create_on(fixture, config);
	defer scenario.destroy();
	harness::Sample start = scenario.sample();
	List{harness::Sample} trace = scenario.run(scenario.steps_for(ROLL_SECONDS));
	return (maths::vector(trace[trace.len() - 1].chassis.p) - maths::vector(start.chassis.p)).length();
}

// The step's impulse is every point's, whatever its state at the step's end: a point that reads ungrounded (Box3D measures its
// separation before solving, so it may still touch) and accumulated impulse still counts it. This proves the sum is not
// filtered by the end state, not that the tyre physically left the ground. The 4x4's 32-sided tyres give no such step at 60 Hz in
// 4 sub-steps, where the box car's did (measured: none in 3 s), and give them at the game's step, so this runs there: the
// property is of the seam's reading, not of a rate (S4 PR 8, flagged for the owner).
fn void a_point_read_as_ungrounded_still_counts_its_impulse() @test
{
	@pool()
	{
		rig_tests::Pinned pinned;
		pinned.open();
		defer pinned.close();
		fixture::Fixture fixture = pinned.fixture().with_tyre_sides(32);
		harness::Config config = harness::the_games();
		config.tilt = SLOPE;
		harness::Scenario scenario = harness::create_on(&fixture, config);
		defer scenario.destroy();
		List{harness::Sample} trace = scenario.run(scenario.steps_for(ROLL_SECONDS));
		int ungrounded;
		foreach (sample : trace)
		{
			foreach (state : sample.wheels)
			{
				if (!state.grounded && state.step_impulse > 0.0f) ungrounded++;
			}
		}
		harness::measure("W1.4 wheel-steps with positive accumulated impulse despite an ungrounded reading", (float)ungrounded);
		harness::check("W1.4: positive accumulated impulse is counted despite an ungrounded reading", ungrounded > 0);
	};
}
