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
	int lead;
	int resting;
	int on_ground;
}

// The steps a set-down stand-in may take to land, a hair above its face.
const int MAX_LEAD = 8;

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
		// The body is set down a hair above the face and presses on it from the step it lands: the steps before are
		// those of a stand-in a hair up, which is not on the ground, and are counted apart.
		bool on = sim.on_ground();
		if (seen.on_ground == 0 && !on)
		{
			seen.lead++;
			continue;
		}
		seen.resting++;
		if (on) seen.on_ground++;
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
	assert(seen.lead <= MAX_LEAD, "%d steps to land on the ramp", seen.lead);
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

// The stand-in set at `at`, unturned and still, on the shipped course.
fn void place(sim::Sim* sim, physics::Vec3 at)
{
	physics::body_set_transform(sim.stand_in_solid.body, at, { { 0.0f, 0.0f, 0.0f }, 1.0f });
	physics::body_set_linear_velocity(sim.stand_in_solid.body, { 0.0f, 0.0f, 0.0f });
}

// On J1's kicker at its lip, where the underside is level with the lip's top (1.22) and the box reaches 0.18 m past
// the lip: the ground under its centre is below the reach of a ray from the centre, and the four corners' rays fall,
// two of them, off the end, and the other two on a face tilted away from where they are cast. The contact is the
// lip's, which the world reports.
fn void the_stand_in_resting_on_the_kickers_lip_is_on_the_ground() @test
{
	course::Course loaded;
	defer loaded.free();
	sim_scene::load_shipped(&loaded);
	tuning::Tuning tuning = sim_scene::game_tuning_at("s5b_jump_j1_70");
	sim::Sim sim = sim_scene::make(&tuning, &loaded);
	defer sim.destroy();
	place(&sim, { 40.0f, 1.72f, -0.32f });
	int resting = 0;
	for (int i = 0; i < 120; i++)
	{
		sim.step(command::IDLE);
		physics::Vec3 at = physics::body_get_position(sim.stand_in_solid.body);
		if (math::abs(at.y - 1.72f) > 0.02f || math::abs(at.z + 0.32f) > 0.05f) continue;
		resting++;
		assert(sim.on_ground(), "step %d: the stand-in rests on the lip at y %g and is not on the ground", i, at.y);
	}
	assert(resting >= MIN_RESTING_STEPS, "only %d steps resting on the lip: the test followed nothing", resting);
}

// Beside the 0.5 m kerb: the stand-in's underside is 0.3 m above the base and its corners' rays meet the kerb's roof
// 0.2 m above the underside, but it touches the kerb's side, which is a wall, and nothing it stands on. It is held in
// the air by being set back each step, and is not on the ground while it is.
fn void the_stand_in_beside_a_kerb_is_not_on_the_ground() @test
{
	course::Course loaded;
	defer loaded.free();
	sim_scene::load_shipped(&loaded);
	tuning::Tuning tuning = sim_scene::game_tuning_at("s5b_jump_j1_70");
	sim::Sim sim = sim_scene::make(&tuning, &loaded);
	defer sim.destroy();
	physics::Vec3 at = { -42.0f, 0.8f, -80.4999f };
	int touching = 0;
	for (int i = 0; i < 20; i++)
	{
		place(&sim, at);
		sim.step(command::IDLE);
		if (has_wall_manifold(&sim)) touching++;
		assert(!sim.on_ground(), "step %d: the stand-in is called on the ground beside a kerb it hangs 0.3 m above the base", i);
	}
	assert(touching == 20, "the stand-in's contact data had a wall-facing manifold in only %d of 20 steps, so the test holds nothing", touching);
}

