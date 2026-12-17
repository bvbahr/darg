// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// What one step of a world carrying the 4x4 costs, on the two workloads the two lines measured it on (S4 PR 8, owner Q4: measured
// and reported, never budgeted, so nothing here gates on a figure of time).
//
// Goose's: the scenario harness's world, flat ground, the car coasting at 25 m/s, read from Box3D's own profile of the step, at
// the scenarios' 60 Hz in 4 sub-steps and at the game's step. Pomar's: the shipped course's world with its targets moving, the car
// at s5a_standing_runup launched at 15 m/s and coasting, one worker, the wall time of each step as Pomar takes it (the wheels'
// application and the course world's step, targets and poses included), its 95th percentile over 10 s after 1 s of warm-up. The figures belong to the build and the host they were read on, so each is printed with neither assumed.
module darg::sources_tests::step_cost_tests;

import darg::physics;
import darg::scenario::fixture;
import darg::scenario::harness;
import darg::sim::car;
import darg::sim::controls;
import darg::sim::course;
import darg::sim::drivetrain;
import darg::sim::rig;
import darg::sim::frame;
import darg::sim::maths;
import darg::sim::pose;
import darg::sim::sim;
import darg::sim::solid;
import darg::sim::target;
import darg::sim::wheel;
import darg::sim::world;
import darg::sources_tests::rig_tests;
import darg::tests::fixtures;
import darg::tests::sim_scene;
import std::collections::list;
import std::math;
import std::time::clock;

const float WARM_UP_SECONDS = 1.0f;
const float GOOSE_SPEED = 25.0f;
const float GOOSE_SECONDS = 3.0f;
const float POMAR_SPEED = 15.0f;
const float POMAR_SECONDS = 10.0f;
const String POMAR_START = "s5a_standing_runup";
const String POMAR_RUNUP = "runup";
// Pomar's own bounds on the route (step_rate_test.pmr): the car ends within a metre of the run-up's centre line and short of the
// lane seam at z 0 (it covers 156 m and ends near z -39), with the run-up's surface the only thing a tyre bears on and the chassis
// touching nothing at any step, so that the cost is of the same contacts the other line's was.
const float POMAR_CENTRE_LINE_WITHIN = 1.0f;
const float POMAR_ENDS_BEFORE = -20.0f;

// Box3D's own profile of the step it last took, in milliseconds (b3Profile: the whole step first, then 22 phases). The simulation
// may not read it (the boundary refuses the clock's timings), so it is declared here, in a test, and nowhere the simulation links.
struct StepProfile
{
	float step;
	float[22] phases;
}

extern fn StepProfile world_profile(physics::WorldId world) @cname("b3World_GetProfile");

// The 95th percentile of `samples`, the one at the rank that leaves a twentieth of them above it.
fn float percentile_95(List{float}* samples)
{
	sz count = samples.len();
	for (sz i = 1; i < count; i++)
	{
		float held = samples.get(i);
		sz at = i;
		while (at > 0 && samples.get(at - 1) > held)
		{
			samples.set(at, samples.get(at - 1));
			at--;
		}
		samples.set(at, held);
	}
	return samples.get((count * 95 + 99) / 100 - 1);
}

fn float mean(List{float}* samples)
{
	double sum;
	foreach (sample : *samples) sum += sample;
	return (float)(sum / (double)samples.len());
}

// Whether a point of a contact presses: it is closed or it pushed in the step.
fn bool presses(ManifoldPoint* point) => point.separation < 0.0f || point.normal_impulse > 0.0f || point.total_normal_impulse > 0.0f;

