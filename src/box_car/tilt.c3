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

struct Reading
{
	bool complete; // the run is whole (`motion::contiguous`) and holds a sample at `settle`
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

// The index of the sample a reading takes for the settle's, the tick nearest `settle`, or NONE where `trace` is not a whole run
// of `seconds` at `step_hz` (`motion::contiguous`: every time a number, the starting state first, no step missing, repeated or
// out of order) or the settle lies outside it. A trace of its last sample alone, or one a gap hides the settle in, holds none.
// The drift reads this very sample, so the check and the reading cannot differ on which one is the settle's.
fn int settle_index(List{harness::Sample}* trace, int step_hz, float seconds, float settle)
{
	if (!motion::contiguous(trace.array_view(), step_hz, seconds)) return NONE;
	int tick = (int)(settle * (float)step_hz + 0.5f);
	if (settle < 0.0f || tick >= (int)trace.len()) return NONE;
	return tick;
}

fn Reading read(List{harness::Sample}* trace, float[<3>] normal, int step_hz, float seconds, float settle)
{
	Reading reading;
	int settled = settle_index(trace, step_hz, seconds, settle);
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
