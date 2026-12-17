// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// What W12 reads from a run on banked ground (Goose's tests/tilt_tests.goose, `bank`): how far the car has leaned from the
// ground's normal by the end, and how far it moved over the time after it settled. A run that is short or empty has no reading,
// and says so, so that a gate on it fails by name where a reading of nothing would pass for a car that kept still.
module darg::box_car::tilt;

import darg::box_car::harness;
import darg::box_car::maths;
import darg::box_car::motion;
import std::collections::list;
import std::math;

// The slack on a sample's time against the run's length: the samples' times are whole steps over their length.
const float TIME_SLACK = 1.0e-4f;
// How near a sample's time must be to the settle's for it to be the sample there: a step is a sixtieth of a second at the least.
const float SETTLE_SLACK = 1.0e-3f;

struct Reading
{
	bool complete; // the run has its start, its sample at `settle` and one at its length, `seconds`, every time a number
	bool finite; // every sampled number of the run is finite
	float lean; // degrees the chassis's up is off the ground's normal at the end
	float peak; // the most degrees it was off at any sample of the run
	float drift; // metres the chassis moved from the sample at `settle` to the end
}

// What `first_over` answers where no lean is over: no step, and not a step zero, which a car over on level ground is.
const int NONE = -1;

// The index of the first of `leans` past `limit`, or NONE.
fn int first_over(float[] leans, float limit)
{
	foreach (i, lean : leans)
	{
		if (lean > limit) return (int)i;
	}
	return NONE;
}

// The index of the sample a reading takes for the settle's, or NONE where `trace` does not hold what a reading needs: every time
// a number, the starting state, a sample at `settle` and one at the run's end `seconds`. A trace of its last sample alone, which
// the drift would take for the settle's as well, holds none. The drift reads this very sample, so the check and the reading
// cannot differ on which one is the settle's.
fn int settle_index(List{harness::Sample}* trace, float seconds, float settle)
{
	if (trace.len() == 0) return NONE;
	int found = NONE;
	foreach (i, &sample : *trace)
	{
		if (!math::is_finite(sample.time)) return NONE;
		if (math::abs(sample.time - settle) <= SETTLE_SLACK && (found == NONE || math::abs(sample.time - settle) < math::abs((*trace)[found].time - settle))) found = (int)i;
	}
	harness::Sample* first = &(*trace)[0];
	harness::Sample* last = &(*trace)[trace.len() - 1];
	if (math::abs(first.time) > TIME_SLACK || last.time < seconds - TIME_SLACK) return NONE;
	return found;
}

fn Reading read(List{harness::Sample}* trace, float[<3>] normal, float seconds, float settle)
{
	Reading reading;
	int settled = settle_index(trace, seconds, settle);
	if (settled == NONE) return reading;
	harness::Sample* last = &(*trace)[trace.len() - 1];
	reading.complete = true;
	reading.finite = true;
	foreach (&sample : *trace)
	{
		reading.finite = reading.finite && motion::finite(sample);
		reading.peak = math::max(reading.peak, motion::lean_from_degrees(sample.chassis, normal));
	}
	reading.lean = motion::lean_from_degrees(last.chassis, normal);
	reading.drift = (maths::vector(last.chassis.p) - maths::vector((*trace)[settled].chassis.p)).length();
	return reading;
}