// How many of the car's bodies touch something they should not at this step, as Pomar counts them: a tyre pressing on anything
// but `road`, and the chassis touching anything at all.
fn int strays(car::Car* driven, BodyId road)
{
	int found;
	foreach (&wheel : driven.wheels)
	{
		CInt capacity = physics::body_get_contact_capacity(wheel.body);
		if (capacity <= 0) continue;
		@pool()
		{
			ContactData[] contacts = mem::talloc_array(ContactData, (usz)capacity);
			CInt count = physics::body_get_contact_data(wheel.body, contacts.ptr, capacity);
			bool elsewhere;
			for (int c = 0; c < count; c++)
			{
				bool wheel_is_a = wheel::same_body(physics::shape_get_body(contacts[c].shape_id_a), wheel.body);
				BodyId partner = physics::shape_get_body(wheel_is_a ? contacts[c].shape_id_b : contacts[c].shape_id_a);
				if (wheel::same_body(partner, road) || wheel::same_body(partner, driven.chassis)) continue;
				for (int m = 0; m < contacts[c].manifold_count; m++)
				{
					for (int p = 0; p < contacts[c].manifolds[m].point_count; p++)
					{
						if (presses(&contacts[c].manifolds[m].points[p])) elsewhere = true;
					}
				}
			}
			if (elsewhere) found++;
		};
	}
	// Pomar refuses any chassis contact, a tyre's included: nothing of the car's own is exempt.
	CInt capacity = physics::body_get_contact_capacity(driven.chassis);
	if (capacity <= 0) return found;
	@pool()
	{
		ContactData[] contacts = mem::talloc_array(ContactData, (usz)capacity);
		if (physics::body_get_contact_data(driven.chassis, contacts.ptr, capacity) > 0) found++;
	};
	return found;
}

// Turning the car and its wheels at `speed` along `ahead`, so that no slip has to settle first.
fn void launch(car::Car* launched, float[<3>] ahead, float[<3>] axle, float speed)
{
	physics::body_set_linear_velocity(launched.chassis, maths::plain(ahead * speed));
	float radius = launched.rig.corners[0].wheel.tyre.radius;
	foreach (&wheel : launched.wheels)
	{
		physics::body_set_linear_velocity(wheel.body, maths::plain(ahead * speed));
		physics::body_set_angular_velocity(wheel.body, maths::plain(axle * (speed / radius)));
	}
}

// Goose's workload at `config`: the profile's step and the step's wall time, in milliseconds, of each step after the warm-up.
fn void goose(String name, harness::Config config)
{
	@pool()
	{
		rig_tests::Pinned pinned;
		pinned.open();
		defer pinned.close();
		fixture::Fixture fixture = pinned.fixture();
		harness::Scenario scenario = harness::create_on(&fixture, config);
		defer scenario.destroy();
		scenario.roll_at(GOOSE_SPEED);
		scenario.run(scenario.steps_for(WARM_UP_SECONDS));
		List{float} profiled;
		profiled.tinit();
		List{float} walled;
		walled.tinit();
		wheel::Command[4] coasting;
		int steps = scenario.steps_for(GOOSE_SECONDS);
		for (int i = 0; i < steps; i++)
		{
			Clock started = clock::now();
			scenario.step(coasting);
			walled.push((float)((double)started.to_now() / 1_000_000.0));
			profiled.push(world_profile(scenario.world).step);
		}
		harness::measure(string::tformat("cost: Goose's workload, %s, Box3D's profile of the step, mean ms", name), mean(&profiled));
		harness::measure(string::tformat("cost: Goose's workload, %s, wall time of the step, mean ms", name), mean(&walled));
		harness::measure(string::tformat("cost: Goose's workload, %s, steps read", name), (float)steps);
		float[<3>] travelled = maths::vector(physics::body_get_position(scenario.car.chassis));
		assert(travelled.z > GOOSE_SPEED * 2.0f, "%s: the car coasted only to z = %g", name, travelled.z);
	};
}

fn void goose_workload_at_the_scenarios_step_and_the_games() @test
{
	goose("60 Hz in 4 sub-steps", harness::defaults());
	goose("the game's step", harness::the_games());
}