// Whether the stand-in's contact data, as the world has it, holds a manifold with points whose normal is level: a wall.
fn bool has_wall_manifold(sim::Sim* sim)
{
	BodyId body = sim.stand_in_solid.body;
	CInt capacity = physics::body_get_contact_capacity(body);
	if (capacity <= 0) return false;
	bool found = false;
	@pool()
	{
		ContactData[] contacts = mem::talloc_array(ContactData, (usz)capacity);
		CInt count = physics::body_get_contact_data(body, contacts.ptr, capacity);
		for (CInt c = 0; c < count; c++)
		{
			for (CInt m = 0; m < contacts[c].manifold_count; m++)
			{
				Manifold* manifold = &contacts[c].manifolds[m];
				if (manifold.point_count > 0 && math::abs(manifold.normal.y) < 0.1f) found = true;
			}
		}
	};
	return found;
}

// Over the fixture's slab with its underside 10 mm up, inside the speculative margin of Box3D's contact (20 mm), and
// moving along it: the contact has points before the stand-in touches, and none of them presses. It is not on the
// ground for the first steps, and is once it has settled onto the slab.
fn void a_stand_in_inside_the_speculative_margin_is_not_on_the_ground() @test
{
	course::Course loaded;
	defer loaded.free();
	fixtures::read_course(fixtures::fixture_course_texts(), &loaded);
	tuning::Tuning tuning = sim_scene::game_tuning_at("start");
	sim::Sim sim = sim_scene::make(&tuning, &loaded);
	defer sim.destroy();
	float half = sim.tuning.stand_in.half_extent;
	place(&sim, { 0.0f, half + 0.010f, -10.0f });
	physics::body_set_linear_velocity(sim.stand_in_solid.body, { 0.0f, 0.0f, 8.0f });
	sim.step({ .brake = 1.0f });
	physics::Vec3 at = physics::body_get_position(sim.stand_in_solid.body);
	assert(at.y - half > 0.002f, "the stand-in is on the slab (%g up) after one step: it was to be in the air", at.y - half);
	assert(!sim.on_ground(), "the stand-in %g m over the slab, inside the speculative margin, is called on the ground", at.y - half);
	// And it rests in the end.
	for (int i = 0; i < 120; i++) sim.step(command::IDLE);
	assert(sim.on_ground(), "the stand-in at rest on the slab is not on the ground");
}

// A stand-in launched upward off the slab is not on the ground from the second step after it leaves, which is the one the
// reading may be late by, and stays off it for the climb.
fn void a_stand_in_leaving_the_ground_is_not_on_it_after_a_step() @test
{
	course::Course loaded;
	defer loaded.free();
	fixtures::read_course(fixtures::fixture_course_texts(), &loaded);
	tuning::Tuning tuning = sim_scene::game_tuning_at("start");
	sim::Sim sim = sim_scene::make(&tuning, &loaded);
	defer sim.destroy();
	float half = sim.tuning.stand_in.half_extent;
	place(&sim, { 0.0f, half + 0.002f, -10.0f });
	for (int i = 0; i < 60; i++) sim.step(command::IDLE);
	assert(sim.on_ground(), "the stand-in at rest on the slab is not on the ground");
	physics::body_set_linear_velocity(sim.stand_in_solid.body, { 0.0f, 6.0f, 0.0f });
	int off = 0;
	for (int i = 0; i < 20; i++)
	{
		sim.step(command::IDLE);
		if (i < 1) continue;
		assert(!sim.on_ground(), "step %d after leaving the slab at 6 m/s, %g m up, the stand-in is on the ground", i, physics::body_get_position(sim.stand_in_solid.body).y - half);
		off++;
	}
	assert(off == 19, "%d steps were checked in the air", off);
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
		assert(seen.lead <= MAX_LEAD, "%s: %d steps to land on it", kicker, seen.lead);
		assert(seen.resting >= MIN_RESTING_STEPS, "%s: only %d steps resting on it", kicker, seen.resting);
		assert(seen.on_ground == seen.resting, "%s: on the ground in %d of the %d steps it rested", kicker, seen.on_ground, seen.resting);
	}
}
