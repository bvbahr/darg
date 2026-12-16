// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The chassis hand-off on a build made by hand, so that no cache is read: a road wheel, a part of two boxes' worth of
// mass and a piece of stowed kit, in vehicle frame, whose figures work out by hand. It shows the count of shapes Box3D
// holds, each hull's corners, that the mass update was off (the same hulls with it on weigh something else), the order the
// shapes were made in, and that a shape added afterwards with the update on replaces the figures set last. The classic
// 4x4's own boxes are in src/sources_tests/chassis_tests.c3.
module darg::tests::chassis_tests;

import darg::physics;
import darg::sim::assembly;
import darg::sim::chassis;
import darg::sim::mass;
import darg::sim::world;
import darg::tests::physics_scene;
import darg::tests::physics_step;
import std::math;

alias Vec3 = physics::Vec3;

const float TOLERANCE = 1e-5f;

// A box of 2 x 1 x 1 at the origin, a road wheel's box far off, and a box of 2 x 2 x 4 hung beside and above the first.
const mass::Box PART_BOX = { .min = { 0.0, 0.0, 0.0 }, .max = { 2.0, 1.0, 1.0 } };
const mass::Box WHEEL_BOX = { .min = { 5.0, 0.0, 0.0 }, .max = { 6.0, 1.0, 1.0 } };
const mass::Box KIT_BOX = { .min = { -3.0, 1.0, 2.0 }, .max = { -1.0, 3.0, 6.0 } };
const float PART_MASS = 8.0f;
const float KIT_MASS = 4.0f;

// The wheel's box comes first in the list, so a hand-off that took the list in order would take it.
fn assembly::Assembly made_build()
{
	assembly::Assembly car;
	car.boxes.tinit();
	car.fittings.tinit();
	car.stowed.tinit();
	car.boxes.push(WHEEL_BOX);
	car.boxes.push(PART_BOX);
	car.boxes.push(KIT_BOX);
	car.fittings.push({ .spin = true, .body = { .mass = 26.6, .centre = { 5.5, 0.5, 0.5 }, .first = 0, .count = 1 } });
	car.fittings.push({ .body = { .mass = PART_MASS, .centre = { 1.0, 0.5, 0.5 }, .first = 1, .count = 1 } });
	car.stowed.push({ .body = { .mass = KIT_MASS, .centre = { -2.0, 2.0, 4.0 }, .first = 2, .count = 1 } });
	return car;
}

fn BodyId dynamic_body(WorldId world)
{
	BodyDef def = physics::default_body_def();
	def.body_type = BodyType.DYNAMIC;
	return physics::create_body(world, &def);
}

fn bool near(float a, float b) => math::abs(a - b) <= TOLERANCE;

fn bool corner_is(Vec3 corner, float x, float y, float z) => near(corner.x, x) && near(corner.y, y) && near(corner.z, z);

// The shapes of the body, the newest first as Box3D lists them.
fn ShapeId[] shapes_of(BodyId body)
{
	CInt count = physics::body_get_shape_count(body);
	ShapeId[] shapes = mem::talloc_array(ShapeId, (usz)count);
	assert(physics::body_get_shapes(body, shapes.ptr, count) == count, "Box3D lists fewer shapes than it counts");
	return shapes;
}

