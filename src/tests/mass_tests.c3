// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// skelly's rule for a build's mass, centre and inertia (src/sim/vehicle/mass.c3), on builds small enough to work by hand.
// The classic 4x4 against skelly's own numbers is in sources_tests, where the pinned sources are.
module darg::tests::mass_tests;

import darg::sim::content;
import darg::sim::mass;
import std::math;

const double EPSILON = 1.0e-12;

fn bool near(mass::Vec3 a, mass::Vec3 b) => (a - b).length() < EPSILON;

fn void a_unit_cube_of_one_kilogram_turns_as_a_cuboid_does() @test
{
	mass::Box[1] boxes = { { { -0.5, -0.5, -0.5 }, { 0.5, 0.5, 0.5 } } };
	mass::Body[1] bodies = { { .mass = 1.0, .centre = { }, .first = 0, .count = 1 } };
	mass::Properties built = mass::assembled(&bodies, &boxes);
	assert(built.mass == 1.0);
	assert(near(built.centre, { }));
	assert(near(built.inertia, { 1.0 / 6.0, 1.0 / 6.0, 1.0 / 6.0 }), "%g %g %g", built.inertia.x, built.inertia.y, built.inertia.z);
}

fn void a_body_spreads_its_mass_over_its_boxes_by_volume() @test
{
	// One body of 9 kg over a cube of volume 1 and a cube of volume 8: a ninth and eight ninths of it.
	mass::Box[2] boxes = { { { 0.0, 0.0, 0.0 }, { 1.0, 1.0, 1.0 } }, { { 10.0, 0.0, 0.0 }, { 12.0, 2.0, 2.0 } } };
	mass::Body[1] bodies = { { .mass = 9.0, .centre = { 0.5, 0.5, 0.5 }, .first = 0, .count = 2 } };
	mass::Properties built = mass::assembled(&bodies, &boxes);
	mass::Vec3 first = { 0.5, 0.5, 0.5 };
	mass::Vec3 second = { 11.0, 1.0, 1.0 };
	mass::Vec3 small = mass::cuboid(1.0, { 1.0, 1.0, 1.0 }, first - built.centre);
	mass::Vec3 large = mass::cuboid(8.0, { 2.0, 2.0, 2.0 }, second - built.centre);
	assert(near(built.inertia, small + large));
}

fn void a_body_without_boxes_is_a_point_mass_at_its_centre() @test
{
	mass::Body[2] bodies = { { .mass = 2.0, .centre = { 1.0, 0.0, 0.0 } }, { .mass = 2.0, .centre = { -1.0, 0.0, 0.0 } } };
	mass::Properties built = mass::assembled(&bodies, { });
	assert(built.mass == 4.0);
	assert(near(built.centre, { }));
	assert(near(built.inertia, { 0.0, 4.0, 4.0 }), "%g %g %g", built.inertia.x, built.inertia.y, built.inertia.z);
}

fn void a_build_that_weighs_nothing_has_its_centre_at_the_origin() @test
{
	mass::Properties built = mass::assembled({ }, { });
	assert(built.mass == 0.0);
	assert(near(built.centre, { }));
	assert(near(built.inertia, { }));
}

fn void a_mirrored_box_is_held_by_the_bounds_of_its_reflection() @test
{
	mass::Box box = { { 1.0, 2.0, 3.0 }, { 2.0, 4.0, 6.0 } };
	mass::Box placed = mass::placed(box, { { -1.0, 0.0, 0.0 }, { 0.0, 1.0, 0.0 }, { 0.0, 0.0, 1.0 } }, { 10.0, 0.0, 0.0 });
	assert(near(placed.min, { 8.0, 2.0, 3.0 }) && near(placed.max, { 9.0, 4.0, 6.0 }));
}

fn void a_turned_box_is_held_by_the_bounds_that_hold_it() @test
{
	// A quarter turn about z: x to y and y to -x.
	mass::Box box = { { 0.0, 0.0, 0.0 }, { 2.0, 1.0, 1.0 } };
	mass::Box placed = mass::placed(box, { { 0.0, 1.0, 0.0 }, { -1.0, 0.0, 0.0 }, { 0.0, 0.0, 1.0 } }, { });
	assert(near(placed.min, { -1.0, 0.0, 0.0 }) && near(placed.max, { 0.0, 2.0, 1.0 }));
}

fn void a_number_is_read_in_the_double_it_was_parsed_to() @test
{
	content::Refusal refusal;
	content::Reader reader = { .document = "wide", .refusal = &refusal };
	@pool()
	{
		content::Node* root = reader.parse(`{"mass":0.1,"point":[1,2.5,-3],"two":[1,2],"text":"x","mixed":[1,"a",3]}`)!!;
		assert(reader.wide(root, "", "mass")!! == 0.1);
		assert(near(reader.wide_vector(root, "", "point")!!, { 1.0, 2.5, -3.0 }));
		assert(@catch(reader.wide(root, "", "text")));
		assert(refusal.message() == "wide: text must be a number", "%s", refusal.message());
		assert(@catch(reader.wide_vector(root, "", "two")));
		assert(refusal.message().contains("two must have 3 numbers, got 2"), "%s", refusal.message());
		assert(@catch(reader.wide_vector(root, "", "mixed")));
		assert(refusal.message().contains("mixed must hold numbers"), "%s", refusal.message());
		assert(@catch(reader.wide(root, "", "missing")));
	};
}
