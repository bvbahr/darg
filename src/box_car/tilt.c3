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

struct Reading
{
	bool complete; // the run has samples up to its length, `seconds`
	bool finite; // every sampled number of the run is finite
	float lean; // degrees the chassis's up is off the ground's normal at the end
	float peak; // the most degrees it was off at any sample of the run
	float drift; // metres the chassis moved from the sample at `settle` to the end
}

fn Reading read(List{harness::Sample}* trace, float[<3>] normal, float seconds, float settle)
{
	Reading reading;
	if (trace.len() == 0) return reading;
	harness::Sample* last = &(*trace)[trace.len() - 1];
	if (last.time < seconds - TIME_SLACK) return reading;
	reading.complete = true;
	reading.finite = true;
	foreach (&sample : *trace)
	{
		reading.finite = reading.finite && motion::finite(sample);
		reading.peak = math::max(reading.peak, motion::lean_from_degrees(sample.chassis, normal));
	}
	reading.lean = motion::lean_from_degrees(last.chassis, normal);
	reading.drift = (maths::vector(last.chassis.p) - maths::vector(motion::at_time(trace, settle).chassis.p)).length();
	return reading;
}
