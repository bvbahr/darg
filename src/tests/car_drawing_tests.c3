// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The 4x4 as it is drawn in the game: each part of the showroom's subject on the body that carries it, so a wheel is drawn
// where its tyre is, turned as it turns, and the rest of the car where the chassis is. Every figure is worked by hand from
// the classic 4x4's own record: its four road wheels are fittings 55 to 58, each at its site, so a wheel's part sits at the
// hub of its body; its raise of 7 mm is the showroom's, which the game's world does not have.
module darg::tests::car_drawing_tests;

import darg::model::glb;
import darg::sim::content;
import darg::sim::course;
import darg::sim::frame;
import darg::sim::pose;
import darg::sim::rig;
import darg::sim::sim;
import darg::sim::tuning;
import darg::tests::fixtures;
import darg::tests::pinned_car;
import darg::tests::sim_scene;
import darg::view::car_drawing;
import darg::view::scene;
import darg::view::subject;
import darg::view::transform;
import std::math;
import std::math::quaternion;

const float AT = 0.00001f;

struct Dressed
{
	rig::Rig rig;
	subject::Subject subject;
	car_drawing::Mounted[] parts;
}

fn Dressed dressed()
{
	sim::CarSource* source = pinned_car::source();
	Dressed made;
	content::Refusal refusal;
	tuning::Tuning tuning = fixtures::read_game_tuning();
	assert(rig::derive(source.assembly, source.vehicle, source.tuning, &tuning, &made.rig, &refusal), "%s", refusal.message());
	made.subject = subject::of(mem, source.assembly);
	made.parts = car_drawing::mounted(mem, &made.subject, &made.rig);
	return made;
}

fn void Dressed.free(&self)
{
	free(self.parts.ptr);
	self.subject.free(mem);
}

fn float apart(frame::Vec3 a, frame::Vec3 b)
{
	frame::Vec3 d = a - b;
	return math::sqrt(d.x * d.x + d.y * d.y + d.z * d.z);
}

// A road wheel's fitting rides its own wheel's body, at the body's origin (the hub is the fitting's place), and nothing else
// does.
fn void each_wheel_rides_its_own_body_at_its_hub() @test
{
	Dressed car = dressed();
	defer car.free();
	int carried;
	foreach (i, &part : car.parts)
	{
		int corner = -2;
		foreach (c, &site : car.rig.corners)
		{
			if ((usz)site.fitting == (usz)i) corner = (int)c;
		}
		if (corner < 0)
		{
			assert(part.carrier == car_drawing::CHASSIS, "part %d is not a wheel and rides %d", i, part.carrier);
			continue;
		}
		carried++;
		assert(part.carrier == corner, "the wheel part %d rides %d, not its corner %d", i, part.carrier, corner);
		assert(apart(part.local.pose.position, { 0.0f, 0.0f, 0.0f }) < AT, "a wheel's part is not at its hub, %g m off", apart(part.local.pose.position, { 0.0f, 0.0f, 0.0f }));
	}
	assert(carried == 4, "%d parts ride a wheel, not 4", carried);
}

// The world has no raise: a part of the chassis is where the assembly put it, in the vehicle's frame.
fn void the_chassis_parts_are_where_the_assembly_put_them() @test
{
	Dressed car = dressed();
	defer car.free();
	sim::CarSource* source = pinned_car::source();
	assert(math::abs(car.subject.lift - 0.007f) < AT, "the showroom raises the 4x4 by %g, not the 7 mm of its export", car.subject.lift);
	foreach (i, &part : car.parts)
	{
		if (part.carrier != car_drawing::CHASSIS) continue;
		if ((sz)i >= source.assembly.fittings.len()) continue;
		frame::Vec3 at = { (float)source.assembly.fittings[i].at[0], (float)source.assembly.fittings[i].at[1], (float)source.assembly.fittings[i].at[2] };
		assert(apart(part.local.pose.position, at) < AT, "part %d is %g m from where the assembly put it", i, apart(part.local.pose.position, at));
	}
}

