// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The friction rule darg gives every world: the product of the two shapes' frictions (D-G56RCNKVLOCELJNC), where
// Box3D's own is the square root of it. Box3D calls the rule from its worker threads whenever a contact needs its
// friction, and gives it no context, so it reads nothing but its four arguments and writes nothing. Install it in a
// world through WorldDef.friction_callback, or with world_set_friction_callback; the tests in
// src/tests/physics_friction_tests.c3 show both, and the rule running on Box3D's threads.
module darg::physics;

fn float product_friction(float friction_a, ulong user_material_id_a, float friction_b, ulong user_material_id_b)
{
	return friction_a * friction_b;
}
