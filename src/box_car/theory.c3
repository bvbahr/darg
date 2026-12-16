// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// What the box car should do, worked out from its spec and never from a first run: a scenario's gate is one of these, so a
// figure that moves because the spec's inputs moved moves the gate with it, and one that moves alone fails.
module darg::box_car::theory;

import darg::box_car::spec;

// How high the car's whole centre stands on level ground: the golden's height in the vehicle's frame, and the lift that
// stands the car on its lowest wheel.
fn float standing_height(spec::Spec* spec) => spec.whole_centre.y + spec.lift();

// How high the chassis's own centre stands.
fn float chassis_standing_height(spec::Spec* spec) => spec.chassis_centre.y + spec.lift();

// What each wheel's tyre presses the ground with, standing still on level ground: its corner's share of the chassis and its
// own weight.
fn float[spec::WHEELS] static_loads(spec::Spec* spec)
{
	float[spec::WHEELS] shares = spec.corner_shares();
	float[spec::WHEELS] loads;
	foreach (i, share : shares) loads[i] = (share * spec.chassis_mass + spec.tyre_mass) * spec.gravity;
	return loads;
}

// What the whole car weighs.
fn float weight(spec::Spec* spec) => spec.whole_mass * spec.gravity;