fn void the_chassis_holds_one_hull_for_each_box_it_weighs_and_none_for_a_road_wheel() @test
{
	@pool()
	{
		assembly::Assembly car = made_build();
		WorldId world = physics_step::game_world();
		BodyId body = dynamic_body(world);
		assert(chassis::attach(body, &car)!! == 2, "the hand-off attached a number of shapes that is not the two boxes it weighs");
		assert(physics::body_get_shape_count(body) == 2, "the body holds %d shapes", physics::body_get_shape_count(body));

		// Newest first: the kit was made last, the part before it.
		ShapeId[] shapes = shapes_of(body);
		Aabb kit = physics::hull_bounds(physics::shape_get_hull(shapes[0]));
		Aabb part = physics::hull_bounds(physics::shape_get_hull(shapes[1]));
		assert(corner_is(
			kit.lower_bound,
			-3.0f,
			1.0f,
			2.0f
		) && corner_is(
			kit.upper_bound,
			-1.0f,
			3.0f,
			6.0f
		), "the kit's hull spans (%f, %f, %f) to (%f, %f, %f)", kit.lower_bound.x, kit.lower_bound.y, kit.lower_bound.z, kit.upper_bound.x, kit.upper_bound.y, kit.upper_bound.z);
		assert(corner_is(
			part.lower_bound,
			0.0f,
			0.0f,
			0.0f
		) && corner_is(
			part.upper_bound,
			2.0f,
			1.0f,
			1.0f
		), "the part's hull spans (%f, %f, %f) to (%f, %f, %f)", part.lower_bound.x, part.lower_bound.y, part.lower_bound.z, part.upper_bound.x, part.upper_bound.y, part.upper_bound.z);
		assert(physics::hull_points(physics::shape_get_hull(shapes[1])).len == 8, "a box's hull has eight corners");
		physics::destroy_world(world);
	};
}

fn void the_figures_set_last_stand_where_the_hulls_alone_would_give_others() @test
{
	@pool()
	{
		assembly::Assembly car = made_build();
		WorldId world = physics_step::game_world();
		BodyId body = dynamic_body(world);
		// Box3D's default shape asks for the update; the hand-off does not pass that on.
		ShapeDef asked = physics::default_shape_def();
		assert(asked.update_body_mass, "Box3D's default shape no longer asks for the mass update");
		chassis::attach(body, &car, &asked)!!;

		// By hand: 8 kg over the 2 x 1 x 1 box and 4 kg over the 2 x 2 x 4 one, about their mass centre (0, 1, 5/3).
		MassData held = physics::body_get_mass_data(body);
		assert(near(held.mass, 12.0f), "the body weighs %f kg", held.mass);
		assert(corner_is(held.center, 0.0f, 1.0f, 5.0f / 3.0f), "the centre is (%f, %f, %f)", held.center.x, held.center.y, held.center.z);
		assert(near(
			held.inertia.cx.x,
			140.0f / 3.0f
		) && near(held.inertia.cy.y, 200.0f / 3.0f) && near(held.inertia.cz.z, 36.0f), "the inertia is (%f, %f, %f)", held.inertia.cx.x, held.inertia.cy.y, held.inertia.cz.z);

		// The same two hulls made with the update on, at a density of 1 kg/m^3, weigh 2 + 16 kg, whose centre is elsewhere.
		BodyId hulls_only = dynamic_body(world);
		ShapeDef def = physics::default_shape_def();
		def.density = 1.0f;
		def.update_body_mass = true;
		foreach (mass::Box box : { PART_BOX, KIT_BOX })
		{
			BoxHull hull = chassis::box_hull(box);
			physics::create_hull_shape(hulls_only, &def, &hull.base);
		}
		assert(near(physics::body_get_mass(hulls_only), 18.0f), "the hulls alone weigh %f kg", physics::body_get_mass(hulls_only));
		assert(!near(physics::body_get_mass_data(hulls_only).center.x, held.center.x), "the hulls alone balance where the figures say");
		physics::destroy_world(world);
	};
}

