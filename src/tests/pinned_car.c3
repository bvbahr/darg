// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The 4x4 a simulation test builds its car from: the classic 4x4 of the pinned sources, the vehicle tuning the game ships,
// and the cache `mise run vehicle-sources` leaves verified (which `mise run test` runs first). It is read once for the
// process and kept, as the car's documents are borrowed and a simulation keeps none of them. The simulation is the game's,
// so the car is the game's: no test stands a lesser one in.
module darg::tests::pinned_car;

import darg::model::glb;
import darg::sim::content;
import darg::sim::sim;
import darg::sim::vehicle_tuning;
import darg::sources::cache;
import darg::sources::pins;
import darg::sources::vehicle_source;
import std::core::mem::allocators;

const String VEHICLE = "classic_4x4";

struct Pinned
{
	bool read;
	pins::Pins pins;
	cache::Cache sources;
	vehicle_source::Driven driven;
	vehicle_tuning::VehicleTuning cited;
	sim::CarSource source;
}

Pinned held;

// The car lives as long as the process, so it is not the test's heap, whose leak check would report it against the first
// test that read it.
LibcAllocator forever;

// The vehicle tuning the game ships, whose figures must cite the commit the sources pin.
fn String shipped_vehicle_tuning_text() => (String)$embed("../../content/vehicle_tuning.json");

// The models of the 4x4's parts, one for each of the assembly's models.
fn glb::Model[] models()
{
	source();
	return held.driven.loaded.meshes;
}

// The 4x4 of the pinned sources, to hand `sim::create`.
fn sim::CarSource* source()
{
	if (held.read) return &held.source;
	content::Refusal refusal;
	assert(cache::locate(&forever, &held.pins, &held.sources, &refusal), "the vehicle sources: %s", refusal.message());
	assert(vehicle_source::load_driven(&forever, &held.sources, VEHICLE, &held.driven, &refusal), "the classic 4x4: %s", refusal.message());
	assert(vehicle_tuning::load(shipped_vehicle_tuning_text(), held.pins.commit(), &held.cited, &refusal), "the vehicle tuning: %s", refusal.message());
	held.source = { .assembly = &held.driven.loaded.assembly, .vehicle = &held.driven.driving, .tuning = &held.cited };
	held.read = true;
	return &held.source;
}
