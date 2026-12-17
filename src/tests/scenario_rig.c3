// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// A small rig of round figures for the tests of what the scenarios read of a rig, which run with no pinned sources: every figure
// is the test's own, so that a prediction is worked here by hand and not from the 4x4 (whose own are tried in
// src/sources_tests). Corners are the rig's order, front left first; the chassis is a body of two boxes.
module darg::tests::scenario_rig;

import darg::sim::mass;
import darg::sim::rig;
import darg::sim::wheel;

const float CHASSIS_MASS = 1500.0f;
const float TYRE_MASS = 25.0f;
const float AXLE_INERTIA = 1.0f;
const float RADIUS = 0.4f;
const float ROLLING_RESISTANCE = 0.015f;
const float GRAVITY = 9.81f;
const float RIDE_HERTZ = 1.5f;
// Where the wheels' centres stand: half a track either side of the midline and half a wheelbase fore and aft. The frame stands
// STANDING_HEIGHT above level ground, so a hub a radius above the ground is a radius less than that above the frame's origin
// (-0.1 m), which puts every tyre's lowest point on the ground.
const float HALF_TRACK = 0.8f;
const float HALF_WHEELBASE = 1.2f;
const float STANDING_HEIGHT = 0.5f;
const float HUB_Y = RADIUS - STANDING_HEIGHT;

// The rig: four wheels of one tyre, the front pair steered, the chassis centred.
fn rig::Rig the_rig()
{
	rig::Rig built = {
		.chassis = { .mass = CHASSIS_MASS, .centre = { 0.0f, 0.3f, 0.0f }, .inertia = { 1000.0f, 1200.0f, 400.0f }, .friction = 0.5f },
		.steering_lock = 0.5f,
		.standing_height = STANDING_HEIGHT,
		.gravity = GRAVITY,
		.ride_hertz = RIDE_HERTZ,
		.ride_damping_ratio = 0.7f,
	};
	float[<3>][rig::CORNERS] sites;
	sites[rig::FRONT_LEFT] = { HALF_TRACK, HUB_Y, HALF_WHEELBASE };
	sites[rig::FRONT_RIGHT] = { -HALF_TRACK, HUB_Y, HALF_WHEELBASE };
	sites[rig::REAR_LEFT] = { HALF_TRACK, HUB_Y, -HALF_WHEELBASE };
	sites[rig::REAR_RIGHT] = { -HALF_TRACK, HUB_Y, -HALF_WHEELBASE };
	foreach (i, &corner : built.corners)
	{
		corner.wheel.site = sites[i];
		corner.wheel.tyre = {
			.mass = TYRE_MASS,
			.axle_inertia = AXLE_INERTIA,
			.diameter_inertia = AXLE_INERTIA,
			.radius = RADIUS,
			.width = 0.2f,
			.friction = 0.9f,
			.rolling_resistance = ROLLING_RESISTANCE,
		};
		corner.wheel.spring = { .rest = wheel::sag(GRAVITY, RIDE_HERTZ), .hertz = 3.0f, .damping_ratio = 0.7f, .droop = 0.1f, .bump = 0.1f };
		corner.wheel.steered = i < 2;
		corner.share = 0.25f;
		corner.brake = { .pedal = 800.0f, .handbrake = i < 2 ? 0.0f : 1200.0f };
	}
	return built;
}

// The chassis's boxes in the vehicle's frame: a tub across the middle, and a nose beyond it, ahead of the front tyres.
fn mass::Box[2] the_boxes() => { { { -0.7, 0.3, -1.4 }, { 0.7, 0.9, 1.4 } }, { { -0.5, 0.4, 1.4 }, { 0.5, 0.8, 2.0 } } };
