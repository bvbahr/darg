// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// W10, the wheel's shape and its rolling resistance (Goose's wheel_shape_tests at d4e4fb3): a sphere rolls without noise, a
// prism of 32 or 16 sides, the hulls the faceted wheel is made of, grips a flat patch; this measures what each costs at the
// export's tyre width, and whether the material's rolling resistance is a usable drag. W1.4 gates the 32-sided tyre on a slope;
// this is the faceted wheel at speed, which it left here.
//
// Only the sphere is gated, as Goose gates it, at Goose's bounds: it loses under 3 % of 15 m/s in 10 s, turns under half a degree,
// rides with a vertical acceleration under 0.5 m/s2, reaches its steering angle at a standstill within a degree, and the tyre's
// rolling resistance drags it by 0.7 to 1.3 of its share of gravity. The hulls are measured and never asserted. A run that is
// short of its seconds, or a window that holds no step, fails its check by name instead of reading a starting value.
//
// Every run is at 60 Hz in 4 sub-steps, where Goose runs it, and the gate matrix places no W10 gate elsewhere. It runs among the
// sources' tests on the pinned tyre, whose friction the hulls grip with.
//
// The Goose claims it confirms or contradicts (L-4PMAVJAW3V3UP36J, D-LSGJGT7RDXZBPSIH): a sphere loses 0.1 % of 15 m/s in 10 s
// where a 32-gon loses 74 % and a 16-gon 99 %, and the tyre material's rolling resistance is a clean drag, 0.015 giving 1.004 of
// 0.015 g.
module darg::sources_tests::wheel_shape_tests;

import darg::physics;
import darg::scenario::fixture;
import darg::scenario::ground;
import darg::scenario::harness;
import darg::scenario::motion;
import darg::scenario::theory;
import darg::sim::command;
import darg::sim::rig;
import darg::sim::wheel;
import darg::sources_tests::rig_tests;
import std::collections::list;
import std::math;

const float COAST_SPEED = 15.0f;
const float COAST_SECONDS = 10.0f;
// The car first settles from its placement, so the ride is read from the second second.
const float SETTLED = 1.0f;
const float STEER_SECONDS = 1.0f;
const float STEER_READ_AT = 0.5f;
// A full steer to the left: the front left wheel is the inner one, as Goose's positive steer has it.
const command::Command FULL_LEFT = { .steer = -1.0f };
const int FRONT_LEFT = 1;

// The rig with its tyres of `sides` sides (0 for the sphere) and rolling resistance `resistance`.
fn fixture::Fixture shaped(fixture::Fixture* given, int sides, float resistance)
{
	return given.with_tyre_sides(sides).with_rolling_resistance(resistance);
}

fn String label(int sides) => sides == 0 ? "sphere" : string::tformat("%d-gon", sides);

// The car rolling at COAST_SPEED with its wheels free, for COAST_SECONDS, the starting state first.
fn List{harness::Sample} coast(fixture::Fixture* fixture)
{
	harness::Scenario scenario = harness::create_on(fixture, harness::defaults());
	defer scenario.destroy();
	scenario.roll_at(COAST_SPEED);
	wheel::Command[rig::CORNERS] free;
	return ground::run_from_start(&scenario, scenario.steps_for(COAST_SECONDS), free);
}

// The steps a second of these runs holds.
fn int rate() => harness::defaults().world.step_hz;

// The run is the whole one asked, by `contiguous`, which the motion readings below refuse otherwise: a gate reads a run's last
// sample and steps, which a short, long, gapped or empty run would leave a starting value or another run's.
fn void is_the_run_asked(List{harness::Sample}* trace, float seconds, String name)
{
	harness::check(string::tformat("%sthe run is the %g s asked, contiguous from its start", name, seconds), motion::contiguous(trace.array_view(), rate(), seconds));
}

// ---- the wheel's shape ----