// The chassis turned a quarter to the left at (10, 1, 5): a point 0.743 left, 0.368 up and 1.34 ahead of it goes to
// (10 + 1.34, 1 + 0.368, 5 - 0.743), a left quarter turn taking (x, z) to (z, -x). A part of a wheel does not follow the
// chassis, but its own body, which is turned about its axle and nothing else.
fn void a_part_is_placed_by_the_body_that_carries_it() @test
{
	quaternion::Quat left = quaternion::from_axis_angle{float}(frame::UP, (float)math::PI * 0.5f);
	pose::Transform chassis = { .position = { 10.0f, 1.0f, 5.0f }, .rotation = left };
	quaternion::Quat rolled = quaternion::from_axis_angle{float}({ 1.0f, 0.0f, 0.0f }, (float)math::PI * 0.5f);
	pose::Transform[rig::CORNERS] wheels = {
		{ .position = { 1.0f, 0.4f, 1.0f }, .rotation = rolled },
		{ .position = { 2.0f, 0.4f, 1.0f }, .rotation = rolled },
		{ .position = { 3.0f, 0.4f, -2.0f }, .rotation = rolled },
		{ .position = { 4.0f, 0.4f, -2.0f }, .rotation = rolled },
	};
	transform::Placement local = transform::plain({ .position = { 0.743f, 0.368f, 1.34f }, .rotation = quaternion::IDENTITY }, { 1.0f, 1.0f, 1.0f });
	car_drawing::Mounted on_chassis = { 0, local, car_drawing::CHASSIS };
	transform::Placement at = car_drawing::placed(&on_chassis, chassis, wheels);
	assert(apart(at.pose.position, { 11.34f, 1.368f, 4.257f }) < 0.0001f, "a chassis part is at %g, %g, %g", at.pose.position.x, at.pose.position.y, at.pose.position.z);
	frame::Vec3 ahead = at.pose.rotation.rotate_vec3(frame::FORWARD);
	assert(apart(ahead, { 1.0f, 0.0f, 0.0f }) < 0.0001f, "a chassis part is turned with it: it faces %g, %g, %g", ahead.x, ahead.y, ahead.z);
	car_drawing::Mounted on_wheel = { 0, transform::plain({ .position = { 0.0f, 0.0f, 0.0f }, .rotation = quaternion::IDENTITY }, { 1.0f, 1.0f, 1.0f }), 2 };
	transform::Placement hub = car_drawing::placed(&on_wheel, chassis, wheels);
	assert(apart(hub.pose.position, { 3.0f, 0.4f, -2.0f }) < AT, "a wheel's part is at its hub, not %g, %g, %g", hub.pose.position.x, hub.pose.position.y, hub.pose.position.z);
	frame::Vec3 up = hub.pose.rotation.rotate_vec3(frame::UP);
	assert(apart(up, { 0.0f, 0.0f, 1.0f }) < 0.0001f, "a wheel's part turns with its body: its up is %g, %g, %g", up.x, up.y, up.z);
	car_drawing::Mounted mirrored = { 0, local, car_drawing::CHASSIS };
	mirrored.local.mirror = true;
	assert(car_drawing::placed(&mirrored, chassis, wheels).mirror, "a mirrored part stays mirrored");
}

// Every primitive of every part is one draw, at the mesh after the model's first, in the parts' order.
fn void every_primitive_of_every_part_is_a_draw() @test
{
	Dressed car = dressed();
	defer car.free();
	glb::Model[] models = pinned_car::models();
	// The first primitive of model m is the mesh 1000 m, as if the renderer held them so.
	usz[] first = mem::talloc_array(usz, models.len);
	foreach (m, &model : models) first[m] = (usz)m * 1000;
	pose::Transform[rig::CORNERS] wheels;
	scene::Draw[] drawn = car_drawing::draws(car.parts, models, first, pose::IDENTITY, wheels);
	usz expected;
	foreach (&part : car.parts) expected += models[part.model].primitives.len;
	assert(drawn.len == expected, "%d draws, for %d primitives", drawn.len, expected);
	assert(expected > car.parts.len, "some model has more than one primitive, or this proves nothing about their order");
	usz at;
	foreach (&part : car.parts)
	{
		foreach (j, &primitive : models[part.model].primitives)
		{
			assert(drawn[at].mesh == first[part.model] + (usz)j, "draw %d is mesh %d, not primitive %d of model %d", at, drawn[at].mesh, j, part.model);
			at++;
		}
	}
}

// Drawn between two steps of a car turned 30 degrees and launched at 6 m/s, each wheel's part is at its wheel body's pose
// at that alpha: the previous at 0, the current at 1, halfway between at 0.5, which for a hub is the midpoint.
fn void the_car_is_drawn_between_its_steps_where_its_bodies_are() @test
{
	Dressed car = dressed();
	defer car.free();
	course::Course course;
	defer course.free();
	fixtures::read_course(fixtures::fixture_course_texts().mutated("ground.json", "\"yaw_deg\": 0.0, \"speed\": 0.0", "\"yaw_deg\": 30.0, \"speed\": 6.0"), &course);
	tuning::Tuning tuning = sim_scene::game_tuning_at("start");
	sim::Sim sim = sim_scene::make(&tuning, &course);
	defer sim.destroy();
	sim.step({ .throttle = 1.0f });
	foreach (alpha : (float[]) { 0.0f, 0.5f, 1.0f })
	{
		pose::Transform[rig::CORNERS] wheels;
		foreach (i, &wheel : sim.wheels) wheels[i] = wheel.between(alpha);
		pose::Transform chassis = sim.body.between(alpha);
		foreach (i, &part : car.parts)
		{
			if (part.carrier == car_drawing::CHASSIS) continue;
			frame::Vec3 hub = car_drawing::placed(part, chassis, wheels).pose.position;
			pose::Pose* body = &sim.wheels[part.carrier];
			frame::Vec3 expected = body.previous.position + (body.current.position - body.previous.position) * alpha;
			assert(apart(hub, expected) < AT, "alpha %g: wheel part %d is %g m from its tyre", alpha, i, apart(hub, expected));
		}
	}
	// The step moved the car, by about its speed over the rate, or the three alphas would be one.
	assert(apart(sim.body.previous.position, sim.body.current.position) > 0.9f * 6.0f / tuning.step_hz, "the car moved %g m in a step", apart(sim.body.previous.position, sim.body.current.position));
	pose::Transform start = sim.body.between(0.0f);
	pose::Transform end = sim.body.between(1.0f);
	pose::Transform middle = sim.body.between(0.5f);
	assert(apart(middle.position, (start.position + end.position) * 0.5f) < AT, "halfway is the midpoint");
}
