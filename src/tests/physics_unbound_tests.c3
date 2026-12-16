// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// What the binding leaves out on purpose. A contact filter or a pre-solve callback runs inside the solver on its
// worker threads, and no C3 function is to be put there for them (D-PV3AU6XJN4FGTJT5), so no extern may name them.
module darg::tests::physics_unbound_tests;

import std::core::string;

const String CALLS = (String)$embed("../physics/calls.c3");

fn void no_extern_names_the_contact_filter_or_the_pre_solve_callback() @test
{
	assert(!CALLS.contains("@cname(\"b3World_SetCustomFilterCallback\")"), "the contact filter is bound");
	assert(!CALLS.contains("@cname(\"b3World_SetPreSolveCallback\")"), "the pre-solve callback is bound");
	assert(CALLS.contains("@cname(\"b3World_SetFrictionCallback\")"), "the friction callback, which is bound, is not found");
}
