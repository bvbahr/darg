// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// W2, full throttle on flat ground (Goose's drive_tests at d4e4fb3, without W2.4): a constant torque at the wheels is the car's
// acceleration; past what grip can give the car gets grip's limit and no more; a wheel left to the solver's default spin clamp
// caps the car's speed; and at road speed the car rides on its tyres. W2.4, the 4x4's engine curve, gearbox and pulling away,
// is the drivetrain's and S4 carries it (the owner's ruling on question 5): the box car has the scenarios' constant drive only.
//
// It runs on the tyre read from skelly's pinned content, since the traction limit and the drift depend on its friction, so it
// is a test of the pinned sources. The ground's friction is the course's dry asphalt, and the world mixes the two by the product
// (D-G56RCNKVLOCELJNC), which is what the predictions are worked with.
//
// The Goose claims it confirms or contradicts (L-7GPZS5R3EZML2HV3, L-FPJ7IBNPAAUNB2AN) are the spin clamp at pi/4 radians a
// step (W2.2, gated), the spin's lead over the road at both rates (W2.1, gated), the off-centre mass creeping the car round
// (W2.1, the drift gated at the game's step and the 60 Hz run and the centred control measured), the spinning wheel sinking at
// road speed by rate (W2.5), the doubled warm-start with steering off and the zero load a rolling wheel reads on its last
// sub-step (both measured here and never asserted).
module darg::sources_tests::drive_tests;

import darg::box_car::car;
import darg::box_car::driver;
import darg::box_car::spec;
import darg::physics;
import darg::scenario::fixture;
import darg::scenario::harness;
import darg::scenario::motion;
import darg::scenario::theory;
import darg::sim::command;
import darg::sim::maths;
import darg::sources_tests::rig_tests;
import std::collections::list;
import std::math;

const float RUN_SECONDS = 9.0f;
const float TRACTION_SECONDS = 2.0f;
const float SPIN_SECONDS = 6.0f;
// A torque above what any wheel's grip can pass to the road, to see what grip gives alone.
const float TRACTION_TORQUE = 2760.0f;
const float ROAD_SPEED = 25.0f;
const float ROAD_SECONDS = 3.0f;
const float WARM_START_SECONDS = 2.0f;

const command::Command FULL_THROTTLE = { .throttle = 1.0f };

// The friction the world mixes for the tyre on the scenario's ground, by the product rule.
fn float mixed_friction(car::Rig* rig, harness::Config* config) => physics::product_friction(rig.tyre_friction, 0, config.ground_friction, 0);

// The full-throttle run of `seconds`, each wheel given `torque` at full.
fn List{harness::Sample} throttle_run(harness::Scenario* scenario, float seconds, float torque = driver::STEADY_TORQUE)
{
	return scenario.drive(FULL_THROTTLE, scenario.steps_for(seconds), torque);
}

// The last state of the full-throttle run of `fixture` under `config`.
fn harness::Sample drive_end(fixture::Fixture* fixture, harness::Config config)
{
	harness::Scenario scenario = harness::create_on(fixture, config);
	defer scenario.destroy();
	List{harness::Sample} trace = throttle_run(&scenario, RUN_SECONDS);
	return trace[trace.len() - 1];
}

// ---- torque to force, the spin clamp, squat ----

// W2.1 at 60 Hz: the speed follows a t, the car passes the speed the spin clamp would hold it to, the unsteered wheels stay
// straight, and the chassis settles at the springs' squat.
fn void the_car_accelerates_as_the_torque_says() @test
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
		List{harness::Sample} trace = throttle_run(&scenario, RUN_SECONDS);
		float a = theory::drive_acceleration(spec, driver::STEADY_TORQUE);
		harness::measure("W2 predicted acceleration", a);
		float worst;
		foreach (&sample : trace)
		{
			if (sample.time >= 2.0f) worst = math::max(worst, math::abs(motion::speed(sample) - a * sample.time) / (a * sample.time));
		}
		harness::within("W2.1 largest speed error against a t, as a share of a t", worst, 0.0f, 0.08f);
		harness::Sample last = trace[trace.len() - 1];
		float clamp = theory::spin_clamp_speed(spec, 1.0f / (float)scenario.config.world.step_hz);
		harness::within("W2.1 speed at the end passes the spin clamp's", motion::speed(&last), clamp, 100.0f);
		harness::within("W2.1 largest rear wheel steering angle under full throttle, degrees", motion::rear_steering_error(&trace), 0.0f, 0.05f);
		measure_drift(&last, "60 Hz");

		float squat = motion::degrees(theory::squat(spec, a));
		float pitch = motion::degrees(motion::mean_pitch(&trace, 3.0f, RUN_SECONDS));
		harness::within("W2.1 steady pitch in degrees against the springs' squat", pitch, squat - 0.25f, squat + 0.25f);
	};
}

