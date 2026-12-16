// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The friction of the box car's tyre, taken from what skelly's content says of the 4x4's: the mean of the peaks it grips
// with along and across (D-G56RCNKVLOCELJNC), through the typed vehicle S2 reads from the pinned vehicles.json. The simulation
// reads no file, so the figure reaches a scenario as data, in the rig it is built from; whoever holds the files reads it.
module darg::box_car::tyre;

import darg::sim::content;
import darg::sim::vehicle;

fn bool same_grip(vehicle::Grip a, vehicle::Grip b) => a.friction == b.friction && a.peak_slip == b.peak_slip && a.relaxation == b.relaxation;

// The friction of the tyre all four of the vehicle's wheels share. False, with the reason in `refusal`, where they do not
// share one: the box car's four wheels are one tyre.
fn bool friction(vehicle::Vehicle* vehicle, float* friction, content::Refusal* refusal)
{
	refusal.len = 0;
	if (vehicle.wheels.len() == 0)
	{
		(void)refusal.refuse("the vehicle has no wheel to take a tyre from");
		return false;
	}
	vehicle::Tyre first = vehicle.wheels[0].tyre;
	foreach (i, &wheel : vehicle.wheels)
	{
		if (!same_grip(wheel.tyre.lateral, first.lateral) || !same_grip(wheel.tyre.longitudinal, first.longitudinal))
		{
			(void)refusal.refuse("wheel %d grips unlike wheel 0: the box car's four wheels are one tyre", i);
			return false;
		}
	}
	*friction = 0.5f * (first.lateral.friction + first.longitudinal.friction);
	return true;
}