fn void the_hulls_leave_the_mass_alone_and_the_figures_hold_through_steps() @test
{
	@pool()
	{
		assembly::Assembly car = made_build();
		WorldId world = physics_step::game_world();
		BodyId body = dynamic_body(world);

		// The flag: the shape def asks for the update, and after the hulls alone the body has not been weighed from them.
		// Left on, the two hulls would weigh 18000 kg at Box3D's own density.
		ShapeDef asked = physics::default_shape_def();
		assert(asked.update_body_mass, "Box3D's default shape no longer asks for the mass update");
		assert(chassis::add_boxes(body, &car, &asked)!! == 2);
		assert(physics::body_get_shape_count(body) == 2);
		MassData hulls_only = physics::body_get_mass_data(body);
		assert(hulls_only.mass == 0.0f, "the hulls alone weighed the body at %f kg: the mass update was on", hulls_only.mass);

		// The figures then come last, and they are the same after the world steps: a recompute Box3D had put off would
		// show now. Its dirty-mass mark is only asserted in a build with asserts, and ours is not, so the order itself is
		// shown by the body being unweighed above and weighed by the figures here.
		chassis::set_mass(body, &car);
		MassData given = chassis::mass_data(car.chassis());
		world::Settings settings = physics_step::game_settings();
		for (int i = 0; i < 10; i++) world::step(world, &settings);
		MassData stepped = physics::body_get_mass_data(body);
		assert(stepped.mass == given.mass && stepped.center.x == given.center.x && stepped.center.y == given.center.y
			&& stepped.center.z == given.center.z, "the figures changed in the steps: %f kg", stepped.mass);
		assert(stepped.inertia.cx.x == given.inertia.cx.x && stepped.inertia.cy.y == given.inertia.cy.y && stepped.inertia.cz.z == given.inertia.cz.z, "the inertia changed in the steps");
		physics::destroy_world(world);
	};
}

fn void a_turning_chassis_stays_awake_because_its_figures_were_set_after_its_shapes() @test
{
	@pool()
	{
		assembly::Assembly car = made_build();

		// Setting the mass takes the body's extents from the shapes it holds then, and a shape added with the update off does
		// not refresh them. With the figures last the extents are the boxes' (a reach of 3, 2 and 13/3 about the centre), so
		// a body turning at 1 rad/s is moving at its far corner and stays awake; with the figures first the reach is zero
		// and the same turn is too slow to keep it awake. No gravity, so only the turn moves it.
		world::Settings settings = physics_step::game_settings();
		settings.gravity = { 0.0f, 0.0f, 0.0f };
		settings.enable_sleep = true;
		WorldId world = world::create(&settings);
		BodyId body = dynamic_body(world);
		chassis::attach(body, &car)!!;
		physics::body_set_angular_velocity(body, { 0.0f, 0.0f, 1.0f });
		physics_step::run_for(world, 1.0f);
		assert(physics::body_is_awake(body), "the turning chassis fell asleep: its extents were taken before its shapes were there");
		physics::destroy_world(world);
	};
}

fn void a_shape_added_with_the_update_on_replaces_what_was_set() @test
{
	@pool()
	{
		assembly::Assembly car = made_build();
		WorldId world = physics_step::game_world();
		BodyId body = dynamic_body(world);
		ShapeDef def = physics::default_shape_def();
		def.density = 1.0f;
		chassis::attach(body, &car, &def)!!;
		assert(near(physics::body_get_mass(body), 12.0f));

		// Why the figures come last: a shape made after them, with the update on, makes the body weigh its shapes, all at a
		// density of 1 kg/m^3 here, and the figures are gone.
		def.update_body_mass = true;
		BoxHull extra = physics::make_box_hull(1.0f, 1.0f, 1.0f);
		physics::create_hull_shape(body, &def, &extra.base);
		assert(near(physics::body_get_mass(body), 26.0f), "the body weighs %f kg, not the 2 + 16 + 8 of its shapes", physics::body_get_mass(body));
		physics::destroy_world(world);
	};
}

fn void shape_density_changes_the_body_only_when_asked() @test
{
	WorldId world = physics_step::game_world();
	// A cube of 2 m, so that a density of d kg/m^3 weighs 8 d kg.
	physics_scene::Box box = physics_scene::add_box(world, BodyType.DYNAMIC, { 0.0f, 0.0f, 0.0f }, { 1.0f, 1.0f, 1.0f });
	float weighed = physics::body_get_mass(box.body);
	physics::shape_set_density(box.shape, 2.0f, false);
	assert(near(physics::body_get_mass(box.body), weighed), "the body weighs %f kg after a density set with the update off, and %f before", physics::body_get_mass(box.body), weighed);
	physics::shape_set_density(box.shape, 3.0f, true);
	assert(near(physics::body_get_mass(box.body), 24.0f), "the body weighs %f kg after a density of 3 kg/m^3 with the update on", physics::body_get_mass(box.body));
	physics::destroy_world(world);
}