// The drift shrinks with the solver's sub-step, which is why the game takes 8: the gate holds at the game's step, and the
// 60 Hz drift and the control's are measured. The control is the same car with its chassis's centre on the midline and each
// corner's share worked again for it (D-DU42U7DAXOV6LMZ7), which shows the 60 Hz drift comes of the push about the off-centre
// centre of mass.
fn void the_car_keeps_straight_at_the_games_step() @test
{
	@pool()
	{
		rig_tests::Pinned pinned;
		pinned.open();
		defer pinned.close();
		fixture::Fixture fixture = pinned.fixture();
		harness::Sample last = drive_end(&fixture, harness::the_games());
		measure_drift(&last, "the game's step");
		harness::within("W2.1 heading drift in degrees, the game's step", math::abs(motion::degrees(motion::heading(&last))), 0.0f, 0.5f);
		harness::within("W2.1 lateral drift, the game's step", math::abs(last.chassis.p.x), 0.0f, 1.0f);
	};
}

fn void the_centred_control_balances_and_is_measured() @test
{
	@pool()
	{
		rig_tests::Pinned pinned;
		pinned.open();
		defer pinned.close();
		fixture::Fixture fixture = pinned.fixture();
		harness::measure("W2.1 the chassis's centre of mass, left of the midline", fixture.rig.spec.chassis_centre.x);
		fixture::Fixture centred = fixture.with_chassis_centre_x(0.0f);
		// The shares the 4x4's springs carry, not those the spec would give: a car whose springs kept the old shares is off the midline.
		float balance;
		foreach (corner : fixture::GOLDEN_ORDER) balance += centred.real.corners[corner].share * centred.real.corners[corner].wheel.site.x;
		harness::within("W2.1 control: the corners' shares balance across on the moved centre, m", balance, -0.001f, 0.001f);
		harness::Sample last = drive_end(&centred, harness::defaults());
		measure_drift(&last, "60 Hz, control: centre on the midline");
		harness::Sample off_centre = drive_end(&fixture, harness::the_games());
		measure_drift(&off_centre, "the game's step");
		harness::Sample game_centred = drive_end(&centred, harness::the_games());
		measure_drift(&game_centred, "the game's step, control: centre on the midline");
	};
}

fn void measure_drift(harness::Sample* last, String name)
{
	harness::measure(string::tformat("W2.1 heading at the end in degrees, left positive, %s", name), motion::degrees(motion::heading(last)));
	harness::measure(string::tformat("W2.1 sideways at the end, left positive, %s", name), last.chassis.p.x);
}

// A wheel's spin runs ahead of the road by an amount that follows the size of its turn per step: at 60 Hz a wheel gets ahead of
// the speed it rolls at, though the car still gains speed as the torque says. At the game's step the lead is within the bound
// the design asked for. Goose found about 9 % at 60 Hz and 1.5 % at 240 Hz (L-7GPZS5R3EZML2HV3).
fn void the_wheels_spin_ahead_of_the_road_by_a_bounded_lead() @test
{
	@pool()
	{
		rig_tests::Pinned pinned;
		pinned.open();
		defer pinned.close();
		fixture::Fixture fixture = pinned.fixture();
		float slow = spin_lead(&fixture, harness::defaults());
		float fine = spin_lead(&fixture, harness::the_games());
		harness::within("W2.1 finding: wheel spin ahead of the road at 60 Hz", slow, 0.0f, 0.15f);
		harness::within("W2.1 wheel spin ahead of the road at the game's step", fine, 0.0f, 0.03f);
	};
}

