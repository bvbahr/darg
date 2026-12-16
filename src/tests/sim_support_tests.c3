// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The stand-in is on the ground wherever it is held up, a slope included: its brake and drag act then. It rests on a
// slope by its uphill edge, so the ground under its centre lies below it by half its extent times the slope, farther
// than a ray from the centre reaches. Each test sets the stand-in down on a ramp's face (the ramp's own authored
// points give where it rests) and asks, at every step it is still resting on the face, whether the simulation says it
// is on the ground, then whether the brake holds it where gravity alone would not.
module darg::tests::sim_support_tests;

import darg::physics;
import darg::sim::command;
import darg::sim::course;
import darg::sim::frame;
import darg::sim::sim;
import darg::sim::tuning;
import darg::tests::fixtures;
import darg::tests::sim_scene;
import std::math;

// The box counts as held by the face when its centre is this far from where resting on its uphill edge puts it.
const float RESTING_TOLERANCE = 0.02f;
// A ramp is followed this many steps at least, or the test followed nothing.
const int MIN_RESTING_STEPS = 30;
// The body is set down a hair above its face, which it settles onto in the first steps.
const float SET_DOWN_GAP = 0.002f;

// A ramp's face along z, from its authored points: the height at its lowest and highest z of its top edge, and the
// x of its element.
struct Face
{
	float x;
	float z0;
	float y0;
	float z1;
	float y1;
}

fn Face face_of(course::Course* course, String id)
{
	foreach (&element : course.elements)
	{
		if (element.id.str() != id) continue;
		frame::Vec3[] points = course.points_of(element.shape);
		Face face = { element.transform.position.x, math::FLOAT_MAX, 0.0f, -math::FLOAT_MAX, 0.0f };
		foreach (p : points)
		{
			face.z0 = math::min(face.z0, p.z);
			face.z1 = math::max(face.z1, p.z);
		}
		foreach (p : points)
		{
			if (math::abs(p.z - face.z0) < 0.0001f) face.y0 = math::max(face.y0, p.y);
			if (math::abs(p.z - face.z1) < 0.0001f) face.y1 = math::max(face.y1, p.y);
		}
		return face;
	}
	unreachable("the course has no element %s", id);
}

fn float Face.height_at(&self, float z) => self.y0 + (z - self.z0) * (self.y1 - self.y0) / (self.z1 - self.z0);

fn float Face.slope(&self) => (self.y1 - self.y0) / (self.z1 - self.z0);

// The stand-in set at rest on the face with its centre at `z`, its uphill edge on the surface.
fn void set_down(sim::Sim* sim, Face* face, float z)
{
	float half = sim.tuning.stand_in.half_extent;
	physics::Vec3 at = { face.x, face.height_at(z + half) + half + SET_DOWN_GAP, z };
	physics::body_set_transform(sim.stand_in_solid.body, at, { { 0.0f, 0.0f, 0.0f }, 1.0f });
	physics::body_set_linear_velocity(sim.stand_in_solid.body, { 0.0f, 0.0f, 0.0f });
}

// The steps of `steps` under `held` that the stand-in spent resting on the face, with its centre over [from_z, to_z],
// and those of them the simulation called on the ground.
struct Following
{
	int resting;
	int on_ground;
}

fn Following follow(sim::Sim* sim, Face* face, float from_z, float to_z, command::Command held, int steps)
{
	float half = sim.tuning.stand_in.half_extent;
	Following seen;
	for (int i = 0; i < steps; i++)
	{
		sim.step(held);
		physics::Vec3 at = physics::body_get_position(sim.stand_in_solid.body);
		if (at.z < from_z || at.z > to_z) continue;
		if (math::abs(at.y - (face.height_at(at.z + half) + half)) > RESTING_TOLERANCE) continue;
		seen.resting++;
		if (sim.on_ground()) seen.on_ground++;
	}
	return seen;
}

// The fixture's 1:6 ramp, set down on at its middle.
fn void the_stand_in_is_on_the_ground_on_the_fixtures_ramp() @test
{
	course::Course loaded;
	defer loaded.free();
	fixtures::read_course(fixtures::fixture_course_texts(), &loaded);
	tuning::Tuning tuning = sim_scene::game_tuning_at("start");
	sim::Sim sim = sim_scene::make(&tuning, &loaded);
	defer sim.destroy();
	Face face = face_of(&loaded, "ramp");
	assert(math::abs(face.slope() - 1.0f / 6.0f) < 0.0001f, "the ramp is not 1:6");
	set_down(&sim, &face, face.z0 + 3.0f);
	float half = sim.tuning.stand_in.half_extent;
	Following seen = follow(&sim, &face, face.z0 + 0.5f, face.z1 - half, command::IDLE, 120);
	assert(seen.resting >= MIN_RESTING_STEPS, "only %d steps resting on the ramp: the test followed nothing", seen.resting);
	assert(seen.on_ground == seen.resting, "on the ground in %d of the %d steps it rested on the ramp", seen.on_ground, seen.resting);
}

// The brake holds a stand-in on the slope where gravity alone would let it slide: after half a second the speed is far
// under the one it would have gathered, g sin(slope) t, which is computed here from the ramp's authored points.
fn void the_brake_holds_the_stand_in_on_a_slope() @test
{
	course::Course loaded;
	defer loaded.free();
	fixtures::read_course(fixtures::fixture_course_texts(), &loaded);
	tuning::Tuning tuning = sim_scene::game_tuning_at("start");
	sim::Sim sim = sim_scene::make(&tuning, &loaded);
	defer sim.destroy();
	Face face = face_of(&loaded, "ramp");
	set_down(&sim, &face, face.z0 + 3.0f);
	int steps = (int)(0.5 * tuning.step_hz);
	float gathered = -tuning.gravity.y * math::sin(math::atan(face.slope())) * (float)((double)steps / tuning.step_hz);
	assert(gathered > 0.5f, "the slope gathers only %g m/s in the time", gathered);
	for (int i = 0; i < steps; i++) sim.step({ .brake = 1.0f });
	assert(sim.speed() < 0.1f * gathered, "the braked stand-in goes %g m/s, where gravity alone gives %g", sim.speed(), gathered);
}

// The shipped jumps' kickers, 17 and 20 degrees, the stand-in set down on each.
fn void the_stand_in_is_on_the_ground_on_the_shipped_kickers() @test
{
	String[2] kickers = { "j1_kicker", "j2_kicker" };
	foreach (kicker : kickers)
	{
		course::Course loaded;
		defer loaded.free();
		sim_scene::load_shipped(&loaded);
		tuning::Tuning tuning = sim_scene::game_tuning_at("s5b_jump_j1_70");
		sim::Sim sim = sim_scene::make(&tuning, &loaded);
		defer sim.destroy();
		Face face = face_of(&loaded, kicker);
		assert(face.slope() > 0.2f, "%s is no steep kicker", kicker);
		set_down(&sim, &face, face.z0 + 0.7f * (face.z1 - face.z0));
		float half = sim.tuning.stand_in.half_extent;
		Following seen = follow(&sim, &face, face.z0 + 0.5f, face.z1 - half, command::IDLE, 120);
		assert(seen.resting >= MIN_RESTING_STEPS, "%s: only %d steps resting on it", kicker, seen.resting);
		assert(seen.on_ground == seen.resting, "%s: on the ground in %d of the %d steps it rested", kicker, seen.on_ground, seen.resting);
	}
}