// W10.1: the car coasting at 15 m/s, wheels free and the tyres without rolling resistance, for 10 s.
fn void rolls_free(fixture::Fixture* given, int sides)
{
	fixture::Fixture shape = shaped(given, sides, 0.0f);
	String name = string::tformat("W10.1 %s coasting at %g m/s for %g s: ", label(sides), COAST_SPEED, COAST_SECONDS);
	List{harness::Sample} trace = coast(&shape);
	is_the_run_asked(&trace, COAST_SECONDS, name);
	motion::Roughness ride;
	harness::check(string::tformat("%sthe ride is read from the run", name), motion::coast_roughness(trace.array_view(), rate(), COAST_SECONDS, SETTLED, &ride));
	harness::check(string::tformat("%sthe window after the first second holds steps", name), ride.steps > 0);
	float rms = math::sqrt(ride.mean_square);
	harness::Sample* last = &trace[trace.len() - 1];
	float lost;
	harness::check(string::tformat("%sthe speed lost is read from the run", name), motion::coast_speed_lost(trace.array_view(), rate(), COAST_SECONDS, COAST_SPEED, &lost));
	float heading = motion::degrees(motion::heading(last));
	harness::measure(string::tformat("%spredicted speed lost, with the tyres' drag (none here) over the speed, share", name), theory::coast_deceleration(&shape.rig) * COAST_SECONDS / COAST_SPEED);
	harness::measure(string::tformat("%sspeed lost over the ground, share", name), lost);
	harness::measure(string::tformat("%sheading turned in degrees", name), heading);
	harness::measure(string::tformat("%svertical acceleration RMS", name), rms);
	// The hulls are measured only: they lose most of the speed (the design's bound was 3 %).
	if (sides == 0)
	{
		harness::within(string::tformat("%sspeed lost over the ground, share", name), lost, 0.0f, 0.03f);
		harness::within(string::tformat("%sheading turned in degrees", name), math::abs(heading), 0.0f, 0.5f);
		harness::within(string::tformat("%svertical acceleration RMS", name), rms, 0.0f, 0.5f);
	}
}

// W10.2: held at a full steer on the spot, the front wheels turn towards their Ackermann angle, which a hull's facets may fight.
fn void steers_at_a_standstill(fixture::Fixture* given, int sides)
{
	fixture::Fixture shape = shaped(given, sides, 0.0f);
	harness::Scenario scenario = harness::create_on(&shape, harness::defaults());
	defer scenario.destroy();
	List{harness::Sample} trace = ground::run_from_start(&scenario, scenario.steps_for(STEER_SECONDS), scenario.commands(FULL_LEFT));
	String name = string::tformat("W10.2 %s at a standstill, steering error in degrees", label(sides));
	is_the_run_asked(&trace, STEER_SECONDS, string::tformat("%s: ", name));
	float target = theory::inner_wheel_angle(&shape.rig, 1.0f);
	harness::Sample* there;
	harness::check(
		string::tformat("%s: the sample at %g s is read from the run by its tick", name, STEER_READ_AT),
		motion::coast_sample_at(trace.array_view(), rate(), STEER_SECONDS, scenario.steps_for(STEER_READ_AT), &there)
	);
	float error = math::abs(motion::degrees(there.wheels[FRONT_LEFT].steering_angle - target));
	harness::measure(string::tformat("W10.2 %s at a standstill, steering target in degrees", label(sides)), motion::degrees(target));
	if (sides == 0)
	{
		harness::within(name, error, 0.0f, 1.0f);
	}
	else
	{
		harness::measure(name, error);
	}
}

fn void a_sphere_rolls_free_and_steers() @test
{
	@pool()
	{
		rig_tests::Pinned pinned;
		pinned.open();
		defer pinned.close();
		fixture::Fixture fixture = pinned.fixture();
		harness::measure("W10 tyre width the hulls are built at, the export's", theory::tyre_of(&fixture.rig).width);
		rolls_free(&fixture, 0);
		steers_at_a_standstill(&fixture, 0);
	};
}