fn float spin_lead(fixture::Fixture* fixture, harness::Config config)
{
	harness::Scenario scenario = harness::create_on(fixture, config);
	defer scenario.destroy();
	List{harness::Sample} trace = throttle_run(&scenario, SPIN_SECONDS);
	harness::Sample last = trace[trace.len() - 1];
	float worst;
	foreach (state : last.wheels) worst = math::max(worst, math::abs(state.spin_speed * fixture.rig.spec.tyre_radius / motion::speed(&last) - 1.0f));
	return worst;
}

// W2.2: the same drive with the wheels' bodies not allowed to turn fast stops at the speed pi/4 radians a step gives, which
// confirms Goose's claim of the clamp (L-7GPZS5R3EZML2HV3); W2.1's speed passing it is the control.
fn void a_wheel_without_fast_rotation_stops_at_the_spin_clamp() @test
{
	@pool()
	{
		rig_tests::Pinned pinned;
		pinned.open();
		defer pinned.close();
		fixture::Fixture fixture = pinned.fixture();
		harness::Scenario scenario = harness::create_on(&fixture, harness::defaults());
		defer scenario.destroy();
		foreach (&wheel : scenario.car.wheels)
		{
			harness::check("W2.2 the seam builds a wheel allowed to turn fast", physics::body_is_fast_rotation_allowed(wheel.body));
			physics::body_allow_fast_rotation(wheel.body, false);
			harness::check("W2.2 the negative control takes the permission away", !physics::body_is_fast_rotation_allowed(wheel.body));
		}
		List{harness::Sample} trace = throttle_run(&scenario, RUN_SECONDS);
		float cap = theory::spin_clamp_speed(&fixture.rig.spec, 1.0f / (float)scenario.config.world.step_hz);
		harness::Sample last = trace[trace.len() - 1];
		harness::measure("W2.2 predicted clamp speed without allow_fast_rotation", cap);
		harness::within("W2.2 speed at the end without allow_fast_rotation", motion::speed(&last), 0.0f, cap * 1.05f);
	};
}

// ---- the traction limit ----

// W2.3: under a torque no wheel's grip can pass to the road the car gets grip's limit and no more, the whole car's weight at
// the friction the world mixes for the tyre on the ground.
fn void the_car_is_limited_by_grip() @test
{
	@pool()
	{
		rig_tests::Pinned pinned;
		pinned.open();
		defer pinned.close();
		fixture::Fixture fixture = pinned.fixture();
		harness::Scenario scenario = harness::create_on(&fixture, harness::defaults());
		defer scenario.destroy();
		List{harness::Sample} trace = throttle_run(&scenario, TRACTION_SECONDS, TRACTION_TORQUE);
		harness::Sample last = trace[trace.len() - 1];
		float mixed = mixed_friction(&fixture.rig, &scenario.config);
		float grip = theory::grip_acceleration(&fixture.rig.spec, mixed);
		float a = (motion::speed(&last) - motion::speed(motion::at_time(&trace, 0.5f))) / (last.time - 0.5f);
		harness::measure("W2.3 the tyre's friction", fixture.rig.tyre_friction);
		harness::measure("W2.3 the ground's friction", scenario.config.ground_friction);
		harness::measure("W2.3 the friction the world mixes", mixed);
		harness::measure("W2.3 predicted grip acceleration", grip);
		harness::within("W2.3 acceleration as a share of grip's", a / grip, 0.9f, 1.02f);
		harness::within("W2.3 pitch in degrees", math::abs(motion::degrees(motion::pitch(&last))), 0.0f, 6.0f);
	};
}

// ---- the road ----

