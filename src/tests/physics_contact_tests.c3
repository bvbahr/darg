// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// A body's touching contacts as the wheel's load reads them: a box resting on the ground presses it with its weight, and
// that weight is the sum of its manifold points' last sub-step impulses over the sub-step's length. A body that touches
// nothing holds no contact.
module darg::tests::physics_contact_tests;

import darg::physics;
import darg::sim::world;
import darg::tests::physics_scene;
import darg::tests::physics_step;
import std::math;

alias Vec3 = physics::Vec3;

const float SETTLE_SECONDS = 2.0f;
const float WEIGHT_TOLERANCE = 0.02f;

fn void a_box_on_the_ground_presses_it_with_its_weight() @test
{
	world::Settings settings = physics_step::game_settings();
	WorldId world = world::create(&settings);
	physics_scene::add_box(world, BodyType.STATIC, { 0.0f, -1.0f, 0.0f }, { 10.0f, 1.0f, 10.0f });
	physics_scene::Box box = physics_scene::add_box(world, BodyType.DYNAMIC, { 0.0f, 0.5f, 0.0f }, { 0.5f, 0.5f, 0.5f });
	assert(physics::body_get_contact_capacity(box.body) >= 0, "a body's contact capacity is negative");
	physics_step::run_for(world, SETTLE_SECONDS);

	CInt capacity = physics::body_get_contact_capacity(box.body);
	assert(capacity >= 1, "a box on the ground has room for %d contacts", capacity);
	@pool()
	{
		ContactData[] contacts = mem::talloc_array(ContactData, (usz)capacity);
		CInt count = physics::body_get_contact_data(box.body, contacts.ptr, capacity);
		assert(count == 1, "a box on the ground has %d contacts, not one", count);
		assert(physics_scene::same_shape(contacts[0].shape_id_a, box.shape) || physics_scene::same_shape(contacts[0].shape_id_b, box.shape), "the contact is not the box's");
		assert(contacts[0].manifold_count == 1, "the contact has %d manifolds", contacts[0].manifold_count);
		Manifold* manifold = &contacts[0].manifolds[0];
		assert(manifold.point_count >= 1 && manifold.point_count <= physics::MAX_MANIFOLD_POINTS, "the manifold has %d points", manifold.point_count);

		float sub_step = 1.0f / (float)(settings.step_hz * settings.sub_steps);
		float load;
		for (int i = 0; i < manifold.point_count; i++) load += manifold.points[i].normal_impulse / sub_step;
		float weight = physics::body_get_mass(box.body) * -settings.gravity.y;
		assert(math::abs(load - weight) <= WEIGHT_TOLERANCE * weight, "the box presses with %g N, its weight is %g N", load, weight);
	};
	physics::destroy_world(world);
}

fn void a_body_that_touches_nothing_holds_no_contact() @test
{
	WorldId world = physics_step::game_world();
	physics_scene::Box box = physics_scene::add_box(world, BodyType.DYNAMIC, { 0.0f, 50.0f, 0.0f }, { 0.5f, 0.5f, 0.5f });
	CInt capacity = physics::body_get_contact_capacity(box.body);
	@pool()
	{
		ContactData[] contacts = mem::talloc_array(ContactData, (usz)math::max(capacity, 1));
		assert(physics::body_get_contact_data(box.body, contacts.ptr, capacity) == 0, "a body in the air holds a contact");
	};
	physics::destroy_world(world);
}
