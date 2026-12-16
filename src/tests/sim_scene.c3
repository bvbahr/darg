// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// How the simulation tests make a simulation: through `sim::create`, the one entry the game builds by, of a course the
// test loaded and owns. A test frees the simulation with `destroy` before its course.
module darg::tests::sim_scene;

import darg::sim::content;
import darg::sim::course;
import darg::sim::sim;
import darg::sim::tuning;
import darg::tests::fixtures;

// The proving ground as shipped, loaded into `loaded`, which the test frees.
fn void load_shipped(course::Course* loaded) => fixtures::read_course(fixtures::shipped_course_texts(), loaded);

// A simulation of `course` under `tuning`, which must build; the test destroys it.
fn sim::Sim make(tuning::Tuning* tuning, course::Course* course)
{
	sim::Sim made;
	content::Refusal refusal;
	assert(sim::create(tuning, course, &made, &refusal), "the simulation: %s", refusal.message());
	return made;
}

// The refusal of `sim::create` for `tuning` and `course`, which it must give; nothing is left built.
fn String refusal_of(tuning::Tuning* tuning, course::Course* course)
{
	sim::Sim refused;
	content::Refusal refusal;
	assert(!sim::create(tuning, course, &refused, &refusal), "the simulation was built, and a refusal was expected");
	assert(refusal.message().len > 0, "the simulation was refused without a reason");
	return refusal.message().copy(tmem);
}