// The runs named "32-gon" and "16-gon" are on the hulls their names say: a prism of that many sides, two vertices a side, as
// wide as the export's tyre and as tall as its radius, on every wheel, with the rolling resistance the run asked for.
fn void the_shaped_tyres_are_the_hulls_their_runs_name() @test
{
	@pool()
	{
		rig_tests::Pinned pinned;
		pinned.open();
		defer pinned.close();
		fixture::Fixture fixture = pinned.fixture();
		wheel::Tyre* tyre = theory::tyre_of(&fixture.rig);
		int[2] sides = { 32, 16 };
		foreach (count : sides)
		{
			fixture::Fixture shape = shaped(&fixture, count, 0.0f);
			harness::Scenario scenario = harness::create_on(&shape, harness::defaults());
			defer scenario.destroy();
			foreach (i, &held : scenario.car.wheels)
			{
				HullData* hull = physics::shape_get_hull(held.shape);
				assert(hull.vertex_count == 2 * count, "wheel %d's %s has %d vertices, not %d", i, label(count), hull.vertex_count, 2 * count);
				float wide = hull.aabb.upper_bound.x - hull.aabb.lower_bound.x;
				float high = hull.aabb.upper_bound.y - hull.aabb.lower_bound.y;
				float deep = hull.aabb.upper_bound.z - hull.aabb.lower_bound.z;
				assert(math::abs(wide - tyre.width) <= 0.0001f, "wheel %d's %s is %g m wide, not the export's %g", i, label(count), wide, tyre.width);
				assert(math::abs(
					high - 2.0f * tyre.radius
				) <= 0.0001f && math::abs(deep - 2.0f * tyre.radius) <= 0.0001f, "wheel %d's %s is %g by %g m across, not a diameter of %g", i, label(count), high, deep, 2.0f * tyre.radius);
				assert(physics::shape_get_surface_material(
					held.shape
				).rolling_resistance == 0.0f, "wheel %d's %s rolls against %g, not the none asked", i, label(count), physics::shape_get_surface_material(held.shape).rolling_resistance);
			}
		}
	};
}

fn void a_32_sided_hull_rolls_free_and_steers_measured() @test
{
	@pool()
	{
		rig_tests::Pinned pinned;
		pinned.open();
		defer pinned.close();
		fixture::Fixture fixture = pinned.fixture();
		rolls_free(&fixture, 32);
		steers_at_a_standstill(&fixture, 32);
	};
}

fn void a_16_sided_hull_rolls_free_and_steers_measured() @test
{
	@pool()
	{
		rig_tests::Pinned pinned;
		pinned.open();
		defer pinned.close();
		fixture::Fixture fixture = pinned.fixture();
		rolls_free(&fixture, 16);
		steers_at_a_standstill(&fixture, 16);
	};
}

// ---- the tyre's rolling resistance ----

// The deceleration a coast of `rig` shows, from the speed it has lost at its end over the time its samples span.
fn float coast_deceleration(fixture::Fixture* fixture, String name)
{
	List{harness::Sample} trace = coast(fixture);
	is_the_run_asked(&trace, COAST_SECONDS, string::tformat("%s: ", name));
	float drag;
	harness::check(string::tformat("%s: the drag is read from the run", name), motion::coast_drag(trace.array_view(), rate(), COAST_SECONDS, COAST_SPEED, &drag));
	return drag;
}

// W10.3: the tyre's rolling resistance, skelly's, slows a coasting sphere as its share of gravity, whatever the car's mass.
fn void the_rolling_resistance_is_a_clean_drag_on_a_sphere() @test
{
	@pool()
	{
		rig_tests::Pinned pinned;
		pinned.open();
		defer pinned.close();
		fixture::Fixture fixture = pinned.fixture();
		float resistance = theory::tyre_of(&fixture.rig).rolling_resistance;
		fixture::Fixture sphere = shaped(&fixture, 0, resistance);
		String name = string::tformat("W10.3 sphere with rolling resistance %g", resistance);
		float predicted = theory::rolling_deceleration(&sphere.rig);
		float measured = coast_deceleration(&sphere, name);
		harness::measure(string::tformat("%s: predicted deceleration, the resistance times g", name), predicted);
		harness::measure(string::tformat("%s: predicted deceleration with the wheels' spin as inertia", name), theory::coast_deceleration(&sphere.rig));
		harness::measure(string::tformat("%s: deceleration", name), measured);
		harness::measure(string::tformat("%s: share of the prediction with the wheels' inertia", name), measured / theory::coast_deceleration(&sphere.rig));
		harness::within(string::tformat("%s: share of the predicted g times it", name), measured / predicted, 0.7f, 1.3f);
		fixture::Fixture hull = shaped(&fixture, 32, resistance);
		String hull_name = string::tformat("W10.3 32-gon with rolling resistance %g", resistance);
		harness::measure(string::tformat("%s: deceleration", hull_name), coast_deceleration(&hull, hull_name));
	};
}