// Pomar's workload: the shipped course with its targets moving at the game's step, the stand-in taken out and the 4x4 put in its
// place at the start, launched along the start's heading.
fn void pomar_workload_on_the_shipped_course() @test
{
	@pool()
	{
		rig_tests::Pinned pinned;
		pinned.open();
		defer pinned.close();
		sim_scene::Scene scene;
		scene.open(fixtures::shipped_course_texts(), POMAR_START);
		defer scene.close();
		sim::Sim* sim = &scene.sim;
		// The stand-in is the course's stand-in for the 4x4 and would meet it at the start: it leaves the world.
		physics::destroy_body(sim.stand_in_solid.body);
		usz index = scene.course.start_named(POMAR_START)!!;
		course::Start* start = scene.course.starts.get_ref((sz)index);
		float[<3>] origin = { start.position.x, start.position.y + pinned.rig.standing_height, start.position.z };
		physics::Quat heading = solid::to_box3d({ .position = start.position, .rotation = target::heading_rotation((double)start.yaw) }).q;
		car::Car driven = car::build(sim.world, &pinned.rig, &pinned.loaded.assembly, origin, heading)!!;
		float[<3>] ahead = maths::rotate(heading, { 0.0f, 0.0f, 1.0f });
		float[<3>] axle = maths::rotate(heading, { 1.0f, 0.0f, 0.0f });
		launch(&driven, ahead, axle, POMAR_SPEED);
		float step_hz = sim.tuning.step_hz;
		float dt = 1.0f / step_hz;
		int warm_up = (int)(WARM_UP_SECONDS * step_hz + 0.5f);
		int measured = (int)(POMAR_SECONDS * step_hz + 0.5f);
		List{float} walled;
		walled.tinit();
		controls::Controls coasting;
		usz runup;
		foreach (i, &element : scene.course.elements)
		{
			if (element.id.str() == POMAR_RUNUP) runup = (usz)i;
		}
		BodyId road = sim.course.elements[(sz)runup].body;
		// Pomar prepares the commands before its loop and times only their application: the drivetrain's answer for no controls
		// at rest, which a coasting car is given at every step, is worked out here, once.
		float[rig::CORNERS] still;
		wheel::Command[rig::CORNERS] prepared = drivetrain::answer(&driven.rig, coasting, still).commands;
		int elsewhere; // steps in which anything of the car touched what it should not
		float sink; // what the collected poses add to, so that reading them is not dropped as dead
		for (int i = 0; i < warm_up + measured; i++)
		{
			// Pomar times the wheels' application and the course world's step, and nothing else: each target set to where its
			// path has it at the end of the step (by its target transform where it collides, by its transform where it does
			// not), the world's step, then every element's pose and every target's taken. The contacts are read outside it.
			// Not matched: the C3 world also holds the course's props, which Pomar's has none of, and steps them with the
			// rest; their poses are not collected here. The game's own `Sim.step` sets every target by its target transform,
			// colliding or not; this loop follows Pomar's so that the figures compare.
			Clock started = clock::now();
			foreach (corner, &wheel : driven.wheels) wheel.apply(prepared[corner]);
			foreach (&t : sim.course.targets)
			{
				pose::Transform next = target::pose_at(&t.path, sim.tick + 1, sim.tuning.step_hz);
				physics::Transform there = solid::to_box3d(next);
				if (t.collides)
				{
					physics::body_set_target_transform(t.solid.body, there, dt, true);
				}
				else
				{
					physics::body_set_transform(t.solid.body, there.p, there.q);
				}
			}
			world::step(sim.world, &sim.settings);
			foreach (&element : sim.course.elements) sink += element.transform().position.x;
			foreach (&t : sim.course.targets) t.pose.advance(t.solid.transform());
			sim.tick++;
			float took = (float)((double)started.to_now() / 1_000_000.0);
			if (i >= warm_up) walled.push(took);
			if (strays(&driven, road) > 0) elsewhere++;
		}
		harness::measure("cost: Pomar's workload, poses collected, a sum kept so they are read", sink);
		// The route, as Pomar accepts it: no chassis contact and no tyre contact outside the run-up at any step, and the car ends
		// within a metre of the centre line and short of the seam.
		float[<3>] at = maths::vector(physics::body_get_position(driven.chassis));
		harness::measure("cost: Pomar's workload, distance along the run-up, m", maths::dot(at - origin, ahead));
		harness::measure("cost: Pomar's workload, steps with a stray contact", (float)elsewhere);
		harness::measure("cost: Pomar's workload, ended at x", at.x);
		harness::measure("cost: Pomar's workload, ended at z", at.z);
		assert(elsewhere == 0, "the workload left the run-up: %d steps with a stray contact, ended at %g, %g", elsewhere, at.x, at.z);
		assert(math::abs(at.x) < POMAR_CENTRE_LINE_WITHIN, "the car ended %g m from the run-up's centre line", at.x);
		assert(at.z < POMAR_ENDS_BEFORE, "the car ended at z %g, past the end of its route", at.z);
		harness::measure("cost: Pomar's workload, wall time of the step, p95 ms", percentile_95(&walled));
		harness::measure("cost: Pomar's workload, wall time of the step, mean ms", mean(&walled));
		harness::measure("cost: Pomar's workload, steps read", (float)walled.len());
		harness::measure("cost: Pomar's workload, the game's step in Hz", step_hz);
		harness::measure("cost: Pomar's workload, the game's sub-steps", (float)sim.settings.sub_steps);
	};
}