// W2.5: coasting at road speed the car stands on its tyres as it does at rest. A tyre turning far in one step leaves its contact
// behind within the step, and the solver lets it sink into the ground: Goose found the 4x4 at 25 m/s about a tenth of a metre
// low at 60 Hz (L-FPJ7IBNPAAUNB2AN). At the game's step the drop is within the bound.
fn void the_car_rides_at_road_speed() @test
{
	@pool()
	{
		rig_tests::Pinned pinned;
		pinned.open();
		defer pinned.close();
		fixture::Fixture fixture = pinned.fixture();
		harness::measure("W2.5 finding: drop below the rest height at road speed, 60 Hz", road_drop(&fixture, harness::defaults(), "60 Hz"));
		harness::within("W2.5 drop below the rest height at road speed, the game's step", road_drop(&fixture, harness::the_games(), "the game's step"), 0.0f, 0.01f);
	};
}

// How far the chassis sinks below its height at rest while coasting at road speed. A rolling wheel's last sub-step may read no
// load while the wheel is grounded (L-7GPZS5R3EZML2HV3): the wheel-steps that do are counted, and never asserted.
fn float road_drop(fixture::Fixture* fixture, harness::Config config, String rate)
{
	harness::Scenario rest = harness::create_on(fixture, config);
	defer rest.destroy();
	List{harness::Sample} standing = rest.run(rest.steps_for(1.0f));
	harness::Scenario scenario = harness::create_on(fixture, config);
	defer scenario.destroy();
	scenario.roll_at(ROAD_SPEED);
	List{harness::Sample} trace = scenario.run(scenario.steps_for(ROAD_SECONDS));
	float lowest = 100.0f;
	int grounded;
	int unloaded;
	foreach (&sample : trace)
	{
		if (sample.time >= 0.5f) lowest = math::min(lowest, sample.chassis.p.y);
		foreach (state : sample.wheels)
		{
			if (!state.grounded) continue;
			grounded++;
			if (state.load == 0.0f) unloaded++;
		}
	}
	harness::measure(string::tformat("W2.5 wheel-steps grounded while coasting, %s", rate), (float)grounded);
	harness::measure(string::tformat("W2.5 of them reading no load on the last sub-step, %s", rate), (float)unloaded);
	return standing[standing.len() - 1].chassis.p.y - lowest;
}

// ---- the warm start ----

// Goose found the spin impulse warm-started twice where steering is off, so an unsteered wheel at its motor limit gave 1.98 times
// its torque, and 1.000 with steering on and a zero limit (L-7GPZS5R3EZML2HV3). The seam builds every wheel with steering on; the
// control takes it off the rear pair. Measured, never asserted: the car's acceleration as a share of the torque's prediction, and
// a rear wheel's own spin torque as a share of its motor's limit.
fn void the_warm_start_is_measured_with_steering_off() @test
{
	@pool()
	{
		rig_tests::Pinned pinned;
		pinned.open();
		defer pinned.close();
		fixture::Fixture fixture = pinned.fixture();
		float a = theory::drive_acceleration(&fixture.rig.spec, driver::STEADY_TORQUE);
		foreach (bool steering : { true, false })
		{
			harness::Scenario scenario = harness::create_on(&fixture, harness::defaults());
			defer scenario.destroy();
			if (!steering)
			{
				for (int i = 2; i < spec::WHEELS; i++) physics::wheel_joint_enable_steering(scenario.car.wheels[i].joint, false);
			}
			List{harness::Sample} trace = throttle_run(&scenario, WARM_START_SECONDS);
			harness::Sample last = trace[trace.len() - 1];
			float measured = (motion::speed(&last) - motion::speed(motion::at_time(&trace, 0.5f))) / (last.time - 0.5f);
			String which = steering ? "rear steering on" : "rear steering off";
			harness::measure(string::tformat("W2 warm start, %s: acceleration as a share of the prediction", which), measured / a);
			harness::measure(
				string::tformat("W2 warm start, %s: a rear wheel's spin torque as a share of its limit", which),
				physics::wheel_joint_get_spin_torque(scenario.car.wheels[2].joint) / driver::STEADY_TORQUE
			);
			harness::measure(
				string::tformat("W2 warm start, %s: a front wheel's spin torque as a share of its limit", which),
				physics::wheel_joint_get_spin_torque(scenario.car.wheels[0].joint) / driver::STEADY_TORQUE
			);
		}
	};
}
